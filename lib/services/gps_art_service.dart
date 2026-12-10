import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'ghost_runner_service.dart';
import 'route_loop_synthesizer_service.dart';

enum GpsArtShape { heart, star, paw, initial }

extension GpsArtShapeX on GpsArtShape {
  String get label {
    switch (this) {
      case GpsArtShape.heart:
        return 'Heart';
      case GpsArtShape.star:
        return 'Star';
      case GpsArtShape.paw:
        return 'Paw';
      case GpsArtShape.initial:
        return 'Initial';
    }
  }
}

class GpsArtPlan {
  final GpsArtShape shape;
  final List<LatLng> templateLoop;
  final double targetDistanceKm;
  final double estimatedAreaSqM;

  const GpsArtPlan({
    required this.shape,
    required this.templateLoop,
    required this.targetDistanceKm,
    required this.estimatedAreaSqM,
  });
}

class GpsArtScoreResult {
  final GpsArtShape shape;
  final int matchPercent;
  final String verdict;

  const GpsArtScoreResult({
    required this.shape,
    required this.matchPercent,
    required this.verdict,
  });
}

/// Generates GPS Art loop templates anchored at the runner's origin using
/// [RouteLoopSynthesizerService] scaling and scores completed loops using
/// normalized Discrete Frechet similarity.
class GpsArtService {
  static final GpsArtService _instance = GpsArtService._internal();
  factory GpsArtService() => _instance;
  GpsArtService._internal();

  /// Normalized 2D unit shape outlines in [-1, 1] starting & ending near (0, -1).
  static List<(double dx, double dy)> _unitTemplate(GpsArtShape shape) {
    switch (shape) {
      case GpsArtShape.heart:
        const int steps = 28;
        final pts = <(double, double)>[];
        for (int i = 0; i <= steps; i++) {
          final t = (i / steps) * 2 * math.pi;
          final x = 16 * math.pow(math.sin(t), 3) / 16.0;
          final y =
              (13 * math.cos(t) -
                  5 * math.cos(2 * t) -
                  2 * math.cos(3 * t) -
                  math.cos(4 * t)) /
              16.0;
          pts.add((x.toDouble(), y.toDouble()));
        }
        return pts;
      case GpsArtShape.star:
        const int points = 5;
        final pts = <(double, double)>[];
        for (int i = 0; i <= points * 2; i++) {
          final angle = (i * math.pi / points) - math.pi / 2;
          final r = i.isEven ? 1.0 : 0.45;
          pts.add((r * math.cos(angle), -r * math.sin(angle)));
        }
        return pts;
      case GpsArtShape.paw:
        return const [
          (0.0, -0.9),
          (0.55, -0.7),
          (0.85, -0.2),
          (0.75, 0.35),
          (0.45, 0.25),
          (0.45, 0.75),
          (0.2, 0.9),
          (0.15, 0.4),
          (-0.15, 0.4),
          (-0.2, 0.9),
          (-0.45, 0.75),
          (-0.45, 0.25),
          (-0.75, 0.35),
          (-0.85, -0.2),
          (-0.55, -0.7),
          (0.0, -0.9),
        ];
      case GpsArtShape.initial:
        // Geometric "A" / Peak loop
        return const [
          (-0.8, -0.9),
          (0.0, 0.95),
          (0.8, -0.9),
          (0.4, -0.9),
          (0.2, -0.3),
          (-0.2, -0.3),
          (-0.4, -0.9),
          (-0.8, -0.9),
        ];
    }
  }

  /// Plans a scaled GPS Art loop anchored around [origin] targeting [targetKm].
  Future<GpsArtPlan> planArtLoop({
    required LatLng origin,
    required GpsArtShape shape,
    double targetKm = 2.5,
  }) async {
    final unitPts = _unitTemplate(shape);
    // Use RouteLoopSynthesizerService to ensure calibrated constraints are initialized.
    final synth = RouteLoopSynthesizerService();
    await synth.initialize();

    final double radiusMeters = (targetKm * 1000.0) / (2 * math.pi * 1.15);
    final double latScale = radiusMeters / 111320.0;
    final double lngScale =
        radiusMeters /
        (111320.0 *
            math.cos(origin.latitude * math.pi / 180.0).abs().clamp(0.2, 1.0));

    final List<LatLng> loop = unitPts
        .map(
          (p) => LatLng(
            origin.latitude + p.$2 * latScale,
            origin.longitude + p.$1 * lngScale,
          ),
        )
        .toList();

    final distCalc = const Distance();
    double meters = 0.0;
    for (int i = 0; i < loop.length - 1; i++) {
      meters += distCalc(loop[i], loop[i + 1]);
    }

    return GpsArtPlan(
      shape: shape,
      templateLoop: loop,
      targetDistanceKm: meters / 1000.0,
      estimatedAreaSqM: math.pi * radiusMeters * radiusMeters * 0.65,
    );
  }

  /// Scores how closely [actualRoute] matches [plan.templateLoop] (0–100%).
  GpsArtScoreResult scoreCompletedRun({
    required GpsArtPlan plan,
    required List<LatLng> actualRoute,
  }) {
    if (actualRoute.length < 3 || plan.templateLoop.length < 3) {
      return GpsArtScoreResult(
        shape: plan.shape,
        matchPercent: 0,
        verdict: 'Route too short to score',
      );
    }

    final resampledPlan = GhostRunnerService.resamplePath(
      plan.templateLoop,
      32,
    );
    final resampledActual = GhostRunnerService.resamplePath(actualRoute, 32);
    final frechet = GhostRunnerService.computeDiscreteFrechetDistance(
      resampledPlan,
      resampledActual,
    );

    // Normalize by template span
    double minLat = plan.templateLoop.first.latitude;
    double maxLat = minLat;
    double minLng = plan.templateLoop.first.longitude;
    double maxLng = minLng;
    for (final p in plan.templateLoop) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    final diagMeters = const Distance()(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    ).clamp(50.0, double.infinity);

    final double ratio = (frechet / diagMeters).clamp(0.0, 1.0);
    final int score = ((1.0 - ratio) * 100.0).round().clamp(0, 100);
    final String verdict = score >= 85
        ? 'Gallery-grade silhouette'
        : score >= 65
        ? 'Clean recognizable outline'
        : 'Keep hugging the template corners';

    return GpsArtScoreResult(
      shape: plan.shape,
      matchPercent: score,
      verdict: verdict,
    );
  }
}
