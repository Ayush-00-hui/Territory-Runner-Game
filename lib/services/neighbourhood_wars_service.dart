import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

class NeighbourhoodCell {
  final String geohash;
  final String label;
  final String leadingCrew;
  final double leadingAreaSqM;

  const NeighbourhoodCell({
    required this.geohash,
    required this.label,
    required this.leadingCrew,
    required this.leadingAreaSqM,
  });
}

class NeighbourhoodWarStanding {
  final String crewName;
  final int cellsControlled;
  final double totalAreaSqM;

  const NeighbourhoodWarStanding({
    required this.crewName,
    required this.cellsControlled,
    required this.totalAreaSqM,
  });
}

/// Weekly crew battles over precision-6 geohash neighborhood cells.
class NeighbourhoodWarsService {
  static final NeighbourhoodWarsService _instance =
      NeighbourhoodWarsService._internal();
  factory NeighbourhoodWarsService() => _instance;
  NeighbourhoodWarsService._internal();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  final ValueNotifier<List<NeighbourhoodCell>> cellsNotifier =
      ValueNotifier<List<NeighbourhoodCell>>(const []);

  /// Encodes [point] into a standard geohash string of [precision] characters.
  String encodeGeohash(LatLng point, {int precision = 6}) {
    double minLat = -90.0, maxLat = 90.0;
    double minLng = -180.0, maxLng = 180.0;
    bool isEven = true;
    int bit = 0;
    int ch = 0;
    final buffer = StringBuffer();

    while (buffer.length < precision) {
      if (isEven) {
        final mid = (minLng + maxLng) / 2;
        if (point.longitude >= mid) {
          ch |= 1 << (4 - bit);
          minLng = mid;
        } else {
          maxLng = mid;
        }
      } else {
        final mid = (minLat + maxLat) / 2;
        if (point.latitude >= mid) {
          ch |= 1 << (4 - bit);
          minLat = mid;
        } else {
          maxLat = mid;
        }
      }
      isEven = !isEven;
      if (bit < 4) {
        bit++;
      } else {
        buffer.write(_base32[ch]);
        bit = 0;
        ch = 0;
      }
    }
    return buffer.toString();
  }

  /// Records a crew territory claim inside the neighborhood cell for [centroid].
  void recordClaim({
    required LatLng centroid,
    required String crewName,
    required double areaSqM,
    String? customLabel,
  }) {
    final hash = encodeGeohash(centroid, precision: 6);
    final current = List<NeighbourhoodCell>.from(cellsNotifier.value);
    final idx = current.indexWhere((c) => c.geohash == hash);
    if (idx == -1) {
      current.add(
        NeighbourhoodCell(
          geohash: hash,
          label: customLabel ?? 'Cell ${hash.toUpperCase()}',
          leadingCrew: crewName,
          leadingAreaSqM: areaSqM,
        ),
      );
    } else {
      final existing = current[idx];
      if (existing.leadingCrew == crewName) {
        current[idx] = NeighbourhoodCell(
          geohash: hash,
          label: customLabel ?? existing.label,
          leadingCrew: crewName,
          leadingAreaSqM: existing.leadingAreaSqM + areaSqM,
        );
      } else if (areaSqM > existing.leadingAreaSqM) {
        current[idx] = NeighbourhoodCell(
          geohash: hash,
          label: customLabel ?? existing.label,
          leadingCrew: crewName,
          leadingAreaSqM: areaSqM,
        );
      }
    }
    cellsNotifier.value = current;
  }

  List<NeighbourhoodWarStanding> computeStandings() {
    final Map<String, ({int cells, double area})> map = {};
    for (final cell in cellsNotifier.value) {
      final prev = map[cell.leadingCrew];
      map[cell.leadingCrew] = (
        cells: (prev?.cells ?? 0) + 1,
        area: (prev?.area ?? 0.0) + cell.leadingAreaSqM,
      );
    }
    final list = map.entries
        .map(
          (e) => NeighbourhoodWarStanding(
            crewName: e.key,
            cellsControlled: e.value.cells,
            totalAreaSqM: e.value.area,
          ),
        )
        .toList();
    list.sort((a, b) {
      final cmp = b.cellsControlled.compareTo(a.cellsControlled);
      return cmp != 0 ? cmp : b.totalAreaSqM.compareTo(a.totalAreaSqM);
    });
    return list;
  }

  void resetForTesting() {
    cellsNotifier.value = const [];
  }
}
