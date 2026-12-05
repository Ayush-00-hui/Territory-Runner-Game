import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/daily_vibe_service.dart';
import '../../../services/run_bingo_service.dart';
import '../../../services/streak_freeze_service.dart';
import '../../../ui/ui.dart';

/// Daily check-in card with 7-day dot chain, vibe picker, and mystery drop reveal.
class DailyVibeCard extends StatefulWidget {
  const DailyVibeCard({super.key});

  @override
  State<DailyVibeCard> createState() => _DailyVibeCardState();
}

class _DailyVibeCardState extends State<DailyVibeCard> {
  final DailyVibeService _vibeService = DailyVibeService();
  static const List<String> _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    _vibeService.init();
    StreakFreezeService().init();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ValueListenableBuilder<DailyVibeState>(
      valueListenable: _vibeService.stateNotifier,
      builder: (context, state, _) {
        final now = DateTime.now();
        final checkedIn = state.isCheckedInToday(now);
        final drop = checkedIn ? state.claimedDrop : null;

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.s14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: palette.gold.withValues(alpha: 0.14),
                      borderRadius: AppRadius.br12,
                      border: Border.all(
                        color: palette.gold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: palette.gold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily vibe check-in',
                          style: AppText.labelMedium.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          state.checkInStreak > 0
                              ? '${state.checkInStreak}d check-in chain'
                              : 'Tap your vibe to start today\'s chain',
                          style: AppText.micro.copyWith(
                            color: palette.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  GestureDetector(
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await _vibeService.claimDailyDrop();
                      await RunBingoService().markComplete(2);
                    },
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s10,
                        vertical: AppSpacing.s6,
                      ),
                      decoration: BoxDecoration(
                        color: drop != null
                            ? palette.gold.withValues(alpha: 0.16)
                            : palette.accent.withValues(alpha: 0.16),
                        borderRadius: AppRadius.brFull,
                        border: Border.all(
                          color: drop != null
                              ? palette.gold.withValues(alpha: 0.55)
                              : palette.accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        drop ?? 'Claim daily drop',
                        style: AppText.micro.copyWith(
                          color: drop != null ? palette.gold : palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s10),

              // 7-day check-in dot strip
              Row(
                children: List.generate(7, (i) {
                  final active = state.weekDots[i];
                  final isToday = i == (now.weekday - 1).clamp(0, 6);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: AppMotion.duration(
                              context,
                              AppMotion.fast,
                            ),
                            height: 6,
                            decoration: BoxDecoration(
                              color: active ? palette.accent : palette.surface2,
                              borderRadius: AppRadius.brFull,
                              border: isToday && !active
                                  ? Border.all(
                                      color: palette.gold.withValues(
                                        alpha: 0.6,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _dayLabels[i],
                              style: AppText.micro.copyWith(
                                color: active
                                    ? palette.accent
                                    : (isToday
                                          ? palette.gold
                                          : palette.textMuted),
                                fontWeight: active || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.s10),

              // Vibe chips
              Wrap(
                spacing: AppSpacing.s6,
                runSpacing: AppSpacing.s6,
                children: DailyVibeService.vibes.map((vibe) {
                  final selected = checkedIn && state.selectedVibe == vibe;
                  return GestureDetector(
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await _vibeService.selectVibe(vibe);
                      await RunBingoService().markComplete(2);
                    },
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s10,
                        vertical: AppSpacing.s6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.accent.withValues(alpha: 0.16)
                            : palette.surface2,
                        borderRadius: AppRadius.brFull,
                        border: Border.all(
                          color: selected
                              ? palette.accent.withValues(alpha: 0.6)
                              : palette.border,
                        ),
                      ),
                      child: Text(
                        vibe,
                        style: AppText.micro.copyWith(
                          color: selected
                              ? palette.accent
                              : palette.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.s10),
              ValueListenableBuilder<int>(
                valueListenable: StreakFreezeService().freezesNotifier,
                builder: (context, freezes, _) {
                  return Row(
                    children: [
                      Icon(
                        Icons.ac_unit_rounded,
                        size: 14,
                        color: freezes > 0 ? palette.info : palette.textMuted,
                      ),
                      const SizedBox(width: AppSpacing.s6),
                      Text(
                        freezes > 0
                            ? '$freezes Streak Freeze${freezes == 1 ? '' : 's'} ready'
                            : '7d check-in earns a Streak Freeze',
                        style: AppText.micro.copyWith(
                          color: freezes > 0 ? palette.info : palette.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
