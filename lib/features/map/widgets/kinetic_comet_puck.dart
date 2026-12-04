import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';

/// Animated runner puck with hovering stride motion, velocity-reactive radar arc,
/// and a sleek directional arrow that follows/leads the runner's heading.
class KineticCometPuck extends StatefulWidget {
  final double currentSpeedKmh;
  final double? headingDegrees;
  final bool isBatterySaverActive;
  final bool isReducedMotion;

  const KineticCometPuck({
    super.key,
    required this.currentSpeedKmh,
    this.headingDegrees,
    this.isBatterySaverActive = false,
    this.isReducedMotion = false,
  });

  @override
  State<KineticCometPuck> createState() => _KineticCometPuckState();
}

class _KineticCometPuckState extends State<KineticCometPuck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (!widget.isBatterySaverActive && !widget.isReducedMotion) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(KineticCometPuck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isBatterySaverActive || widget.isReducedMotion) {
      if (_pulseController.isAnimating) _pulseController.stop();
    } else {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final Color paceColor;
    if (widget.currentSpeedKmh > 14.0) {
      paceColor = palette.accent;
    } else if (widget.currentSpeedKmh > 6.0) {
      paceColor = palette.info;
    } else {
      paceColor = palette.gold;
    }

    final heading = widget.headingDegrees ?? 0.0;
    final headingRad = heading * (math.pi / 180.0);
    final staticMode = widget.isBatterySaverActive || widget.isReducedMotion;
    final isMoving = widget.currentSpeedKmh > 0.8;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) {
          final t = staticMode ? 0.0 : _pulseController.value;
          final wave = math.sin(t * 2 * math.pi);
          final haloScale = staticMode
              ? 1.0
              : 1.0 + (0.14 * (0.5 + 0.5 * wave));
          final strideBobY = (staticMode || !isMoving) ? 0.0 : wave * 2.2;
          final trailShift = staticMode ? 0.0 : (0.5 + 0.5 * wave) * 2.5;

          return SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Expanding velocity-reactive halo
                Container(
                  width: 44.0 * haloScale,
                  height: 44.0 * haloScale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: paceColor.withValues(alpha: 0.14),
                  ),
                ),

                // Rotating radar sweep arc around the runner
                Transform.rotate(
                  angle: staticMode ? 0.0 : t * 2 * math.pi,
                  child: CustomPaint(
                    size: const Size(42, 42),
                    painter: _RadarArcPainter(color: paceColor),
                  ),
                ),

                // Trailing/following directional arrow behind & leading the runner
                Transform.rotate(
                  angle: headingRad,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Trailing slipstream arrow following behind the runner
                      Positioned(
                        bottom: 1.0 + trailShift,
                        child: Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 16,
                          color: paceColor.withValues(alpha: 0.85),
                        ),
                      ),
                      // Leading directional pointer arrow ahead of the runner
                      Positioned(
                        top: 1.0,
                        child: Icon(
                          Icons.navigation_rounded,
                          size: 13,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Hovering / striding runner badge
                Transform.translate(
                  offset: Offset(0, strideBobY),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.surface,
                      border: Border.all(color: paceColor, width: 2.0),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.directions_run_rounded,
                        size: 14,
                        color: paceColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RadarArcPainter extends CustomPainter {
  final Color color;

  const _RadarArcPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect.deflate(2), -math.pi / 3, math.pi / 2, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RadarArcPainter oldDelegate) =>
      oldDelegate.color != color;
}
