import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../services/event_zone_service.dart';
import '../../../ui/ui.dart';

/// Timed Event Zone modal (e.g. "Sunday Park Sprint") showing active polygon
/// timer, rules, and live area leaderboard.
class EventZoneSheet extends StatelessWidget {
  final LatLng center;

  const EventZoneSheet({super.key, required this.center});

  static Future<void> show(BuildContext context, {required LatLng center}) {
    EventZoneService().ensureDefaultSprintZone(center);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventZoneSheet(center: center),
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
      child: ValueListenableBuilder<List<EventZone>>(
        valueListenable: EventZoneService().zonesNotifier,
        builder: (context, zones, _) {
          final zone = zones.isNotEmpty ? zones.first : null;
          if (zone == null) {
            return const SizedBox.shrink();
          }
          final scores = EventZoneService().getLeaderboard(zone.id);
          final remaining = zone.endsAt.difference(DateTime.now());
          final hours = remaining.inHours.clamp(0, 99);
          final mins = (remaining.inMinutes % 60).clamp(0, 59);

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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      zone.title,
                      style: AppText.headingSmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      borderRadius: AppRadius.brFull,
                    ),
                    child: Text(
                      zone.isLive() ? '${hours}h ${mins}m left' : 'Ended',
                      style: AppText.micro.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s6),
              Text(
                zone.subtitle,
                style: AppText.caption.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s14),
              if (scores.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.s14),
                  child: Text(
                    'Run inside the highlighted park zone on the map to post the first score.',
                    style: AppText.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...scores
                    .take(5)
                    .map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s14,
                            vertical: AppSpacing.s10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                s.runnerName,
                                style: AppText.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                TerritoryAreaLabel.formatAreaSqMeters(
                                  s.claimedSqM,
                                ),
                                style: AppText.caption.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }
}
