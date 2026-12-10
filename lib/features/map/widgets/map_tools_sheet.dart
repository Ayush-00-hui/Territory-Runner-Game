import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../services/app_preferences.dart';
import '../../../services/audio_haptic_nav_service.dart';
import '../../../services/cadence_dj_service.dart';
import '../../../ui/ui.dart';
import '../../profile/widgets/city_exploration_sheet.dart';
import '../../social/widgets/neighbourhood_wars_sheet.dart';
import '../../social/widgets/pincer_coop_sheet.dart';
import '../../social/widgets/social_hub_sheet.dart';
import 'event_zone_sheet.dart';
import 'gps_art_sheet.dart';
import 'run_postcard_sheet.dart';
import 'tactical_loadout_sheet.dart';

/// Bottom sheet presenting secondary tools during an active or idle run:
/// - Virtual Pacer (Demo mode)
/// - Run Goals
/// - Route Suggestions
/// - AMOLED Low-Power Display
/// - Offline Map Tiles
/// - Emergency SOS Beacon
class MapToolsSheet extends StatelessWidget {
  final VoidCallback onOpenPacer;
  final VoidCallback onOpenGoals;
  final VoidCallback onOpenRoutePlanner;
  final VoidCallback onToggleAmoled;
  final VoidCallback onOpenOfflineMaps;
  final VoidCallback onTriggerSos;
  final VoidCallback? onOpenGhostRunner;
  final VoidCallback? onOpenIntervalWorkouts;
  final VoidCallback? onOpenSavedLoops;
  final VoidCallback? onOpenSocialHub;
  final VoidCallback? onActivateSweatLock;
  final VoidCallback? onOpenRouteFlyover;
  final String? activePacerLabel;
  final String? activeGoalLabel;
  final String? activeGhostLabel;
  final String? activeWorkoutLabel;
  final bool isAmoledActive;
  final bool? isDemoMode;

  const MapToolsSheet({
    super.key,
    required this.onOpenPacer,
    required this.onOpenGoals,
    required this.onOpenRoutePlanner,
    required this.onToggleAmoled,
    required this.onOpenOfflineMaps,
    required this.onTriggerSos,
    this.onOpenGhostRunner,
    this.onOpenIntervalWorkouts,
    this.onOpenSavedLoops,
    this.onOpenSocialHub,
    this.onActivateSweatLock,
    this.onOpenRouteFlyover,
    this.activePacerLabel,
    this.activeGoalLabel,
    this.activeGhostLabel,
    this.activeWorkoutLabel,
    this.isAmoledActive = false,
    this.isDemoMode,
  });

  static Future<void> show({
    required BuildContext context,
    required VoidCallback onOpenPacer,
    required VoidCallback onOpenGoals,
    required VoidCallback onOpenRoutePlanner,
    required VoidCallback onToggleAmoled,
    required VoidCallback onOpenOfflineMaps,
    required VoidCallback onTriggerSos,
    VoidCallback? onOpenGhostRunner,
    VoidCallback? onOpenIntervalWorkouts,
    VoidCallback? onOpenSavedLoops,
    VoidCallback? onOpenSocialHub,
    VoidCallback? onActivateSweatLock,
    VoidCallback? onOpenRouteFlyover,
    String? activePacerLabel,
    String? activeGoalLabel,
    String? activeGhostLabel,
    String? activeWorkoutLabel,
    bool isAmoledActive = false,
    bool? isDemoMode,
  }) {
    return AppSheet.show(
      context: context,
      builder: (ctx) => MapToolsSheet(
        onOpenPacer: () {
          Navigator.pop(ctx);
          onOpenPacer();
        },
        onOpenGoals: () {
          Navigator.pop(ctx);
          onOpenGoals();
        },
        onOpenRoutePlanner: () {
          Navigator.pop(ctx);
          onOpenRoutePlanner();
        },
        onToggleAmoled: () {
          Navigator.pop(ctx);
          onToggleAmoled();
        },
        onOpenOfflineMaps: () {
          Navigator.pop(ctx);
          onOpenOfflineMaps();
        },
        onTriggerSos: () {
          Navigator.pop(ctx);
          onTriggerSos();
        },
        onOpenGhostRunner: onOpenGhostRunner != null
            ? () {
                Navigator.pop(ctx);
                onOpenGhostRunner();
              }
            : null,
        onOpenIntervalWorkouts: onOpenIntervalWorkouts != null
            ? () {
                Navigator.pop(ctx);
                onOpenIntervalWorkouts();
              }
            : null,
        onOpenSavedLoops: onOpenSavedLoops != null
            ? () {
                Navigator.pop(ctx);
                onOpenSavedLoops();
              }
            : null,
        onOpenSocialHub: onOpenSocialHub != null
            ? () {
                Navigator.pop(ctx);
                onOpenSocialHub();
              }
            : null,
        onActivateSweatLock: onActivateSweatLock != null
            ? () {
                Navigator.pop(ctx);
                onActivateSweatLock();
              }
            : null,
        onOpenRouteFlyover: onOpenRouteFlyover != null
            ? () {
                Navigator.pop(ctx);
                onOpenRouteFlyover();
              }
            : null,
        activePacerLabel: activePacerLabel,
        activeGoalLabel: activeGoalLabel,
        activeGhostLabel: activeGhostLabel,
        activeWorkoutLabel: activeWorkoutLabel,
        isAmoledActive: isAmoledActive,
        isDemoMode: isDemoMode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showDemoControls = isDemoMode ?? AppPreferences().isDemoModeEnabled;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.70;

    return AppSheet(
      title: 'Run tools',
      subtitle: 'Pacer, goals, route guidance and utilities',
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Virtual Pacer (Demo mode only)
              if (showDemoControls) ...[
                _ToolTile(
                  icon: Icons.speed_rounded,
                  title: 'Virtual pacer',
                  subtitle:
                      activePacerLabel ?? 'Select target split pace & test lab',
                  accentColor: AppColors.accent,
                  onTap: onOpenPacer,
                ),
                const SizedBox(height: AppSpacing.s8),
              ],

              // 2. Run Goals
              _ToolTile(
                icon: Icons.flag_rounded,
                title: 'Run goals',
                subtitle:
                    activeGoalLabel ?? 'Set distance, time or area targets',
                accentColor: AppColors.gold,
                onTap: onOpenGoals,
              ),
              const SizedBox(height: AppSpacing.s8),

              // 3. Ghost Runner
              _ToolTile(
                icon: Icons.directions_run_rounded,
                title: 'Ghost runner',
                subtitle: activeGhostLabel ?? 'Pace against past efforts (Off)',
                accentColor: AppColors.accent,
                onTap: onOpenGhostRunner ?? () {},
              ),
              const SizedBox(height: AppSpacing.s8),

              // 4. Interval Workouts
              _ToolTile(
                icon: Icons.timer_outlined,
                title: 'Workout plan',
                subtitle:
                    activeWorkoutLabel ?? 'Free run (No structured intervals)',
                accentColor: AppColors.accent,
                onTap: onOpenIntervalWorkouts ?? () {},
              ),
              const SizedBox(height: AppSpacing.s8),

              // 4. Route Suggestions
              _ToolTile(
                icon: Icons.alt_route_rounded,
                title: 'Route suggestions',
                subtitle: 'Suggested closed loops for territory capture',
                accentColor: AppColors.info,
                onTap: onOpenRoutePlanner,
              ),
              const SizedBox(height: AppSpacing.s8),

              // 5. Saved Loops
              _ToolTile(
                icon: Icons.repeat_rounded,
                title: 'Saved loops',
                subtitle: 'Run and beat your personal best on saved routes',
                accentColor: AppColors.accent,
                onTap: onOpenSavedLoops ?? () {},
              ),
              const SizedBox(height: AppSpacing.s8),

              // 4. Low-Power Display
              _ToolTile(
                icon: Icons.battery_saver_rounded,
                title: 'Low-power display',
                subtitle: isAmoledActive
                    ? 'Active (pure black AMOLED HUD)'
                    : 'Save battery with high-contrast black HUD',
                accentColor: AppColors.accent,
                onTap: onToggleAmoled,
              ),
              const SizedBox(height: AppSpacing.s8),

              // 5. Offline Maps
              _ToolTile(
                icon: Icons.download_rounded,
                title: 'Offline maps',
                subtitle: 'Preload local tiles for offline running',
                accentColor: AppColors.textSecondary,
                onTap: onOpenOfflineMaps,
              ),
              const SizedBox(height: AppSpacing.s8),

              // 6. Social & Duels Hub
              _ToolTile(
                icon: Icons.sports_kabaddi_rounded,
                title: 'Social & duels',
                subtitle: 'Activity feed, kudos, rival duels & squad',
                accentColor: AppColors.accent,
                onTap:
                    onOpenSocialHub ??
                    () {
                      showSocialHubSheet(context);
                    },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 7. Tactical Loadout
              _ToolTile(
                icon: Icons.tune_rounded,
                title: 'Runner loadout',
                subtitle: 'Equip perks: Sonar Pulse, Aegis Shield, Overdrive',
                accentColor: AppColors.accent,
                onTap: () {
                  TacticalLoadoutSheet.show(context);
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8. Metropolitan Exploration
              _ToolTile(
                icon: Icons.explore_rounded,
                title: 'City exploration',
                subtitle: 'Fog of War map clearance & landmark Citadels',
                accentColor: AppColors.accent,
                onTap: () {
                  CityExplorationSheet.show(context);
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8b. GPS Art Runs
              _ToolTile(
                icon: Icons.brush_rounded,
                title: 'GPS Art Runs',
                subtitle: 'Trace Heart, Star, Paw or Initial loops on streets',
                accentColor: AppColors.accent,
                onTap: () {
                  GpsArtSheet.show(
                    context,
                    origin: const LatLng(51.5074, -0.1278),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8c. Run Postcards
              _ToolTile(
                icon: Icons.add_location_alt_rounded,
                title: 'Run Postcards',
                subtitle: 'Drop personal map-diary notes at your location',
                accentColor: AppColors.accent,
                onTap: () {
                  RunPostcardSheet.show(
                    context,
                    currentLocation: const LatLng(51.5074, -0.1278),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8d. Cadence DJ
              ValueListenableBuilder<bool>(
                valueListenable: CadenceDjService().isActiveNotifier,
                builder: (context, djActive, _) => _ToolTile(
                  icon: Icons.music_note_rounded,
                  title: djActive ? 'Cadence DJ (On · 170 SPM)' : 'Cadence DJ',
                  subtitle:
                      'Adaptive synthesized beat synced to target cadence',
                  accentColor: AppColors.accent,
                  onTap: () {
                    if (djActive) {
                      CadenceDjService().stop();
                    } else {
                      CadenceDjService().start(targetSpm: 170);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8e. Inclusive Audio-Haptic Navigation
              ValueListenableBuilder<bool>(
                valueListenable: AudioHapticNavService().enabledNotifier,
                builder: (context, navEnabled, _) => _ToolTile(
                  icon: Icons.hearing_rounded,
                  title: navEnabled
                      ? 'Audio-Haptic Nav (Active)'
                      : 'Audio-Haptic Nav',
                  subtitle: 'Eyes-free turn tones & vibration cues along loops',
                  accentColor: AppColors.accent,
                  onTap: () {
                    AudioHapticNavService().setEnabled(!navEnabled);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8f. Co-op Pincer Claim
              _ToolTile(
                icon: Icons.group_work_rounded,
                title: 'Co-op Pincer Claim',
                subtitle: 'Run opposite halves of a loop with a partner',
                accentColor: AppColors.accent,
                onTap: () {
                  PincerCoopSheet.show(context, runnerName: 'Athlete');
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8g. Neighbourhood Wars
              _ToolTile(
                icon: Icons.grid_view_rounded,
                title: 'Neighbourhood Wars',
                subtitle: 'Weekly crew battles over geohash neighborhood cells',
                accentColor: AppColors.accent,
                onTap: () {
                  NeighbourhoodWarsSheet.show(context);
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              // 8h. Event Zones (Sunday Park Sprint)
              _ToolTile(
                icon: Icons.timer_rounded,
                title: 'Event Zones',
                subtitle: 'Sunday Park Sprint live timed area competition',
                accentColor: AppColors.accent,
                onTap: () {
                  EventZoneSheet.show(
                    context,
                    center: const LatLng(51.5074, -0.1278),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.s8),

              if (onActivateSweatLock != null) ...[
                _ToolTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Sweat lock (pocket guard)',
                  subtitle: 'Lock display in high-contrast mode against accidental taps',
                  accentColor: AppColors.accent,
                  onTap: onActivateSweatLock!,
                ),
                const SizedBox(height: AppSpacing.s8),
              ],

              if (onOpenRouteFlyover != null) ...[
                _ToolTile(
                  icon: Icons.flight_takeoff_rounded,
                  title: 'Route flyover replay',
                  subtitle:
                      'Cinematic animated playback of your recorded route',
                  accentColor: AppColors.accent,
                  onTap: onOpenRouteFlyover!,
                ),
                const SizedBox(height: AppSpacing.s8),
              ],

              // 9. Emergency SOS Trigger
              _ToolTile(
                icon: Icons.emergency_rounded,
                title: 'Emergency SOS',
                subtitle: 'Trigger distress alert with GPS coordinates',
                accentColor: AppColors.error,
                isDestructive: true,
                onTap: onTriggerSos,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final bool isDestructive;
  final VoidCallback onTap;

  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title: $subtitle',
      child: InkWell(
        onTap: () {
          onTap();
        },
        borderRadius: AppRadius.br16,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s10,
          ),
          decoration: BoxDecoration(
            color: isDestructive
                ? AppColors.error.withValues(alpha: 0.06)
                : AppColors.surface2,
            borderRadius: AppRadius.br16,
            border: Border.all(
              color: isDestructive
                  ? AppColors.error.withValues(alpha: 0.25)
                  : AppColors.borderSubtle,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: isDestructive
                      ? AppColors.error.withValues(alpha: 0.14)
                      : accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(child: Icon(icon, color: accentColor, size: 20)),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppText.bodyMedium.copyWith(
                        color: isDestructive
                            ? AppColors.error
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Icon(
                Icons.chevron_right_rounded,
                color: isDestructive
                    ? AppColors.error.withValues(alpha: 0.6)
                    : AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
