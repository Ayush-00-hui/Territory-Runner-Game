import 'package:latlong2/latlong.dart';

import '../../../models/territory.dart';
import '../widgets/map_layers.dart';

/// Active overlap state when a runner crosses inside a rival territory.
class BorderBreachState {
  final Territory rivalTerritory;
  final double stealableAreaSqMeters;

  const BorderBreachState({
    required this.rivalTerritory,
    required this.stealableAreaSqMeters,
  });
}

/// Detects real-time border breaches when a runner's live GPS coordinate
/// enters any rival territory polygon.
class BorderBreachService {
  static BorderBreachState? detectBreach({
    required LatLng? currentLocation,
    required List<Territory> territories,
    required String currentUserId,
  }) {
    if (currentLocation == null || territories.isEmpty) return null;

    for (final t in territories) {
      final isRival =
          t.id.contains('rival') ||
          (currentUserId.isNotEmpty &&
              t.ownerId.isNotEmpty &&
              t.ownerId != currentUserId);
      if (!isRival || t.polygon.length < 3) continue;
      if (MapLayers.isPointInPolygon(currentLocation, t.polygon)) {
        return BorderBreachState(
          rivalTerritory: t,
          stealableAreaSqMeters: t.areaSqMeters,
        );
      }
    }
    return null;
  }
}
