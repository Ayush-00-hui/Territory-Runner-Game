import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/territory_area_label.dart';
import '../../../models/runner_profile.dart';
import '../../../models/territory.dart';
import '../../../services/elastic_goal_service.dart';
import '../../../services/run_log_service.dart';
import '../../../ui/ui.dart';
import '../../history/widgets/land_story_sheet.dart';
import '../../history/widgets/weekly_run_story_modal.dart';

/// Athlete Weekly Performance Summary Card
/// Displays real distance, territory area, and run count from the past 7 days
/// with an interactive 7-day bar chart supporting tap and horizontal drag inspection.
class WeeklySummaryCard extends StatefulWidget {
  final RunnerProfile profile;
  final List<Territory> territories;

  const WeeklySummaryCard({
    super.key,
    required this.profile,
    required this.territories,
  });

  @override
  State<WeeklySummaryCard> createState() => _WeeklySummaryCardState();
}

class _WeeklySummaryCardState extends State<WeeklySummaryCard> {
  int? _selectedDayIndex;

  static const _fullDayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  void _selectDayFromOffset(double localX, double chartWidth) {
    if (chartWidth <= 0) return;
    const double barWidth = 14.0;
    final double spacing = (chartWidth - (7 * barWidth)) / 8;
    final double slotWidth = barWidth + spacing;
    final int idx = ((localX - spacing / 2) / slotWidth).floor().clamp(0, 6);
    if (_selectedDayIndex != idx) {
      HapticFeedback.selectionClick();
      setState(() => _selectedDayIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: RunLogService().runsNotifier,
      builder: (context, _, _) {
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final weekStart = todayStart.subtract(const Duration(days: 6));
        const distance = Distance();

        final List<Territory> weekTerritories = [];
        final List<double> dayVolumes = List.filled(7, 0.0);
        final List<double> dayDistanceKm = List.filled(7, 0.0);
        final List<double> dayAreaM2 = List.filled(7, 0.0);
        final List<int> dayRunCounts = List.filled(7, 0);
        final dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        double territoryDistanceKm = 0.0;
        double territoryAreaM2 = 0.0;

        for (final t in widget.territories) {
          final diff = now.difference(t.capturedAt).inDays;
          if (diff >= 0 && diff < 7) {
            weekTerritories.add(t);
            territoryAreaM2 += t.areaSqMeters;
            final dayIndex = (t.capturedAt.weekday - 1) % 7;
            dayVolumes[dayIndex] += t.areaSqMeters;
            dayAreaM2[dayIndex] += t.areaSqMeters;
            dayRunCounts[dayIndex] += 1;

            if (t.polygon.length >= 2) {
              double meters = 0.0;
              for (int i = 0; i < t.polygon.length - 1; i++) {
                meters += distance(t.polygon[i], t.polygon[i + 1]);
              }
              meters += distance(t.polygon.last, t.polygon.first);
              final km = meters / 1000.0;
              territoryDistanceKm += km;
              dayDistanceKm[dayIndex] += km;
            }
          }
        }

        double weeklyDistanceKm = territoryDistanceKm;
        double weeklyAreaM2 = territoryAreaM2;
        int weeklyRunsCount = weekTerritories.length;

        if (RunLogService().isBoxOpen) {
          final realRuns = RunLogService()
              .getAllRuns()
              .where((r) => !r.simulated)
              .toList();
          if (realRuns.isNotEmpty) {
            final weekRuns = realRuns
                .where((r) => !r.startedAt.isBefore(weekStart))
                .toList();
            double loggedKm = 0.0;
            double loggedArea = 0.0;
            final List<double> runVolumes = List.filled(7, 0.0);
            final List<double> runDistances = List.filled(7, 0.0);
            final List<double> runAreas = List.filled(7, 0.0);
            final List<int> runCounts = List.filled(7, 0);

            for (final r in weekRuns) {
              loggedKm += r.distanceM / 1000.0;
              loggedArea += r.claimedAreaSqM;
              final dayIndex = (r.startedAt.weekday - 1) % 7;
              runVolumes[dayIndex] += r.claimedAreaSqM > 0
                  ? r.claimedAreaSqM
                  : r.distanceM;
              runDistances[dayIndex] += r.distanceM / 1000.0;
              runAreas[dayIndex] += r.claimedAreaSqM;
              runCounts[dayIndex] += 1;
            }

            weeklyDistanceKm = math.max(loggedKm, territoryDistanceKm);
            weeklyAreaM2 = math.max(loggedArea, territoryAreaM2);
            weeklyRunsCount = math.max(weekRuns.length, weekTerritories.length);
            for (int i = 0; i < 7; i++) {
              dayVolumes[i] = math.max(dayVolumes[i], runVolumes[i]);
              dayDistanceKm[i] = math.max(dayDistanceKm[i], runDistances[i]);
              dayAreaM2[i] = math.max(dayAreaM2[i], runAreas[i]);
              dayRunCounts[i] = math.max(dayRunCounts[i], runCounts[i]);
            }
          }
        }

        final String territoryDisplay = weeklyAreaM2 >= 10000
            ? '${(weeklyAreaM2 / 1000000.0).toStringAsFixed(2)} km²'
            : (weeklyAreaM2 > 0
                  ? '${weeklyAreaM2.toStringAsFixed(0)} m²'
                  : '0 m²');

        final double maxVolume = dayVolumes.fold(1.0, math.max);
        final bool hasWeeklyData = weeklyRunsCount > 0 || weeklyAreaM2 > 0;
        final elasticGoal = ElasticWeeklyGoalService().compute(now: now);

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 3 Big Real Athletic Numbers
              Row(
                children: [
                  Expanded(
                    child: _buildMetricItem(
                      label: 'Distance',
                      value: weeklyDistanceKm > 0
                          ? weeklyDistanceKm.toStringAsFixed(1)
                          : '0.0',
                      unit: 'km',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 38,
                    color: AppColors.borderSubtle,
                  ),
                  Expanded(
                    child: _buildMetricItem(
                      label: 'Territory',
                      value: territoryDisplay.split(' ').first,
                      unit: territoryDisplay.split(' ').length > 1
                          ? territoryDisplay.split(' ').last.toLowerCase()
                          : 'm²',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 38,
                    color: AppColors.borderSubtle,
                  ),
                  Expanded(
                    child: _buildMetricItem(
                      label: 'Runs',
                      value: '$weeklyRunsCount',
                      unit: 'total',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.s16),

              // Selected day inspection pill (when user taps or scrubs a bar)
              AnimatedSize(
                duration: AppMotion.fast,
                curve: Curves.easeOutCubic,
                child: _selectedDayIndex == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s10,
                            vertical: AppSpacing.s6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface2,
                            borderRadius: AppRadius.br12,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_fullDayNames[_selectedDayIndex!]} · '
                                  '${dayDistanceKm[_selectedDayIndex!].toStringAsFixed(1)} km · '
                                  '${TerritoryAreaLabel.formatAreaSqMeters(dayAreaM2[_selectedDayIndex!])} · '
                                  '${dayRunCounts[_selectedDayIndex!]} '
                                  '${dayRunCounts[_selectedDayIndex!] == 1 ? 'run' : 'runs'}',
                                  style: AppText.caption.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDayIndex = null),
                                behavior: HitTestBehavior.opaque,
                                child: const Padding(
                                  padding: EdgeInsets.only(left: AppSpacing.s8),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),

              // 7-Day Interactive Bar Chart (Real data only)
              LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => _selectDayFromOffset(
                      d.localPosition.dx,
                      constraints.maxWidth,
                    ),
                    onHorizontalDragUpdate: (d) => _selectDayFromOffset(
                      d.localPosition.dx,
                      constraints.maxWidth,
                    ),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, _) {
                        return SizedBox(
                          height: 90,
                          width: double.infinity,
                          child: CustomPaint(
                            key: const Key('weekly_bar_chart'),
                            painter: _WeeklyBarChartPainter(
                              dayVolumes: dayVolumes,
                              maxVolume: maxVolume,
                              dayNames: dayNames,
                              currentDayIndex: (now.weekday - 1) % 7,
                              selectedDayIndex: _selectedDayIndex,
                              revealProgress: progress,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

              if (!hasWeeklyData) ...[
                const SizedBox(height: AppSpacing.s12),
                Center(
                  child: Text(
                    'No runs logged this week. Start a run to begin.',
                    style: AppText.caption.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.s12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: AppRadius.br12,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Elastic target · ${elasticGoal.targetDistanceKm.toStringAsFixed(1)} km (${elasticGoal.rationale})',
                            style: AppText.micro.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s6),
                        Text(
                          'Rhythm ${elasticGoal.completedActiveDays}/${elasticGoal.targetActiveDays}d',
                          style: AppText.micro.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    RunningShoeProgressBar(
                      value: elasticGoal.distanceProgress,
                      height: 4,
                      color: AppColors.accent,
                      backgroundColor: AppColors.bgDeep,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  GestureDetector(
                    onTap: () => LandStorySheet.show(
                      context,
                      territories: widget.territories,
                      profile: widget.profile,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: AppSpacing.s6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: AppRadius.brFull,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.history_toggle_off_rounded,
                            size: 14,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: AppSpacing.s6),
                          Text(
                            'Land Story',
                            style: AppText.micro.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => WeeklyRunStoryModal.show(
                      context,
                      profile: widget.profile,
                      weeklyDistanceKm: weeklyDistanceKm,
                      weeklyAreaM2: weeklyAreaM2,
                      weeklyRunsCount: weeklyRunsCount,
                      activeStreakDays: widget.profile.currentStreak,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: AppSpacing.s6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: AppRadius.brFull,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            size: 14,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: AppSpacing.s6),
                          Text(
                            'Weekly Run Story',
                            style: AppText.micro.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricItem({
    required String label,
    required String value,
    required String unit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppText.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 3),
              Text(unit, style: AppText.statUnit),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          label,
          style: AppText.labelSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _WeeklyBarChartPainter extends CustomPainter {
  final List<double> dayVolumes;
  final double maxVolume;
  final List<String> dayNames;
  final int currentDayIndex;
  final int? selectedDayIndex;
  final double revealProgress;

  _WeeklyBarChartPainter({
    required this.dayVolumes,
    required this.maxVolume,
    required this.dayNames,
    required this.currentDayIndex,
    this.selectedDayIndex,
    this.revealProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double barWidth = 14.0;
    const double labelHeight = 18.0;
    final double chartHeight = size.height - labelHeight;
    final double spacing = (size.width - (7 * barWidth)) / 8;

    final trackPaint = Paint()
      ..color = AppColors.surface2
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 7; i++) {
      final double x = spacing + i * (barWidth + spacing);
      final double trackY = 0;
      final double trackHeight = chartHeight;

      // Draw background track
      final trackRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, trackY, barWidth, trackHeight),
        const Radius.circular(7),
      );
      canvas.drawRRect(trackRRect, trackPaint);

      // Draw active fill (crisp, zero blur or glow)
      final double val = dayVolumes[i];
      final bool isSelected = selectedDayIndex == i;
      if (val > 0) {
        final double fillFraction =
            (val / maxVolume).clamp(0.18, 1.0) * revealProgress;
        final double barH = (chartHeight * fillFraction).clamp(
          4.0,
          chartHeight,
        );
        final double barY = chartHeight - barH;

        final barRRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, barY, barWidth, barH),
          const Radius.circular(7),
        );

        final barPaint = Paint()..style = PaintingStyle.fill;
        if (isSelected || i == currentDayIndex) {
          barPaint.shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.accent, AppColors.primary],
          ).createShader(Rect.fromLTWH(x, barY, barWidth, barH));
        } else {
          barPaint.color = AppColors.accentContainer;
        }
        canvas.drawRRect(barRRect, barPaint);
      } else if (isSelected) {
        canvas.drawRRect(
          trackRRect,
          Paint()
            ..color = AppColors.accent.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }

      // Draw day label
      final isToday = i == currentDayIndex;
      final isHighlighted = isSelected || isToday;
      final textSpan = TextSpan(
        text: dayNames[i],
        style: AppText.labelSmall.copyWith(
          color: isHighlighted ? AppColors.accent : AppColors.textMuted,
          fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: barWidth + 8);

      final double textX = x + (barWidth - textPainter.width) / 2;
      final double textY = chartHeight + 4;
      textPainter.paint(canvas, Offset(textX, textY));

      if (isToday) {
        canvas.drawCircle(
          Offset(x + barWidth / 2, textY + textPainter.height + 4),
          2.0,
          Paint()..color = AppColors.accent,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyBarChartPainter oldDelegate) {
    return oldDelegate.dayVolumes != dayVolumes ||
        oldDelegate.maxVolume != maxVolume ||
        oldDelegate.currentDayIndex != currentDayIndex ||
        oldDelegate.selectedDayIndex != selectedDayIndex ||
        oldDelegate.revealProgress != revealProgress;
  }
}
