import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/constants.dart';
import '../../../models/territory.dart';
import '../../../services/app_preferences.dart';
import '../../../services/exploration_service.dart';
import '../../../services/firebase_service.dart';
import '../../../services/run_log_service.dart';
import '../../../ui/ui.dart';
import '../controllers/map_run_controller.dart';
import '../services/detour_drop_service.dart';
import '../services/target_loop_service.dart';
import 'citadel_layer.dart';
import 'drone_companion_marker.dart';
import 'fog_of_war_layer.dart';
import 'loot_crate_layer.dart';
import 'map_layers.dart';
import 'territory_detail_sheet.dart';

/// Fullscreen FlutterMap viewport rendering tiles, explored grid blocks, territories, paths, and markers.
class MapViewport extends StatefulWidget {
  final MapController mapController;
  final MapRunController controller;
  final ValueNotifier<List<Territory>> territoriesNotifier;

  const MapViewport({
    super.key,
    required this.mapController,
    required this.controller,
    required this.territoriesNotifier,
  });

  @override
  State<MapViewport> createState() => _MapViewportState();
}

class _MapViewportState extends State<MapViewport>
    with TickerProviderStateMixin {
  LatLngBounds? _visibleBounds;
  late final AnimationController _weakPulseController;
  late final Animation<double> _weakPulseAnim;
  late final AnimationController _claimSweepController;
  late final Animation<double> _claimSweepAnim;
  late final AnimationController _locTweenController;
  LatLng? _fromLoc;
  LatLng? _toLoc;
  late Set<String> _knownTerritoryIds;
  LatLng? _claimCenter;

  static const ColorFilter _obsidianTileFilter = ColorFilter.matrix(<double>[
    -0.88,
    0.0,
    0.0,
    0.0,
    232.0,
    0.0,
    -0.86,
    0.0,
    0.0,
    235.0,
    0.0,
    0.0,
    -0.80,
    0.0,
    240.0,
    0.0,
    0.0,
    0.0,
    1.0,
    0.0,
  ]);

  @override
  void initState() {
    super.initState();
    _weakPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _weakPulseAnim = CurvedAnimation(
      parent: _weakPulseController,
      curve: Curves.easeInOut,
    );
    _claimSweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _claimSweepAnim = CurvedAnimation(
      parent: _claimSweepController,
      curve: Curves.easeOutCubic,
    );
    _locTweenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _toLoc =
        widget.controller.liveLocationNotifier.value ??
        widget.controller.currentLocation;
    _fromLoc = _toLoc;
    widget.controller.liveLocationNotifier.addListener(_onLiveLocationChanged);
    _knownTerritoryIds = widget.territoriesNotifier.value
        .map((t) => t.id)
        .toSet();
    widget.territoriesNotifier.addListener(_onTerritoriesChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncWeakPulse();
  }

  @override
  void didUpdateWidget(covariant MapViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.territoriesNotifier != widget.territoriesNotifier) {
      oldWidget.territoriesNotifier.removeListener(_onTerritoriesChanged);
      _knownTerritoryIds = widget.territoriesNotifier.value
          .map((t) => t.id)
          .toSet();
      widget.territoriesNotifier.addListener(_onTerritoriesChanged);
      _syncWeakPulse();
    }
  }

  void _onTerritoriesChanged() {
    _syncWeakPulse();
    if (!mounted) return;
    final current = widget.territoriesNotifier.value;
    Territory? newlyClaimed;
    for (final t in current) {
      if (!_knownTerritoryIds.contains(t.id) && t.polygon.isNotEmpty) {
        newlyClaimed = t;
      }
    }
    _knownTerritoryIds = current.map((t) => t.id).toSet();
    if (newlyClaimed != null &&
        !AppMotion.isReducedMotion(context) &&
        !widget.controller.isBatterySaverActive) {
      _claimCenter = MapLayers.computeCentroid(newlyClaimed.polygon);
      _claimSweepController.forward(from: 0.0);
    }
  }

  void _syncWeakPulse() {
    if (!mounted) return;
    final hasWeak = widget.territoriesNotifier.value.any((t) => t.isWeak());
    final shouldAnimate =
        hasWeak &&
        !AppMotion.isReducedMotion(context) &&
        !widget.controller.isBatterySaverActive;
    if (shouldAnimate) {
      if (!_weakPulseController.isAnimating) {
        _weakPulseController.repeat(reverse: true);
      }
    } else if (_weakPulseController.isAnimating) {
      _weakPulseController.stop();
      _weakPulseController.value = 1.0;
    }
  }

  double? _computeHeadingDegrees(List<LatLng> coords) {
    if (coords.length < 2) return null;
    final prev = coords[coords.length - 2];
    final curr = coords.last;
    final dLat = curr.latitude - prev.latitude;
    final dLng =
        (curr.longitude - prev.longitude) *
        math.cos(curr.latitude * math.pi / 180.0);
    if (dLat.abs() < 1e-9 && dLng.abs() < 1e-9) return null;
    final deg = math.atan2(dLng, dLat) * (180.0 / math.pi);
    return (deg + 360.0) % 360.0;
  }

  void _onLiveLocationChanged() {
    if (!mounted) return;
    final next = widget.controller.liveLocationNotifier.value;
    if (next == null) return;
    _fromLoc = _interpolatedLocation ?? next;
    _toLoc = next;
    if (AppMotion.isReducedMotion(context) ||
        widget.controller.isBatterySaverActive) {
      _locTweenController.value = 1.0;
    } else {
      _locTweenController.forward(from: 0.0);
    }
  }

  LatLng? get _interpolatedLocation {
    final a = _fromLoc;
    final b = _toLoc;
    if (b == null) return a;
    if (a == null) return b;
    final t = Curves.easeOutCubic.transform(_locTweenController.value);
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }

  @override
  void dispose() {
    widget.controller.liveLocationNotifier.removeListener(
      _onLiveLocationChanged,
    );
    widget.territoriesNotifier.removeListener(_onTerritoriesChanged);
    _weakPulseController.dispose();
    _claimSweepController.dispose();
    _locTweenController.dispose();
    super.dispose();
  }

  List<List<LatLng>> _exploredPolygons(LatLng fallbackCenter) {
    final bounds = _visibleBounds;
    final double minLat = bounds?.south ?? (fallbackCenter.latitude - 0.015);
    final double maxLat = bounds?.north ?? (fallbackCenter.latitude + 0.015);
    final double minLng = bounds?.west ?? (fallbackCenter.longitude - 0.015);
    final double maxLng = bounds?.east ?? (fallbackCenter.longitude + 0.015);

    return ExplorationService().getExploredCellPolygonsInBounds(
      minLat: minLat,
      maxLat: maxLat,
      minLng: minLng,
      maxLng: maxLng,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final LatLng center =
        widget.controller.currentLocation ?? const LatLng(51.5074, -0.1278);

    return ListenableBuilder(
      listenable: Listenable.merge([
        AppPreferences().mapLayersNotifier,
        ExplorationService().revisionNotifier,
      ]),
      builder: (context, _) {
        final prefs = AppPreferences();
        final bool useLightTiles = isLight || prefs.highContrastMapLayer;
        final exploredPolygons = prefs.showExploredGridLayer
            ? _exploredPolygons(center)
            : const <List<LatLng>>[];

        return RepaintBoundary(
          child: FlutterMap(
            mapController: widget.mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: widget.controller.currentLocation != null
                  ? 17.0
                  : 15.0,
              backgroundColor: palette.bgDeep,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: (tapPos, latLng) {
                final uid = FirebaseService().currentUserId;
                for (final t in widget.territoriesNotifier.value) {
                  if (t.polygon.length >= 3 &&
                      MapLayers.isPointInPolygon(latLng, t.polygon)) {
                    final isMine =
                        !t.id.contains('rival') &&
                        (uid.isEmpty || t.ownerId.isEmpty || t.ownerId == uid);
                    TerritoryDetailSheet.show(
                      context,
                      territory: t,
                      isMine: isMine,
                    );
                    break;
                  }
                }
              },
              onPositionChanged: (MapCamera camera, bool hasGesture) {
                if (hasGesture && widget.controller.isCameraFollowLocked) {
                  widget.controller.setCameraFollow(false);
                }
                final nextBounds = camera.visibleBounds;
                if (_visibleBounds == null ||
                    (_visibleBounds!.center.latitude -
                                nextBounds.center.latitude)
                            .abs() >
                        0.002 ||
                    (_visibleBounds!.center.longitude -
                                nextBounds.center.longitude)
                            .abs() >
                        0.002) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _visibleBounds = nextBounds);
                    }
                  });
                }
              },
            ),
            children: [
              useLightTiles
                  ? MapLayers.buildTileLayer(isLight: true)
                  : ColorFiltered(
                      colorFilter: _obsidianTileFilter,
                      child: MapLayers.buildTileLayer(isLight: false),
                    ),
              const FogOfWarLayer(),
              const CitadelLayer(),
              const LootCrateLayer(),
              if (prefs.showExploredGridLayer && exploredPolygons.isNotEmpty)
                MapLayers.buildExploredGridLayer(
                  exploredPolygons,
                  palette: palette,
                  highContrast: prefs.highContrastMapLayer,
                ),
              if (prefs.showHeatmapLayer && RunLogService().isBoxOpen)
                MapLayers.buildHeatmapLayer(
                  RunLogService()
                      .getAllRuns()
                      .map(
                        (r) => r.samples
                            .map((s) => LatLng(s.lat, s.lng))
                            .toList(growable: false),
                      )
                      .toList(growable: false),
                  palette: palette,
                ),
              if (prefs.showTerritoriesLayer) ...[
                ValueListenableBuilder<List<Territory>>(
                  valueListenable: widget.territoriesNotifier,
                  builder: (context, territories, _) => AnimatedBuilder(
                    animation: _weakPulseAnim,
                    builder: (context, _) => MapLayers.buildPolygonLayer(
                      territories,
                      highlightedTerritoryId:
                          widget.controller.highlightedTerritoryId,
                      currentUserId: FirebaseService().currentUserId,
                      palette: palette,
                      weakPulseFactor: _weakPulseController.isAnimating
                          ? _weakPulseAnim.value
                          : 1.0,
                    ),
                  ),
                ),
                ValueListenableBuilder<List<Territory>>(
                  valueListenable: widget.territoriesNotifier,
                  builder: (context, territories, _) =>
                      MapLayers.buildTerritoryBadgesLayer(
                        territories,
                        palette: palette,
                      ),
                ),
              ],
              ValueListenableBuilder<int>(
                valueListenable: widget.controller.runPathUpdateNotifier,
                builder: (context, _, child) =>
                    ValueListenableBuilder<List<LatLng>?>(
                      valueListenable: TargetLoopService().targetLoopNotifier,
                      builder: (context, targetLoop, _) =>
                          MapLayers.buildPolylineLayer(
                            isRunActive: widget.controller.isRunActive,
                            runCoordinates: widget.controller.runCoordinates,
                            currentEnclosurePath:
                                widget.controller.runCoordinates,
                            suggestedRouteCoordinates: widget
                                .controller
                                .activeSuggestedRoute
                                ?.polyline,
                            targetLoopCoordinates: targetLoop,
                            rivalBreadcrumbs: prefs.showRivalsLayer
                                ? widget.controller.rivalBreadcrumbs
                                : const {},
                            activeRivalRunners: prefs.showRivalsLayer
                                ? widget.controller.activeRivalRunners
                                : const {},
                            closureSnapPoint:
                                widget.controller.nearestClosurePoint,
                            currentLocation: widget.controller.currentLocation,
                            palette: palette,
                          ),
                    ),
              ),
              if (widget.controller.isRunActive)
                ValueListenableBuilder<int>(
                  valueListenable: widget.controller.runPathUpdateNotifier,
                  builder: (context, _, _) =>
                      MapLayers.buildEnclosurePreviewLayer(
                        widget.controller.runCoordinates,
                        palette: palette,
                      ),
                ),
              if (widget.controller.isRunActive)
                ValueListenableBuilder<int>(
                  valueListenable: widget.controller.runPathUpdateNotifier,
                  builder: (context, _, _) => MapLayers.buildTrailArrowMarkers(
                    widget.controller.runCoordinates,
                    palette: palette,
                  ),
                ),
              AnimatedBuilder(
                animation: _claimSweepAnim,
                builder: (context, _) {
                  if (!_claimSweepController.isAnimating ||
                      _claimCenter == null) {
                    return const MarkerLayer(markers: []);
                  }
                  return MapLayers.buildClaimShockwaveLayer(
                    _claimCenter!,
                    _claimSweepAnim.value,
                    palette: palette,
                  );
                },
              ),
              AnimatedBuilder(
                animation: _locTweenController,
                builder: (context, _) => ValueListenableBuilder<LatLng?>(
                  valueListenable: widget.controller.liveLocationNotifier,
                  builder: (context, loc, child) =>
                      ValueListenableBuilder<LatLng?>(
                        valueListenable:
                            widget.controller.ghostLocationNotifier,
                        builder: (context, ghostLoc, _) =>
                            MapLayers.buildMarkerLayer(
                              currentLocation:
                                  _interpolatedLocation ??
                                  loc ??
                                  widget.controller.currentLocation,
                              currentSpeedKmh:
                                  widget.controller.currentSpeedKmh,
                              headingDegrees: _computeHeadingDegrees(
                                widget.controller.runCoordinates,
                              ),
                              activeRivalRunners: prefs.showRivalsLayer
                                  ? widget.controller.activeRivalRunners
                                  : const {},
                              ghostLocation: ghostLoc,
                              closureSnapPoint: widget.controller.isRunActive
                                  ? widget.controller.nearestClosurePoint
                                  : null,
                              isBatterySaverActive:
                                  widget.controller.isBatterySaverActive,
                              isReducedMotion:
                                  MediaQuery.maybeOf(context)
                                      ?.disableAnimations ??
                                  false,
                              palette: palette,
                            ),
                      ),
                ),
              ),
              ValueListenableBuilder<LatLng?>(
                valueListenable: widget.controller.liveLocationNotifier,
                builder: (context, loc, _) =>
                    ValueListenableBuilder<DetourDrop?>(
                      valueListenable: DetourDropService().activeDropNotifier,
                      builder: (context, drop, _) {
                        if (widget.controller.isRunActive && loc != null) {
                          if (drop == null &&
                              widget.controller.runCoordinates.length >= 2) {
                            final heading =
                                _computeHeadingDegrees(
                                  widget.controller.runCoordinates,
                                ) ??
                                0.0;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted &&
                                  DetourDropService().activeDrop == null) {
                                DetourDropService().spawnAhead(
                                  loc,
                                  headingDegrees: heading,
                                );
                              }
                            });
                          } else if (drop != null) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) {
                                DetourDropService().checkProximityAndCollect(
                                  loc,
                                );
                              }
                            });
                          }
                        }
                        return widget.controller.isRunActive
                            ? MapLayers.buildDetourDropLayer(
                                drop,
                                palette: palette,
                              )
                            : const MarkerLayer(markers: []);
                      },
                    ),
              ),
              ValueListenableBuilder<LatLng?>(
                valueListenable: widget.controller.liveLocationNotifier,
                builder: (context, loc, _) =>
                    ValueListenableBuilder<DetourDrop?>(
                      valueListenable: DetourDropService().activeDropNotifier,
                      builder: (context, drop, _) {
                        if (widget.controller.isRunActive && loc != null) {
                          if (drop == null &&
                              widget.controller.runCoordinates.length >= 2) {
                            final heading =
                                _computeHeadingDegrees(
                                  widget.controller.runCoordinates,
                                ) ??
                                0.0;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted &&
                                  DetourDropService().activeDrop == null) {
                                DetourDropService().spawnAhead(
                                  loc,
                                  headingDegrees: heading,
                                );
                              }
                            });
                          } else if (drop != null) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) {
                                DetourDropService().checkProximityAndCollect(
                                  loc,
                                );
                              }
                            });
                          }
                        }
                        return widget.controller.isRunActive
                            ? MapLayers.buildDetourDropLayer(
                                drop,
                                palette: palette,
                              )
                            : const MarkerLayer(markers: []);
                      },
                    ),
              ),
              ValueListenableBuilder<LatLng?>(
                valueListenable: widget.controller.liveLocationNotifier,
                builder: (context, loc, _) => DroneCompanionMarker(
                  runnerPosition: loc ?? widget.controller.currentLocation,
                ),
              ),
              if (AppConstants.tileAttribution.isNotEmpty)
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      AppConstants.tileAttribution,
                      prependCopyright: false,
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
