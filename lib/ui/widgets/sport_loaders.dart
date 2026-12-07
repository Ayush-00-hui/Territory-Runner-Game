import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Minimal matte basketball circular loading indicator (zero glow).
class BasketballSpinner extends StatefulWidget {
  final double size;
  final Color? color;

  const BasketballSpinner({super.key, this.size = 28.0, this.color});

  @override
  State<BasketballSpinner> createState() => _BasketballSpinnerState();
}

class _BasketballSpinnerState extends State<BasketballSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReducedMotion(context)) {
      if (_controller.isAnimating) _controller.stop();
    } else {
      if (!_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ballColor = widget.color ?? palette.accent;
    final reduced = AppMotion.isReducedMotion(context);

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: reduced
            ? CustomPaint(
                size: Size.square(widget.size),
                painter: _BasketballPainter(
                  fillColor: ballColor,
                  seamColor: palette.bgDeep,
                ),
              )
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final angle = _controller.value * 2 * math.pi;
                  final orbitOffset = Offset(
                    math.cos(angle) * 2.0,
                    math.sin(angle) * 2.0,
                  );
                  return Transform.translate(
                    offset: orbitOffset,
                    child: Transform.rotate(
                      angle: angle,
                      child: CustomPaint(
                        size: Size.square(widget.size),
                        painter: _BasketballPainter(
                          fillColor: ballColor,
                          seamColor: palette.bgDeep,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _BasketballPainter extends CustomPainter {
  final Color fillColor;
  final Color seamColor;

  const _BasketballPainter({required this.fillColor, required this.seamColor});

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2 - 1.5;
    final c = Offset(size.width / 2, size.height / 2);

    canvas.drawCircle(c, r, Paint()..color = fillColor);

    final seamPaint = Paint()
      ..color = seamColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (r * 0.13).clamp(1.1, 2.0)
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(c, r, seamPaint);
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), seamPaint);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), seamPaint);

    final leftArc = Rect.fromCircle(
      center: Offset(c.dx - r * 0.95, c.dy),
      radius: r * 0.72,
    );
    canvas.drawArc(leftArc, -math.pi * 0.38, math.pi * 0.76, false, seamPaint);

    final rightArc = Rect.fromCircle(
      center: Offset(c.dx + r * 0.95, c.dy),
      radius: r * 0.72,
    );
    canvas.drawArc(rightArc, math.pi * 0.62, math.pi * 0.76, false, seamPaint);
  }

  @override
  bool shouldRepaint(covariant _BasketballPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.seamColor != seamColor;
}

/// Minimal linear progress bar featuring a custom running shoe striding forward.
/// When [value] is null, runs as an indeterminate forward-gliding shoe loader.
class RunningShoeProgressBar extends StatefulWidget {
  final double? value;
  final double height;
  final Color? color;
  final Color? backgroundColor;

  const RunningShoeProgressBar({
    super.key,
    this.value,
    this.height = 6.0,
    this.color,
    this.backgroundColor,
  });

  @override
  State<RunningShoeProgressBar> createState() => _RunningShoeProgressBarState();
}

class _RunningShoeProgressBarState extends State<RunningShoeProgressBar>
    with SingleTickerProviderStateMixin {
  AnimationController? _indeterminateController;

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant RunningShoeProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value == null) != (widget.value == null)) {
      _syncController();
    }
  }

  void _syncController() {
    if (widget.value == null) {
      _indeterminateController ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1250),
      )..repeat();
    } else {
      _indeterminateController?.dispose();
      _indeterminateController = null;
    }
  }

  @override
  void dispose() {
    _indeterminateController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeColor = widget.color ?? palette.accent;
    final trackColor = widget.backgroundColor ?? palette.surface2;
    final shoeSize = (widget.height * 2.4).clamp(14.0, 20.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 160.0;

        if (widget.value != null) {
          final clamped = widget.value!.clamp(0.0, 1.0);
          final fillWidth = totalWidth * clamped;
          final shoeLeft = (fillWidth - shoeSize * 0.65).clamp(
            0.0,
            math.max(0.0, totalWidth - shoeSize),
          );

          return SizedBox(
            height: shoeSize,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                ClipRRect(
                  borderRadius: AppRadius.brFull,
                  child: Container(
                    height: widget.height,
                    width: totalWidth,
                    color: trackColor,
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      height: widget.height,
                      width: fillWidth,
                      color: activeColor,
                    ),
                  ),
                ),
                Positioned(
                  left: shoeLeft.toDouble(),
                  child: CustomPaint(
                    size: Size(shoeSize, shoeSize * 0.7),
                    painter: _RunningShoePainter(
                      shoeColor: activeColor,
                      soleColor: palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final ctrl = _indeterminateController;
        if (ctrl == null) return const SizedBox.shrink();

        return AnimatedBuilder(
          animation: ctrl,
          builder: (context, _) {
            final t = AppMotion.isReducedMotion(context) ? 0.5 : ctrl.value;
            final shoeLeft = (totalWidth - shoeSize) * t;
            final bobY = math.sin(t * math.pi * 6) * 1.2;

            return SizedBox(
              height: shoeSize,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.brFull,
                    child: Container(
                      height: widget.height,
                      width: totalWidth,
                      color: trackColor,
                    ),
                  ),
                  Positioned(
                    left: math.max(0.0, shoeLeft - 18.0),
                    child: Container(
                      width: 24,
                      height: widget.height,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.brFull,
                        color: activeColor.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  Positioned(
                    left: shoeLeft,
                    child: Transform.translate(
                      offset: Offset(0, bobY),
                      child: CustomPaint(
                        size: Size(shoeSize, shoeSize * 0.7),
                        painter: _RunningShoePainter(
                          shoeColor: activeColor,
                          soleColor: palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _RunningShoePainter extends CustomPainter {
  final Color shoeColor;
  final Color soleColor;

  const _RunningShoePainter({required this.shoeColor, required this.soleColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final upper = Path()
      ..moveTo(w * 0.10, h * 0.72)
      ..lineTo(w * 0.16, h * 0.25)
      ..quadraticBezierTo(w * 0.34, h * 0.42, w * 0.52, h * 0.22)
      ..quadraticBezierTo(w * 0.76, h * 0.40, w * 0.94, h * 0.62)
      ..lineTo(w * 0.94, h * 0.75)
      ..close();

    canvas.drawPath(upper, Paint()..color = shoeColor);

    final sole = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.72, w * 0.88, h * 0.20),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(sole, Paint()..color = soleColor);
  }

  @override
  bool shouldRepaint(covariant _RunningShoePainter oldDelegate) =>
      oldDelegate.shoeColor != shoeColor || oldDelegate.soleColor != soleColor;
}
