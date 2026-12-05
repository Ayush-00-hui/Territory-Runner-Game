import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Snapshot of the user's daily check-in, chosen vibe, and mystery drop boost.
class DailyVibeState {
  final String? checkedInDate;
  final int checkInStreak;
  final String? selectedVibe;
  final String? claimedDrop;
  final List<bool> weekDots; // Mon..Sun (7 entries)

  const DailyVibeState({
    required this.checkedInDate,
    required this.checkInStreak,
    required this.selectedVibe,
    required this.claimedDrop,
    required this.weekDots,
  });

  bool isCheckedInToday(DateTime now) => checkedInDate == _dateKey(now);

  static String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

/// Manages daily check-in streaks, vibe selection, and daily mystery drop reveals.
class DailyVibeService {
  static final DailyVibeService _instance = DailyVibeService._internal();
  factory DailyVibeService() => _instance;
  DailyVibeService._internal();

  static const String _prefDateKey = 'daily_vibe_date_v1';
  static const String _prefStreakKey = 'daily_vibe_streak_v1';
  static const String _prefVibeKey = 'daily_vibe_mood_v1';
  static const String _prefDropKey = 'daily_vibe_drop_v1';
  static const String _prefWeekDotsKey = 'daily_vibe_week_dots_v1';

  static const List<String> vibes = [
    'Locked In',
    'Chill Flow',
    'Beast Mode',
    'Night Owl',
  ];

  static const List<String> drops = [
    '+25 Bonus XP',
    '2x First Loop',
    'Trail Spark',
    'Shield Boost',
  ];

  bool _initialized = false;

  final ValueNotifier<DailyVibeState> stateNotifier =
      ValueNotifier<DailyVibeState>(
        DailyVibeState(
          checkedInDate: null,
          checkInStreak: 0,
          selectedVibe: null,
          claimedDrop: null,
          weekDots: List<bool>.filled(7, false),
        ),
      );

  DailyVibeState get state => stateNotifier.value;

  Future<void> init({DateTime? now}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = now ?? DateTime.now();
      final todayKey = DailyVibeState._dateKey(current);
      final savedDate = prefs.getString(_prefDateKey);
      final isToday = savedDate == todayKey;
      final savedDots = prefs.getString(_prefWeekDotsKey);
      final dots = _parseDots(savedDots);

      stateNotifier.value = DailyVibeState(
        checkedInDate: savedDate,
        checkInStreak: prefs.getInt(_prefStreakKey) ?? 0,
        selectedVibe: isToday ? prefs.getString(_prefVibeKey) : null,
        claimedDrop: isToday ? prefs.getString(_prefDropKey) : null,
        weekDots: dots,
      );
    } catch (_) {
      // Safe fallback in headless/test environments.
    }
  }

  /// Records today's check-in & vibe selection, updating the 7-day dot strip.
  Future<void> selectVibe(String vibe, {DateTime? now}) async {
    await init(now: now);
    final current = now ?? DateTime.now();
    final todayKey = DailyVibeState._dateKey(current);
    final yesterdayKey = DailyVibeState._dateKey(
      current.subtract(const Duration(days: 1)),
    );

    final prev = stateNotifier.value;
    int nextStreak = prev.checkInStreak;
    if (prev.checkedInDate != todayKey) {
      nextStreak = prev.checkedInDate == yesterdayKey
          ? prev.checkInStreak + 1
          : 1;
    } else if (nextStreak <= 0) {
      nextStreak = 1;
    }

    final dots = List<bool>.from(prev.weekDots);
    final weekdayIndex = (current.weekday - 1).clamp(0, 6);
    dots[weekdayIndex] = true;

    final updated = DailyVibeState(
      checkedInDate: todayKey,
      checkInStreak: nextStreak,
      selectedVibe: vibe,
      claimedDrop: prev.isCheckedInToday(current) ? prev.claimedDrop : null,
      weekDots: dots,
    );
    stateNotifier.value = updated;
    await _persist(updated);
  }

  /// Claims today's mystery drop boost if not yet claimed today.
  Future<String> claimDailyDrop({DateTime? now}) async {
    await init(now: now);
    final current = now ?? DateTime.now();
    final prev = stateNotifier.value;
    if (prev.isCheckedInToday(current) && prev.claimedDrop != null) {
      return prev.claimedDrop!;
    }

    final dropIndex =
        (current.day + current.month + prev.checkInStreak) % drops.length;
    final drop = drops[dropIndex];
    final todayKey = DailyVibeState._dateKey(current);
    final yesterdayKey = DailyVibeState._dateKey(
      current.subtract(const Duration(days: 1)),
    );

    int nextStreak = prev.checkInStreak;
    if (prev.checkedInDate != todayKey) {
      nextStreak = prev.checkedInDate == yesterdayKey
          ? prev.checkInStreak + 1
          : 1;
    } else if (nextStreak <= 0) {
      nextStreak = 1;
    }

    final dots = List<bool>.from(prev.weekDots);
    dots[(current.weekday - 1).clamp(0, 6)] = true;

    final updated = DailyVibeState(
      checkedInDate: todayKey,
      checkInStreak: nextStreak,
      selectedVibe: prev.selectedVibe ?? vibes.first,
      claimedDrop: drop,
      weekDots: dots,
    );
    stateNotifier.value = updated;
    await _persist(updated);
    return drop;
  }

  List<bool> _parseDots(String? raw) {
    if (raw == null || raw.length != 7) {
      return List<bool>.filled(7, false);
    }
    return List<bool>.generate(7, (i) => raw[i] == '1');
  }

  Future<void> _persist(DailyVibeState value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value.checkedInDate != null) {
        await prefs.setString(_prefDateKey, value.checkedInDate!);
      }
      await prefs.setInt(_prefStreakKey, value.checkInStreak);
      if (value.selectedVibe != null) {
        await prefs.setString(_prefVibeKey, value.selectedVibe!);
      }
      if (value.claimedDrop != null) {
        await prefs.setString(_prefDropKey, value.claimedDrop!);
      }
      await prefs.setString(
        _prefWeekDotsKey,
        value.weekDots.map((b) => b ? '1' : '0').join(),
      );
    } catch (_) {
      // Ignore persistence errors in restricted test sandboxes.
    }
  }
}
