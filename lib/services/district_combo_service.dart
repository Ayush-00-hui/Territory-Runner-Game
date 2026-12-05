import 'package:latlong2/latlong.dart';

import '../models/territory.dart';

/// Computes adjacent-territory chain combos when a newly captured loop
/// borders or touches existing owned territories.
class DistrictComboService {
  static const Distance _distance = Distance();

  /// Returns the total district chain multiplier (1 = standalone, 2+ = connected combo)
  /// by counting how many [existingMine] territories lie within [thresholdMeters]
  /// of any vertex of [newLoop].
  static int computeConnectedChainCount(
    List<LatLng> newLoop,
    List<Territory> existingMine, {
    double thresholdMeters = 60.0,
  }) {
    if (newLoop.length < 3 || existingMine.isEmpty) return 1;

    int connected = 0;
    for (final territory in existingMine) {
      if (territory.polygon.isEmpty) continue;
      if (_polygonsTouch(newLoop, territory.polygon, thresholdMeters)) {
        connected++;
      }
    }
    return 1 + connected;
  }

  static bool _polygonsTouch(
    List<LatLng> a,
    List<LatLng> b,
    double thresholdMeters,
  ) {
    final stepA = a.length > 24 ? (a.length / 24).ceil() : 1;
    final stepB = b.length > 24 ? (b.length / 24).ceil() : 1;

    for (int i = 0; i < a.length; i += stepA) {
      final pa = a[i];
      for (int j = 0; j < b.length; j += stepB) {
        if (_distance(pa, b[j]) <= thresholdMeters) {
          return true;
        }
      }
    }
    return false;
  }
}
