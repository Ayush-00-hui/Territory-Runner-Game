import 'package:flutter/material.dart';

import '../../../core/utils/territory_area_label.dart';
import '../../../models/territory.dart';
import '../../../services/turf_season_service.dart';
import '../../../ui/ui.dart';
import '../../gameplay/territory_service.dart';
import '../services/target_loop_service.dart';
import 'territory_diorama_modal.dart';

/// Bottom sheet opened when tapping any territory polygon on the map,
/// showing area name, area covered, shield timer / weak bonus tag, and
/// one-tap "Contest this loop" target outline guidance.
class TerritoryDetailSheet extends StatefulWidget {
  final Territory territory;
  final bool isMine;

  const TerritoryDetailSheet({
    super.key,
    required this.territory,
    required this.isMine,
  });

  static Future<void> show(
    BuildContext context, {
    required Territory territory,
    required bool isMine,
  }) {
    return AppSheet.show(
      context: context,
      builder: (_) =>
          TerritoryDetailSheet(territory: territory, isMine: isMine),
    );
  }

  @override
  State<TerritoryDetailSheet> createState() => _TerritoryDetailSheetState();
}

class _TerritoryDetailSheetState extends State<TerritoryDetailSheet> {
  String? _areaName;

  @override
  void initState() {
    super.initState();
    _areaName = TerritoryAreaLabel.resolve(points: widget.territory.polygon);
    _resolvePlace();
  }

  Future<void> _resolvePlace() async {
    final place = await TerritoryAreaLabel.resolveAsync(
      points: widget.territory.polygon,
    );
    if (!mounted || place == _areaName) return;
    setState(() => _areaName = place);
  }

  String _formatShieldRemaining(Duration rem) {
    final hrs = rem.inHours;
    final mins = rem.inMinutes.remainder(60);
    if (hrs > 0) return '${hrs}h ${mins}m left';
    return '${mins.clamp(1, 59)}m left';
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.territory;
    final strength = t.computeCurrentStrength();
    final isShielded = t.isShielded();
    final isWeak = t.isWeak();
    final areaDisplay = TerritoryAreaLabel.formatAreaSqMeters(t.areaSqMeters);

    final Color statusColor;
    final IconData statusIcon;
    final String statusLabel;

    if (isShielded) {
      statusColor = AppColors.mine;
      statusIcon = Icons.shield_rounded;
      statusLabel =
          'Shielded · ${_formatShieldRemaining(t.remainingShieldTime())}';
    } else if (isWeak) {
      statusColor = AppColors.rival;
      statusIcon = Icons.warning_amber_rounded;
      statusLabel = 'Weak (${strength.round()}%) · 1.5x steal XP';
    } else {
      statusColor = AppColors.accent;
      statusIcon = Icons.shield_outlined;
      statusLabel = 'Strength ${strength.round()}%';
    }

    return AppSheet(
      title: _areaName ?? 'Territory Zone',
      subtitle: widget.isMine ? 'Your territory' : 'Contested territory',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s10,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: AppRadius.br12,
              border: Border.all(color: statusColor.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Icon(statusIcon, size: 18, color: statusColor),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    statusLabel,
                    style: AppText.labelMedium.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s14),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppRadius.br16,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AREA COVERED', style: AppText.labelSmall),
                    const SizedBox(height: 2),
                    Text(
                      areaDisplay,
                      style: AppText.headingSmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('STRENGTH', style: AppText.labelSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${strength.round()}%',
                      style: AppText.headingSmall.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s10,
            ),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.12),
              borderRadius: AppRadius.br12,
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    widget.isMine
                        ? 'Neighborhood Crown · You hold $areaDisplay'
                        : 'Neighborhood Crown · Local holder ($areaDisplay)',
                    style: AppText.caption.copyWith(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.s6),
                Text(
                  'S${TurfSeasonService.currentSeason().seasonNumber} · ${TurfSeasonService.currentSeason().daysRemaining}d',
                  style: AppText.micro.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          PrimaryButton(
            label: widget.isMine
                ? 'Trace loop to defend'
                : 'Challenge Crown on map',
            icon: Icons.route_rounded,
            onPressed: () {
              TargetLoopService().setTargetLoop(t.polygon, areaName: _areaName);
              Navigator.pop(context);
              AppToast.show(
                context,
                'Target loop outline pinned to your map.',
                type: AppToastType.success,
              );
            },
          ),
          if (widget.isMine) ...[
            const SizedBox(height: AppSpacing.s8),
            SecondaryButton(
              label: (t.customName != null && t.customName!.isNotEmpty)
                  ? 'Rename "${t.customName}"'
                  : 'Name this territory',
              icon: Icons.edit_location_alt_rounded,
              onPressed: () async {
                final ctrl = TextEditingController(text: t.customName ?? '');
                final result = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppColors.surface,
                    title: Text(
                      'Name territory',
                      style: AppText.titleMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    content: TextField(
                      controller: ctrl,
                      maxLength: 28,
                      autofocus: true,
                      style: AppText.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Morning Park Loop',
                        hintStyle: AppText.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, ctrl.text),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
                ctrl.dispose();
                if (result != null) {
                  await TerritoryService().renameTerritory(t.id, result);
                  if (!context.mounted) return;
                  setState(
                    () => _areaName = result.trim().isEmpty
                        ? _areaName
                        : result.trim(),
                  );
                  AppToast.show(
                    context,
                    result.trim().isEmpty
                        ? 'Territory name cleared'
                        : 'Saved as "${result.trim()}"',
                    type: AppToastType.success,
                  );
                }
              },
            ),
          ],
          const SizedBox(height: AppSpacing.s8),
          SecondaryButton(
            label: 'View 3D diorama',
            icon: Icons.view_in_ar_rounded,
            onPressed: () {
              TerritoryDioramaModal.show(
                context,
                polygon: t.polygon,
                areaSqMeters: t.areaSqMeters,
                title: _areaName ?? 'Territory Diorama',
              );
            },
          ),
          if (TargetLoopService().targetLoopNotifier.value != null) ...[
            const SizedBox(height: AppSpacing.s8),
            SecondaryButton(
              label: 'Clear target outline',
              onPressed: () {
                TargetLoopService().clear();
                Navigator.pop(context);
              },
            ),
          ],
        ],
      ),
    );
  }
}
