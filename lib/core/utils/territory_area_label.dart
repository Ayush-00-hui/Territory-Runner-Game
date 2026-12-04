import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'constants.dart';

/// Resolves human-readable sector/area names and clean area labels for territory cards.
class TerritoryAreaLabel {
  TerritoryAreaLabel._();

  static final Map<String, String> _placeCache = <String, String>{};

  static LatLng? centroidOf(List<LatLng> points) {
    if (points.isEmpty) return null;
    double sumLat = 0;
    double sumLng = 0;
    for (final p in points) {
      sumLat += p.latitude;
      sumLng += p.longitude;
    }
    return LatLng(sumLat / points.length, sumLng / points.length);
  }

  static String _cellKey(LatLng center) {
    final latCell = (center.latitude / 0.002).round();
    final lngCell = (center.longitude / 0.002).round();
    return '$latCell:$lngCell';
  }

  /// Synchronously returns an explicit name, cached neighborhood name, or a clean sector code.
  static String resolve({String? explicitName, required List<LatLng> points}) {
    if (explicitName != null && explicitName.trim().isNotEmpty) {
      return explicitName.trim();
    }
    final center = centroidOf(points);
    if (center == null) return 'Local Area';

    final cached = _placeCache[_cellKey(center)];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final latDir = center.latitude >= 0 ? 'N' : 'S';
    final lngDir = center.longitude >= 0 ? 'E' : 'W';
    final latStr = center.latitude.abs().toStringAsFixed(2);
    final lngStr = center.longitude.abs().toStringAsFixed(2);
    return 'Area $latStr°$latDir · $lngStr°$lngDir';
  }

  /// Optionally queries OSM Nominatim (cached by ~200m cell) and falls back cleanly offline.
  static Future<String> resolveAsync({
    String? explicitName,
    required List<LatLng> points,
    http.Client? client,
  }) async {
    final syncFallback = resolve(explicitName: explicitName, points: points);
    if (explicitName != null && explicitName.trim().isNotEmpty) {
      return syncFallback;
    }
    final center = centroidOf(points);
    if (center == null) return syncFallback;

    final key = _cellKey(center);
    final cached = _placeCache[key];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': center.latitude.toStringAsFixed(5),
        'lon': center.longitude.toStringAsFixed(5),
        'zoom': '15',
      });
      final res = await httpClient
          .get(uri, headers: {'User-Agent': AppConstants.userAgent})
          .timeout(const Duration(milliseconds: 2200));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          final addr = decoded['address'];
          if (addr is Map<String, dynamic>) {
            final candidate =
                (addr['neighbourhood'] ??
                        addr['suburb'] ??
                        addr['quarter'] ??
                        addr['park'] ??
                        addr['road'] ??
                        addr['city_district'] ??
                        addr['city'] ??
                        addr['town'] ??
                        addr['village'])
                    as String?;
            if (candidate != null && candidate.trim().isNotEmpty) {
              final clean = candidate.trim();
              _placeCache[key] = clean;
              return clean;
            }
          }
        }
      }
    } catch (_) {
      // Offline or rate-limited: keep deterministic sector label silently.
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
    return syncFallback;
  }

  static String formatAreaSqMeters(double areaSqMeters) {
    if (areaSqMeters >= 100000) {
      return '${(areaSqMeters / 1000000.0).toStringAsFixed(2)} KM²';
    }
    final rounded = areaSqMeters.round();
    final str = rounded.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final rem = str.length - i;
      if (i > 0 && rem % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return '${buf.toString()} M²';
  }
}
