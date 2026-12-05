import 'package:flutter/material.dart';

import '../../../services/turf_surge_service.dart';
import '../../../ui/ui.dart';

/// Compact Home banner showing active 2x Turf Surge or countdown to the next surge window.
class TurfSurgeBanner extends StatelessWidget {
  final VoidCallback? onStartRun;

  const TurfSurgeBanner({super.key, this.onStartRun});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final service = TurfSurgeService();
    final active = service.isSurgeActive();
    final label = service.statusLabel();
    final accent = active ? palette.gold : palette.info;

    return GestureDetector(
      onTap: active ? onStartRun : null,
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s10,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: AppRadius.br12,
                border: Border.all(color: accent.withValues(alpha: 0.4)),
              ),
              child: Icon(
                active ? Icons.flash_on_rounded : Icons.schedule_rounded,
                size: 16,
                color: accent,
              ),
            ),
            const SizedBox(width: AppSpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppText.labelMedium.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    active
                        ? 'Loops closed now earn 2x XP & +25% shield'
                        : 'Daily 60m bonus windows at 7 AM & 6 PM',
                    style: AppText.micro.copyWith(color: palette.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (active)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: palette.gold.withValues(alpha: 0.16),
                  borderRadius: AppRadius.brFull,
                  border: Border.all(
                    color: palette.gold.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(
                  '2x XP',
                  style: AppText.micro.copyWith(
                    color: palette.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
