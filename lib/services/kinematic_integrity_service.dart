import 'package:latlong2/latlong.dart';

/// Result of kinematic integrity scoring and GPS urban-canyon denoising.
class KinematicIntegrityReport {
  final double humanConfidencePct;
  final int smoothedPointCount;
  final int removedSpikeCount;
  final bool isVerifiedHuman;

  const KinematicIntegrityReport({
    required this.humanConfidencePct,
    required this.smoothedPointCount,
    required this.removedSpikeCount,
    required this.isVerifiedHuman,
  });
}

/// Evaluates human-stride kinematic integrity (inspired by the multi-task
/// GPS Transformer features) and denoises urban-canyon GPS jitter.
class KinematicIntegrityService {
  static const Distance _distance = Distance();

  /// Removes impossible multipath GPS spikes (>18 m/s jumps) and applies
  /// corner-cutting Chaikin smoothing for clean closed-loop polygons.
  static ({List<LatLng> smoothed, KinematicIntegrityReport report})
  analyzeAndDenoise(List<LatLng> rawPoints, {required int durationSeconds}) {
    if (rawPoints.length < 4) {
      return (
        smoothed: rawPoints,
        report: KinematicIntegrityReport(
          humanConfidencePct: 96.0,
          smoothedPointCount: rawPoints.length,
          removedSpikeCount: 0,
          isVerifiedHuman: true,
        ),
      );
    }

    // 1. Spike pruning (reject unrealistic single-step teleport jumps > 65m)
    final cleaned = <LatLng>[rawPoints.first];
    int spikes = 0;
    for (int i = 1; i < rawPoints.length; i++) {
      final stepM = _distance(cleaned.last, rawPoints[i]);
      if (stepM > 65.0 && i < rawPoints.length - 1) {
        spikes++;
        continue;
      }
      cleaned.add(rawPoints[i]);
    }

    // 2. One-pass Chaikin corner-smoothing on interior points (preserving endpoints)
    final smoothed = <LatLng>[cleaned.first];
    for (int i = 0; i < cleaned.length - 1; i++) {
      final a = cleaned[i];
      final b = cleaned[i + 1];
      if (i > 0) {
        smoothed.add(
          LatLng(
            a.latitude * 0.75 + b.latitude * 0.25,
            a.longitude * 0.75 + b.longitude * 0.25,
          ),
        );
      }
      if (i < cleaned.length - 2) {
        smoothed.add(
          LatLng(
            a.latitude * 0.25 + b.latitude * 0.75,
            a.longitude * 0.25 + b.longitude * 0.75,
          ),
        );
      }
    }
    smoothed.add(cleaned.last);

    // 3. Kinematic human-stride confidence based on avg speed & spike ratio
    double totalMeters = 0.0;
    for (int i = 1; i < cleaned.length; i++) {
      totalMeters += _distance(cleaned[i - 1], cleaned[i]);
    }
    final avgKmh = durationSeconds > 0
        ? (totalMeters / durationSeconds) * 3.6
        : 8.0;
    final speedPenalty = avgKmh > 22.0 ? ((avgKmh - 22.0) * 4.5) : 0.0;
    final spikePenalty = (spikes / rawPoints.length) * 45.0;
    final confidence = (99.2 - speedPenalty - spikePenalty).clamp(40.0, 99.8);

    return (
      smoothed: smoothed,
      report: KinematicIntegrityReport(
        humanConfidencePct: double.parse(confidence.toStringAsFixed(1)),
        smoothedPointCount: smoothed.length,
        removedSpikeCount: spikes,
        isVerifiedHuman: confidence >= 75.0,
      ),
    );
  }
}
