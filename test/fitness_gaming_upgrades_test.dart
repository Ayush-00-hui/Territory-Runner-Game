import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:territory_runner/features/history/widgets/splits_table.dart';
import 'package:territory_runner/features/home/widgets/last_territory_run_card.dart';
import 'package:territory_runner/features/home/widgets/territory_rank_card.dart';
import 'package:territory_runner/features/map/services/target_loop_service.dart';
import 'package:territory_runner/features/map/widgets/kinetic_comet_puck.dart';
import 'package:territory_runner/features/map/widgets/map_hud_pills.dart';
import 'package:territory_runner/features/map/widgets/map_layers.dart';
import 'package:territory_runner/features/map/widgets/summary_wellness_cards.dart';
import 'package:territory_runner/features/profile/widgets/shoe_mileage_card.dart';
import 'package:territory_runner/models/runner_profile.dart';
import 'package:territory_runner/models/territory.dart';
import 'package:territory_runner/services/app_preferences.dart';
import 'package:territory_runner/services/elevation_splits_service.dart';
import 'package:territory_runner/services/shoe_tracker_service.dart';
import 'package:territory_runner/ui/ui.dart';

Widget _wrapTestWidget(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TargetLoopService().clear();
    await ShoeTrackerService().configureShoe(
      name: ShoeTrackerService.defaultShoeName,
      maxKm: ShoeTrackerService.defaultMaxKm,
      resetMileage: true,
    );
  });

  testWidgets('TerritoryRankCard renders rank tier and next threshold', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestWidget(const TerritoryRankCard(totalAreaSqm: 15000)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rank: Pathfinder'), findsOneWidget);
    expect(find.textContaining('to Warden'), findsOneWidget);
  });

  testWidgets('SplitsTable renders pace split bars without overflow', (
    tester,
  ) async {
    const splits = [
      RunSplit(
        index: 1,
        distanceMeters: 1000,
        displayDistance: 1.0,
        durationSeconds: 290,
        paceSeconds: 290,
        elevationChangeMeters: 4,
        elevationGainMeters: 6,
        elevationLossMeters: 2,
        averageGrade: 0.004,
        isBest: true,
        isPartial: false,
        unit: DistanceUnit.metric,
      ),
      RunSplit(
        index: 2,
        distanceMeters: 1000,
        displayDistance: 1.0,
        durationSeconds: 340,
        paceSeconds: 340,
        elevationChangeMeters: -2,
        elevationGainMeters: 1,
        elevationLossMeters: 3,
        averageGrade: -0.002,
        isBest: false,
        isPartial: false,
        unit: DistanceUnit.metric,
      ),
    ];

    await tester.pumpWidget(
      _wrapTestWidget(
        const SplitsTable(splits: splits, unit: DistanceUnit.metric),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FractionallySizedBox), findsNWidgets(2));
    expect(find.text('BEST'), findsOneWidget);
  });

  testWidgets(
    'LastTerritoryRunCard exposes speed toggle (1x/2x/4x) and timeline scrubber',
    (tester) async {
      final profile = RunnerProfile(
        id: 'u1',
        username: 'RunnerOne',
        totalDistanceKm: 12.5,
      );
      final territory = Territory(
        id: 't1',
        ownerId: 'u1',
        polygon: const [
          LatLng(51.5074, -0.1278),
          LatLng(51.5084, -0.1278),
          LatLng(51.5084, -0.1268),
        ],
        areaSqMeters: 12000,
        capturedAt: DateTime.now(),
        strength: 100,
      );

      await tester.pumpWidget(
        _wrapTestWidget(
          LastTerritoryRunCard(profile: profile, territories: [territory]),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('1x'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);

      await tester.tap(find.text('1x'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('2x'), findsOneWidget);

      await tester.tap(find.text('2x'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('4x'), findsOneWidget);
    },
  );

  testWidgets('TargetLoopPill displays active target and clears on close tap', (
    tester,
  ) async {
    TargetLoopService().setTargetLoop(const [
      LatLng(51.5074, -0.1278),
      LatLng(51.5084, -0.1278),
      LatLng(51.5084, -0.1268),
    ], areaName: 'Green Park');

    await tester.pumpWidget(_wrapTestWidget(const TargetLoopPill()));
    await tester.pumpAndSettle();

    expect(find.text('Target: Green Park'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Target: Green Park'), findsNothing);
    expect(TargetLoopService().targetLoopNotifier.value, isNull);
  });

  testWidgets('QuickLayerToggleStrip toggles map layer visibility', (
    tester,
  ) async {
    final prefs = AppPreferences();
    await prefs.setMapLayerVisibility(
      showTerritories: true,
      showRivals: true,
      showExploredGrid: true,
    );

    await tester.pumpWidget(_wrapTestWidget(const QuickLayerToggleStrip()));
    await tester.pumpAndSettle();

    expect(find.text('Territories'), findsOneWidget);
    expect(find.text('Rivals'), findsOneWidget);
    expect(find.text('Explored'), findsOneWidget);

    await tester.tap(find.text('Rivals'));
    await tester.pumpAndSettle();
    expect(prefs.showRivalsLayer, isFalse);
  });

  test('MapLayers.buildPolygonLayer modulates weak territories with pulse', () {
    final weakTerritory = Territory(
      id: 'weak1',
      ownerId: 'u1',
      polygon: const [
        LatLng(51.5074, -0.1278),
        LatLng(51.5084, -0.1278),
        LatLng(51.5084, -0.1268),
      ],
      areaSqMeters: 5000,
      capturedAt: DateTime.now().subtract(const Duration(days: 6)),
      strength: 20,
    );

    final lowPulse = MapLayers.buildPolygonLayer([
      weakTerritory,
    ], weakPulseFactor: 0.0);
    final highPulse = MapLayers.buildPolygonLayer([
      weakTerritory,
    ], weakPulseFactor: 1.0);

    expect(lowPulse.polygons.length, 1);
    expect(highPulse.polygons.length, 1);
    expect(
      lowPulse.polygons.first.borderColor.a,
      lessThan(highPulse.polygons.first.borderColor.a),
    );
  });

  testWidgets(
    'ShoeTrackerService and ShoeMileageCard track mileage and wear badge',
    (tester) async {
      await ShoeTrackerService().configureShoe(
        name: 'Pegasus 41',
        maxKm: 100,
        resetMileage: true,
      );
      await ShoeTrackerService().logRunDistance(90);

      await tester.pumpWidget(_wrapTestWidget(const ShoeMileageCard()));
      await tester.pumpAndSettle();

      expect(find.text('Pegasus 41'), findsOneWidget);
      expect(find.textContaining('90.0 / 100 km'), findsOneWidget);
      expect(find.text('Retire soon'), findsOneWidget);
    },
  );

  testWidgets(
    'SummaryHydrationRecoveryCard and SummaryEffortMoodCard update state on tap',
    (tester) async {
      String? selectedMood;

      await tester.pumpWidget(
        _wrapTestWidget(
          Column(
            children: [
              const SummaryHydrationRecoveryCard(
                distanceKm: 5.0,
                durationSeconds: 1800,
              ),
              SummaryEffortMoodCard(onMoodSelected: (m) => selectedMood = m),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hydration & recovery'), findsOneWidget);
      expect(find.text('Mark hydrated'), findsOneWidget);

      await tester.tap(find.text('Mark hydrated'));
      await tester.pumpAndSettle();
      expect(find.text('Hydrated'), findsOneWidget);

      await tester.tap(find.text('Strong'));
      await tester.pumpAndSettle();
      expect(selectedMood, 'Strong');
      expect(find.text('Logged: Strong'), findsOneWidget);
    },
  );

  testWidgets(
    'KineticCometPuck renders animated runner stride and following arrow',
    (tester) async {
      await tester.pumpWidget(
        _wrapTestWidget(
          const KineticCometPuck(currentSpeedKmh: 10.5, headingDegrees: 45.0),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byIcon(Icons.directions_run_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.navigation_rounded), findsOneWidget);
    },
  );

  test('MapLayers enclosure preview, trail arrows, and claim shockwave build cleanly', () {
    const path = [
      LatLng(51.5074, -0.1278),
      LatLng(51.5078, -0.1278),
      LatLng(51.5082, -0.1272),
      LatLng(51.5085, -0.1268),
    ];
    final preview = MapLayers.buildEnclosurePreviewLayer(path);
    final arrows = MapLayers.buildTrailArrowMarkers(path);
    final shockwave = MapLayers.buildClaimShockwaveLayer(path.first, 0.5);

    expect(preview.polygons.length, 1);
    expect(arrows.markers, isNotEmpty);
    expect(shockwave.markers.length, 1);
  });

  testWidgets(
    'KineticCometPuck renders animated runner stride and following arrow',
    (tester) async {
      await tester.pumpWidget(
        _wrapTestWidget(
          const KineticCometPuck(
            currentSpeedKmh: 10.5,
            headingDegrees: 45.0,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byIcon(Icons.directions_run_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.navigation_rounded), findsOneWidget);
    },
  );

  test(
    'MapLayers enclosure preview, trail arrows, and claim shockwave build cleanly',
    () {
      const path = [
        LatLng(51.5074, -0.1278),
        LatLng(51.5078, -0.1278),
        LatLng(51.5082, -0.1272),
        LatLng(51.5085, -0.1268),
      ];
      final preview = MapLayers.buildEnclosurePreviewLayer(path);
      final arrows = MapLayers.buildTrailArrowMarkers(path);
      final shockwave = MapLayers.buildClaimShockwaveLayer(path.first, 0.5);

      expect(preview.polygons.length, 1);
      expect(arrows.markers, isNotEmpty);
      expect(shockwave.markers.length, 1);
    },
  );
}
