import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

class EventZone {
  final String id;
  final String title;
  final String subtitle;
  final List<LatLng> polygon;
  final DateTime startsAt;
  final DateTime endsAt;

  const EventZone({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.polygon,
    required this.startsAt,
    required this.endsAt,
  });

  bool isLive({DateTime? now}) {
    final t = now ?? DateTime.now();
    return !t.isBefore(startsAt) && !t.isAfter(endsAt);
  }

  factory EventZone.fromJson(Map<String, dynamic> json) {
    final rawPoly = json['polygon'] as List<dynamic>? ?? [];
    final poly = rawPoly
        .whereType<Map<String, dynamic>>()
        .map(
          (p) => LatLng(
            (p['lat'] as num).toDouble(),
            (p['lng'] as num).toDouble(),
          ),
        )
        .toList();
    return EventZone(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      polygon: poly,
      startsAt: DateTime.parse(json['startsAt'] as String),
      endsAt: DateTime.parse(json['endsAt'] as String),
    );
  }
}

class EventZoneScore {
  final String runnerName;
  final double claimedSqM;

  const EventZoneScore({required this.runnerName, required this.claimedSqM});
}

/// Timed Event Zones (e.g. "Sunday Park Sprint") parsed from JSON polygons.
/// Athletes claiming territory inside the active zone compete on the zone board.
class EventZoneService {
  static final EventZoneService _instance = EventZoneService._internal();
  factory EventZoneService() => _instance;
  EventZoneService._internal();

  final ValueNotifier<List<EventZone>> zonesNotifier =
      ValueNotifier<List<EventZone>>(const []);
  final Map<String, List<EventZoneScore>> _scores = {};

  /// Seeds a local Sunday Park Sprint zone anchored near [center].
  void ensureDefaultSprintZone(LatLng center) {
    if (zonesNotifier.value.isNotEmpty) return;
    final now = DateTime.now();
    const dLat = 0.0022;
    const dLng = 0.0028;
    final zone = EventZone(
      id: 'sunday_park_sprint',
      title: 'Sunday Park Sprint',
      subtitle: 'Claim the most area inside the park boundary before timer end',
      polygon: [
        LatLng(center.latitude - dLat, center.longitude - dLng),
        LatLng(center.latitude - dLat, center.longitude + dLng),
        LatLng(center.latitude + dLat, center.longitude + dLng),
        LatLng(center.latitude + dLat, center.longitude - dLng),
      ],
      startsAt: now.subtract(const Duration(hours: 1)),
      endsAt: now.add(const Duration(hours: 4)),
    );
    zonesNotifier.value = [zone];
  }

  void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    zonesNotifier.value = decoded
        .whereType<Map<String, dynamic>>()
        .map(EventZone.fromJson)
        .toList();
  }

  /// Ray-casting point-in-polygon check for event zone membership.
  bool containsPoint(EventZone zone, LatLng point) {
    final poly = zone.polygon;
    if (poly.length < 3) return false;
    bool inside = false;
    for (int i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final xi = poly[i].latitude;
      final yi = poly[i].longitude;
      final xj = poly[j].latitude;
      final yj = poly[j].longitude;
      final intersect =
          ((yi > point.longitude) != (yj > point.longitude)) &&
          (point.latitude <
              (xj - xi) *
                      (point.longitude - yi) /
                      ((yj - yi) == 0 ? 1e-12 : (yj - yi)) +
                  xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  void recordZoneClaim({
    required String zoneId,
    required String runnerName,
    required double areaSqM,
  }) {
    final list = List<EventZoneScore>.from(_scores[zoneId] ?? const []);
    final idx = list.indexWhere((s) => s.runnerName == runnerName);
    if (idx == -1) {
      list.add(EventZoneScore(runnerName: runnerName, claimedSqM: areaSqM));
    } else {
      list[idx] = EventZoneScore(
        runnerName: runnerName,
        claimedSqM: list[idx].claimedSqM + areaSqM,
      );
    }
    list.sort((a, b) => b.claimedSqM.compareTo(a.claimedSqM));
    _scores[zoneId] = list;
  }

  List<EventZoneScore> getLeaderboard(String zoneId) =>
      List.unmodifiable(_scores[zoneId] ?? const []);

  void resetForTesting() {
    zonesNotifier.value = const [];
    _scores.clear();
  }
}
