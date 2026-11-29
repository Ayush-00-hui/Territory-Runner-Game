import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:latlong2/latlong.dart';

import 'package:territory_runner/models/activity_type.dart';
import 'package:territory_runner/models/run_log_entry.dart';
import 'package:territory_runner/models/runner_profile.dart';
import 'package:territory_runner/models/territory.dart';
import 'package:territory_runner/services/app_preferences.dart';
import 'package:territory_runner/services/elevation_splits_service.dart';
import 'package:territory_runner/ui/theme/app_theme.dart';
import 'package:territory_runner/features/home/widgets/weekly_summary_card.dart';
import 'package:territory_runner/features/home/widgets/today_workout_card.dart';
import 'package:territory_runner/features/map/widgets/run_hud.dart';
import 'package:territory_runner/features/map/widgets/summary_stats_grid.dart';
import 'package:territory_runner/features/history/widgets/history_run_card.dart';
import 'package:territory_runner/features/history/widgets/splits_table.dart';

Widget wrapWith2xScale(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(390, 844),
        textScaler: TextScaler.linear(2.0),
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(
            width: 390,
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('text_scale_test_');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  final testProfile = RunnerProfile(
    id: 'user_1',
    username: 'ApexRunner',
    faction: 'Vanguard',
    level: 12,
    xp: 2400,
    totalDistanceKm: 85.0,
    totalTerritoriesClaimed: 18,
    currentStreak: 5,
  );

  final testTerritory = Territory(
    id: 't_1',
    ownerId: 'user_1',
    polygon: [
      const LatLng(37.7749, -122.4194),
      const LatLng(37.7759, -122.4194),
      const LatLng(37.7759, -122.4184),
      const LatLng(37.7749, -122.4184),
    ],
    areaSqMeters: 12500,
    capturedAt: DateTime.now().subtract(const Duration(hours: 3)),
  );

  final testRun = RunLogEntry(
    id: 'run_101',
    startedAt: DateTime.now().subtract(const Duration(hours: 2)),
    endedAt: DateTime.now().subtract(const Duration(hours: 1)),
    distanceM: 5240,
    movingSeconds: 1620,
    totalSeconds: 1700,
    elevationGainM: 85,
    calories: 410,
    stepCount: 4800,
    samples: const [
      RunSample(
        timeOffsetMs: 0,
        lat: 37.7749,
        lng: -122.4194,
        altitude: 20,
        accuracy: 4,
      ),
      RunSample(
        timeOffsetMs: 1620000,
        lat: 37.7759,
        lng: -122.4184,
        altitude: 28,
        accuracy: 3,
      ),
    ],
  );

  final sampleSplits = [
    const RunSplit(
      index: 1,
      distanceMeters: 1000,
      displayDistance: 1.0,
      durationSeconds: 310,
      paceSeconds: 310,
      elevationChangeMeters: 12,
      elevationGainMeters: 15,
      elevationLossMeters: 3,
      averageGrade: 0.012,
      unit: DistanceUnit.metric,
    ),
    const RunSplit(
      index: 2,
      distanceMeters: 1000,
      displayDistance: 1.0,
      durationSeconds: 305,
      paceSeconds: 305,
      elevationChangeMeters: -5,
      elevationGainMeters: 2,
      elevationLossMeters: 7,
      averageGrade: -0.005,
      unit: DistanceUnit.metric,
    ),
  ];

  group('Accessibility: Text Scale 2.0 Overflow Resilience', () {
    testWidgets('Home: WeeklySummaryCard renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        wrapWith2xScale(
          WeeklySummaryCard(
            profile: testProfile,
            territories: [testTerritory],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Home: TodayWorkoutCard renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        wrapWith2xScale(
          TodayWorkoutCard(
            onStartWorkout: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Map HUD: RunHud renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: SizedBox(
                width: 390,
                height: 844,
                child: RunHud(
                  isRunActive: true,
                  isAutoPaused: false,
                  distanceKm: 5.42,
                  elapsedSeconds: 1840,
                  movingSeconds: 1800,
                  splitPace: "5'24\"",
                  currentSpeedKmh: 11.2,
                  satelliteAccuracyMeters: 3.5,
                  territoriesClaimed: 2,
                  grade: 1.5,
                  elevationGainMeters: 42.0,
                  cadenceSpm: 168.0,
                  currentAreaSqm: 8200.0,
                  exerciseActivity: ExerciseActivityType.running,
                  isBatterySaverActive: false,
                  isSearchingGps: false,
                  isSimulated: false,
                  onToggleRun: () {},
                  onSealShape: () {},
                  onFinishRun: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Run Summary: SummaryStatsGrid renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 300),
      );
      controller.value = 1.0;

      await tester.pumpWidget(
        wrapWith2xScale(
          SummaryStatsGrid(
            distanceKm: 7.82,
            durationSeconds: 2450,
            territoriesClaimed: 3,
            effectiveArea: 14200,
            countUpAnimation: controller,
            realSplits: sampleSplits,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('History: HistoryRunCard renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        wrapWith2xScale(
          HistoryRunCard(
            run: testRun,
            callsign: 'ApexRunner',
            faction: 'Vanguard',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('History: SplitsTable renders at 2.0x without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        wrapWith2xScale(
          SplitsTable(
            splits: sampleSplits,
            unit: DistanceUnit.metric,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
