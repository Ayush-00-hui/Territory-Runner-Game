import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'aero_companion_card.dart';
import 'daily_vibe_card.dart';
import 'run_bingo_card.dart';
import 'turf_surge_banner.dart';

/// Compact horizontal bento carousel on Home grouping Turf Surge + Aero,
/// Daily Vibe Check-In, and Weekly Run Bingo into 3 swipeable cards.
class DailyPulseCarousel extends StatefulWidget {
  final int activeStreakDays;
  final int territoryCount;
  final VoidCallback? onStartRun;

  const DailyPulseCarousel({
    super.key,
    required this.activeStreakDays,
    required this.territoryCount,
    this.onStartRun,
  });

  @override
  State<DailyPulseCarousel> createState() => _DailyPulseCarouselState();
}

class _DailyPulseCarouselState extends State<DailyPulseCarousel> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const List<String> _labels = ['Live Pulse', 'Daily Vibe', 'Run Bingo'];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Daily pulse',
              style: AppText.titleSmall.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final selected = _pageIndex == i;
                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          i,
                          duration: AppMotion.duration(context, AppMotion.fast),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.s6),
                        child: AnimatedContainer(
                          duration: AppMotion.duration(context, AppMotion.fast),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s8,
                            vertical: AppSpacing.s4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.accent.withValues(alpha: 0.16)
                                : palette.surface2,
                            borderRadius: AppRadius.brFull,
                            border: Border.all(
                              color: selected
                                  ? palette.accent.withValues(alpha: 0.5)
                                  : palette.border,
                            ),
                          ),
                          child: Text(
                            _labels[i],
                            style: AppText.micro.copyWith(
                              color: selected
                                  ? palette.accent
                                  : palette.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s10),
        SizedBox(
          height: 218,
          child: PageView(
            controller: _pageController,
            onPageChanged: (idx) => setState(() => _pageIndex = idx),
            children: [
              SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  children: [
                    TurfSurgeBanner(onStartRun: widget.onStartRun),
                    const SizedBox(height: AppSpacing.s10),
                    AeroCompanionCard(
                      activeStreakDays: widget.activeStreakDays,
                      territoryCount: widget.territoryCount,
                    ),
                  ],
                ),
              ),
              const SingleChildScrollView(
                physics: NeverScrollableScrollPhysics(),
                child: DailyVibeCard(),
              ),
              const SingleChildScrollView(
                physics: NeverScrollableScrollPhysics(),
                child: RunBingoCard(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
