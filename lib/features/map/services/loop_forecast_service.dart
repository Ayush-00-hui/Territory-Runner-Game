import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Real-time forecast of the polygon area and return distance if the runner
/// closes their loop straight back to the starting/closure point right now.
class LoopForecast {
  final double projectedAreaSqMeters;
  final double returnDistanceMeters;
  final int estimatedReturnSeconds;
  final List<LatLng> closingSegment;

  const LoopForecast({
    required this.projectedAreaSqMeters,
    required this.returnDistanceMeters,
    required this.estimatedReturnSeconds,
    required this.closingSegment,
  });

  bool get isMeaningful => projectedAreaSqMeters >= 250.0;
}

/// Computes live geodesic loop-closure forecasts during an active GPS run.
class LoopForecastService {
  static const Distance _distance = Distance();

  /// Computes projected Shoelace geodesic area (m^2) and return distance (m)
  /// for [runCoordinates] when closing back to [closureTarget] (or start point).
  static LoopForecast? computeForecast({
    required List<LatLng> runCoordinates,
    LatLng? closureTarget,
    double currentSpeedKmh = 8.0,
  }) {
    if (runCoordinates.length < 3) return null;
    final target = closureTarget ?? runCoordinates.first;
    final current = runCoordinates.last;
    final returnMeters = _distance(current, target);
    final closed = <LatLng>[...runCoordinates, target];
    final areaSqm = _computeGeodesicAreaSqMeters(closed);

    final speedMps = (currentSpeedKmh / 3.6).clamp(1.5, 10.0);
    final etaSec = (returnMeters / speedMps).round().clamp(1, 3600);

    return LoopForecast(
      projectedAreaSqMeters: areaSqm,
      returnDistanceMeters: returnMeters,
      estimatedReturnSeconds: etaSec,
      closingSegment: [current, target],
    );
  }

  /// Spherical excess / projected Shoelace area in square meters.
  static double _computeGeodesicAreaSqMeters(List<LatLng> pts) {
    if (pts.length < 3) return 0.0;
    const earthRadius = 6378137.0;
    final refLat = pts.first.latitudeInRad;
    final cosRef = math.cos(refLat);

    double sum = 0.0;
    for (int i = 0; i < pts.length; i++) {
      final p1 = pts[i];
      final p2 = pts[(i + 1) % pts.length];
      final x1 = p1.longitudeInRad * earthRadius * cosRef;
      final y1 = p1.latitudeInRad * earthRadius;
      final x2 = p2.longitudeInRad * earthRadius * cosRef;
      final y2 = p2.latitudeInRad * earthRadius;
      sum += (x1 * y2) - (x2 * y1);
    }
    return (sum.abs()) * 0.5;
  }
}
