/// Manages daily 60-minute "2x Turf Surge" bonus windows aligned with peak run hours
/// (07:00-08:00 morning peak and 18:00-19:00 evening peak).
class TurfSurgeService {
  static final TurfSurgeService _instance = TurfSurgeService._internal();
  factory TurfSurgeService() => _instance;
  TurfSurgeService._internal();

  static const List<int> surgeStartHours = [7, 18];
  static const int surgeDurationMinutes = 60;

  /// Returns true if [now] falls within an active 60-minute Turf Surge window.
  bool isSurgeActive({DateTime? now}) {
    final dt = now ?? DateTime.now();
    return surgeStartHours.contains(dt.hour);
  }

  /// Returns the active XP multiplier (2.0 during Turf Surge, 1.0 otherwise).
  double xpMultiplier({DateTime? now}) => isSurgeActive(now: now) ? 2.0 : 1.0;

  /// Returns remaining duration of the active surge, or Duration.zero if inactive.
  Duration remainingSurgeTime({DateTime? now}) {
    final dt = now ?? DateTime.now();
    if (!isSurgeActive(now: dt)) return Duration.zero;
    final end = DateTime(dt.year, dt.month, dt.day, dt.hour + 1);
    return end.difference(dt);
  }

  /// Returns duration until the next Turf Surge window starts.
  Duration timeUntilNextSurge({DateTime? now}) {
    final dt = now ?? DateTime.now();
    if (isSurgeActive(now: dt)) return Duration.zero;
    for (final h in surgeStartHours) {
      final candidate = DateTime(dt.year, dt.month, dt.day, h);
      if (candidate.isAfter(dt)) {
        return candidate.difference(dt);
      }
    }
    final tomorrow = DateTime(
      dt.year,
      dt.month,
      dt.day,
    ).add(const Duration(days: 1));
    return DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      surgeStartHours.first,
    ).difference(dt);
  }

  /// Human-readable status string for Home & Map banners.
  String statusLabel({DateTime? now}) {
    final dt = now ?? DateTime.now();
    if (isSurgeActive(now: dt)) {
      final mins = remainingSurgeTime(now: dt).inMinutes.clamp(1, 60);
      return '2x Turf Surge live · ${mins}m left';
    }
    final wait = timeUntilNextSurge(now: dt);
    final hrs = wait.inHours;
    final mins = wait.inMinutes.remainder(60);
    if (hrs > 0) {
      return 'Next 2x Surge in ${hrs}h ${mins}m';
    }
    return 'Next 2x Surge in ${mins.clamp(1, 59)}m';
  }
}
