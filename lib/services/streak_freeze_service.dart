import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages earnable Streak Freezes (up to 3) and daily Squad Rescue nudges.
class StreakFreezeService {
  static final StreakFreezeService _instance = StreakFreezeService._internal();
  factory StreakFreezeService() => _instance;
  StreakFreezeService._internal();

  static const String _prefFreezeCountKey = 'streak_freeze_count_v1';
  static const String _prefLastMilestoneKey = 'streak_freeze_milestone_v1';
  static const String _prefNudgeDateKey = 'squad_nudge_date_v1';
  static const String _prefNudgedIdsKey = 'squad_nudge_ids_v1';

  static const int maxFreezes = 3;
  static const int nudgeXpReward = 15;

  bool _initialized = false;
  int _lastMilestone = 0;
  String? _nudgeDate;
  final Set<String> _nudgedToday = <String>{};

  final ValueNotifier<int> freezesNotifier = ValueNotifier<int>(1);
  final ValueNotifier<int> nudgeXpEarnedNotifier = ValueNotifier<int>(0);

  int get freezes => freezesNotifier.value;

  Future<void> init({DateTime? now}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      freezesNotifier.value = (prefs.getInt(_prefFreezeCountKey) ?? 1).clamp(
        0,
        maxFreezes,
      );
      _lastMilestone = prefs.getInt(_prefLastMilestoneKey) ?? 0;

      final todayKey = _dateKey(now ?? DateTime.now());
      _nudgeDate = prefs.getString(_prefNudgeDateKey);
      if (_nudgeDate == todayKey) {
        final rawIds = prefs.getStringList(_prefNudgedIdsKey) ?? const [];
        _nudgedToday
          ..clear()
          ..addAll(rawIds);
      } else {
        _nudgedToday.clear();
        _nudgeDate = todayKey;
      }
    } catch (_) {
      // Safe fallback in test sandboxes.
    }
  }

  /// Awards +1 Streak Freeze for every 7-day streak milestone (capped at [maxFreezes]).
  Future<bool> awardFreezeIfEligible(int streakDays) async {
    await init();
    if (streakDays < 7) return false;
    final milestone = (streakDays ~/ 7) * 7;
    if (milestone <= _lastMilestone) return false;
    _lastMilestone = milestone;
    final next = (freezesNotifier.value + 1).clamp(0, maxFreezes);
    freezesNotifier.value = next;
    await _persistFreezes();
    return true;
  }

  /// Consumes 1 Streak Freeze to protect a missed day. Returns true if consumed.
  Future<bool> consumeFreeze() async {
    await init();
    if (freezesNotifier.value <= 0) return false;
    freezesNotifier.value -= 1;
    await _persistFreezes();
    return true;
  }

  bool hasNudgedToday(String friendId, {DateTime? now}) {
    final todayKey = _dateKey(now ?? DateTime.now());
    if (_nudgeDate != todayKey) return false;
    return _nudgedToday.contains(friendId);
  }

  /// Records a Squad Rescue nudge for [friendId] today and awards +15 XP once per friend/day.
  Future<bool> recordSquadNudge(String friendId, {DateTime? now}) async {
    await init(now: now);
    final todayKey = _dateKey(now ?? DateTime.now());
    if (_nudgeDate != todayKey) {
      _nudgedToday.clear();
      _nudgeDate = todayKey;
    }
    if (_nudgedToday.contains(friendId)) return false;
    _nudgedToday.add(friendId);
    nudgeXpEarnedNotifier.value += nudgeXpReward;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefNudgeDateKey, todayKey);
      await prefs.setStringList(_prefNudgedIdsKey, _nudgedToday.toList());
    } catch (_) {
      // Ignore persistence errors in tests.
    }
    return true;
  }

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _persistFreezes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefFreezeCountKey, freezesNotifier.value);
      await prefs.setInt(_prefLastMilestoneKey, _lastMilestone);
    } catch (_) {
      // Ignore persistence errors in tests.
    }
  }
}
