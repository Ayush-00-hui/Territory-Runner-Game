import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:territory_runner/features/history/widgets/splits_table.dart';
import 'package:territory_runner/features/history/widgets/weekly_run_story_modal.dart';
import 'package:territory_runner/features/home/widgets/aero_companion_card.dart';
import 'package:territory_runner/features/home/widgets/daily_pulse_carousel.dart';
import 'package:territory_runner/features/home/widgets/daily_vibe_card.dart';
import 'package:territory_runner/features/home/widgets/last_territory_run_card.dart';
import 'package:territory_runner/features/home/widgets/run_bingo_card.dart';
import 'package:territory_runner/features/home/widgets/territory_rank_card.dart';
import 'package:territory_runner/features/home/widgets/turf_surge_banner.dart';
import 'package:territory_runner/features/home/widgets/weekly_summary_card.dart';
import 'package:territory_runner/features/map/services/border_breach_service.dart';
import 'package:territory_runner/features/map/services/detour_drop_service.dart';
import 'package:territory_runner/features/map/services/loop_forecast_service.dart';
import 'package:territory_runner/features/map/services/target_loop_service.dart';
import 'package:territory_runner/features/map/services/turn_guidance_service.dart';
import 'package:territory_runner/features/map/widgets/kinetic_comet_puck.dart';
import 'package:territory_runner/features/map/widgets/map_hud_pills.dart';
import 'package:territory_runner/features/map/widgets/map_layers.dart';
import 'package:territory_runner/features/map/widgets/summary_route_replay.dart';
import 'package:territory_runner/features/map/widgets/summary_wellness_cards.dart';
import 'package:territory_runner/features/map/widgets/territory_detail_sheet.dart';
import 'package:territory_runner/features/map/widgets/territory_diorama_modal.dart';
import 'package:territory_runner/features/profile/widgets/shoe_mileage_card.dart';
import 'package:territory_runner/models/runner_profile.dart';
import 'package:territory_runner/models/territory.dart';
import 'package:territory_runner/services/app_preferences.dart';
import 'package:territory_runner/services/app_version_check_service.dart';
import 'package:territory_runner/services/district_combo_service.dart';
import 'package:territory_runner/services/elevation_splits_service.dart';
import 'package:territory_runner/services/kinematic_integrity_service.dart';
import 'package:territory_runner/services/run_bingo_service.dart';
import 'package:territory_runner/services/shoe_tracker_service.dart';
import 'package:territory_runner/services/streak_freeze_service.dart';
import 'package:territory_runner/services/streak_reminder_service.dart';
import 'package:territory_runner/services/turf_season_service.dart';
import 'package:territory_runner/services/turf_surge_service.dart';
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
    RunBingoService().completedNotifier.value = List<bool>.filled(9, false);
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
    'DailyVibeCard records check-in vibe and claims mystery daily drop',
    (tester) async {
      await tester.pumpWidget(_wrapTestWidget(const DailyVibeCard()));
      await tester.pumpAndSettle();

      expect(find.text('Daily vibe check-in'), findsOneWidget);
      expect(find.text('Claim daily drop'), findsOneWidget);

      await tester.tap(find.text('Locked In'));
      await tester.pumpAndSettle();
      expect(find.text('1d check-in chain'), findsOneWidget);

      await tester.tap(find.text('Claim daily drop'));
      await tester.pumpAndSettle();
      expect(find.text('Claim daily drop'), findsNothing);
    },
  );

  testWidgets(
    'AeroCompanionCard cycles quip on tap and RunBingoCard detects Bingo',
    (tester) async {
      await tester.pumpWidget(
        _wrapTestWidget(
          const Column(
            children: [
              AeroCompanionCard(activeStreakDays: 4, territoryCount: 2),
              RunBingoCard(),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aero is hyped (4d streak)'), findsOneWidget);
      expect(find.text('Main character pace today'), findsOneWidget);

      await tester.tap(find.text('Hype'));
      await tester.pumpAndSettle();
      expect(find.text('One loop keeps the streak glowing'), findsOneWidget);

      await tester.tap(find.text('1 km loop'));
      await tester.tap(find.text('Morning run'));
      await tester.tap(find.text('Check-in'));
      await tester.pumpAndSettle();
      expect(find.text('Bingo! +100 XP'), findsOneWidget);
    },
  );

  test('StreakReminderService schedules twice daily at peak run hours and skips today when already run', () {
    final service = StreakReminderService();
    // Friday 06:00 AM (weekday) -> expects Fri 07:15, Fri 18:00, Sat 08:30, Sat 18:00
    final fridayMorning = DateTime(2026, 12, 4, 6, 0);
    final fullSchedule = service.buildSchedule(
      now: fridayMorning,
      streakDays: 5,
      hasRunToday: false,
      overrideWindow: 'daily_3',
    );
    expect(fullSchedule.length, 4);
    expect(fullSchedule[0].scheduledLocalTime, DateTime(2026, 12, 4, 7, 15));
    expect(fullSchedule[1].scheduledLocalTime, DateTime(2026, 12, 4, 18, 0));
    expect(fullSchedule[2].scheduledLocalTime, DateTime(2026, 12, 5, 8, 30));
    expect(fullSchedule[3].scheduledLocalTime, DateTime(2026, 12, 5, 18, 0));
    expect(fullSchedule[1].title, contains('5 days'));

    // When user already ran today, skip Friday's 2 alerts and only schedule Saturday's 2 alerts
    final afterRunSchedule = service.buildSchedule(
      now: fridayMorning,
      streakDays: 6,
      hasRunToday: true,
      overrideWindow: 'daily_3',
    );
    expect(afterRunSchedule.length, 2);
    expect(
      afterRunSchedule[0].scheduledLocalTime,
      DateTime(2026, 12, 5, 8, 30),
    );
  });

  test('StreakReminderService schedules twice daily at peak run hours and skips today when already run', () {
    final service = StreakReminderService();
    // Friday 06:00 AM (weekday) -> expects Fri 07:15, Fri 18:00, Sat 08:30, Sat 18:00
    final fridayMorning = DateTime(2026, 12, 4, 6, 0);
    final fullSchedule = service.buildSchedule(
      now: fridayMorning,
      streakDays: 5,
      hasRunToday: false,
      overrideWindow: 'daily_3',
    );
    expect(fullSchedule.length, 4);
    expect(fullSchedule[0].scheduledLocalTime, DateTime(2026, 12, 4, 7, 15));
    expect(fullSchedule[1].scheduledLocalTime, DateTime(2026, 12, 4, 18, 0));
    expect(fullSchedule[2].scheduledLocalTime, DateTime(2026, 12, 5, 8, 30));
    expect(fullSchedule[3].scheduledLocalTime, DateTime(2026, 12, 5, 18, 0));
    expect(fullSchedule[1].title, contains('5 days'));

    // When user already ran today, skip Friday's 2 alerts and only schedule Saturday's 2 alerts
    final afterRunSchedule = service.buildSchedule(
      now: fridayMorning,
      streakDays: 6,
      hasRunToday: true,
      overrideWindow: 'daily_3',
    );
    expect(afterRunSchedule.length, 2);
    expect(
      afterRunSchedule[0].scheduledLocalTime,
      DateTime(2026, 12, 5, 8, 30),
    );
  });

  test('TurfSurgeService, DistrictComboService, DetourDropService, and StreakFreezeService work end-to-end', () async {
    final surge = TurfSurgeService();
    expect(surge.isSurgeActive(now: DateTime(2026, 12, 5, 18, 15)), isTrue);
    expect(surge.xpMultiplier(now: DateTime(2026, 12, 5, 18, 15)), 2.0);
    expect(surge.isSurgeActive(now: DateTime(2026, 12, 5, 14, 0)), isFalse);

    final existing = Territory(
      id: 't_exist',
      ownerId: 'u1',
      polygon: const [
        LatLng(51.5074, -0.1278),
        LatLng(51.5080, -0.1278),
        LatLng(51.5080, -0.1270),
      ],
      areaSqMeters: 8000,
      capturedAt: DateTime.now(),
    );
    final touchingChain = DistrictComboService.computeConnectedChainCount(
      const [
        LatLng(51.5074, -0.1278),
        LatLng(51.5070, -0.1278),
        LatLng(51.5070, -0.1270),
      ],
      [existing],
    );
    expect(touchingChain, 2);

    DetourDropService().collectedXpNotifier.value = 0;
    final drop = DetourDropService().spawnAhead(
      const LatLng(51.5074, -0.1278),
      headingDegrees: 0,
      distanceMeters: 250,
    );
    expect(MapLayers.buildDetourDropLayer(drop).markers.length, 1);
    final collected = DetourDropService().checkProximityAndCollect(
      drop.position,
    );
    expect(collected, isNotNull);
    expect(DetourDropService().collectedXpNotifier.value, 50);

    final freezeSvc = StreakFreezeService();
    await freezeSvc.init();
    expect(await freezeSvc.awardFreezeIfEligible(7), isTrue);
    expect(await freezeSvc.consumeFreeze(), isTrue);
    expect(await freezeSvc.recordSquadNudge('friend_1'), isTrue);
    expect(await freezeSvc.recordSquadNudge('friend_1'), isFalse);
  });

  testWidgets(
    'TurfSurgeBanner, SummaryBonusPills, TerritoryDetailSheet Crown, and WeeklyRunStoryModal render cleanly',
    (tester) async {
      final profile = RunnerProfile(
        id: 'u1',
        username: 'RunnerOne',
        totalDistanceKm: 20.0,
      );
      final rivalTerritory = Territory(
        id: 'r1',
        ownerId: 'rival_1',
        polygon: const [
          LatLng(51.5074, -0.1278),
          LatLng(51.5084, -0.1278),
          LatLng(51.5084, -0.1268),
        ],
        areaSqMeters: 15000,
        capturedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        _wrapTestWidget(
          Column(
            children: [
              const TurfSurgeBanner(),
              const SummaryBonusPills(
                isTurfSurge: true,
                districtChainCount: 3,
                detourBonusXp: 50,
              ),
              TerritoryDetailSheet(territory: rivalTerritory, isMine: false),
              WeeklyRunStoryModal(
                profile: profile,
                weeklyDistanceKm: 18.4,
                weeklyAreaM2: 60000,
                weeklyRunsCount: 4,
                activeStreakDays: 6,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2x Turf Surge Bonus'), findsOneWidget);
      expect(find.text('3x District Combo'), findsOneWidget);
      expect(find.text('+50 XP Detour'), findsOneWidget);
      expect(find.textContaining('Neighborhood Crown'), findsOneWidget);
      expect(find.text('Challenge Crown on map'), findsOneWidget);
      expect(find.text('Weekly Run Story'), findsOneWidget);
      expect(find.text('Loop Architect'), findsOneWidget);
    },
  );

  test('LoopForecastService and KinematicIntegrityService compute forecast and denoise spikes', () {
    final forecast = LoopForecastService.computeForecast(
      runCoordinates: const [
        LatLng(51.5074, -0.1278),
        LatLng(51.5084, -0.1278),
        LatLng(51.5084, -0.1268),
      ],
      currentSpeedKmh: 9.0,
    );
    expect(forecast, isNotNull);
    expect(forecast!.projectedAreaSqMeters, greaterThan(1000));
    expect(forecast.returnDistanceMeters, greaterThan(50));

    final analyzed = KinematicIntegrityService.analyzeAndDenoise(const [
      LatLng(51.5074, -0.1278),
      LatLng(51.5076, -0.1278),
      LatLng(51.5200, -0.1278), // Multipath spike
      LatLng(51.5078, -0.1276),
      LatLng(51.5080, -0.1274),
    ], durationSeconds: 180);
    expect(analyzed.report.removedSpikeCount, 1);
    expect(analyzed.report.isVerifiedHuman, isTrue);
    expect(analyzed.smoothed.length, greaterThanOrEqualTo(4));
  });

  testWidgets('TerritoryDioramaModal renders 3D diorama and responds to drag', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestWidget(
        const TerritoryDioramaModal(
          polygon: [
            LatLng(51.5074, -0.1278),
            LatLng(51.5084, -0.1278),
            LatLng(51.5084, -0.1268),
          ],
          areaSqMeters: 12500,
          title: 'Hyde 3D',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Hyde 3D'), findsOneWidget);
    expect(find.textContaining('Drag to rotate 3D diorama'), findsOneWidget);
    await tester.drag(find.byType(CustomPaint).first, const Offset(40, 20));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Close diorama'), findsOneWidget);
  });

  test('BorderBreachService, TurnGuidanceService, and TurfSeasonService work accurately', () {
    final rival = Territory(
      id: 'rival_zone_1',
      ownerId: 'rival_99',
      polygon: const [
        LatLng(51.5070, -0.1280),
        LatLng(51.5090, -0.1280),
        LatLng(51.5090, -0.1260),
        LatLng(51.5070, -0.1260),
      ],
      areaSqMeters: 25000,
      capturedAt: DateTime.now(),
    );

    final breach = BorderBreachService.detectBreach(
      currentLocation: const LatLng(51.5080, -0.1270),
      territories: [rival],
      currentUserId: 'u1',
    );
    expect(breach, isNotNull);
    expect(breach!.stealableAreaSqMeters, 25000);

    final turn = TurnGuidanceService.computeNextTurn(
      currentLocation: const LatLng(51.5070, -0.1270),
      route: const [
        LatLng(51.5070, -0.1270),
        LatLng(51.5080, -0.1270),
        LatLng(51.5080, -0.1260), // 90-degree right turn
      ],
    );
    expect(turn, isNotNull);
    expect(turn!.isRight, isTrue);
    expect(turn.instruction, contains('right'));

    final season = TurfSeasonService.currentSeason(now: DateTime(2026, 1, 15));
    expect(season.seasonNumber, 2);
    final podium = TurfSeasonService.buildNeighborhoodPodium(
      territories: [rival],
      currentUserId: 'u1',
    );
    expect(podium.length, 1);
    expect(podium.first.rank, 1);
  });

  testWidgets('DailyPulseCarousel renders tabs and switches pages smoothly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestWidget(
        const DailyPulseCarousel(activeStreakDays: 3, territoryCount: 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily pulse'), findsOneWidget);
    expect(find.text('Live Pulse'), findsOneWidget);
    expect(find.text('Daily Vibe'), findsOneWidget);
    expect(find.text('Run Bingo'), findsOneWidget);

    await tester.tap(find.text('Run Bingo'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly run bingo'), findsOneWidget);
  });

  test('BorderBreachService, TurnGuidanceService, and TurfSeasonService work accurately', () {
    final rival = Territory(
      id: 'rival_zone_1',
      ownerId: 'rival_99',
      polygon: const [
        LatLng(51.5070, -0.1280),
        LatLng(51.5090, -0.1280),
        LatLng(51.5090, -0.1260),
        LatLng(51.5070, -0.1260),
      ],
      areaSqMeters: 25000,
      capturedAt: DateTime.now(),
    );

    final breach = BorderBreachService.detectBreach(
      currentLocation: const LatLng(51.5080, -0.1270),
      territories: [rival],
      currentUserId: 'u1',
    );
    expect(breach, isNotNull);
    expect(breach!.stealableAreaSqMeters, 25000);

    final turn = TurnGuidanceService.computeNextTurn(
      currentLocation: const LatLng(51.5070, -0.1270),
      route: const [
        LatLng(51.5070, -0.1270),
        LatLng(51.5080, -0.1270),
        LatLng(51.5080, -0.1260), // 90-degree right turn
      ],
    );
    expect(turn, isNotNull);
    expect(turn!.isRight, isTrue);
    expect(turn.instruction, contains('right'));

    final season = TurfSeasonService.currentSeason(now: DateTime(2026, 1, 15));
    expect(season.seasonNumber, 2);
    final podium = TurfSeasonService.buildNeighborhoodPodium(
      territories: [rival],
      currentUserId: 'u1',
    );
    expect(podium.length, 1);
    expect(podium.first.rank, 1);
  });

  testWidgets('DailyPulseCarousel renders tabs and switches pages smoothly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestWidget(
        const DailyPulseCarousel(activeStreakDays: 3, territoryCount: 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily pulse'), findsOneWidget);
    expect(find.text('Live Pulse'), findsOneWidget);
    expect(find.text('Daily Vibe'), findsOneWidget);
    expect(find.text('Run Bingo'), findsOneWidget);

    await tester.tap(find.text('Run Bingo'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly run bingo'), findsOneWidget);
  });

  testWidgets(
    'BasketballSpinner and RunningShoeProgressBar render determinate and indeterminate states cleanly',
    (tester) async {
      await tester.pumpWidget(
        _wrapTestWidget(
          const Column(
            children: [
              BasketballSpinner(size: 30),
              SizedBox(height: 12),
              RunningShoeProgressBar(value: 0.65, height: 6),
              SizedBox(height: 12),
              RunningShoeProgressBar(value: null, height: 5),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byType(BasketballSpinner), findsOneWidget);
      expect(find.byType(RunningShoeProgressBar), findsNWidgets(2));
    },
  );

  testWidgets(
    'Heatmap layer chip toggles and AppVersionConfig checks updates',
    (tester) async {
      final heatmap = MapLayers.buildHeatmapLayer(const [
        [LatLng(51.5074, -0.1278), LatLng(51.5084, -0.1278)],
      ]);
      expect(heatmap.polylines.length, 1);

      final cfg = AppVersionConfig.fromJson({
        'min_supported_build': 5,
        'latest_version': '1.2.0',
      });
      expect(cfg.isUpdateRequired(4), isTrue);
      expect(cfg.isUpdateRequired(5), isFalse);

      await AppPreferences().setMapLayerVisibility(showHeatmap: false);
      await tester.pumpWidget(_wrapTestWidget(const QuickLayerToggleStrip()));
      await tester.pumpAndSettle();
      expect(find.text('Heatmap'), findsOneWidget);
      await tester.tap(find.text('Heatmap'));
      await tester.pumpAndSettle();
      expect(AppPreferences().showHeatmapLayer, isTrue);
    },
  );

  testWidgets(
    'WeeklySummaryCard shows day breakdown pill when tapping bar chart',
    (tester) async {
      final now = DateTime.now();
      final profile = RunnerProfile(id: 'u1', username: 'Tester');
      final territory = Territory(
        id: 't_week',
        ownerId: 'u1',
        polygon: const [
          LatLng(51.5074, -0.1278),
          LatLng(51.5084, -0.1278),
          LatLng(51.5084, -0.1268),
        ],
        areaSqMeters: 5200,
        capturedAt: now,
      );

      await tester.pumpWidget(
        _wrapTestWidget(
          WeeklySummaryCard(profile: profile, territories: [territory]),
        ),
      );
      await tester.pumpAndSettle();

      final chartFinder = find.byKey(const Key('weekly_bar_chart'));
      await tester.tapAt(tester.getCenter(chartFinder));
      await tester.pumpAndSettle();

      expect(find.textContaining('km ·'), findsOneWidget);
    },
  );

  testWidgets(
    'SummaryRouteReplay renders interactive loop scrubber and updates scrubNotifier',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 500),
      )..value = 1.0;
      final scrubNotifier = ValueNotifier<LatLng?>(null);
      addTearDown(controller.dispose);
      addTearDown(scrubNotifier.dispose);

      await tester.pumpWidget(
        _wrapTestWidget(
          SummaryRouteReplay(
            routePoints: const [
              LatLng(51.5074, -0.1278),
              LatLng(51.5084, -0.1278),
              LatLng(51.5084, -0.1268),
            ],
            effectiveArea: 4200,
            calories: 210,
            replayController: controller,
            scrubNotifier: scrubNotifier,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Scrub'), findsOneWidget);
      final slider = find.byType(Slider);
      expect(slider, findsOneWidget);

      await tester.drag(slider, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(scrubNotifier.value, isNotNull);
    },
  );
}
