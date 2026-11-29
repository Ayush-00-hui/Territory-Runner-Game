import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../core/logging/app_logger.dart';

/// Provides zero-data-loss safe opening of encrypted Hive boxes.
///
/// When an encrypted box fails to open due to OS backup restore without Keystore
/// keys or disk corruption, this service never deletes the file destructively.
/// Instead, it safely quarantines the unreadable file into a timestamped `.bak`
/// archive, logs the incident once, alerts the app via [quarantinedBoxesNotifier],
/// and initializes a fresh box so running tracking and user flows never crash.
class BoxQuarantineService {
  BoxQuarantineService._();

  /// Reactive notifier of all box names that encountered decryption/corruption
  /// failures and were safely quarantined during this session.
  static final ValueNotifier<Set<String>> quarantinedBoxesNotifier =
      ValueNotifier<Set<String>>({});

  /// Safely opens an encrypted Hive box. If decryption or opening throws an error,
  /// the existing unreadable box is quarantined to a `.bak` backup file and a fresh
  /// box is initialized.
  static Future<Box<T>> safeOpenBox<T>(
    String boxName, {
    HiveCipher? cipher,
    String? directoryPath,
    bool crashRecovery = false,
  }) async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<T>(boxName);
    }

    try {
      final completer = Completer<Box<T>>();
      runZonedGuarded(
        () async {
          try {
            final box = await Hive.openBox<T>(
              boxName,
              encryptionCipher: cipher,
              crashRecovery: crashRecovery,
            );
            if (!completer.isCompleted) completer.complete(box);
          } catch (e, st) {
            if (!completer.isCompleted) completer.completeError(e, st);
          }
        },
        (error, stackTrace) {
          // Swallow unhandled zone error originating from Hive's orphaned _openingBoxes completer
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        },
      );
      return await completer.future;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to open encrypted box "$boxName" ($error). Quarantining to prevent data loss.',
        error: error,
        stackTrace: stackTrace,
        tag: 'BoxQuarantineService',
      );

      await _quarantineBoxFiles(boxName, directoryPath: directoryPath);

      // Notify reactive listeners so a calm, informative notice can be shown.
      final updated = Set<String>.from(quarantinedBoxesNotifier.value)
        ..add(boxName);
      quarantinedBoxesNotifier.value = updated;

      // Retry opening - now with fresh clean storage
      return await Hive.openBox<T>(
        boxName,
        encryptionCipher: cipher,
        crashRecovery: crashRecovery,
      );
    }
  }

  static Future<void> _quarantineBoxFiles(
    String boxName, {
    String? directoryPath,
  }) async {
    final dirPath = await _resolveDirectoryPath(directoryPath);
    if (dirPath == null) {
      AppLogger.warning(
        'Could not determine Hive home path to quarantine box "$boxName".',
        tag: 'BoxQuarantineService',
      );
      return;
    }

    final dir = Directory(dirPath);
    if (!await dir.exists()) return;

    final sep = Platform.pathSeparator;
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final hiveFile = File('$dirPath$sep$boxName.hive');
    final lockFile = File('$dirPath$sep$boxName.lock');
    final compFile = File('$dirPath$sep$boxName.hivec');

    if (await hiveFile.exists()) {
      final bakPath = '$dirPath$sep$boxName.corrupted.$timestamp.bak';
      try {
        await hiveFile.rename(bakPath);
        AppLogger.info(
          'Quarantined corrupted box "$boxName" to "$bakPath"',
          tag: 'BoxQuarantineService',
        );
      } catch (e) {
        AppLogger.debug(
          'File rename failed, falling back to copy+delete: $e',
          tag: 'BoxQuarantineService',
        );
        // Fallback for cross-device or permission quirks
        await hiveFile.copy(bakPath);
        await hiveFile.delete();
      }
    }

    if (await compFile.exists()) {
      final compBakPath = '$dirPath$sep$boxName.corrupted.$timestamp.hivec.bak';
      try {
        await compFile.rename(compBakPath);
      } catch (e) {
        AppLogger.debug(
          'Compacted file rename failed, falling back to copy+delete: $e',
          tag: 'BoxQuarantineService',
        );
        await compFile.copy(compBakPath);
        await compFile.delete();
      }
    }

    if (await lockFile.exists()) {
      try {
        await lockFile.delete();
      } catch (e) {
        AppLogger.debug(
          'Could not delete stale lock file ${lockFile.path}: $e',
          tag: 'BoxQuarantineService',
        );
      }
    }
  }

  static Future<String?> _resolveDirectoryPath(String? overridePath) async {
    if (overridePath != null && overridePath.isNotEmpty) {
      return overridePath;
    }

    try {
      final dynamic hiveDynamic = Hive;
      final homePath = hiveDynamic.homePath;
      if (homePath is String && homePath.isNotEmpty) {
        return homePath;
      }
    } catch (e) {
      AppLogger.debug(
        'Could not read Hive.homePath: $e',
        tag: 'BoxQuarantineService',
      );
    }

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      return docsDir.path;
    } catch (e) {
      AppLogger.debug(
        'Could not resolve getApplicationDocumentsDirectory: $e',
        tag: 'BoxQuarantineService',
      );
      return null;
    }
  }

  /// Lists all quarantined backup files for a specific box.
  static Future<List<File>> getQuarantinedFiles(
    String boxName, {
    String? directoryPath,
  }) async {
    final dirPath = await _resolveDirectoryPath(directoryPath);
    if (dirPath == null) return [];

    final dir = Directory(dirPath);
    if (!await dir.exists()) return [];

    return dir
        .listSync()
        .whereType<File>()
        .where(
          (f) =>
              f.path.contains('$boxName.corrupted.') && f.path.endsWith('.bak'),
        )
        .toList();
  }
}
