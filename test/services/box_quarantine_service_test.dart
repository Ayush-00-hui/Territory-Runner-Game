import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:territory_runner/services/box_quarantine_service.dart';
import 'package:territory_runner/services/run_log_service.dart';
import 'package:territory_runner/services/run_recovery_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_quarantine_test_');
    Hive.init(tempDir.path);
    RunLogService.resetForTesting();
    RunRecoveryService.resetForTesting();
    BoxQuarantineService.quarantinedBoxesNotifier.value = {};
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('safeOpenBox quarantines corrupted box file and opens fresh box without data deletion', () async {
    const boxName = 'test_corrupt_box';
    final keyA = Hive.generateSecureKey();
    final cipherA = HiveAesCipher(keyA);

    // 1. Create a box with cipher A and write critical user data
    final box1 = await Hive.openBox<String>(boxName, encryptionCipher: cipherA);
    await box1.put('run_1', '{"id":"run_1","points":100}');
    await box1.close();

    final hiveFile = File(
      '${tempDir.path}${Platform.pathSeparator}$boxName.hive',
    );
    expect(await hiveFile.exists(), isTrue);

    // 2. Corrupt the file with invalid/damaged bytes (simulating disk bit rot or key mismatch)
    await hiveFile.writeAsBytes(
      Uint8List.fromList([0xDE, 0xAD, 0xBE, 0xEF, 0x01, 0x02, 0x03, 0x04]),
      mode: FileMode.writeOnly,
    );
    final corruptedBytes = await hiveFile.readAsBytes();

    // 3. safeOpenBox should quarantine the file to .bak and open a fresh box
    final freshBox = await BoxQuarantineService.safeOpenBox<String>(
      boxName,
      cipher: cipherA,
      directoryPath: tempDir.path,
      crashRecovery: false,
    );

    expect(freshBox.isOpen, isTrue);
    expect(freshBox.isEmpty, isTrue);
    await freshBox.close();

    // 4. Verify that the original corrupted file was NOT lost - a .bak quarantine file exists with original bytes
    final bakFiles = tempDir
        .listSync()
        .where(
          (f) =>
              f.path.contains('$boxName.corrupted.') && f.path.endsWith('.bak'),
        )
        .toList();
    expect(
      bakFiles.length,
      1,
      reason: 'Exactly one quarantine .bak file should exist',
    );

    final quarantinedBytes = await File(bakFiles.first.path).readAsBytes();
    expect(
      quarantinedBytes,
      equals(corruptedBytes),
      reason: 'Quarantined file must preserve original disk bytes',
    );

    // 5. Verify quarantine notification state
    expect(
      BoxQuarantineService.quarantinedBoxesNotifier.value.contains(boxName),
      isTrue,
    );
  });

  test(
    'RunLogService recovers gracefully when box file is corrupted on disk',
    () async {
      final hiveFile = File(
        '${tempDir.path}${Platform.pathSeparator}${RunLogService.boxName}.hive',
      );
      await hiveFile.writeAsBytes([
        0xDE,
        0xAD,
        0xBE,
        0xEF,
        0x01,
        0x02,
      ], mode: FileMode.writeOnly);

      final service = RunLogService();
      // init() should not throw, should quarantine the file, and should initialize clean
      await service.init();
      expect(service.runsNotifier.value, isEmpty);

      final bakFiles = tempDir
          .listSync()
          .where(
            (f) =>
                f.path.contains('${RunLogService.boxName}.corrupted.') &&
                f.path.endsWith('.bak'),
          )
          .toList();
      expect(
        bakFiles.isNotEmpty,
        isTrue,
        reason: 'Corrupted run log box should be quarantined',
      );
    },
  );

  test('RunRecoveryService recovers gracefully when box file is corrupted on disk', () async {
    final hiveFile = File(
      '${tempDir.path}${Platform.pathSeparator}${RunRecoveryService.boxName}.hive',
    );
    await hiveFile.writeAsBytes([
      0xDE,
      0xAD,
      0xBE,
      0xEF,
      0x01,
      0x02,
    ], mode: FileMode.writeOnly);

    final service = RunRecoveryService();
    await service.init();
    final snapshot = service.getRecoverableRun();
    expect(snapshot, isNull);

    final bakFiles = tempDir
        .listSync()
        .where(
          (f) =>
              f.path.contains('${RunRecoveryService.boxName}.corrupted.') &&
              f.path.endsWith('.bak'),
        )
        .toList();
    expect(
      bakFiles.isNotEmpty,
      isTrue,
      reason: 'Corrupted recovery box should be quarantined',
    );
  });
}
