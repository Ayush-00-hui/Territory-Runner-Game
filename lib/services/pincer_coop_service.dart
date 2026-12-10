import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

class PincerSession {
  final String sessionCode;
  final String hostRunner;
  final String? partnerRunner;
  final List<LatLng> hostPath;
  final List<LatLng> partnerPath;
  final bool isCompleted;

  const PincerSession({
    required this.sessionCode,
    required this.hostRunner,
    this.partnerRunner,
    this.hostPath = const [],
    this.partnerPath = const [],
    this.isCompleted = false,
  });

  PincerSession copyWith({
    String? partnerRunner,
    List<LatLng>? hostPath,
    List<LatLng>? partnerPath,
    bool? isCompleted,
  }) {
    return PincerSession(
      sessionCode: sessionCode,
      hostRunner: hostRunner,
      partnerRunner: partnerRunner ?? this.partnerRunner,
      hostPath: hostPath ?? this.hostPath,
      partnerPath: partnerPath ?? this.partnerPath,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Co-op Claim ("Pincer") service: pairs two runners running opposite halves of
/// a loop simultaneously and stitches both trajectories into one closed polygon.
class PincerCoopService {
  static final PincerCoopService _instance = PincerCoopService._internal();
  factory PincerCoopService() => _instance;
  PincerCoopService._internal();

  final ValueNotifier<PincerSession?> activeSessionNotifier =
      ValueNotifier<PincerSession?>(null);

  PincerSession startSession({required String hostRunner}) {
    final code =
        'PIN-${(DateTime.now().millisecondsSinceEpoch % 9000 + 1000).toString()}';
    final session = PincerSession(sessionCode: code, hostRunner: hostRunner);
    activeSessionNotifier.value = session;
    return session;
  }

  PincerSession? joinSession({
    required String sessionCode,
    required String partnerRunner,
  }) {
    final current = activeSessionNotifier.value;
    if (current != null && current.sessionCode == sessionCode.trim()) {
      final updated = current.copyWith(partnerRunner: partnerRunner);
      activeSessionNotifier.value = updated;
      return updated;
    }
    final created = PincerSession(
      sessionCode: sessionCode.trim().isEmpty ? 'PIN-1001' : sessionCode.trim(),
      hostRunner: 'Crew Mate',
      partnerRunner: partnerRunner,
    );
    activeSessionNotifier.value = created;
    return created;
  }

  /// Stitches [hostPath] (A -> B) and [partnerPath] (A -> B on the opposite arc)
  /// into a single closed polygon [hostPath..., reversed partnerPath..., hostPath.first].
  List<LatLng> stitchPincerPaths({
    required List<LatLng> hostPath,
    required List<LatLng> partnerPath,
  }) {
    if (hostPath.length < 2 && partnerPath.length < 2) return const [];
    if (partnerPath.length < 2) {
      return [...hostPath, hostPath.first];
    }
    if (hostPath.length < 2) {
      return [...partnerPath, partnerPath.first];
    }

    const dist = Distance();
    final directGap = dist(hostPath.last, partnerPath.last);
    final reverseGap = dist(hostPath.last, partnerPath.first);

    // If partner ran from end->start, append directly; if both ran start->end, reverse partner.
    final orderedPartner = directGap <= reverseGap
        ? partnerPath.reversed.toList()
        : partnerPath;

    final combined = <LatLng>[...hostPath, ...orderedPartner, hostPath.first];
    return combined;
  }

  /// Estimates combined polygon area in square meters via spherical Shoelace.
  double estimateAreaSqM(List<LatLng> closedPolygon) {
    if (closedPolygon.length < 3) return 0.0;
    const double earthRadius = 6378137.0;
    double area = 0.0;
    for (int i = 0; i < closedPolygon.length; i++) {
      final p1 = closedPolygon[i];
      final p2 = closedPolygon[(i + 1) % closedPolygon.length];
      final lon1 = p1.longitude * math.pi / 180.0;
      final lat1 = p1.latitude * math.pi / 180.0;
      final lon2 = p2.longitude * math.pi / 180.0;
      final lat2 = p2.latitude * math.pi / 180.0;
      area += (lon2 - lon1) * (2.0 + math.sin(lat1) + math.sin(lat2));
    }
    return (area * earthRadius * earthRadius / 2.0).abs();
  }

  void clearSession() {
    activeSessionNotifier.value = null;
  }
}
