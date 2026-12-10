import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../services/neighbourhood_wars_service.dart';
import '../../../ui/ui.dart';

/// Weekly Crew Neighbourhood Wars scoreboard over precision-6 geohash sectors.
class NeighbourhoodWarsSheet extends StatelessWidget {
  const NeighbourhoodWarsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NeighbourhoodWarsSheet(),
    );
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
      child: ValueListenableBuilder<List<NeighbourhoodCell>>(
        valueListenable: NeighbourhoodWarsService().cellsNotifier,
        builder: (context, cells, _) {
          final standings = NeighbourhoodWarsService().computeStandings();
          return Column(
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
                'Neighbourhood Wars',
                style: AppText.headingSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                'Weekly crew control across geohash neighborhood cells.',
                style: AppText.caption.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s14),
              if (standings.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Text(
                    'No neighborhood battles recorded this week yet. Claim territory to put your crew on the board.',
                    style: AppText.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...standings.take(5).toList().asMap().entries.map((entry) {
                  final idx = entry.key;
                  final s = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s14,
                        vertical: AppSpacing.s10,
                      ),
                      child: Row(
                        children: [
                          Text(
                            '#${idx + 1}',
                            style: AppText.titleMedium.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              s.crewName,
                              style: AppText.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${s.cellsControlled} cells · ${TerritoryAreaLabel.formatAreaSqMeters(s.totalAreaSqM)}',
                            style: AppText.caption.copyWith(
                              color: AppColors.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
