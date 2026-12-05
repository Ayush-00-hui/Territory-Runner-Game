import '../models/run_log_entry.dart';
import 'app_preferences.dart';
import 'run_log_service.dart';

/// Slot types for twice-daily streak-end notifications aligned with peak running hours.
enum StreakReminderSlot {
  morningPeak(label: 'Morning peak window'),
  eveningStreakEnd(label: 'Evening streak-end alert');

  final String label;
  const StreakReminderSlot({required this.label});
}

/// Planned local streak-end notification with scheduled wall time and message.
class PlannedStreakNotification {
  final int id;
  final StreakReminderSlot slot;
  final DateTime scheduledLocalTime;
  final String title;
  final String body;
  final String payload;

  const PlannedStreakNotification({
    required this.id,
    required this.slot,
    required this.scheduledLocalTime,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// Schedules twice-daily streak-end reminders aligned with global peak running hours:
/// - Morning pre-work / weekend peak: 07:15 weekdays (6-8 AM rush), 08:30 weekends
/// - Evening post-work peak & streak-end guard: 18:00 daily (5-7 PM #1 running peak)
class StreakReminderService {
  static const int baseNotificationId = 2200;
  static const int previewNotificationId = 2299;
  static const int maxSlotSpan = 8;

  /// Returns the morning peak local time for [day] (07:15 weekdays, 08:30 weekends).
  static DateTime morningPeakForDay(DateTime day) {
    final isWeekend =
        day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
    return DateTime(
      day.year,
      day.month,
      day.day,
      isWeekend ? 8 : 7,
      isWeekend ? 30 : 15,
    );
  }

  /// Returns the evening peak & streak-end local time for [day] (18:00 daily).
  static DateTime eveningStreakEndForDay(DateTime day) {
    return DateTime(day.year, day.month, day.day, 18, 0);
  }

  /// Composes a calm, motivating streak-end message for [slot] and [streakDays].
  static ({String title, String body}) composeMessage({
    required StreakReminderSlot slot,
    required int streakDays,
  }) {
    final streakLabel = streakDays > 0
        ? '$streakDays-day streak'
        : 'daily running streak';

    switch (slot) {
      case StreakReminderSlot.morningPeak:
        return (
          title: streakDays > 0
              ? 'Protect your $streakDays-day streak'
              : 'Morning run window open',
          body:
              'Morning peak hours are here—one quick loop locks in your $streakLabel before the day fills up.',
        );
      case StreakReminderSlot.eveningStreakEnd:
        return (
          title: streakDays > 0
              ? 'Streak ends tonight ($streakDays days)'
              : 'Evening streak check',
          body:
              'Prime 5–7 PM running hour: head out for a short loop now so your $streakLabel doesn\'t reset at midnight.',
        );
    }
  }

  /// Builds up to 2 days of twice-daily streak-end notifications.
  /// Skips today's remaining slots if [hasRunToday] is true.
  List<PlannedStreakNotification> buildSchedule({
    DateTime? now,
    required int streakDays,
    required bool hasRunToday,
    String? overrideWindow,
  }) {
    final currentNow = now ?? DateTime.now();
    final window = overrideWindow ?? AppPreferences().dailyReminderWindow;
    if (window == 'off') return const [];

    final List<PlannedStreakNotification> planned = [];
    int idOffset = 1;

    for (int dayOffset = 0; dayOffset < 2; dayOffset++) {
      if (dayOffset == 0 && hasRunToday) {
        // Runner already completed a run today—no need to warn today.
        continue;
      }

      final day = DateTime(
        currentNow.year,
        currentNow.month,
        currentNow.day,
      ).add(Duration(days: dayOffset));

      final slots = <(StreakReminderSlot, DateTime)>[
        (StreakReminderSlot.morningPeak, morningPeakForDay(day)),
        (StreakReminderSlot.eveningStreakEnd, eveningStreakEndForDay(day)),
      ];

      for (final entry in slots) {
        final slot = entry.$1;
        final scheduled = entry.$2;
        if (!scheduled.isAfter(currentNow)) continue;

        final msg = composeMessage(slot: slot, streakDays: streakDays);
        planned.add(
          PlannedStreakNotification(
            id: baseNotificationId + idOffset,
            slot: slot,
            scheduledLocalTime: scheduled,
            title: msg.title,
            body: msg.body,
            payload: 'streak_end:${slot.name}',
          ),
        );
        idOffset++;
      }
    }

    return planned;
  }

  /// Resolves live streak & today's run status from [RunLogService] and builds the schedule.
  Future<List<PlannedStreakNotification>> buildScheduleFromAppState({
    DateTime? now,
    String? overrideWindow,
  }) async {
    final currentNow = now ?? DateTime.now();
    int streakDays = 0;
    bool hasRunToday = false;

    try {
      final runLog = RunLogService();
      if (runLog.isBoxOpen) {
        streakDays = runLog.computeActiveStreakDays();
        final todayStart = DateTime(
          currentNow.year,
          currentNow.month,
          currentNow.day,
        );
        final List<RunLogEntry> runs = runLog.getAllRuns();
        hasRunToday = runs.any((r) => !r.endedAt.isBefore(todayStart));
      }
    } catch (_) {
      // Safe fallback when Hive is uninitialized in unit tests.
    }

    return buildSchedule(
      now: currentNow,
      streakDays: streakDays,
      hasRunToday: hasRunToday,
      overrideWindow: overrideWindow,
    );
  }
}
