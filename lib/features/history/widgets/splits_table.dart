import 'package:flutter/material.dart';

import '../../../services/app_preferences.dart';
import '../../../services/elevation_splits_service.dart';
import '../../../ui/ui.dart';

/// Real splits table displaying per-km or per-mile statistics:
/// pace, elevation change, average grade, and highlighted best split.
class SplitsTable extends StatelessWidget {
  final List<RunSplit> splits;
  final DistanceUnit unit;

  const SplitsTable({super.key, required this.splits, required this.unit});

  @override
  Widget build(BuildContext context) {
    if (splits.isEmpty) {
      return const SizedBox.shrink();
    }

    final unitLabel = unit == DistanceUnit.imperial ? 'MI' : 'KM';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.br16,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
            color: AppColors.surface2,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    unitLabel,
                    style: AppText.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Pace',
                    style: AppText.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Elev',
                    textAlign: TextAlign.right,
                    style: AppText.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Grade',
                    textAlign: TextAlign.right,
                    style: AppText.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Splits Rows
          Builder(
            builder: (context) {
              double fastestSec = double.infinity;
              double slowestSec = 0;
              for (final s in splits) {
                if (s.paceSeconds > 0) {
                  if (s.paceSeconds < fastestSec) {
                    fastestSec = s.paceSeconds.toDouble();
                  }
                  if (s.paceSeconds > slowestSec) {
                    slowestSec = s.paceSeconds.toDouble();
                  }
                }
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: splits.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.borderSubtle),
                itemBuilder: (context, index) {
                  final split = splits[index];
                  return _buildSplitRow(
                    split,
                    fastestSec: fastestSec,
                    slowestSec: slowestSec,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSplitRow(
    RunSplit split, {
    required double fastestSec,
    required double slowestSec,
  }) {
    final distLabel = split.isPartial
        ? '${split.index} (${split.displayDistance.toStringAsFixed(2)})'
        : '${split.index}';
    // Faster pace = wider athletic bar (0.35 .. 1.0)
    double barRatio = 0.7;
    if (slowestSec > fastestSec && split.paceSeconds > 0) {
      final norm = (slowestSec - split.paceSeconds) / (slowestSec - fastestSec);
      barRatio = (0.35 + 0.65 * norm).clamp(0.35, 1.0);
    } else if (split.isBest) {
      barRatio = 1.0;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s10,
      ),
      color: split.isBest
          ? AppColors.accentContainer.withValues(alpha: 0.15)
          : null,
      child: Row(
        children: [
          // Split Index / Partial distance
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                distLabel,
                style: AppText.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s4),

          // Pace + Best Pill + Proportional Split Bar
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        split.formattedPace,
                        style: AppText.bodyMedium.copyWith(
                          color: split.isBest
                              ? AppColors.accent
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (split.isBest) ...[
                        const SizedBox(width: AppSpacing.s4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentContainer,
                            borderRadius: AppSpacing.br8,
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            'BEST',
                            style: AppText.labelSmall.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: AppRadius.brFull,
                  child: Container(
                    height: 4,
                    width: double.infinity,
                    color: AppColors.surface2,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: barRatio,
                      child: Container(
                        color: split.isBest
                            ? AppColors.accent
                            : AppColors.textSecondary.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s4),

          // Elevation Change
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                split.formattedElevationChange,
                textAlign: TextAlign.right,
                style: AppText.bodySmall.copyWith(
                  color: split.elevationChangeMeters > 0
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s4),

          // Grade
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                split.formattedGrade,
                textAlign: TextAlign.right,
                style: AppText.bodySmall.copyWith(
                  color: split.averageGrade > 0
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w400,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
