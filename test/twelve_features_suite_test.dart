import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:territory_runner/features/history/widgets/land_story_sheet.dart';
import 'package:territory_runner/features/map/widgets/event_zone_sheet.dart';
import 'package:territory_runner/features/map/widgets/gps_art_sheet.dart';
import 'package:territory_runner/features/map/widgets/map_layers.dart';
import 'package:territory_runner/features/map/widgets/run_postcard_sheet.dart';
import 'package:territory_runner/features/social/widgets/neighbourhood_wars_sheet.dart';
import 'package:territory_runner/features/social/widgets/pincer_coop_sheet.dart';
import 'package:territory_runner/models/run_log_entry.dart';
import 'package:territory_runner/models/runner_profile.dart';
import 'package:territory_runner/models/territory.dart';
import 'package:territory_runner/services/audio_haptic_nav_service.dart';
import 'package:territory_runner/services/cadence_dj_service.dart';
import 'package:territory_runner/services/elastic_goal_service.dart';
import 'package:territory_runner/services/event_zone_service.dart';
import 'package:territory_runner/services/ghost_runner_service.dart';
import 'package:territory_runner/services/gps_art_service.dart';
import 'package:territory_runner/services/motion_sensor_service.dart';
import 'package:territory_runner/services/neighbourhood_wars_service.dart';
import 'package:territory_runner/services/pincer_coop_service.dart';
import 'package:territory_runner/services/run_postcard_service.dart';
import 'package:territory_runner/services/safety_service.dart';
import 'package:territory_runner/ui/ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.darkTheme,
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RunPostcardService().resetForTesting();
    NeighbourhoodWarsService().resetForTesting();
    EventZoneService().resetForTesting();
    PincerCoopService().clearSession();
    CadenceDjService().stop();
    AudioHapticNavService().setEnabled(false);
  });

  test('1. GPS Art Runs plans shape loop and scores Frechet match', () async {
    final plan = await GpsArtService().planArtLoop(
      origin: const LatLng(51.5074, -0.1278),
      shape: GpsArtShape.heart,
      targetKm: 2.5,
    );
    expect(plan.templateLoop.length, greaterThan(10));
    final exactScore = GpsArtService().scoreCompletedRun(
      plan: plan,
      actualRoute: plan.templateLoop,
    );
    expect(exactScore.matchPercent, greaterThanOrEqualTo(95));
  });

  test('2. Cadence DJ adapts band on live cadence drift', () {
    final dj = CadenceDjService();
    dj.start(targetSpm: 170);
    expect(dj.isActiveNotifier.value, isTrue);
    expect(dj.updateLiveCadence(172), CadenceDjBand.onTarget);
    expect(dj.updateLiveCadence(145), CadenceDjBand.tooSlow);
    expect(dj.updateLiveCadence(195), CadenceDjBand.tooFast);
    dj.stop();
    expect(dj.isActiveNotifier.value, isFalse);
  });

  test('3. Beat-my-ghost challenge encodes and decodes offline token', () {
    final ghost = GhostRunnerService();
    final started = DateTime(2026, 12, 10, 7, 0);
    final run = RunLogEntry(
      id: 'r1',
      startedAt: started,
      endedAt: started.add(const Duration(seconds: 720)),
      distanceM: 2400,
      movingSeconds: 720,
      totalSeconds: 720,
      claimedAreaSqM: 12000,
      samples: const [
        RunSample(lat: 51.5074, lng: -0.1278, timeOffsetMs: 0),
        RunSample(lat: 51.5084, lng: -0.1278, timeOffsetMs: 360000),
        RunSample(lat: 51.5084, lng: -0.1268, timeOffsetMs: 720000),
      ],
    );
    final token = ghost.encodeGhostChallengeToken(
      run: run,
      challengerName: 'Ayush',
    );
    expect(token.startsWith('TRGHOST1:'), isTrue);
    final decoded = ghost.decodeGhostChallengeToken(token);
    expect(decoded, isNotNull);
    expect(decoded!.samples.length, 3);
    expect(decoded.distanceM, 2400);
    expect(ghost.decodeGhostChallengeToken('invalid'), isNull);
  });

  test('4. Co-op Pincer stitches two half-loops into closed polygon', () {
    final pincer = PincerCoopService();
    final s = pincer.startSession(hostRunner: 'RunnerA');
    expect(s.sessionCode, startsWith('PIN-'));
    final joined = pincer.joinSession(
      sessionCode: s.sessionCode,
      partnerRunner: 'RunnerB',
    );
    expect(joined?.partnerRunner, 'RunnerB');

    final poly = pincer.stitchPincerPaths(
      hostPath: const [
        LatLng(51.5070, -0.1280),
        LatLng(51.5080, -0.1280),
        LatLng(51.5080, -0.1270),
      ],
      partnerPath: const [
        LatLng(51.5070, -0.1280),
        LatLng(51.5070, -0.1270),
        LatLng(51.5080, -0.1270),
      ],
    );
    expect(poly.first, poly.last);
    expect(pincer.estimateAreaSqM(poly), greaterThan(1000));
  });

  test('5. Dead-mans switch prompts after threshold and resets on confirm', () {
    final monitor = DeadMansSwitchMonitor(
      stationaryThreshold: const Duration(minutes: 5),
    );
    final t0 = DateTime(2026, 12, 10, 8, 0);
    monitor.recordMovement(now: t0);
    expect(
      monitor.evaluate(
        elapsed: const Duration(minutes: 6),
        isIntentionallyPaused: false,
        now: t0.add(const Duration(minutes: 6)),
      ),
      DeadMansSwitchStatus.promptingCheckIn,
    );
    monitor.confirmOkay();
    expect(monitor.statusNotifier.value, DeadMansSwitchStatus.monitoring);
    monitor.dispose();
  });

  test(
    '7. Territory customName and clearCooldown work in JSON and MapLayers',
    () {
      final t = Territory(
        id: 't_named',
        ownerId: 'u1',
        polygon: const [
          LatLng(51.5074, -0.1278),
          LatLng(51.5084, -0.1278),
          LatLng(51.5084, -0.1268),
        ],
        areaSqMeters: 6400,
        capturedAt: DateTime(2026, 12, 10),
        cooldownUntil: null,
        preserveNullCooldown: true,
        customName: 'Subah ki chowk',
      );
      final roundTrip = Territory.fromJson(t.toJson());
      expect(roundTrip.customName, 'Subah ki chowk');
      expect(roundTrip.cooldownUntil, isNull);

      final cleared = roundTrip.copyWith(
        clearCustomName: true,
        clearCooldown: true,
      );
      expect(cleared.customName, isNull);
      expect(cleared.cooldownUntil, isNull);

      final badges = MapLayers.buildTerritoryBadgesLayer([t]);
      expect(badges.markers.length, 1);
    },
  );

  test('8. Neighbourhood Wars encodes geohash and ranks crews', () {
    final nw = NeighbourhoodWarsService();
    final hash = nw.encodeGeohash(const LatLng(51.5074, -0.1278));
    expect(hash.length, 6);
    nw.recordClaim(
      centroid: const LatLng(51.5074, -0.1278),
      crewName: 'North Striders',
      areaSqM: 9000,
    );
    nw.recordClaim(
      centroid: const LatLng(51.5174, -0.1178),
      crewName: 'North Striders',
      areaSqM: 4000,
    );
    nw.recordClaim(
      centroid: const LatLng(51.5274, -0.1078),
      crewName: 'City Pacers',
      areaSqM: 5000,
    );
    final standings = nw.computeStandings();
    expect(standings.first.crewName, 'North Striders');
    expect(standings.first.cellsControlled, 2);
  });

  test('9. Elastic weekly goal scales from 4-week history', () {
    final now = DateTime(2026, 12, 10, 9, 0);
    final runs = List.generate(4, (i) {
      final s = now.subtract(Duration(days: 7 * (i + 1)));
      return RunLogEntry(
        id: 'w_$i',
        startedAt: s,
        endedAt: s.add(const Duration(seconds: 3000)),
        distanceM: 10000,
        movingSeconds: 3000,
        totalSeconds: 3000,
        claimedAreaSqM: 8000,
        samples: const [],
      );
    });
    final goal = ElasticWeeklyGoalService().compute(runs: runs, now: now);
    expect(goal.trailing4WeekAvgKm, closeTo(10.0, 0.1));
    expect(goal.targetDistanceKm, greaterThan(10.0));
    expect(goal.targetActiveDays, greaterThanOrEqualTo(3));
  });

  test('10. Run Postcards persists and deletes local map notes', () async {
    final svc = RunPostcardService();
    final p = await svc.addPostcard(
      location: const LatLng(51.5074, -0.1278),
      note: 'Great sunrise loop',
      mood: 'Scenic',
    );
    expect(svc.postcardsNotifier.value.length, 1);
    expect(p.note, 'Great sunrise loop');
    await svc.deletePostcard(p.id);
    expect(svc.postcardsNotifier.value, isEmpty);
  });

  test('11. Event Zones checks polygon containment and scores', () {
    final ez = EventZoneService();
    ez.ensureDefaultSprintZone(const LatLng(51.5074, -0.1278));
    final zone = ez.zonesNotifier.value.first;
    expect(ez.containsPoint(zone, const LatLng(51.5074, -0.1278)), isTrue);
    expect(ez.containsPoint(zone, const LatLng(52.0, 0.0)), isFalse);
    ez.recordZoneClaim(zoneId: zone.id, runnerName: 'Ayush', areaSqM: 4500);
    expect(ez.getLeaderboard(zone.id).first.claimedSqM, 4500);
  });

  test('12. Inclusive Audio-Haptic Navigation evaluates turn directions', () {
    final nav = AudioHapticNavService()..setEnabled(false);
    final loop = const [
      LatLng(51.5070, -0.1278),
      LatLng(51.5080, -0.1278), // North
      LatLng(51.5080, -0.1268), // East
    ];
    final straight = nav.evaluateGuidance(
      currentPos: const LatLng(51.5071, -0.1278),
      currentHeadingDeg: 0,
      loopPoints: loop,
      emitSignals: false,
    );
    expect(straight.direction, NavCueDirection.onTrack);

    final rightTurn = nav.evaluateGuidance(
      currentPos: const LatLng(51.5080, -0.1278),
      currentHeadingDeg: 0,
      loopPoints: loop,
      emitSignals: false,
    );
    expect(rightTurn.direction, NavCueDirection.sharpTurnRight);
  });

  test(
    'Bugfix: MotionSensorService continues cadence across 10s window flush',
    () {
      final motion = MotionSensorService();
      motion.reset();
      // Simulate 11 seconds at 25 Hz with rhythmic stride pulses (~2.8 Hz)
      for (int i = 0; i < 275; i++) {
        final t = (i % 250) * 0.04;
        final pulse = (i % 9 == 0) ? 16.0 : 9.81;
        motion.addRawSample(t, 0.0, 0.0, pulse);
      }
      expect(motion.windows.length, greaterThanOrEqualTo(1));
      expect(motion.liveStepCount, greaterThan(0));
    },
  );

  testWidgets('UI Sheets for new features render cleanly without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const GpsArtSheet(origin: LatLng(51.5074, -0.1278))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('GPS Art Runs'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const RunPostcardSheet(currentLocation: LatLng(51.5074, -0.1278))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Run Postcards'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        LandStorySheet(
          territories: const [],
          profile: RunnerProfile(id: 'u1', username: 'Ayush'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Land Story'), findsOneWidget);

    await tester.pumpWidget(_wrap(const PincerCoopSheet(runnerName: 'Ayush')));
    await tester.pumpAndSettle();
    expect(find.text('Co-op Pincer Claim'), findsOneWidget);

    await tester.pumpWidget(_wrap(const NeighbourhoodWarsSheet()));
    await tester.pumpAndSettle();
    expect(find.text('Neighbourhood Wars'), findsOneWidget);

    EventZoneService().ensureDefaultSprintZone(const LatLng(51.5074, -0.1278));
    await tester.pumpWidget(
      _wrap(const EventZoneSheet(center: LatLng(51.5074, -0.1278))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sunday Park Sprint'), findsOneWidget);
  });
}
