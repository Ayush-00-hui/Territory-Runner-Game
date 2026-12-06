import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Next upcoming turn instruction along a TargetLoop or suggested route.
class TurnCue {
  final String instruction;
  final int distanceMeters;
  final bool isLeft;
  final bool isRight;

  const TurnCue({
    required this.instruction,
    required this.distanceMeters,
    this.isLeft = false,
    this.isRight = false,
  });
}

/// Computes upcoming turn-by-turn cues along an active target route polyline.
class TurnGuidanceService {
  static const Distance _distance = Distance();

  static TurnCue? computeNextTurn({
    required LatLng? currentLocation,
    required List<LatLng>? route,
  }) {
    if (currentLocation == null || route == null || route.length < 3) {
      return null;
    }

    int nearestIdx = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < route.length; i++) {
      final d = _distance(currentLocation, route[i]);
      if (d < bestDist) {
        bestDist = d;
        nearestIdx = i;
      }
    }

    if (nearestIdx + 2 >= route.length) {
      final finishDist = _distance(currentLocation, route.last).round();
      return TurnCue(
        instruction: 'Close loop in ${finishDist}m',
        distanceMeters: finishDist,
      );
    }

    final a = route[nearestIdx];
    final b = route[nearestIdx + 1];
    final c = route[nearestIdx + 2];

    final b1 = _bearingRad(a, b);
    final b2 = _bearingRad(b, c);
    var delta = (b2 - b1) * (180.0 / math.pi);
    while (delta > 180.0) {
      delta -= 360.0;
    }
    while (delta < -180.0) {
      delta += 360.0;
    }

    final distToTurn = _distance(currentLocation, b).round().clamp(5, 999);
    if (delta >= 25.0) {
      return TurnCue(
        instruction: delta >= 65.0
            ? 'Turn right in ${distToTurn}m'
            : 'Slight right in ${distToTurn}m',
        distanceMeters: distToTurn,
        isRight: true,
      );
    }
    if (delta <= -25.0) {
      return TurnCue(
        instruction: delta <= -65.0
            ? 'Turn left in ${distToTurn}m'
            : 'Slight left in ${distToTurn}m',
        distanceMeters: distToTurn,
        isLeft: true,
      );
    }
    return TurnCue(
      instruction: 'Follow loop · ${distToTurn}m',
      distanceMeters: distToTurn,
    );
  }

  static double _bearingRad(LatLng from, LatLng to) {
    final dLng =
        (to.longitude - from.longitude) *
        math.cos(from.latitude * math.pi / 180.0);
    final dLat = to.latitude - from.latitude;
    return math.atan2(dLng, dLat);
  }
}
