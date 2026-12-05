import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists a weekly 3x3 Run Bingo habit board in SharedPreferences.
class RunBingoService {
  static final RunBingoService _instance = RunBingoService._internal();
  factory RunBingoService() => _instance;
  RunBingoService._internal();

  static const String _prefBingoMaskKey = 'run_bingo_mask_v1';
  static const String _prefBingoWeekKey = 'run_bingo_week_v1';

  static const List<String> tiles = [
    '1 km loop',
    'Morning run',
    'Check-in',
    'Defend loop',
    'New block',
    'Hydrate',
    'Mood log',
    'Share card',
    '2d streak',
  ];

  static const List<List<int>> _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  bool _initialized = false;

  final ValueNotifier<List<bool>> completedNotifier = ValueNotifier<List<bool>>(
    List<bool>.filled(9, false),
  );

  List<bool> get completed => completedNotifier.value;

  int get completedCount => completed.where((v) => v).length;

  bool get hasBingo =>
      _lines.any((line) => line.every((idx) => completed[idx]));

  Future<void> init({DateTime? now}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final weekKey = _weekKey(now ?? DateTime.now());
      final savedWeek = prefs.getString(_prefBingoWeekKey);
      if (savedWeek != weekKey) {
        completedNotifier.value = List<bool>.filled(9, false);
        await prefs.setString(_prefBingoWeekKey, weekKey);
        await prefs.setString(_prefBingoMaskKey, '000000000');
        return;
      }
      final mask = prefs.getString(_prefBingoMaskKey);
      if (mask != null && mask.length == 9) {
        completedNotifier.value = List<bool>.generate(9, (i) => mask[i] == '1');
      }
    } catch (_) {
      // Keep safe defaults in tests.
    }
  }

  /// Toggles tile [index] (0..8) and persists the board.
  Future<void> toggleTile(int index) async {
    if (index < 0 || index >= 9) return;
    await init();
    final next = List<bool>.from(completedNotifier.value);
    next[index] = !next[index];
    completedNotifier.value = next;
    await _persist(next);
  }

  /// Marks tile [index] complete without unmarking if already done.
  Future<void> markComplete(int index) async {
    if (index < 0 || index >= 9) return;
    await init();
    if (completedNotifier.value[index]) return;
    final next = List<bool>.from(completedNotifier.value);
    next[index] = true;
    completedNotifier.value = next;
    await _persist(next);
  }

  String _weekKey(DateTime dt) {
    final startOfYear = DateTime(dt.year, 1, 1);
    final dayOfYear = dt.difference(startOfYear).inDays;
    final week = ((dayOfYear - dt.weekday + 10) / 7).floor();
    return '${dt.year}-W$week';
  }

  Future<void> _persist(List<bool> next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefBingoMaskKey,
        next.map((b) => b ? '1' : '0').join(),
      );
    } catch (_) {
      // Ignore persistence errors in restricted test sandboxes.
    }
  }
}
