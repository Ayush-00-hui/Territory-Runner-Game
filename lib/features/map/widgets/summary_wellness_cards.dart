import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ui/ui.dart';

/// Post-run hydration target and estimated recovery window card for SummarySheet.
class SummaryHydrationRecoveryCard extends StatefulWidget {
  final double distanceKm;
  final int durationSeconds;

  const SummaryHydrationRecoveryCard({
    super.key,
    required this.distanceKm,
    required this.durationSeconds,
  });

  @override
  State<SummaryHydrationRecoveryCard> createState() =>
      _SummaryHydrationRecoveryCardState();
}

class _SummaryHydrationRecoveryCardState
    extends State<SummaryHydrationRecoveryCard> {
  bool _hydrated = false;

  int get _recommendedMl {
    final raw = ((widget.durationSeconds / 60.0) * 14).round();
    final clamped = math.max(150, raw);
    return ((clamped + 24) ~/ 50) * 50;
  }

  int get _recoveryHours =>
      (1 + (widget.distanceKm * 1.4).round()).clamp(1, 24);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final statusColor = _hydrated ? palette.success : palette.info;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: AppRadius.br12,
              border: Border.all(color: statusColor.withValues(alpha: 0.35)),
            ),
            child: Icon(
              _hydrated ? Icons.check_circle_rounded : Icons.water_drop_rounded,
              size: 18,
              color: statusColor,
            ),
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hydration & recovery',
                  style: AppText.labelMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '~$_recommendedMl ml water · ~$_recoveryHours h recovery',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _hydrated = !_hydrated);
            },
            child: AnimatedContainer(
              duration: AppMotion.duration(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s10,
                vertical: AppSpacing.s6,
              ),
              decoration: BoxDecoration(
                color: _hydrated
                    ? palette.success.withValues(alpha: 0.16)
                    : palette.surface2,
                borderRadius: AppRadius.brFull,
                border: Border.all(
                  color: _hydrated
                      ? palette.success.withValues(alpha: 0.5)
                      : palette.border,
                ),
              ),
              child: Text(
                _hydrated ? 'Hydrated' : 'Mark hydrated',
                style: AppText.micro.copyWith(
                  color: _hydrated ? palette.success : palette.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays active Turf Surge (2x), District Combo (2x+), Detour XP, and Kinematic Integrity badges.
class SummaryBonusPills extends StatelessWidget {
  final bool isTurfSurge;
  final int districtChainCount;
  final int detourBonusXp;
  final double? humanConfidencePct;

  const SummaryBonusPills({
    super.key,
    required this.isTurfSurge,
    required this.districtChainCount,
    this.detourBonusXp = 0,
    this.humanConfidencePct,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (!isTurfSurge &&
        districtChainCount < 2 &&
        detourBonusXp <= 0 &&
        humanConfidencePct == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s10),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: [
          if (isTurfSurge)
            _BonusChip(
              icon: Icons.flash_on_rounded,
              label: '2x Turf Surge Bonus',
              color: palette.gold,
            ),
          if (districtChainCount >= 2)
            _BonusChip(
              icon: Icons.hub_rounded,
              label: '${districtChainCount}x District Combo',
              color: palette.accent,
            ),
          if (detourBonusXp > 0)
            _BonusChip(
              icon: Icons.bolt_rounded,
              label: '+$detourBonusXp XP Detour',
              color: palette.info,
            ),
          if (humanConfidencePct != null)
            _BonusChip(
              icon: Icons.verified_user_rounded,
              label:
                  'Verified Stride ${humanConfidencePct!.toStringAsFixed(0)}%',
              color: palette.success,
            ),
        ],
      ),
    );
  }
}

class _BonusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _BonusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s10,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppRadius.brFull,
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.s4),
          Text(
            label,
            style: AppText.micro.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive post-run effort mood quick-check card (Easy / Strong / Tough).
class SummaryEffortMoodCard extends StatefulWidget {
  final ValueChanged<String>? onMoodSelected;

  const SummaryEffortMoodCard({super.key, this.onMoodSelected});

  @override
  State<SummaryEffortMoodCard> createState() => _SummaryEffortMoodCardState();
}

class _SummaryEffortMoodCardState extends State<SummaryEffortMoodCard> {
  String? _selectedMood;

  static const List<({String label, IconData icon})> _moods = [
    (label: 'Easy', icon: Icons.spa_rounded),
    (label: 'Strong', icon: Icons.bolt_rounded),
    (label: 'Tough', icon: Icons.local_fire_department_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.mood_rounded, size: 16, color: palette.accent),
              const SizedBox(width: AppSpacing.s6),
              Expanded(
                child: Text(
                  'How did that effort feel?',
                  style: AppText.labelMedium.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_selectedMood != null)
                Text(
                  'Logged: $_selectedMood',
                  style: AppText.micro.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s10),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: _moods.map((mood) {
              final isSelected = _selectedMood == mood.label;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedMood = mood.label);
                  widget.onMoodSelected?.call(mood.label);
                },
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.accent.withValues(alpha: 0.16)
                        : palette.surface2,
                    borderRadius: AppRadius.brFull,
                    border: Border.all(
                      color: isSelected
                          ? palette.accent.withValues(alpha: 0.6)
                          : palette.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        mood.icon,
                        size: 14,
                        color: isSelected
                            ? palette.accent
                            : palette.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.s6),
                      Text(
                        mood.label,
                        style: AppText.caption.copyWith(
                          color: isSelected
                              ? palette.accent
                              : palette.textPrimary,
                          fontWeight: FontWeight.w700,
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
