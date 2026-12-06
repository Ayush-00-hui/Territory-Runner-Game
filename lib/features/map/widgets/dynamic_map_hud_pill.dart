import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../models/territory.dart';
import '../../../services/firebase_service.dart';
import '../../../services/turf_surge_service.dart';
import '../../../ui/ui.dart';
import '../controllers/map_run_controller.dart';
import '../services/border_breach_service.dart';
import '../services/loop_forecast_service.dart';
import '../services/target_loop_service.dart';
import '../services/turn_guidance_service.dart';
import 'map_hud_pills.dart';

/// Unified adaptive Dynamic-Island-style map HUD pill that surfaces the single
/// highest-priority status (Border Breach -> Turn Cue -> Loop Forecast -> Target/Surge).
class DynamicMapHudPill extends StatelessWidget {
  final MapRunController controller;
  final ValueNotifier<List<Territory>> territoriesNotifier;

  const DynamicMapHudPill({
    super.key,
    required this.controller,
    required this.territoriesNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.runPathUpdateNotifier,
        controller.liveLocationNotifier,
        TargetLoopService().targetLoopNotifier,
        territoriesNotifier,
      ]),
      builder: (context, _) {
        final loc =
            controller.liveLocationNotifier.value ?? controller.currentLocation;
        final targetLoop = TargetLoopService().targetLoopNotifier.value;

        Widget pillContent = const SizedBox.shrink();

        if (controller.isRunActive) {
          final breach = BorderBreachService.detectBreach(
            currentLocation: loc,
            territories: territoriesNotifier.value,
            currentUserId: FirebaseService().currentUserId,
          );
          final turn = TurnGuidanceService.computeNextTurn(
            currentLocation: loc,
            route: controller.activeSuggestedRoute?.polyline ?? targetLoop,
          );
          final forecast = LoopForecastService.computeForecast(
            runCoordinates: controller.runCoordinates,
            closureTarget: controller.nearestClosurePoint,
            currentSpeedKmh: controller.currentSpeedKmh,
          );

          if (breach != null) {
            final stealArea = TerritoryAreaLabel.formatAreaSqMeters(
              breach.stealableAreaSqMeters,
            );
            pillContent = _AdaptivePill(
              key: const ValueKey('breach'),
              icon: Icons.warning_amber_rounded,
              text: 'Border Breached · Close to steal $stealArea',
              accent: palette.rival,
            );
          } else if (turn != null) {
            pillContent = _AdaptivePill(
              key: const ValueKey('turn'),
              icon: turn.isLeft
                  ? Icons.turn_left_rounded
                  : (turn.isRight
                        ? Icons.turn_right_rounded
                        : Icons.straight_rounded),
              text: turn.instruction,
              accent: palette.accent,
            );
          } else if (forecast != null && forecast.isMeaningful) {
            final area = TerritoryAreaLabel.formatAreaSqMeters(
              forecast.projectedAreaSqMeters,
            );
            final distM = forecast.returnDistanceMeters.round();
            pillContent = _AdaptivePill(
              key: const ValueKey('forecast'),
              icon: Icons.radar_rounded,
              text: 'Close now: +$area · ${distM}m back',
              accent: palette.accent,
            );
          }
        } else {
          final surgeActive = TurfSurgeService().isSurgeActive();
          pillContent = Column(
            key: const ValueKey('idle'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (targetLoop != null && targetLoop.length >= 3)
                const TargetLoopPill()
              else if (surgeActive)
                const TurfSurgePill(),
              const QuickLayerToggleStrip(),
            ],
          );
        }

        return AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.fast),
          child: pillContent,
        );
      },
    );
  }
}

class _AdaptivePill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accent;

  const _AdaptivePill({
    super.key,
    required this.icon,
    required this.text,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s6,
          ),
          decoration: BoxDecoration(
            color: palette.surface2.withValues(alpha: 0.94),
            borderRadius: AppRadius.brFull,
            border: Border.all(color: accent.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: AppSpacing.s6),
              Flexible(
                child: Text(
                  text,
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
  }
}
