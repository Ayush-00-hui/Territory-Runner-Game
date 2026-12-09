import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../ui/ui.dart';

class TerritoryRankTier {
  final String name;
  final double thresholdSqm;
  final IconData icon;

  const TerritoryRankTier({
    required this.name,
    required this.thresholdSqm,
    required this.icon,
  });
}

/// Visual progression ladder showing the athlete's current territory rank
/// (Scout -> Pathfinder -> Warden -> Sovereign -> Apex) and area remaining.
class TerritoryRankCard extends StatelessWidget {
  final double totalAreaSqm;

  const TerritoryRankCard({super.key, required this.totalAreaSqm});

  static const List<TerritoryRankTier> tiers = [
    TerritoryRankTier(
      name: 'Scout',
      thresholdSqm: 0,
      icon: Icons.explore_outlined,
    ),
    TerritoryRankTier(
      name: 'Pathfinder',
      thresholdSqm: 10000,
      icon: Icons.route_rounded,
    ),
    TerritoryRankTier(
      name: 'Warden',
      thresholdSqm: 50000,
      icon: Icons.shield_outlined,
    ),
    TerritoryRankTier(
      name: 'Champion',
      thresholdSqm: 250000,
      icon: Icons.workspace_premium_outlined,
    ),
    TerritoryRankTier(
      name: 'Apex',
      thresholdSqm: 1000000,
      icon: Icons.emoji_events_rounded,
    ),
  ];

  static ({TerritoryRankTier current, TerritoryRankTier? next, double progress})
  resolve(double areaSqm) {
    int idx = 0;
    for (int i = 0; i < tiers.length; i++) {
      if (areaSqm >= tiers[i].thresholdSqm) {
        idx = i;
      }
    }
    final current = tiers[idx];
    final next = idx + 1 < tiers.length ? tiers[idx + 1] : null;
    if (next == null) {
      return (current: current, next: null, progress: 1.0);
    }
    final span = (next.thresholdSqm - current.thresholdSqm).clamp(
      1.0,
      double.infinity,
    );
    final prog = ((areaSqm - current.thresholdSqm) / span).clamp(0.0, 1.0);
    return (current: current, next: next, progress: prog);
  }

  @override
  Widget build(BuildContext context) {
    final state = resolve(totalAreaSqm);
    final next = state.next;
    final remainingSqm = next != null
        ? (next.thresholdSqm - totalAreaSqm).clamp(0.0, double.infinity)
        : 0.0;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                ),
                child: Icon(
                  state.current.icon,
                  size: 18,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rank: ${state.current.name}',
                      style: AppText.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      next == null
                          ? 'Top territory rank achieved'
                          : '${TerritoryAreaLabel.formatAreaSqMeters(remainingSqm)} to ${next.name}',
                      style: AppText.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                TerritoryAreaLabel.formatAreaSqMeters(totalAreaSqm),
                style: AppText.statSmall.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          RunningShoeProgressBar(
            value: state.progress,
            height: 6,
            color: AppColors.accent,
            backgroundColor: AppColors.surface2,
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: tiers.map((tier) {
              final reached = totalAreaSqm >= tier.thresholdSqm;
              final isCurrent = tier.name == state.current.name;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: isCurrent ? 7 : 5,
                        height: isCurrent ? 7 : 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: reached
                              ? AppColors.accent
                              : AppColors.borderSubtle,
                          border: isCurrent
                              ? Border.all(color: AppColors.bgDeep, width: 1.0)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tier.name,
                          style: AppText.micro.copyWith(
                            color: reached
                                ? AppColors.accent
                                : AppColors.textMuted,
                            fontWeight: reached
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
