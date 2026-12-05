import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../models/runner_profile.dart';
import '../../../ui/ui.dart';

/// 9:16 vertical Spotify-Wrapped-style Weekly Run Story dialog.
class WeeklyRunStoryModal extends StatelessWidget {
  final RunnerProfile profile;
  final double weeklyDistanceKm;
  final double weeklyAreaM2;
  final int weeklyRunsCount;
  final int activeStreakDays;

  const WeeklyRunStoryModal({
    super.key,
    required this.profile,
    required this.weeklyDistanceKm,
    required this.weeklyAreaM2,
    required this.weeklyRunsCount,
    required this.activeStreakDays,
  });

  static Future<void> show(
    BuildContext context, {
    required RunnerProfile profile,
    required double weeklyDistanceKm,
    required double weeklyAreaM2,
    required int weeklyRunsCount,
    required int activeStreakDays,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => WeeklyRunStoryModal(
        profile: profile,
        weeklyDistanceKm: weeklyDistanceKm,
        weeklyAreaM2: weeklyAreaM2,
        weeklyRunsCount: weeklyRunsCount,
        activeStreakDays: activeStreakDays,
      ),
    );
  }

  String _resolveArchetype() {
    if (weeklyAreaM2 >= 50000) return 'Loop Architect';
    if (activeStreakDays >= 5) return 'Streak Keeper';
    if (weeklyDistanceKm >= 15) return 'Distance Chaser';
    return 'Dawn Scout';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final areaText = TerritoryAreaLabel.formatAreaSqMeters(weeklyAreaM2);
    final archetype = _resolveArchetype();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s20,
        vertical: AppSpacing.s24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: AspectRatio(
          aspectRatio: 9 / 15,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.s20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.bgDeep,
                  palette.surface,
                  palette.accent.withValues(alpha: 0.14),
                ],
              ),
              borderRadius: AppRadius.br16,
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s10,
                        vertical: AppSpacing.s4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.gold.withValues(alpha: 0.16),
                        borderRadius: AppRadius.brFull,
                        border: Border.all(
                          color: palette.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Weekly Run Story',
                        style: AppText.micro.copyWith(
                          color: palette.gold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: palette.textSecondary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  profile.username,
                  style: AppText.titleMedium.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  archetype,
                  style: AppText.displaySmall.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                _StoryStatRow(
                  label: 'Area claimed',
                  value: areaText,
                  valueColor: palette.accent,
                ),
                const SizedBox(height: AppSpacing.s10),
                _StoryStatRow(
                  label: 'Weekly distance',
                  value: '${weeklyDistanceKm.toStringAsFixed(1)} km',
                  valueColor: palette.textPrimary,
                ),
                const SizedBox(height: AppSpacing.s10),
                _StoryStatRow(
                  label: 'Runs & streak',
                  value: '$weeklyRunsCount runs · ${activeStreakDays}d streak',
                  valueColor: palette.gold,
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: 'Done',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryStatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StoryStatRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s14,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: palette.surface2.withValues(alpha: 0.9),
        borderRadius: AppRadius.br12,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: AppText.titleSmall.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
