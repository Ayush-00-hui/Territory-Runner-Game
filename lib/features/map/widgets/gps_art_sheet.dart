import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../services/gps_art_service.dart';
import '../../../ui/ui.dart';

/// Modal sheet to pick a GPS Art silhouette (Heart, Star, Paw, Initial),
/// preview the scaled street-overlay loop, and launch an art run.
class GpsArtSheet extends StatefulWidget {
  final LatLng origin;
  final ValueChanged<GpsArtPlan>? onStartArtRun;

  const GpsArtSheet({super.key, required this.origin, this.onStartArtRun});

  static Future<void> show(
    BuildContext context, {
    required LatLng origin,
    ValueChanged<GpsArtPlan>? onStartArtRun,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GpsArtSheet(origin: origin, onStartArtRun: onStartArtRun),
    );
  }

  @override
  State<GpsArtSheet> createState() => _GpsArtSheetState();
}

class _GpsArtSheetState extends State<GpsArtSheet> {
  GpsArtShape _selectedShape = GpsArtShape.heart;
  double _targetKm = 2.5;
  GpsArtPlan? _plan;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _rebuildPlan();
  }

  Future<void> _rebuildPlan() async {
    setState(() => _loading = true);
    final plan = await GpsArtService().planArtLoop(
      origin: widget.origin,
      shape: _selectedShape,
      targetKm: _targetKm,
    );
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s20,
        AppSpacing.s16,
        AppSpacing.s20,
        MediaQuery.paddingOf(context).bottom + AppSpacing.s20,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: AppSpacing.r24),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'GPS Art Runs',
              style: AppText.headingSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Trace a silhouette on your local streets and earn a shape-match score.',
              style: AppText.caption.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s16),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: GpsArtShape.values.map((shape) {
                final selected = shape == _selectedShape;
                return ChoiceChip(
                  label: Text(shape.label),
                  selected: selected,
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surface2,
                  labelStyle: AppText.labelMedium.copyWith(
                    color: selected
                        ? AppColors.onAccent
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedShape = shape);
                    _rebuildPlan();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.s16),
            Container(
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.bgDeep,
                borderRadius: AppRadius.br16,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: _loading || _plan == null
                  ? const Center(child: BasketballSpinner(size: 30))
                  : TweenAnimationBuilder<double>(
                      key: ValueKey('${_selectedShape.name}_$_targetKm'),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => CustomPaint(
                        painter: _GpsArtPreviewPainter(
                          points: _plan!.templateLoop,
                          progress: t,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Loop scale: ${_targetKm.toStringAsFixed(1)} km',
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_plan != null)
                  Text(
                    'Est. ${(_plan!.estimatedAreaSqM / 1000).toStringAsFixed(1)}k m²',
                    style: AppText.caption.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            Slider(
              value: _targetKm,
              min: 1.0,
              max: 6.0,
              divisions: 10,
              activeColor: AppColors.accent,
              inactiveColor: AppColors.surface2,
              onChanged: (v) {
                setState(() => _targetKm = v);
                _rebuildPlan();
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            PrimaryButton(
              label: 'Load art loop',
              icon: Icons.brush_rounded,
              onPressed: _plan == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      widget.onStartArtRun?.call(_plan!);
                    },
            ),
          ],
        ),
      ),
    );
  }
}

class _GpsArtPreviewPainter extends CustomPainter {
  final List<LatLng> points;
  final double progress;

  _GpsArtPreviewPainter({required this.points, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    double minLat = points.first.latitude, maxLat = minLat;
    double minLng = points.first.longitude, maxLng = minLng;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    final latSpan = (maxLat - minLat).abs().clamp(1e-6, double.infinity);
    final lngSpan = (maxLng - minLng).abs().clamp(1e-6, double.infinity);
    const pad = 20.0;
    final drawW = size.width - pad * 2;
    final drawH = size.height - pad * 2;

    final path = Path();
    final int count = (points.length * progress).ceil().clamp(2, points.length);
    for (int i = 0; i < count; i++) {
      final p = points[i];
      final x = pad + ((p.longitude - minLng) / lngSpan) * drawW;
      final y = pad + (1.0 - (p.latitude - minLat) / latSpan) * drawH;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _GpsArtPreviewPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.progress != progress;
}
