import 'package:flutter/material.dart';

import '../../../services/shoe_tracker_service.dart';
import '../../../ui/ui.dart';

/// Compact gear-wear card showing active running shoe mileage and replacement progress.
class ShoeMileageCard extends StatefulWidget {
  const ShoeMileageCard({super.key});

  @override
  State<ShoeMileageCard> createState() => _ShoeMileageCardState();
}

class _ShoeMileageCardState extends State<ShoeMileageCard> {
  final ShoeTrackerService _service = ShoeTrackerService();

  @override
  void initState() {
    super.initState();
    _service.init();
  }

  Future<void> _showConfigureDialog(ShoeGearState current) async {
    final nameCtrl = TextEditingController(text: current.name);
    final maxCtrl = TextEditingController(
      text: current.maxKm.round().toString(),
    );
    bool resetMileage = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text(
            'Running shoe gear',
            style: AppText.titleMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                style: AppText.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: 'Shoe model',
                  labelStyle: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              TextField(
                controller: maxCtrl,
                keyboardType: TextInputType.number,
                style: AppText.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: 'Target lifespan (km)',
                  labelStyle: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s10),
              CheckboxListTile(
                value: resetMileage,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.accent,
                title: Text(
                  'Reset logged distance to 0 km',
                  style: AppText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                onChanged: (v) => setDialogState(() {
                  resetMileage = v ?? false;
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: AppText.labelMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.bgDeep,
              ),
              child: Text(
                'Save',
                style: AppText.labelMedium.copyWith(
                  color: AppColors.bgDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final parsedMax = double.tryParse(maxCtrl.text.trim()) ?? current.maxKm;
      await _service.configureShoe(
        name: nameCtrl.text,
        maxKm: parsedMax,
        resetMileage: resetMileage,
      );
    }
    nameCtrl.dispose();
    maxCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ValueListenableBuilder<ShoeGearState>(
      valueListenable: _service.stateNotifier,
      builder: (context, gear, _) {
        final barColor = gear.isNearReplacement
            ? palette.warning
            : palette.accent;
        final pct = (gear.progress * 100).round();

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.s14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: 0.14),
                      borderRadius: AppRadius.br12,
                      border: Border.all(
                        color: barColor.withValues(alpha: 0.32),
                      ),
                    ),
                    child: Icon(
                      Icons.directions_run_rounded,
                      size: 18,
                      color: barColor,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gear.name,
                          style: AppText.titleSmall.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${gear.loggedKm.toStringAsFixed(1)} / ${gear.maxKm.round()} km · $pct% wear',
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (gear.isNearReplacement)
                    Container(
                      margin: const EdgeInsets.only(right: AppSpacing.s6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: AppSpacing.s4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.warning.withValues(alpha: 0.16),
                        borderRadius: AppRadius.brFull,
                      ),
                      child: Text(
                        'Retire soon',
                        style: AppText.micro.copyWith(
                          color: palette.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                    tooltip: 'Edit shoe gear',
                    onPressed: () => _showConfigureDialog(gear),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s10),
              ClipRRect(
                borderRadius: AppRadius.brFull,
                child: SizedBox(
                  height: 6,
                  child: LinearProgressIndicator(
                    value: gear.progress,
                    backgroundColor: palette.bgDeep,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
