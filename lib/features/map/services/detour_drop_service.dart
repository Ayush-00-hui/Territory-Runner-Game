import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Time-limited mid-run detour pin spawned ahead of the runner.
class DetourDrop {
  final LatLng position;
  final DateTime expiresAt;
  final int bonusXp;
  final String label;

  const DetourDrop({
    required this.position,
    required this.expiresAt,
    this.bonusXp = 50,
    this.label = '+50 XP Detour',
  });

  bool isExpired({DateTime? now}) => (now ?? DateTime.now()).isAfter(expiresAt);

  Duration remaining({DateTime? now}) {
    final rem = expiresAt.difference(now ?? DateTime.now());
    return rem.isNegative ? Duration.zero : rem;
  }
}

/// Manages time-limited detour bonus pins ahead of an active runner.
class DetourDropService {
  static final DetourDropService _instance = DetourDropService._internal();
  factory DetourDropService() => _instance;
  DetourDropService._internal();

  static const Distance _distance = Distance();
  static const double collectRadiusMeters = 40.0;
  static const Duration dropLifetime = Duration(minutes: 8);

  final ValueNotifier<DetourDrop?> activeDropNotifier =
      ValueNotifier<DetourDrop?>(null);
  final ValueNotifier<int> collectedXpNotifier = ValueNotifier<int>(0);

  DetourDrop? get activeDrop => activeDropNotifier.value;

  /// Spawns a detour drop [distanceMeters] ahead of [origin] along [headingDegrees].
  DetourDrop spawnAhead(
    LatLng origin, {
    double headingDegrees = 0.0,
    double distanceMeters = 300.0,
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final bearingRad = headingDegrees * (math.pi / 180.0);
    const earthRadiusMeters = 6371000.0;
    final angularDist = distanceMeters / earthRadiusMeters;

    final lat1 = origin.latitudeInRad;
    final lng1 = origin.longitudeInRad;

    final lat2 = math.asin(
      math.sin(lat1) * math.cos(angularDist) +
          math.cos(lat1) * math.sin(angularDist) * math.cos(bearingRad),
    );
    final lng2 =
        lng1 +
        math.atan2(
          math.sin(bearingRad) * math.sin(angularDist) * math.cos(lat1),
          math.cos(angularDist) - math.sin(lat1) * math.sin(lat2),
        );

    final drop = DetourDrop(
      position: LatLng(lat2 * (180.0 / math.pi), lng2 * (180.0 / math.pi)),
      expiresAt: currentNow.add(dropLifetime),
    );
    activeDropNotifier.value = drop;
    return drop;
  }

  /// Collects the active drop if [runnerPos] is within [collectRadiusMeters] and unexpired.
  DetourDrop? checkProximityAndCollect(LatLng runnerPos, {DateTime? now}) {
    final drop = activeDropNotifier.value;
    if (drop == null) return null;
    if (drop.isExpired(now: now)) {
      activeDropNotifier.value = null;
      return null;
    }
    if (_distance(runnerPos, drop.position) <= collectRadiusMeters) {
      activeDropNotifier.value = null;
      collectedXpNotifier.value += drop.bonusXp;
      return drop;
    }
    return null;
  }

  void clear() {
    activeDropNotifier.value = null;
  }
}
