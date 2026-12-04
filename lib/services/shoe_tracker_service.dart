import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the runner's active shoe mileage and lifespan target.
class ShoeGearState {
  final String name;
  final double loggedKm;
  final double maxKm;

  const ShoeGearState({
    required this.name,
    required this.loggedKm,
    required this.maxKm,
  });

  double get progress => maxKm > 0 ? (loggedKm / maxKm).clamp(0.0, 1.0) : 0.0;
  double get remainingKm => (maxKm - loggedKm).clamp(0.0, maxKm);
  bool get isNearReplacement => progress >= 0.85;
}

/// Persists active running shoe mileage in SharedPreferences and exposes live updates.
class ShoeTrackerService {
  static final ShoeTrackerService _instance = ShoeTrackerService._internal();
  factory ShoeTrackerService() => _instance;
  ShoeTrackerService._internal();

  static const String _prefShoeNameKey = 'shoe_tracker_name_v1';
  static const String _prefShoeLoggedKmKey = 'shoe_tracker_logged_km_v1';
  static const String _prefShoeMaxKmKey = 'shoe_tracker_max_km_v1';
  static const String defaultShoeName = 'Daily Trainer';
  static const double defaultMaxKm = 600.0;

  bool _initialized = false;

  final ValueNotifier<ShoeGearState> stateNotifier =
      ValueNotifier<ShoeGearState>(
        const ShoeGearState(
          name: defaultShoeName,
          loggedKm: 0.0,
          maxKm: defaultMaxKm,
        ),
      );

  ShoeGearState get state => stateNotifier.value;

  /// Loads persisted shoe mileage from SharedPreferences if not already loaded.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(_prefShoeNameKey) ?? defaultShoeName;
      final loggedKm = prefs.getDouble(_prefShoeLoggedKmKey) ?? 0.0;
      final maxKm = prefs.getDouble(_prefShoeMaxKmKey) ?? defaultMaxKm;
      stateNotifier.value = ShoeGearState(
        name: name.trim().isEmpty ? defaultShoeName : name.trim(),
        loggedKm: loggedKm < 0 ? 0.0 : loggedKm,
        maxKm: maxKm > 0 ? maxKm : defaultMaxKm,
      );
    } catch (_) {
      // Keep safe in-memory defaults in headless/test environments.
    }
  }

  /// Adds [distanceKm] from a completed real run to the active shoe total.
  Future<void> logRunDistance(double distanceKm) async {
    if (distanceKm <= 0) return;
    await init();
    final current = stateNotifier.value;
    final updated = ShoeGearState(
      name: current.name,
      loggedKm: current.loggedKm + distanceKm,
      maxKm: current.maxKm,
    );
    stateNotifier.value = updated;
    await _persist(updated);
  }

  /// Updates the active shoe name and lifespan target (optionally resetting mileage).
  Future<void> configureShoe({
    required String name,
    required double maxKm,
    bool resetMileage = false,
  }) async {
    await init();
    final trimmed = name.trim().isEmpty ? defaultShoeName : name.trim();
    final safeMax = maxKm.clamp(100.0, 2000.0);
    final updated = ShoeGearState(
      name: trimmed,
      loggedKm: resetMileage ? 0.0 : stateNotifier.value.loggedKm,
      maxKm: safeMax,
    );
    stateNotifier.value = updated;
    await _persist(updated);
  }

  Future<void> _persist(ShoeGearState value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefShoeNameKey, value.name);
      await prefs.setDouble(_prefShoeLoggedKmKey, value.loggedKm);
      await prefs.setDouble(_prefShoeMaxKmKey, value.maxKm);
    } catch (_) {
      // Ignore persistence errors in restricted test sandboxes.
    }
  }
}
