import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../services/app_preferences.dart';
import '../../../services/turf_surge_service.dart';
import '../../../ui/ui.dart';
import '../controllers/map_run_controller.dart';
import '../services/loop_forecast_service.dart';
import '../services/target_loop_service.dart';

/// Floating pill showing the active target loop outline with a quick dismiss button.
class TargetLoopPill extends StatelessWidget {
  const TargetLoopPill({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ValueListenableBuilder<List<LatLng>?>(
      valueListenable: TargetLoopService().targetLoopNotifier,
      builder: (context, loop, _) {
        if (loop == null || loop.length < 3) {
          return const SizedBox.shrink();
        }
        final areaName = TargetLoopService().targetAreaName ?? 'Target loop';
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s10,
                    vertical: AppSpacing.s6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface2.withValues(alpha: 0.92),
                    borderRadius: AppRadius.brFull,
                    border: Border.all(
                      color: palette.gold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.route_rounded, size: 14, color: palette.gold),
                      const SizedBox(width: AppSpacing.s6),
                      Flexible(
                        child: Text(
                          'Target: $areaName',
                          style: AppText.caption.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s6),
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          TargetLoopService().clear();
                        },
                        borderRadius: AppRadius.brFull,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact floating chip strip on the map for quick layer visibility toggles.
class QuickLayerToggleStrip extends StatelessWidget {
  const QuickLayerToggleStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final prefs = AppPreferences();

    return ListenableBuilder(
      listenable: prefs.mapLayersNotifier,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LayerChip(
                    label: 'Territories',
                    active: prefs.showTerritoriesLayer,
                    activeColor: palette.accent,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      prefs.setMapLayerVisibility(
                        showTerritories: !prefs.showTerritoriesLayer,
                      );
                    },
                  ),
                  const SizedBox(width: AppSpacing.s6),
                  _LayerChip(
                    label: 'Rivals',
                    active: prefs.showRivalsLayer,
                    activeColor: palette.rival,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      prefs.setMapLayerVisibility(
                        showRivals: !prefs.showRivalsLayer,
                      );
                    },
                  ),
                  const SizedBox(width: AppSpacing.s6),
                  _LayerChip(
                    label: 'Explored',
                    active: prefs.showExploredGridLayer,
                    activeColor: palette.gold,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      prefs.setMapLayerVisibility(
                        showExploredGrid: !prefs.showExploredGridLayer,
                      );
                    },
                  ),
                  const SizedBox(width: AppSpacing.s6),
                  _LayerChip(
                    label: 'Heatmap',
                    active: prefs.showHeatmapLayer,
                    activeColor: palette.info,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      prefs.setMapLayerVisibility(
                        showHeatmap: !prefs.showHeatmapLayer,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _LayerChip({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s10,
          vertical: AppSpacing.s4,
        ),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : palette.surface2.withValues(alpha: 0.88),
          borderRadius: AppRadius.brFull,
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.55)
                : palette.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? activeColor : palette.textMuted,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            Text(
              label,
              style: AppText.micro.copyWith(
                color: active ? palette.textPrimary : palette.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating pill shown on the Map when a 2x Turf Surge bonus window is active.
class TurfSurgePill extends StatelessWidget {
  const TurfSurgePill({super.key});

  @override
  Widget build(BuildContext context) {
    final service = TurfSurgeService();
    if (!service.isSurgeActive()) return const SizedBox.shrink();

    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s10,
            vertical: AppSpacing.s4,
          ),
          decoration: BoxDecoration(
            color: palette.gold.withValues(alpha: 0.16),
            borderRadius: AppRadius.brFull,
            border: Border.all(color: palette.gold.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flash_on_rounded, size: 14, color: palette.gold),
              const SizedBox(width: AppSpacing.s4),
              Text(
                service.statusLabel(),
                style: AppText.micro.copyWith(
                  color: palette.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live forecast pill during an active run showing projected loop area if closed now.
class LoopForecastPill extends StatelessWidget {
  final MapRunController controller;

  const LoopForecastPill({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    if (!controller.isRunActive) return const SizedBox.shrink();
    final palette = context.palette;

    return ValueListenableBuilder<int>(
      valueListenable: controller.runPathUpdateNotifier,
      builder: (context, _, _) {
        final forecast = LoopForecastService.computeForecast(
          runCoordinates: controller.runCoordinates,
          closureTarget: controller.nearestClosurePoint,
          currentSpeedKmh: controller.currentSpeedKmh,
        );
        if (forecast == null || !forecast.isMeaningful) {
          return const SizedBox.shrink();
        }
        final area = TerritoryAreaLabel.formatAreaSqMeters(
          forecast.projectedAreaSqMeters,
        );
        final distM = forecast.returnDistanceMeters.round();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s10,
                vertical: AppSpacing.s4,
              ),
              decoration: BoxDecoration(
                color: palette.surface2.withValues(alpha: 0.92),
                borderRadius: AppRadius.brFull,
                border: Border.all(
                  color: palette.accent.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.radar_rounded, size: 14, color: palette.accent),
                  const SizedBox(width: AppSpacing.s6),
                  Flexible(
                    child: Text(
                      'Close now: +$area · ${distM}m back',
                      style: AppText.micro.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
