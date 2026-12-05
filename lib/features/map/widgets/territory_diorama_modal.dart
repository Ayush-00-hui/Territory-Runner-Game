import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/territory_area_label.dart';
import '../../../ui/ui.dart';

/// Interactive 3D isometric territory diorama modal with touch-drag tilt/yaw,
/// extruded 3D slab walls, and an animated perimeter trace beam.
class TerritoryDioramaModal extends StatefulWidget {
  final List<LatLng> polygon;
  final double areaSqMeters;
  final String title;

  const TerritoryDioramaModal({
    super.key,
    required this.polygon,
    required this.areaSqMeters,
    required this.title,
  });

  static Future<void> show(
    BuildContext context, {
    required List<LatLng> polygon,
    required double areaSqMeters,
    required String title,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TerritoryDioramaModal(
        polygon: polygon,
        areaSqMeters: areaSqMeters,
        title: title,
      ),
    );
  }

  @override
  State<TerritoryDioramaModal> createState() => _TerritoryDioramaModalState();
}

class _TerritoryDioramaModalState extends State<TerritoryDioramaModal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _traceController;
  double _yaw = -0.35;
  double _pitch = 0.58;

  @override
  void initState() {
    super.initState();
    _traceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _traceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final areaLabel = TerritoryAreaLabel.formatAreaSqMeters(
      widget.areaSqMeters,
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: palette.bgDeep,
            borderRadius: AppRadius.br16,
            border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.view_in_ar_rounded, size: 18, color: palette.gold),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppText.titleSmall.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: palette.textSecondary,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              Text(
                'Drag to rotate 3D diorama · $areaLabel',
                style: AppText.caption.copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s12),
              GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _yaw = (_yaw + details.delta.dx * 0.01).clamp(-1.1, 1.1);
                    _pitch = (_pitch + details.delta.dy * 0.008).clamp(
                      0.25,
                      0.95,
                    );
                  });
                },
                child: Container(
                  height: 240,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: AppRadius.br12,
                    border: Border.all(color: palette.border),
                  ),
                  child: AnimatedBuilder(
                    animation: _traceController,
                    builder: (context, _) => CustomPaint(
                      size: const Size(double.infinity, 240),
                      painter: _IsometricDioramaPainter(
                        polygon: widget.polygon,
                        yaw: _yaw,
                        pitch: _pitch,
                        progress: _traceController.value,
                        accent: palette.accent,
                        gold: palette.gold,
                        gridColor: palette.border,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              PrimaryButton(
                label: 'Close diorama',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IsometricDioramaPainter extends CustomPainter {
  final List<LatLng> polygon;
  final double yaw;
  final double pitch;
  final double progress;
  final Color accent;
  final Color gold;
  final Color gridColor;

  const _IsometricDioramaPainter({
    required this.polygon,
    required this.yaw,
    required this.pitch,
    required this.progress,
    required this.accent,
    required this.gold,
    required this.gridColor,
  });

  Offset _project(double nx, double ny, double nz, Size size) {
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final rx = nx * cosY - ny * sinY;
    final ry = nx * sinY + ny * cosY;

    final scale = math.min(size.width, size.height) * 0.34;
    final cx = size.width * 0.5;
    final cy = size.height * 0.54;
    return Offset(cx + rx * scale, cy + ry * scale * pitch - nz * 26.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle 3D floor grid
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 0.8;
    for (int i = -2; i <= 2; i++) {
      final t = i * 0.5;
      canvas.drawLine(
        _project(t, -1.2, 0.0, size),
        _project(t, 1.2, 0.0, size),
        gridPaint,
      );
      canvas.drawLine(
        _project(-1.2, t, 0.0, size),
        _project(1.2, t, 0.0, size),
        gridPaint,
      );
    }

    if (polygon.length < 3) return;

    double minLat = polygon.first.latitude;
    double maxLat = polygon.first.latitude;
    double minLng = polygon.first.longitude;
    double maxLng = polygon.first.longitude;
    for (final p in polygon) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    final span = math.max(maxLat - minLat, maxLng - minLng).clamp(1e-6, 10.0);
    final midLat = (minLat + maxLat) * 0.5;
    final midLng = (minLng + maxLng) * 0.5;

    final basePts = <Offset>[];
    final topPts = <Offset>[];
    for (final p in polygon) {
      final nx = ((p.longitude - midLng) / span) * 1.8;
      final ny = -((p.latitude - midLat) / span) * 1.8;
      basePts.add(_project(nx, ny, 0.0, size));
      topPts.add(_project(nx, ny, 0.85, size));
    }

    // Extruded 3D side walls
    final wallPaint = Paint()
      ..color = accent.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < basePts.length; i++) {
      final next = (i + 1) % basePts.length;
      final wall = Path()
        ..moveTo(basePts[i].dx, basePts[i].dy)
        ..lineTo(basePts[next].dx, basePts[next].dy)
        ..lineTo(topPts[next].dx, topPts[next].dy)
        ..lineTo(topPts[i].dx, topPts[i].dy)
        ..close();
      canvas.drawPath(wall, wallPaint);
    }

    // Top extruded territory cap
    final topPath = Path()..addPolygon(topPts, true);
    canvas.drawPath(
      topPath,
      Paint()
        ..color = accent.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      topPath,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Animated runner orb tracing top perimeter
    final segFloat = progress * topPts.length;
    final idx = segFloat.floor() % topPts.length;
    final frac = segFloat - segFloat.floor();
    final a = topPts[idx];
    final b = topPts[(idx + 1) % topPts.length];
    final orb = Offset.lerp(a, b, frac)!;
    canvas.drawCircle(orb, 6.0, Paint()..color = gold.withValues(alpha: 0.35));
    canvas.drawCircle(orb, 3.2, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(covariant _IsometricDioramaPainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.progress != progress;
}
