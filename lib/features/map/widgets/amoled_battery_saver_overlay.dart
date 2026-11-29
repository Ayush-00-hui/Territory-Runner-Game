import 'package:flutter/material.dart';

import '../../../models/run_goal.dart';
import '../../../ui/ui.dart';

/// Pure Black (0xFF000000) AMOLED Low-Power Screen Overlay for long endurance runs.
/// Drastically conserves battery on OLED/AMOLED displays while keeping live metrics visible.
class AmoledBatterySaverOverlay extends StatelessWidget {
  final double distanceKm;
  final int elapsedSeconds;
  final String splitPace;
  final double currentSpeedKmh;
  final RunGoal? runGoal;
  final VoidCallback onWake;

  const AmoledBatterySaverOverlay({
    super.key,
    required this.distanceKm,
    required this.elapsedSeconds,
    required this.splitPace,
    required this.currentSpeedKmh,
    this.runGoal,
    required this.onWake,
  });

  String _formatDuration(int totalSeconds) {
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Endurance Battery Saver Mode active. Double tap anywhere on screen to wake map view.',
      child: GestureDetector(
        onDoubleTap: () {
          onWake();
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: Colors.black, // Pure black turns off OLED pixels
          width: double.infinity,
          height: double.infinity,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s24,
                vertical: AppSpacing.s20,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Status Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s10,
                          vertical: AppSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: AppSpacing.brFull,
                          border: Border.all(
                            color: AppColors.accent,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.battery_charging_full_rounded,
                              color: AppColors.accent,
                              size: 14,
                            ),
                            const SizedBox(width: AppSpacing.s4),
                            Text(
                              'Battery saver active',
                              style: AppText.labelSmall.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Wake Map View',
                        icon: const Icon(
                          Icons.fullscreen_exit_rounded,
                          color: AppColors.textSecondary,
                          size: 24,
                        ),
                        onPressed: onWake,
                      ),
                    ],
                  ),

                  // Center Metric Numbers
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Elapsed Time
                      Text(
                        _formatDuration(elapsedSeconds),
                        style: AppText.displayHero,
                      ),
                      Text(
                        'Duration',
                        style: AppText.labelMedium.copyWith(
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.s32),

                      // Distance
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            distanceKm.toStringAsFixed(2),
                            style: AppText.displayHero.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s6),
                          Text(
                            'km',
                            style: AppText.titleMedium.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.s24),

                      // Pace & Speed Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              Text(
                                splitPace.isNotEmpty ? splitPace : "--'--\"",
                                style: AppText.titleLarge.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Current pace',
                                style: AppText.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: AppColors.border,
                          ),
                          Column(
                            children: [
                              Text(
                                '${currentSpeedKmh.toStringAsFixed(1)} km/h',
                                style: AppText.titleLarge.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Speed',
                                style: AppText.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      if (runGoal != null && runGoal!.isActive) ...[
                        const SizedBox(height: AppSpacing.s24),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s14,
                            vertical: AppSpacing.s6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: AppSpacing.brFull,
                            border: Border.all(
                              color: AppColors.gold,
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            runGoal!.title,
                            style: AppText.labelMedium.copyWith(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Bottom Prompt
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      Text(
                        'Double-tap anywhere to wake map',
                        style: AppText.caption.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
