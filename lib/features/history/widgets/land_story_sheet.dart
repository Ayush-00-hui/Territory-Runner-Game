import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../models/runner_profile.dart';
import '../../../models/territory.dart';
import '../../../ui/ui.dart';

/// Animated chronological time-lapse of how the runner's territory expanded
/// plus a shareable Year-in-Review Land Story summary card.
class LandStorySheet extends StatefulWidget {
  final List<Territory> territories;
  final RunnerProfile profile;

  const LandStorySheet({
    super.key,
    required this.territories,
    required this.profile,
  });

  static Future<void> show(
    BuildContext context, {
    required List<Territory> territories,
    required RunnerProfile profile,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          LandStorySheet(territories: territories, profile: profile),
    );
  }

  @override
  State<LandStorySheet> createState() => _LandStorySheetState();
}

class _LandStorySheetState extends State<LandStorySheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<Territory> _sorted;

  @override
  void initState() {
    super.initState();
    _sorted = List<Territory>.from(widget.territories)
      ..sort((a, b) => a.capturedAt.compareTo(b.capturedAt));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSqM = _sorted.fold<double>(0.0, (s, t) => s + t.areaSqMeters);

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Land Story',
                      style: AppText.headingSmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${widget.profile.username} • Year in Review',
                      style: AppText.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => Icon(
                    _controller.isAnimating
                        ? Icons.pause_circle_filled_rounded
                        : Icons.replay_circle_filled_rounded,
                    color: AppColors.accent,
                    size: 30,
                  ),
                ),
                onPressed: () {
                  if (_controller.isAnimating) {
                    _controller.stop();
                  } else {
                    _controller.forward(from: 0.0);
                  }
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.bgDeep,
              borderRadius: AppRadius.br16,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: _sorted.isEmpty
                ? Center(
                    child: Text(
                      'Claim your first loop to unlock Land Story.',
                      style: AppText.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final visibleCount = (_sorted.length * _controller.value)
                          .ceil()
                          .clamp(1, _sorted.length);
                      return CustomPaint(
                        painter: _LandStoryPainter(
                          territories: _sorted,
                          visibleCount: visibleCount,
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.s14),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.s14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('Claims', '${_sorted.length}'),
                _stat(
                  'Total Area',
                  TerritoryAreaLabel.formatAreaSqMeters(totalSqM),
                ),
                _stat('Streak', '${widget.profile.currentStreak}d'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppText.statSmall.copyWith(
            color: AppColors.accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: AppText.micro.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}

class _LandStoryPainter extends CustomPainter {
  final List<Territory> territories;
  final int visibleCount;

  _LandStoryPainter({required this.territories, required this.visibleCount});

  @override
  void paint(Canvas canvas, Size size) {
    final allPts = territories.expand((t) => t.polygon).toList();
    if (allPts.isEmpty) return;

    double minLat = allPts.first.latitude, maxLat = minLat;
    double minLng = allPts.first.longitude, maxLng = minLng;
    for (final p in allPts) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    final latSpan = math.max(maxLat - minLat, 1e-5);
    final lngSpan = math.max(maxLng - minLng, 1e-5);
    const pad = 18.0;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;

    for (int idx = 0; idx < visibleCount; idx++) {
      final poly = territories[idx].polygon;
      if (poly.length < 3) continue;
      final path = Path();
      for (int i = 0; i < poly.length; i++) {
        final x = pad + ((poly[i].longitude - minLng) / lngSpan) * w;
        final y = pad + (1.0 - (poly[i].latitude - minLat) / latSpan) * h;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();

      final isLatest = idx == visibleCount - 1;
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.accent.withValues(alpha: isLatest ? 0.35 : 0.16)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.accent.withValues(alpha: isLatest ? 1.0 : 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isLatest ? 2.2 : 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LandStoryPainter oldDelegate) =>
      oldDelegate.visibleCount != visibleCount ||
      oldDelegate.territories != territories;
}
