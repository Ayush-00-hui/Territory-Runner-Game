import 'dart:math' as math;

import '../models/run_log_entry.dart';
import 'run_log_service.dart';

/// Adaptive weekly goal computed from the athlete's trailing 4-week history.
class ElasticWeeklyGoal {
  final double targetDistanceKm;
  final double targetAreaSqM;
  final int targetActiveDays;
  final int completedActiveDays;
  final double completedDistanceKm;
  final double completedAreaSqM;
  final String rationale;
  final double trailing4WeekAvgKm;

  const ElasticWeeklyGoal({
    required this.targetDistanceKm,
    required this.targetAreaSqM,
    required this.targetActiveDays,
    required this.completedActiveDays,
    required this.completedDistanceKm,
    required this.completedAreaSqM,
    required this.rationale,
    required this.trailing4WeekAvgKm,
  });

  double get distanceProgress => targetDistanceKm > 0
      ? (completedDistanceKm / targetDistanceKm).clamp(0.0, 1.0)
      : 0.0;

  double get rhythmProgress => targetActiveDays > 0
      ? (completedActiveDays / targetActiveDays).clamp(0.0, 1.0)
      : 0.0;
}

/// Computes an elastic weekly target from the past 4 weeks of runs and tracks
/// a forgiving "Weekly Rhythm" (active days per week) instead of brittle daily streaks.
class ElasticWeeklyGoalService {
  static final ElasticWeeklyGoalService _instance =
      ElasticWeeklyGoalService._internal();
  factory ElasticWeeklyGoalService() => _instance;
  ElasticWeeklyGoalService._internal();

  /// Computes the current week's adaptive target from [runs] (or [RunLogService]).
  ElasticWeeklyGoal compute({List<RunLogEntry>? runs, DateTime? now}) {
    final current = now ?? DateTime.now();
    final List<RunLogEntry> sourceRuns =
        runs ??
        (RunLogService().isBoxOpen
            ? RunLogService().getAllRuns().where((r) => !r.simulated).toList()
            : const <RunLogEntry>[]);

    final todayStart = DateTime(current.year, current.month, current.day);
    final weekStart = todayStart.subtract(Duration(days: current.weekday - 1));
    final fourWeeksAgo = weekStart.subtract(const Duration(days: 28));

    double currentWeekKm = 0.0;
    double currentWeekArea = 0.0;
    final Set<String> activeDayKeys = <String>{};

    final List<double> priorWeekKm = List<double>.filled(4, 0.0);
    final List<double> priorWeekArea = List<double>.filled(4, 0.0);
    final List<Set<String>> priorWeekDays = List.generate(4, (_) => <String>{});

    for (final r in sourceRuns) {
      if (r.simulated) continue;
      final d = r.startedAt;
      final dayKey = '${d.year}-${d.month}-${d.day}';
      if (!d.isBefore(weekStart)) {
        currentWeekKm += r.distanceM / 1000.0;
        currentWeekArea += r.claimedAreaSqM;
        activeDayKeys.add(dayKey);
      } else if (!d.isBefore(fourWeeksAgo)) {
        final daysBeforeWeek = weekStart
            .difference(DateTime(d.year, d.month, d.day))
            .inDays;
        final weekBucket = (daysBeforeWeek - 1) ~/ 7;
        if (weekBucket >= 0 && weekBucket < 4) {
          priorWeekKm[weekBucket] += r.distanceM / 1000.0;
          priorWeekArea[weekBucket] += r.claimedAreaSqM;
          priorWeekDays[weekBucket].add(dayKey);
        }
      }
    }

    final activePriorWeeks = priorWeekKm.where((k) => k > 0).length;
    final double avgKm = activePriorWeeks > 0
        ? priorWeekKm.reduce((a, b) => a + b) / activePriorWeeks
        : 0.0;
    final double avgArea = activePriorWeeks > 0
        ? priorWeekArea.reduce((a, b) => a + b) / activePriorWeeks
        : 0.0;
    final double avgDays = activePriorWeeks > 0
        ? priorWeekDays.map((s) => s.length).reduce((a, b) => a + b) /
              activePriorWeeks
        : 0.0;

    final double targetKm;
    final String rationale;
    if (avgKm <= 0.5) {
      targetKm = 5.0;
      rationale = 'Building your weekly base';
    } else if (avgKm < 12.0) {
      targetKm = (avgKm * 1.12).clamp(5.0, 15.0);
      rationale = 'Slightly challenging for you';
    } else if (avgKm < 30.0) {
      targetKm = (avgKm * 1.08).clamp(12.0, 35.0);
      rationale = 'Steady progression from 4-week avg';
    } else {
      targetKm = (avgKm * 1.05).clamp(30.0, 80.0);
      rationale = 'Peak weekly rhythm';
    }

    final double targetArea = avgArea > 500
        ? (avgArea * 1.10).clamp(2500.0, 250000.0)
        : 5000.0;
    final int targetDays = math.max(3, avgDays.round().clamp(3, 5));

    return ElasticWeeklyGoal(
      targetDistanceKm: double.parse(targetKm.toStringAsFixed(1)),
      targetAreaSqM: targetArea.roundToDouble(),
      targetActiveDays: targetDays,
      completedActiveDays: activeDayKeys.length,
      completedDistanceKm: currentWeekKm,
      completedAreaSqM: currentWeekArea,
      rationale: rationale,
      trailing4WeekAvgKm: avgKm,
    );
  }
}
