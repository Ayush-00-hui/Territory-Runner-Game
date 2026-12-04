import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/path_decimator.dart';
import '../../../ui/ui.dart';

class ShareCardMapPainter extends CustomPainter {
  final List<LatLng> points;
  final Color accentColor;
  final double progress;
  final bool closeLoop;
  final bool colorByPace;

  ShareCardMapPainter({
    required this.points,
    required this.accentColor,
    this.progress = 1.0,
    this.closeLoop = true,
    this.colorByPace = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final clampedProgress = progress.clamp(0.0, 1.0);
    _drawRadarBackdrop(canvas, size);

    if (points.isEmpty) {
      _drawDemoLoop(canvas, size, clampedProgress);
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

    const double padding = 18.0;
    final double usableW = math.max(1.0, size.width - 2 * padding);
    final double usableH = math.max(1.0, size.height - 2 * padding);

    // Preserve aspect ratio cleanly inside the canvas box
    final double scale = math.min(usableW / lngSpan, usableH / latSpan);
    final double drawnW = lngSpan * scale;
    final double drawnH = latSpan * scale;
    final double offsetX = (size.width - drawnW) / 2.0;
    final double offsetY = (size.height - drawnH) / 2.0;

    final screenOffsets = <Offset>[];
    for (final p in points) {
      final double x = offsetX + (p.longitude - minLng) * scale;
      final double y = offsetY + (maxLat - p.latitude) * scale;
      screenOffsets.add(Offset(x, y));
    }

    final path = PathDecimator.buildDecimatedPath(
      screenOffsets,
      minDistanceDp: 2.0,
      close: closeLoop && screenOffsets.length >= 3,
    );

    final bounds = path.getBounds();

    // Progressive fill fade-in as the loop closes
    if (closeLoop && screenOffsets.length >= 3 && clampedProgress > 0.15) {
      final fillAlpha = ((clampedProgress - 0.15) / 0.85).clamp(0.0, 1.0);
      final fillRect = bounds.isEmpty ? Offset.zero & size : bounds;
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.34 * fillAlpha),
            accentColor.withValues(alpha: 0.08 * fillAlpha),
          ],
        ).createShader(fillRect)
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);

      // Crisp inner halo stroke
      final innerStroke = Paint()
        ..color = accentColor.withValues(alpha: 0.25 * fillAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, innerStroke);
    }

    // Animated route trace using PathMetrics
    final animatedPath = Path();
    Offset? tipOffset;
    if (clampedProgress >= 0.999) {
      animatedPath.addPath(path, Offset.zero);
    } else if (clampedProgress > 0.0) {
      for (final metric in path.computeMetrics()) {
        final len = metric.length * clampedProgress;
        if (len > 0) {
          animatedPath.addPath(metric.extractPath(0, len), Offset.zero);
          tipOffset = metric.getTangentForOffset(len)?.position;
        }
      }
    }

    if (colorByPace && screenOffsets.length >= 6 && clampedProgress >= 0.999) {
      _drawPaceColoredSegments(canvas, screenOffsets);
    } else {
      final strokePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(animatedPath, strokePaint);
    }

    // Origin beacon
    if (screenOffsets.isNotEmpty) {
      final origin = screenOffsets.first;
      canvas.drawCircle(
        origin,
        6.0,
        Paint()..color = accentColor.withValues(alpha: 0.22),
      );
      canvas.drawCircle(origin, 4.2, Paint()..color = AppColors.bgDeep);
      canvas.drawCircle(origin, 2.8, Paint()..color = accentColor);
    }

    // Active runner beacon dot during draw-in animation
    if (tipOffset != null && clampedProgress > 0.0 && clampedProgress < 0.999) {
      canvas.drawCircle(
        tipOffset,
        8.5,
        Paint()..color = accentColor.withValues(alpha: 0.25),
      );
      canvas.drawCircle(tipOffset, 4.5, Paint()..color = accentColor);
      canvas.drawCircle(tipOffset, 2.0, Paint()..color = AppColors.textPrimary);
    }
  }

  void _drawPaceColoredSegments(Canvas canvas, List<Offset> screenOffsets) {
    final segLengths = <double>[];
    for (int i = 0; i < screenOffsets.length - 1; i++) {
      segLengths.add((screenOffsets[i + 1] - screenOffsets[i]).distance);
    }
    final sorted = List<double>.from(segLengths)..sort();
    final median = sorted[sorted.length ~/ 2].clamp(0.5, double.infinity);

    for (int i = 0; i < screenOffsets.length - 1; i++) {
      final ratio = segLengths[i] / median;
      final Color segColor;
      if (ratio >= 1.35) {
        segColor = AppColors.gold;
      } else if (ratio <= 0.65) {
        segColor = AppColors.info;
      } else {
        segColor = accentColor;
      }
      canvas.drawLine(
        screenOffsets[i],
        screenOffsets[i + 1],
        Paint()
          ..color = segColor
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawRadarBackdrop(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.44;

    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in const [0.35, 0.68, 1.0]) {
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    // Crosshairs
    final crossPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.06)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      crossPaint,
    );

    // Corner tactical framing brackets
    final bracketPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.square;
    const double m = 8.0;
    const double arm = 14.0;
    // Top-left
    canvas.drawLine(const Offset(m, m), const Offset(m + arm, m), bracketPaint);
    canvas.drawLine(const Offset(m, m), const Offset(m, m + arm), bracketPaint);
    // Top-right
    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m - arm, m),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m, m + arm),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m + arm, size.height - m),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m, size.height - m - arm),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m - arm, size.height - m),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m, size.height - m - arm),
      bracketPaint,
    );
  }

  void _drawDemoLoop(Canvas canvas, Size size, double clampedProgress) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.34;

    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));

    if (clampedProgress > 0.15) {
      final fillPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            accentColor.withValues(alpha: 0.28 * clampedProgress),
            accentColor.withValues(alpha: 0.06 * clampedProgress),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r))
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);
    }

    final animatedPath = Path();
    for (final metric in path.computeMetrics()) {
      animatedPath.addPath(
        metric.extractPath(0, metric.length * clampedProgress),
        Offset.zero,
      );
    }

    final strokePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawPath(animatedPath, strokePaint);
    canvas.drawCircle(
      Offset(cx + r, cy),
      4.0,
      Paint()..color = AppColors.textPrimary,
    );
  }

  @override
  bool shouldRepaint(covariant ShareCardMapPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.progress != progress ||
        oldDelegate.closeLoop != closeLoop;
  }
}

class CartographicGridPainter extends CustomPainter {
  final Color gridColor;

  CartographicGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    const double step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CartographicGridPainter oldDelegate) => false;
}
