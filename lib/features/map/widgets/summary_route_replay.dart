import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/path_decimator.dart';
import '../../../services/app_preferences.dart';
import '../../../ui/ui.dart';
import '../../profile/widgets/calorie_factors_sheet.dart';

/// Interactive skippable route replay card with territory art and loop scrubber for SummarySheet.
class SummaryRouteReplay extends StatefulWidget {
  final List<LatLng> routePoints;
  final double effectiveArea;
  final int calories;
  final String? calorieRange;
  final AnimationController replayController;
  final ValueNotifier<LatLng?>? scrubNotifier;

  const SummaryRouteReplay({
    super.key,
    required this.routePoints,
    required this.effectiveArea,
    required this.calories,
    this.calorieRange,
    required this.replayController,
    this.scrubNotifier,
  });

  @override
  State<SummaryRouteReplay> createState() => _SummaryRouteReplayState();
}

class _SummaryRouteReplayState extends State<SummaryRouteReplay> {
  double _scrubFraction = 0.0;
  bool _isScrubbing = false;

  String _formatArea(double area) {
    if (area >= 10000) {
      return '${(area / 1000000.0).toStringAsFixed(2)} km²';
    }
    return '${area.toStringAsFixed(0)} m²';
  }

  void _updateScrub(double fraction) {
    if (widget.routePoints.length < 2 || widget.scrubNotifier == null) return;
    final clamped = fraction.clamp(0.0, 1.0);
    final int idx = (clamped * (widget.routePoints.length - 1)).round().clamp(
      0,
      widget.routePoints.length - 1,
    );
    final nextPoint = widget.routePoints[idx];
    if (widget.scrubNotifier!.value != nextPoint) {
      HapticFeedback.selectionClick();
      widget.scrubNotifier!.value = nextPoint;
    }
    setState(() {
      _scrubFraction = clamped;
      _isScrubbing = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isReducedMotion = AppMotion.shouldReduceMotion(context);
    final bool canScrub =
        widget.routePoints.length >= 2 && widget.scrubNotifier != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Territory map art showing your completed run loop. Tap to skip or replay.',
          button: true,
          child: GestureDetector(
            onTap: () {
              if (_isScrubbing && widget.scrubNotifier != null) {
                widget.scrubNotifier!.value = null;
                setState(() => _isScrubbing = false);
              }
              if (widget.replayController.value < 1.0) {
                widget.replayController.animateTo(
                  1.0,
                  duration: AppMotion.fast,
                );
              } else {
                widget.replayController.forward(from: 0.0);
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.bgDeep,
                borderRadius: AppSpacing.br16,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: widget.scrubNotifier != null
                          ? Listenable.merge([
                              widget.replayController,
                              widget.scrubNotifier!,
                            ])
                          : widget.replayController,
                      builder: (context, _) {
                        final replayProgress = isReducedMotion
                            ? 1.0
                            : widget.replayController.value;
                        return CustomPaint(
                          painter: VictoryMapPainter(
                            points: widget.routePoints,
                            routeProgress: replayProgress,
                            scrubPoint: widget.scrubNotifier?.value,
                          ),
                        );
                      },
                    ),
                  ),
                  // Territory stats tag
                  Positioned(
                    bottom: 8,
                    left: 10,
                    right: 10,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: GestureDetector(
                        onTap: () => CalorieFactorsSheet.show(context: context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgDeep.withValues(alpha: 0.85),
                            borderRadius: AppSpacing.br8,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'Claimed: ${_formatArea(widget.effectiveArea)} • ${widget.calorieRange ?? AppPreferences().formatCalories(widget.calories)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.label.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s4),
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 11,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Skippable route replay indicator
                  Positioned(
                    top: 8,
                    right: 10,
                    child: AnimatedBuilder(
                      animation: widget.replayController,
                      builder: (context, _) {
                        final isDone = widget.replayController.value >= 1.0;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgDeep.withValues(alpha: 0.8),
                            borderRadius: AppSpacing.br8,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone
                                    ? Icons.replay_rounded
                                    : Icons.fast_forward_rounded,
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                isDone ? 'Replay' : 'Tap to skip',
                                style: AppText.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (canScrub) ...[
          const SizedBox(height: AppSpacing.s8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s10,
              vertical: AppSpacing.s4,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppRadius.br12,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timeline_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.s6),
                Text(
                  'Scrub',
                  style: AppText.micro.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2.5,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                      activeTrackColor: AppColors.accent,
                      inactiveTrackColor: AppColors.borderSubtle,
                      thumbColor: AppColors.accent,
                    ),
                    child: Slider(
                      value: _isScrubbing ? _scrubFraction : 0.0,
                      onChanged: _updateScrub,
                    ),
                  ),
                ),
                Text(
                  '${(_isScrubbing ? (_scrubFraction * 100).round() : 100)}%',
                  style: AppText.micro.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class VictoryMapPainter extends CustomPainter {
  final List<LatLng> points;
  final double routeProgress;
  final LatLng? scrubPoint;

  VictoryMapPainter({
    required this.points,
    this.routeProgress = 1.0,
    this.scrubPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      _drawFallbackTerritory(canvas, size);
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    final double latSpan = math.max(maxLat - minLat, 0.0001);
    final double lngSpan = math.max(maxLng - minLng, 0.0001);

    const double padding = 12.0;
    final double usableW = size.width - 2 * padding;
    final double usableH = size.height - 2 * padding;

    final rawCanvasPoints = <Offset>[];
    for (final p in points) {
      final double x = padding + ((p.longitude - minLng) / lngSpan) * usableW;
      final double y =
          padding + (1.0 - ((p.latitude - minLat) / latSpan)) * usableH;
      rawCanvasPoints.add(Offset(x, y));
    }

    final canvasPoints = PathDecimator.decimateScreenOffsets(
      rawCanvasPoints,
      minDistanceDp: 2.0,
    );

    final clampedProgress = routeProgress.clamp(0.0, 1.0);
    final visibleCount = math.max(
      1,
      (canvasPoints.length * clampedProgress).ceil(),
    );

    if (clampedProgress >= 1.0 && canvasPoints.length >= 3) {
      final fillPath = Path();
      fillPath.moveTo(canvasPoints.first.dx, canvasPoints.first.dy);
      for (int i = 1; i < canvasPoints.length; i++) {
        fillPath.lineTo(canvasPoints[i].dx, canvasPoints[i].dy);
      }
      fillPath.close();

      final fillPaint = Paint()
        ..color = AppColors.territoryMineFill
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);
    }

    final strokePath = Path();
    strokePath.moveTo(canvasPoints.first.dx, canvasPoints.first.dy);
    for (int i = 1; i < visibleCount; i++) {
      strokePath.lineTo(canvasPoints[i].dx, canvasPoints[i].dy);
    }
    if (clampedProgress >= 1.0) {
      strokePath.close();
    }

    final strokePaint = Paint()
      ..color = AppColors.territoryMineBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(strokePath, strokePaint);

    if (clampedProgress < 1.0 && visibleCount > 0) {
      final tip = canvasPoints[visibleCount - 1];
      final dotPaint = Paint()..color = AppColors.accent;
      canvas.drawCircle(tip, 4.0, dotPaint);
    }

    if (scrubPoint != null) {
      final double sx =
          padding + ((scrubPoint!.longitude - minLng) / lngSpan) * usableW;
      final double sy =
          padding +
          (1.0 - ((scrubPoint!.latitude - minLat) / latSpan)) * usableH;
      final scrubOffset = Offset(sx, sy);

      final markerFill = Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.fill;
      final markerRing = Paint()
        ..color = AppColors.bgDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(scrubOffset, 6.0, markerFill);
      canvas.drawCircle(scrubOffset, 6.0, markerRing);
    }
  }

  void _drawFallbackTerritory(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.32;

    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    final fillPaint = Paint()
      ..color = AppColors.territoryMineFill
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = AppColors.territoryMineBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant VictoryMapPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.routeProgress != routeProgress ||
        oldDelegate.scrubPoint != scrubPoint;
  }
}
