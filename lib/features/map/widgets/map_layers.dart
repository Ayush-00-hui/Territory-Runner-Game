import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/constants.dart';
import '../../../models/territory.dart';
import '../../../models/ws_events.dart';
import '../../../ui/theme/app_colors.dart';
import '../../../ui/theme/app_palette.dart';
import '../../../ui/theme/app_text.dart';
import '../../../services/tile_cache_service.dart';
import '../../gameplay/polygon_enclosure_engine.dart';
import '../services/detour_drop_service.dart';
import 'ghost_runner_marker.dart';
import 'kinetic_comet_puck.dart';

/// Performance-optimized Map Layers component wrapped in a RepaintBoundary.
class MapLayers {
  MapLayers._();

  /// High-visibility global map tile layer with offline disk caching and OpenStreetMap by default
  static TileLayer buildTileLayer({bool isLight = false}) {
    String urlTemplate;
    final Map<String, String> additionalOptions = {};

    if (AppConstants.tileApiKey.isNotEmpty) {
      additionalOptions['accessToken'] = AppConstants.tileApiKey;
      additionalOptions['apiKey'] = AppConstants.tileApiKey;
    }

    if (AppConstants.tileUrlTemplate != AppConstants.cartoVoyagerUrlTemplate &&
        AppConstants.tileUrlTemplate != AppConstants.defaultOsmUrlTemplate) {
      // User explicitly configured a custom TILE_URL_TEMPLATE
      urlTemplate = AppConstants.tileUrlTemplate;
    } else if (AppConstants.tileApiKey.isNotEmpty) {
      if (AppConstants.tileApiKey.startsWith('pk.') ||
          AppConstants.mapApiKey.isNotEmpty) {
        urlTemplate = isLight
            ? 'https://api.mapbox.com/styles/v1/mapbox/light-v11/tiles/{z}/{x}/{y}?access_token={accessToken}'
            : 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/{z}/{x}/{y}?access_token={accessToken}';
      } else {
        urlTemplate = isLight
            ? 'https://basemaps.cartocdn.com/rastertiles/light_all/{z}/{x}/{y}@2x.png?key={apiKey}'
            : 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png?key={apiKey}';
      }
    } else {
      urlTemplate = AppConstants.tileUrlTemplate;
    }

    // If CARTO template is used with an API key, ensure key parameter is present
    if (urlTemplate.contains('cartocdn.com') &&
        AppConstants.tileApiKey.isNotEmpty &&
        !urlTemplate.contains('{apiKey}') &&
        !urlTemplate.contains('key=')) {
      urlTemplate = urlTemplate.contains('?')
          ? '$urlTemplate&key={apiKey}'
          : '$urlTemplate?key={apiKey}';
    }

    return TileLayer(
      urlTemplate: urlTemplate,
      additionalOptions: additionalOptions,
      maxZoom: 19,
      userAgentPackageName: 'com.territoryrunner.app',
      tileProvider: OfflineFirstTileProvider(
        headers: {'User-Agent': AppConstants.userAgent},
      ),
    );
  }

  /// Player & Rival Territory Multi-Polygons Layer
  static PolygonLayer buildPolygonLayer(
    List<Territory> territories, {
    String? highlightedTerritoryId,
    String? currentUserId,
    AppPalette palette = AppPalette.dark,
    double weakPulseFactor = 1.0,
  }) {
    final List<Polygon> polygons = [];

    for (final territory in territories) {
      final double currentStrength = territory.computeCurrentStrength();
      final bool isWeak = territory.isWeak();
      final double pulseScale = isWeak ? (0.60 + 0.40 * weakPulseFactor) : 1.0;
      // Strength shown as outline opacity (from 0.35 at 0% strength to 1.0 at 100%)
      final double outlineAlpha =
          ((0.35 + 0.65 * (currentStrength / 100.0)) * pulseScale).clamp(
            0.25,
            1.0,
          );
      final bool isHighlighted = territory.id == highlightedTerritoryId;
      final bool isRival =
          territory.color == AppColors.rival ||
          territory.id.contains('rival') ||
          (currentUserId != null &&
              territory.ownerId.isNotEmpty &&
              territory.ownerId != currentUserId);

      final Color borderColor;
      final Color fillColor;
      final double strokeWidth;
      final StrokePattern pattern;

      if (isHighlighted) {
        borderColor = palette.gold;
        fillColor = palette.gold.withValues(alpha: 0.35);
        strokeWidth = 3.0;
        pattern = const StrokePattern.solid();
      } else if (isRival) {
        borderColor = palette.territoryRivalBorder.withValues(
          alpha: outlineAlpha,
        );
        fillColor = palette.territoryRivalFill.withValues(
          alpha: (0.16 * (currentStrength / 100.0) * pulseScale).clamp(
            0.08,
            0.24,
          ),
        );
        strokeWidth = isWeak ? 2.4 : 2.0;
        pattern = StrokePattern.dashed(segments: const [7.0, 4.0]);
      } else {
        borderColor = palette.territoryMineBorder.withValues(
          alpha: outlineAlpha,
        );
        fillColor = palette.territoryMineFill.withValues(
          alpha: (0.18 * (currentStrength / 100.0) * pulseScale).clamp(
            0.09,
            0.28,
          ),
        );
        strokeWidth = isWeak ? 2.4 : 2.0;
        pattern = const StrokePattern.solid();
      }

      final shells = classifyRings(territory.polygons);
      for (final shell in shells) {
        polygons.add(
          Polygon(
            points: shell.outer,
            holePointsList: shell.holes.isNotEmpty ? shell.holes : null,
            color: fillColor,
            borderColor: borderColor,
            borderStrokeWidth: strokeWidth,
            pattern: pattern,
          ),
        );
      }
    }

    return PolygonLayer(polygons: polygons);
  }

  /// Ray-casting point-in-polygon containment test.
  /// Determines if [point] lies strictly inside [polygon].
  static bool isPointInPolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;
    bool inside = false;
    final double x = point.longitude;
    final double y = point.latitude;
    final int n = polygon.length;
    for (int i = 0, j = n - 1; i < n; j = i++) {
      final double xi = polygon[i].longitude;
      final double yi = polygon[i].latitude;
      final double xj = polygon[j].longitude;
      final double yj = polygon[j].latitude;

      final bool intersect =
          ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  /// Classifies a set of rings into outer boundaries (shells) and inner holes.
  /// An inner hole is placed inside the smallest enclosing outer shell.
  /// If a ring is contained inside an odd number of other rings, it is a hole.
  /// If contained by an even number (0, 2, ...), it is an exterior boundary (shell).
  static List<PolygonShell> classifyRings(List<List<LatLng>> rawRings) {
    final validRings = rawRings.where((r) => r.length >= 3).toList();
    if (validRings.isEmpty) return const [];
    if (validRings.length == 1) {
      return [PolygonShell(validRings.first)];
    }

    // Pre-calculate geodesic area for each ring
    final areas = validRings
        .map((r) => PolygonEnclosureEngine.computeGeodesicShoelaceArea(r))
        .toList();

    // Check if inner ring is enclosed by outer ring
    bool ringIsEnclosedBy(int innerIdx, int outerIdx) {
      if (areas[outerIdx] <= areas[innerIdx]) return false;
      final innerRing = validRings[innerIdx];
      final outerRing = validRings[outerIdx];
      int insideCount = 0;
      int testedCount = 0;
      final int step = math.max(1, innerRing.length ~/ 4);
      for (int i = 0; i < innerRing.length && testedCount < 4; i += step) {
        testedCount++;
        if (isPointInPolygon(innerRing[i], outerRing)) {
          insideCount++;
        }
      }
      return insideCount > (testedCount ~/ 2);
    }

    // For each ring, count how many other rings strictly enclose it
    final List<int> enclosureCounts = List.filled(validRings.length, 0);
    final List<List<int>> enclosingRings = List.generate(
      validRings.length,
      (_) => [],
    );

    for (int i = 0; i < validRings.length; i++) {
      for (int j = 0; j < validRings.length; j++) {
        if (i != j && ringIsEnclosedBy(i, j)) {
          enclosureCounts[i]++;
          enclosingRings[i].add(j);
        }
      }
    }

    // Even count = outer shell, Odd count = hole
    final shells = <int, PolygonShell>{};
    final holeIndices = <int>[];

    for (int i = 0; i < validRings.length; i++) {
      if (enclosureCounts[i] % 2 == 0) {
        shells[i] = PolygonShell(validRings[i]);
      } else {
        holeIndices.add(i);
      }
    }

    // Assign each hole to the smallest enclosing outer shell
    for (final hIdx in holeIndices) {
      int? bestShellIdx;
      double smallestShellArea = double.infinity;

      for (final sIdx in enclosingRings[hIdx]) {
        if (shells.containsKey(sIdx) && areas[sIdx] < smallestShellArea) {
          smallestShellArea = areas[sIdx];
          bestShellIdx = sIdx;
        }
      }

      if (bestShellIdx != null) {
        shells[bestShellIdx]!.holes.add(validRings[hIdx]);
      } else {
        shells[hIdx] = PolygonShell(validRings[hIdx]);
      }
    }

    return shells.values.toList();
  }

  /// Small athletic strength badges positioned at territory centroids
  static MarkerLayer buildTerritoryBadgesLayer(
    List<Territory> territories, {
    AppPalette palette = AppPalette.dark,
  }) {
    final List<Marker> badges = [];

    for (final territory in territories) {
      if (territory.polygon.length < 3) continue;
      final centroid = computeCentroid(territory.polygon);
      final currentStrength = territory.computeCurrentStrength();
      final isWeak = territory.isWeak();
      final isShielded = territory.isShielded();

      final Color badgeColor;
      final IconData badgeIcon;
      final String badgeText;
      final double badgeWidth;

      if (isShielded) {
        badgeColor = palette.mine;
        badgeIcon = Icons.shield_rounded;
        final rem = territory.remainingShieldTime();
        final mins = rem.inMinutes;
        badgeText = mins > 0 ? '${mins}m' : '<1m';
        badgeWidth = 64;
      } else if (isWeak) {
        badgeColor = palette.rival;
        badgeIcon = Icons.warning_amber_rounded;
        badgeText = '${currentStrength.round()}%';
        badgeWidth = 68;
      } else {
        badgeColor = currentStrength >= 70 ? palette.mine : palette.warning;
        badgeIcon = Icons.shield_outlined;
        badgeText = '${currentStrength.round()}%';
        badgeWidth = 68;
      }

      final customLabel = territory.customName?.trim();
      final bool hasCustomLabel = customLabel != null && customLabel.isNotEmpty;
      final String displayLabel = hasCustomLabel
          ? '$customLabel · $badgeText'
          : badgeText;
      final double resolvedWidth = hasCustomLabel
          ? (displayLabel.length * 7.2 + 34.0).clamp(90.0, 170.0)
          : badgeWidth;

      badges.add(
        Marker(
          point: centroid,
          width: resolvedWidth,
          height: 26,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: palette.surfaceGlass,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.8),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(badgeIcon, size: 11, color: badgeColor),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    displayLabel,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelSmall.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MarkerLayer(markers: badges);
  }

  static LatLng computeCentroid(List<LatLng> pts) {
    if (pts.isEmpty) return const LatLng(0, 0);
    double lat = 0;
    double lng = 0;
    for (final p in pts) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / pts.length, lng / pts.length);
  }

  /// Active breadcrumbs, in-progress enclosure path, suggested route, and rival breadcrumbs
  static PolylineLayer buildPolylineLayer({
    required bool isRunActive,
    required List<LatLng> runCoordinates,
    required List<LatLng> currentEnclosurePath,
    List<LatLng>? suggestedRouteCoordinates,
    List<LatLng>? targetLoopCoordinates,
    Map<String, List<LatLng>>? rivalBreadcrumbs,
    Map<String, RunnerPresenceEvent>? activeRivalRunners,
    LatLng? closureSnapPoint,
    LatLng? currentLocation,
    AppPalette palette = AppPalette.dark,
  }) {
    final pacePolylines = <Polyline>[];
    if (isRunActive && runCoordinates.length >= 6) {
      const dist = Distance();
      final segMeters = <double>[];
      for (int i = 0; i < runCoordinates.length - 1; i++) {
        segMeters.add(dist(runCoordinates[i], runCoordinates[i + 1]));
      }
      final sorted = List<double>.from(segMeters)..sort();
      final median = sorted[sorted.length ~/ 2].clamp(0.5, double.infinity);

      for (int i = 0; i < runCoordinates.length - 1; i++) {
        final ratio = segMeters[i] / median;
        final Color segColor = ratio >= 1.35
            ? palette.gold
            : (ratio <= 0.65 ? palette.info : palette.accent);
        pacePolylines.add(
          Polyline(
            points: [runCoordinates[i], runCoordinates[i + 1]],
            color: segColor,
            strokeWidth: 2.8,
          ),
        );
      }
    }

    return PolylineLayer(
      polylines: [
        // Live Rival Moving Breadcrumb Trails
        if (rivalBreadcrumbs != null)
          for (final entry in rivalBreadcrumbs.entries)
            if (entry.value.length >= 2)
              Polyline(
                points: entry.value,
                color: _resolveRivalColor(
                  entry.key,
                  activeRivalRunners,
                  palette: palette,
                ),
                strokeWidth: 2.0,
              ),
        // Local Runner Trail: Pace-banded when >=6 points, solid accent otherwise
        if (pacePolylines.isNotEmpty)
          ...pacePolylines
        else if (isRunActive && runCoordinates.length >= 2)
          Polyline(
            points: runCoordinates,
            color: palette.accent,
            strokeWidth: 2.5,
          ),
        // Target Loop Contest Guide (dashed gold closed loop)
        if (targetLoopCoordinates != null && targetLoopCoordinates.length >= 3)
          Polyline(
            points: [...targetLoopCoordinates, targetLoopCoordinates.first],
            color: palette.gold.withValues(alpha: 0.85),
            strokeWidth: 2.4,
            pattern: StrokePattern.dashed(segments: const [8.0, 5.0]),
          ),
        // Enclosure Proximity Path
        if (currentEnclosurePath.length >= 2)
          Polyline(
            points: currentEnclosurePath,
            color: palette.info,
            strokeWidth: 2.0,
          ),
        // Live Loop Closure Snap Chord Guide (subtle dashed guidance line to closure point)
        if (isRunActive && closureSnapPoint != null && currentLocation != null)
          Polyline(
            points: [currentLocation, closureSnapPoint],
            color: palette.accent.withValues(alpha: 0.80),
            strokeWidth: 2.0,
            pattern: StrokePattern.dashed(segments: const [6.0, 4.0]),
          ),
        // AI Suggested Route: Clean 2.5px line, NO glow
        if (suggestedRouteCoordinates != null &&
            suggestedRouteCoordinates.length >= 2)
          Polyline(
            points: suggestedRouteCoordinates,
            color: palette.accent.withValues(alpha: 0.6),
            strokeWidth: 2.5,
          ),
      ],
    );
  }

  /// Waypoint, live rival presence, and ghost runner marker layer
  static MarkerLayer buildMarkerLayer({
    required LatLng? currentLocation,
    required Map<String, RunnerPresenceEvent> activeRivalRunners,
    LatLng? ghostLocation,
    LatLng? closureSnapPoint,
    double currentSpeedKmh = 0.0,
    double? headingDegrees,
    bool isBatterySaverActive = false,
    bool isReducedMotion = false,
    AppPalette palette = AppPalette.dark,
  }) {
    final List<Marker> markers = [];

    // Loop Closure Snap Target Marker: Clean target ring node
    if (closureSnapPoint != null) {
      markers.add(
        Marker(
          point: closureSnapPoint,
          width: 24,
          height: 24,
          child: Center(
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface,
                border: Border.all(color: palette.accent, width: 2.0),
              ),
              child: Center(
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.accent,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Ghost Runner Marker: Neutral circular node with dashed ring, zero glow
    if (ghostLocation != null) {
      markers.add(
        Marker(
          point: ghostLocation,
          width: 32,
          height: 32,
          child: GhostRunnerMarkerWidget(
            isBatterySaverActive: isBatterySaverActive,
            isReducedMotion: isReducedMotion,
          ),
        ),
      );
    }

    // User Position Marker: Kinetic Comet Puck (54x54 for trailing/leading arrows)
    if (currentLocation != null) {
      markers.add(
        Marker(
          point: currentLocation,
          width: 54,
          height: 54,
          child: KineticCometPuck(
            currentSpeedKmh: currentSpeedKmh,
            headingDegrees: headingDegrees,
            isBatterySaverActive: isBatterySaverActive,
            isReducedMotion: isReducedMotion,
          ),
        ),
      );
    }

    // Active Rival Runners broadcast over real-time WebSocket
    for (final rival in activeRivalRunners.values) {
      final rivalColor = getFactionColor(rival.faction, palette: palette);
      final speedKmh = rival.speed * 3.6;

      markers.add(
        Marker(
          point: rival.position,
          width: 110,
          height: 62,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Clean Callsign & Speed Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: rivalColor.withValues(alpha: 0.6),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: rivalColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        rival.username,
                        style: AppText.micro.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (speedKmh > 0.5) ...[
                      const SizedBox(width: 4),
                      Text(
                        '⚡${speedKmh.toStringAsFixed(1)}',
                        style: AppText.micro.copyWith(
                          color: rivalColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 2),
              // Directional Heading Indicator (crisp geometric icon, NO glow)
              Transform.rotate(
                angle: rival.heading * (math.pi / 180.0),
                child: Icon(
                  Icons.navigation_rounded,
                  color: rivalColor,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return MarkerLayer(markers: markers);
  }

  /// Maps faction name to dedicated accent color
  static Color getFactionColor(
    String faction, {
    AppPalette palette = AppPalette.dark,
  }) {
    final lower = faction.toLowerCase();
    if (lower.contains('blue') ||
        lower.contains('cyan') ||
        lower.contains('contrast')) {
      return palette.info;
    }
    if (lower.contains('gold') ||
        lower.contains('amber') ||
        lower.contains('solar')) {
      return palette.accent;
    }
    return palette.rival;
  }

  static Color _resolveRivalColor(
    String userId,
    Map<String, RunnerPresenceEvent>? rivals, {
    AppPalette palette = AppPalette.dark,
  }) {
    if (rivals != null && rivals.containsKey(userId)) {
      return getFactionColor(rivals[userId]!.faction, palette: palette);
    }
    return palette.rival;
  }

  /// Renders explored 100 m city blocks uncovered by the runner on foot.
  static PolygonLayer buildExploredGridLayer(
    List<List<LatLng>> cellPolygons, {
    AppPalette palette = AppPalette.dark,
    bool highContrast = false,
  }) {
    final fillColor = palette.info.withValues(
      alpha: highContrast ? 0.16 : 0.08,
    );
    final borderColor = palette.info.withValues(
      alpha: highContrast ? 0.34 : 0.18,
    );

    final polygons = cellPolygons
        .where((pts) => pts.length >= 3)
        .map(
          (pts) => Polygon(
            points: pts,
            color: fillColor,
            borderColor: borderColor,
            borderStrokeWidth: highContrast ? 1.1 : 0.75,
          ),
        )
        .toList(growable: false);

    return PolygonLayer(polygons: polygons);
  }

  /// Renders translucent layered route strokes as a personal activity heatmap.
  static PolylineLayer buildHeatmapLayer(
    List<List<LatLng>> routes, {
    AppPalette palette = AppPalette.dark,
  }) {
    final polylines = routes
        .where((pts) => pts.length >= 2)
        .map(
          (pts) => Polyline(
            points: pts,
            color: palette.info.withValues(alpha: 0.24),
            strokeWidth: 7.0,
          ),
        )
        .toList(growable: false);
    return PolylineLayer(polylines: polylines);
  }

  /// Renders a live translucent capture-preview fill inside the runner's active loop.
  static PolygonLayer buildEnclosurePreviewLayer(
    List<LatLng> path, {
    double pulseFactor = 1.0,
    AppPalette palette = AppPalette.dark,
  }) {
    if (path.length < 3) {
      return const PolygonLayer(polygons: []);
    }
    final fillAlpha = (0.05 + 0.08 * pulseFactor).clamp(0.04, 0.16);
    final borderAlpha = (0.28 + 0.30 * pulseFactor).clamp(0.20, 0.65);

    return PolygonLayer(
      polygons: [
        Polygon(
          points: path,
          color: palette.accent.withValues(alpha: fillAlpha),
          borderColor: palette.accent.withValues(alpha: borderAlpha),
          borderStrokeWidth: 1.4,
          pattern: StrokePattern.dashed(segments: const [5.0, 5.0]),
        ),
      ],
    );
  }

  /// Places sleek directional chevron arrows along the active run path pointing toward the runner.
  static MarkerLayer buildTrailArrowMarkers(
    List<LatLng> path, {
    AppPalette palette = AppPalette.dark,
  }) {
    if (path.length < 4) {
      return const MarkerLayer(markers: []);
    }

    final markers = <Marker>[];
    final step = math.max(2, (path.length / 8).ceil());
    for (int i = step; i < path.length - 1; i += step) {
      final prev = path[i - 1];
      final curr = path[i];
      final dLat = curr.latitude - prev.latitude;
      final dLng =
          (curr.longitude - prev.longitude) *
          math.cos(curr.latitude * math.pi / 180.0);
      if (dLat == 0 && dLng == 0) continue;
      final angleRad = math.atan2(dLng, dLat);

      markers.add(
        Marker(
          point: curr,
          width: 18,
          height: 18,
          child: Transform.rotate(
            angle: angleRad,
            child: Icon(
              Icons.keyboard_arrow_up_rounded,
              size: 16,
              color: palette.accent.withValues(alpha: 0.9),
            ),
          ),
        ),
      );
    }
    return MarkerLayer(markers: markers);
  }

  /// Renders an expanding radial shockwave at [center] when a territory is captured.
  static MarkerLayer buildClaimShockwaveLayer(
    LatLng center,
    double progress, {
    AppPalette palette = AppPalette.dark,
  }) {
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    return MarkerLayer(
      markers: [
        Marker(
          point: center,
          width: 120,
          height: 120,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size(120, 120),
              painter: _ClaimShockwavePainter(
                progress: progress,
                fade: fade,
                primary: palette.accent,
                secondary: palette.gold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Renders a time-limited +50 XP detour bonus pin on the map during an active run.
  static MarkerLayer buildDetourDropLayer(
    DetourDrop? drop, {
    AppPalette palette = AppPalette.dark,
  }) {
    if (drop == null || drop.isExpired()) {
      return const MarkerLayer(markers: []);
    }
    final mins = drop.remaining().inMinutes.clamp(1, 8);
    return MarkerLayer(
      markers: [
        Marker(
          point: drop.position,
          width: 96,
          height: 52,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.gold.withValues(alpha: 0.75),
                    width: 1.2,
                  ),
                ),
                child: Text(
                  '+${drop.bonusXp} XP · ${mins}m',
                  style: AppText.micro.copyWith(
                    color: palette.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Icon(Icons.bolt_rounded, color: palette.gold, size: 22),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClaimShockwavePainter extends CustomPainter {
  final double progress;
  final double fade;
  final Color primary;
  final Color secondary;

  const _ClaimShockwavePainter({
    required this.progress,
    required this.fade,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2 - 4;

    final outerPaint = Paint()
      ..color = primary.withValues(alpha: 0.75 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawCircle(center, 8 + maxR * progress, outerPaint);

    final innerProgress = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
    if (innerProgress > 0) {
      final innerPaint = Paint()
        ..color = secondary.withValues(alpha: 0.80 * (1.0 - innerProgress))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, 6 + maxR * 0.78 * innerProgress, innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ClaimShockwavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.fade != fade;
}

class PolygonShell {
  final List<LatLng> outer;
  final List<List<LatLng>> holes = [];
  PolygonShell(this.outer);
}
