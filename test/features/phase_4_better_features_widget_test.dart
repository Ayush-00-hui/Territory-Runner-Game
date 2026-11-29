import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:territory_runner/models/saved_loop.dart';
import 'package:territory_runner/models/tiered_achievement.dart';
import 'package:territory_runner/models/training_plan.dart';
import 'package:territory_runner/models/weekly_recap.dart';
import 'package:territory_runner/services/saved_loop_service.dart';
import 'package:territory_runner/services/tiered_achievement_service.dart';
import 'package:territory_runner/services/training_plan_service.dart';
import 'package:territory_runner/services/weekly_recap_service.dart';
import 'package:territory_runner/ui/theme/app_theme.dart';
import 'package:territory_runner/features/home/widgets/weekly_recap_card.dart';
import 'package:territory_runner/features/map/widgets/saved_loops_sheet.dart';
import 'package:territory_runner/features/profile/widgets/achievements_sheet.dart';
import 'package:territory_runner/features/profile/widgets/city_exploration_sheet.dart';
import 'package:territory_runner/features/training/training_plans_sheet.dart';

Widget wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(
      body: SingleChildScrollView(
        child: child,
      ),
    ),
  );
}

class FakeSavedLoopService extends SavedLoopService {
  final List<SavedLoop> loops;
  FakeSavedLoopService([this.loops = const []]);

  @override
  Future<List<SavedLoop>> getSavedLoops() async => loops;

  @override
  Future<void> deleteLoop(String id) async {}
}

class FakeTrainingPlanService extends TrainingPlanService {
  final UserPlanEnrollment? enrollment;
  FakeTrainingPlanService([this.enrollment]);

  @override
  Future<UserPlanEnrollment?> getActiveEnrollment() async => enrollment;

  @override
  Future<UserPlanEnrollment> enrollInPlan(String planId) async {
    return UserPlanEnrollment(
      planId: planId,
      enrolledAt: DateTime.now(),
      completedWorkoutIds: const {},
    );
  }
}

class FakeTieredAchievementService extends TieredAchievementService {
  final List<TieredProgress> progressList;
  FakeTieredAchievementService(this.progressList);

  @override
  Future<List<TieredProgress>> evaluateAllAchievements() async => progressList;

  @override
  Future<List<AchievementTimelineEntry>> getTimeline() async => const [];
}

class FakeWeeklyRecapService extends WeeklyRecapService {
  final WeeklyRecap recap;
  FakeWeeklyRecapService(this.recap);

  @override
  Future<WeeklyRecap> computeRecap({DateTime? referenceDate}) async => recap;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testLoop = SavedLoop(
    id: 'loop_1',
    name: 'River Trail Loop',
    points: const [
      LatLng(37.7749, -122.4194),
      LatLng(37.7759, -122.4194),
      LatLng(37.7759, -122.4184),
      LatLng(37.7749, -122.4184),
    ],
    distanceMeters: 3200.0,
    areaSqMeters: 45000.0,
    createdAt: DateTime.now(),
    runCount: 2,
    bestTimeSeconds: 840,
  );

  group('Phase 4: High-Value Features Widget Tests', () {
    testWidgets('F1: SavedLoopsSheet renders empty state', (tester) async {
      final emptyService = FakeSavedLoopService(const []);
      await tester.pumpWidget(
        wrapWithTheme(
          SavedLoopsSheet(
            loopService: emptyService,
            onStartLoop: (_) {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('No saved loops yet'), findsOneWidget);
    });

    testWidgets('F1: SavedLoopsSheet renders populated list and triggers callback',
        (tester) async {
      SavedLoop? startedLoop;
      final populatedService = FakeSavedLoopService([testLoop]);

      await tester.pumpWidget(
        wrapWithTheme(
          SavedLoopsSheet(
            loopService: populatedService,
            onStartLoop: (loop) => startedLoop = loop,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('River Trail Loop'), findsOneWidget);
      expect(find.text('Run this loop'), findsOneWidget);

      await tester.tap(find.text('Run this loop'));
      await tester.pump();
      expect(startedLoop?.id, equals(testLoop.id));
    });

    testWidgets('F2: TrainingPlansSheet renders plans and enrollment action',
        (tester) async {
      final trainingService = FakeTrainingPlanService();
      bool planChanged = false;

      await tester.pumpWidget(
        wrapWithTheme(
          TrainingPlansSheet(
            trainingService: trainingService,
            onPlanChanged: () => planChanged = true,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Run/Walk to 5K'), findsOneWidget);
      expect(find.text('Pace Builder'), findsOneWidget);
      expect(find.text('Enroll in Run/Walk to 5K'), findsOneWidget);

      await tester.tap(find.text('Enroll in Run/Walk to 5K'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(planChanged, isTrue);
    });

    testWidgets('F4: WeeklyRecapCard renders real weekly summary metrics',
        (tester) async {
      final now = DateTime.now();
      final mockRecap = WeeklyRecap(
        weekStart: now.subtract(const Duration(days: 6)),
        weekEnd: now,
        totalDistanceKm: 18.4,
        prevDistanceKm: 15.2,
        totalRuns: 4,
        prevRuns: 3,
        areaGainedSqm: 24500.0,
        prevAreaGainedSqm: 21000.0,
        bestPaceSecondsPerKm: 295.0,
        currentStreakDays: 6,
        averageTerritoryStrength: 92.0,
      );

      final recapService = FakeWeeklyRecapService(mockRecap);

      await tester.pumpWidget(
        wrapWithTheme(
          WeeklyRecapCard(
            recapService: recapService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('WEEKLY RECAP'), findsOneWidget);
      expect(find.text('18.4'), findsOneWidget);
      expect(find.text('km total'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('24500 m²'), findsOneWidget);
      expect(find.text('92%'), findsOneWidget);
    });

    testWidgets('F5: CityExplorationSheet renders fog-of-war summary',
        (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const CityExplorationSheet(),
        ),
      );
      await tester.pump();

      expect(find.text('METROPOLITAN EXPLORATION'), findsOneWidget);
      expect(find.textContaining('City Unlocked'), findsOneWidget);
      expect(find.text('Explored Area'), findsOneWidget);
      expect(find.text('Discovered Citadels'), findsOneWidget);
      expect(find.text('Incursions Repelled'), findsOneWidget);
    });

    testWidgets('F6: AchievementsSheet renders milestones and progress bars',
        (tester) async {
      final progressList = TieredAchievement.standardCatalog
          .map((ach) => ach.evaluate(25.0))
          .toList();
      final achService = FakeTieredAchievementService(progressList);

      await tester.pumpWidget(
        wrapWithTheme(
          AchievementsSheet(
            achievementService: achService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Milestones & Badges'), findsOneWidget);
      expect(find.text('Road Strider'), findsOneWidget);
      expect(find.text('Territory Claimer'), findsOneWidget);
    });
  });
}
