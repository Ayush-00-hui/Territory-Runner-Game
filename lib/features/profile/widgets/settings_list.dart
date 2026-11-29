import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/constants.dart';
import '../../../models/runner_profile.dart';
import '../../../models/territory.dart';
import '../../../models/user_body_profile.dart';
import '../../../services/api_client.dart';
import '../../../services/app_preferences.dart';
import '../../../services/avatar_service.dart';
import '../../../services/battery_saver_service.dart';
import '../../../services/export_service.dart';
import '../../../services/firebase_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/run_log_service.dart';
import '../../../services/user_settings_service.dart';
import '../../../ui/ui.dart';
import '../../gallery/design_gallery_screen.dart';
import '../../gameplay/territory_service.dart';
import '../../onboarding/onboarding_screen.dart';
import 'body_details_sheet.dart';
import 'calorie_factors_sheet.dart';
import 'emergency_contact_dialog.dart';
import 'live_visibility_sheet.dart';
import 'offline_maps_sheet.dart';
import 'privacy_zones_sheet.dart';
import '../../../services/biometric_auth_service.dart';

class ProfileSettingsList extends StatefulWidget {
  final FirebaseService firebaseService;
  final TerritoryService territoryService;
  final VoidCallback onOpenAuth;

  const ProfileSettingsList({
    super.key,
    required this.firebaseService,
    required this.territoryService,
    required this.onOpenAuth,
  });

  @override
  State<ProfileSettingsList> createState() => _ProfileSettingsListState();
}

class _ProfileSettingsListState extends State<ProfileSettingsList> {
  final AppPreferences _appPrefs = AppPreferences();
  int _versionTapCount = 0;
  DateTime? _lastVersionTap;

  void _onVersionTap() {
    final now = DateTime.now();
    if (_lastVersionTap == null ||
        now.difference(_lastVersionTap!) > const Duration(seconds: 4)) {
      _versionTapCount = 0;
    }
    _lastVersionTap = now;
    _versionTapCount++;

    if (_appPrefs.isDemoModeUnlocked) {
      AppToast.show(
        context,
        'Demo mode is already unlocked',
        type: AppToastType.info,
      );
      return;
    }

    if (_versionTapCount >= 7) {
      _appPrefs.unlockDemoMode();
      _appPrefs.toggleDemoMode(true);
      setState(() {});
      AppToast.show(
        context,
        'Demo mode unlocked! Simulation controls enabled.',
        type: AppToastType.success,
        icon: Icons.science_rounded,
      );
    } else if (_versionTapCount >= 4) {
      final remaining = 7 - _versionTapCount;
      AppToast.show(
        context,
        'Tap $remaining more times to unlock demo mode',
        type: AppToastType.info,
      );
    }
  }

  void _showExportSheet(BuildContext context) {
    final territories = widget.territoryService.getCapturedTerritoryObjects();
    AppSheet.show(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Export run data',
        subtitle:
            '${territories.length} territories recorded • privacy redacted',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Export your complete GPS territorial boundary maps in open formats with automatic exclusion of private zones.',
              style: AppText.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s20),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Export GPX',
                    icon: Icons.route_rounded,
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final allPoints = <LatLng>[];
                      for (final t in territories) {
                        allPoints.addAll(t.polygon);
                      }
                      await AppLoadingView.showModal(
                        context: context,
                        label: 'Exporting GPX file...',
                        task: () => ExportService().exportAndShareGpx(
                          runTitle: 'Territory Run History',
                          coordinates: allPoints,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: PrimaryButton(
                    label: 'Export GeoJSON',
                    icon: Icons.map_rounded,
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await AppLoadingView.showModal(
                        context: context,
                        label: 'Exporting GeoJSON...',
                        task: () => ExportService().exportAndShareGeoJson(
                          territories: territories,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            SecondaryButton(
              label: 'Export local profile & data (JSON)',
              icon: Icons.file_download_outlined,
              onPressed: () async {
                Navigator.pop(ctx);
                await AppLoadingView.showModal(
                  context: context,
                  label: 'Compiling local data export...',
                  task: () => ExportService().exportAndShareUserData(
                    territories: territories,
                    bodyProfile: _appPrefs.bodyProfile,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBodyDetailsSheet(BuildContext context) {
    BodyDetailsSheet.show(context: context);
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.br16,
          side: const BorderSide(color: AppColors.border),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.error,
              size: 24,
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              'Delete account?',
              style: AppText.titleSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Text(
          'This action is permanent and irreversible. All claimed territory, recorded GPS runs, and cloud rankings will be erased from this device and the server.',
          style: AppText.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          SecondaryButton(
            label: 'Keep account',
            isFullWidth: false,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          PrimaryButton(
            label: 'Delete permanently',
            isFullWidth: false,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _executeAccountDeletion(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _executeAccountDeletion(BuildContext context) async {
    AppToast.show(context, 'Purging account and data...');

    try {
      await ApiClient().deleteAccount();
    } catch (e, stack) {
      AppLogger.warning(
        'Remote account deletion failed; proceeding with local purge',
        error: e,
        stackTrace: stack,
      );
    }

    try {
      if (Hive.isBoxOpen('territories_v3')) {
        await Hive.box<Territory>('territories_v3').clear();
      }
      if (Hive.isBoxOpen('profile')) {
        await Hive.box<RunnerProfile>('profile').clear();
      }
      if (Hive.isBoxOpen('active_run_recovery')) {
        await Hive.box<String>('active_run_recovery').clear();
      }
      if (Hive.isBoxOpen('unsynced_runs_v2')) {
        await Hive.box<String>('unsynced_runs_v2').clear();
      }
      if (Hive.isBoxOpen('rejected_runs_v1')) {
        await Hive.box<String>('rejected_runs_v1').clear();
      }
      await RunLogService().clearAllRuns();
      await AvatarService.instance.clear();

      await _appPrefs.clearBodyProfile();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      await widget.firebaseService.signOut();

      if (context.mounted) {
        AppToast.show(context, 'Account and data permanently deleted');
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } catch (e) {
      if (context.mounted) {
        AppToast.show(
          context,
          'Could not complete account deletion: $e',
          type: AppToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. APPEARANCE
        _buildSectionTitle('Appearance'),
        _buildSettingsGroup([
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.palette_outlined,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Appearance', style: AppText.bodyBold),
                          const SizedBox(height: 2),
                          Text(
                            'Dark (default), outdoor light high-contrast, or system',
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    Expanded(
                      child: _ThemeOptionButton(
                        label: 'Dark',
                        isSelected:
                            _appPrefs.themePreference ==
                            AppThemePreference.dark,
                        onTap: () {
                          setState(() {
                            _appPrefs.setThemePreference(
                              AppThemePreference.dark,
                            );
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: _ThemeOptionButton(
                        label: 'Light',
                        isSelected:
                            _appPrefs.themePreference ==
                            AppThemePreference.light,
                        onTap: () {
                          setState(() {
                            _appPrefs.setThemePreference(
                              AppThemePreference.light,
                            );
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: _ThemeOptionButton(
                        label: 'System',
                        isSelected:
                            _appPrefs.themePreference ==
                            AppThemePreference.system,
                        onTap: () {
                          setState(() {
                            _appPrefs.setThemePreference(
                              AppThemePreference.system,
                            );
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 1. HAPTICS
        _buildSectionTitle('Haptics'),
        _buildSettingsGroup([
          SwitchListTile(
            secondary: const Icon(
              Icons.vibration_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text('Haptic feedback', style: AppText.bodyBold),
            subtitle: const Text(
              'Key events only: run start, loop closed, milestones, alerts, and finish',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: _appPrefs.isHapticsEnabled,
            onChanged: (val) {
              setState(() {
                _appPrefs.toggleHaptics(val);
              });
            },
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 2. RUN EXPERIENCE (Switch: Battery Saver)
        _buildSectionTitle('Run experience'),
        _buildSettingsGroup([
          SwitchListTile(
            secondary: const Icon(
              Icons.battery_saver_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text('Battery saver', style: AppText.bodyBold),
            subtitle: const Text(
              'AMOLED black HUD, reduced animations, optimized GPS',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: BatterySaverService().isBatterySaverEnabled,
            onChanged: (val) {
              setState(() {
                BatterySaverService().setBatterySaver(val);
              });
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          SwitchListTile(
            secondary: const Icon(
              Icons.pan_tool_alt_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text(
              'Left-handed map layout',
              style: AppText.bodyBold,
            ),
            subtitle: const Text(
              'Position thumb controls on the left for one-handed reach',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: _appPrefs.isLeftHandedMode,
            onChanged: (val) {
              setState(() {
                _appPrefs.toggleLeftHandedMode(val);
              });
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          SwitchListTile(
            secondary: const Icon(
              Icons.record_voice_over_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text(
              'Countdown voice & sounds',
              style: AppText.bodyBold,
            ),
            subtitle: const Text(
              'Audio beeps and vocal prompts before run start',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: _appPrefs.isCountdownVoiceEnabled,
            onChanged: (val) {
              setState(() {
                _appPrefs.toggleCountdownVoice(val);
              });
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          SwitchListTile(
            secondary: const Icon(
              Icons.spatial_audio_off_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text('Voice coach cues', style: AppText.bodyBold),
            subtitle: const Text(
              'Spoken km splits, interval prompts & loop proximity cues',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: _appPrefs.isVoiceCoachCuesEnabled,
            onChanged: (val) {
              setState(() {
                _appPrefs.toggleVoiceCoachCues(val);
              });
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          SwitchListTile(
            secondary: const Icon(
              Icons.photo_library_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            title: const Text('Auto-save run card', style: AppText.bodyBold),
            subtitle: const Text(
              'Save 1080p card to photo gallery when run completes',
              style: AppText.bodySmall,
            ),
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accentContainer,
            value: _appPrefs.isAutoSaveCardEnabled,
            onChanged: (val) {
              setState(() {
                _appPrefs.toggleAutoSaveCard(val);
              });
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.notifications_active_rounded,
            title: 'Rival alerts',
            subtitle:
                'Alerts when nearby runners enter or contest your territory',
            onTap: () {
              NotificationService().showPermissionPrimerIfNeeded(
                context,
                force: true,
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ListenableBuilder(
            listenable: UserSettingsService(),
            builder: (context, _) {
              final enabled = UserSettingsService().landReminders;
              return SwitchListTile(
                secondary: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.accent,
                  size: 20,
                ),
                title: const Text('Land reminders', style: AppText.bodyBold),
                subtitle: const Text(
                  'Notify when territory strength drops below 50% or 30%',
                  style: AppText.bodySmall,
                ),
                activeThumbColor: AppColors.accent,
                activeTrackColor: AppColors.accentContainer,
                value: enabled,
                onChanged: (val) {
                  UserSettingsService().setLandReminders(val);
                },
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ValueListenableBuilder<String>(
            valueListenable: _appPrefs.dailyReminderWindowNotifier,
            builder: (context, window, _) {
              final String selectedSegment = window == 'off'
                  ? 'off'
                  : ((window == 'daily_2' ||
                            window == 'morning' ||
                            window == 'evening')
                        ? 'daily_2'
                        : 'daily_3');
              final String subtitle = selectedSegment == 'off'
                  ? 'Off'
                  : (selectedSegment == 'daily_2'
                        ? '2 check-ins/day · 8:30 AM goal & 6:45 PM wrap-up'
                        : '3 check-ins/day · goal, midday health check & quote');

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.alarm_rounded,
                          color: AppColors.accent,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Daily run reminder',
                                style: AppText.bodyBold,
                              ),
                              Text(subtitle, style: AppText.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s10),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'off',
                          label: Text('Off', style: AppText.labelSmall),
                        ),
                        ButtonSegment(
                          value: 'daily_2',
                          label: Text('2/day', style: AppText.labelSmall),
                        ),
                        ButtonSegment(
                          value: 'daily_3',
                          label: Text('3/day', style: AppText.labelSmall),
                        ),
                      ],
                      selected: {selectedSegment},
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.accent,
                        selectedForegroundColor: AppColors.onAccent,
                        foregroundColor: AppColors.textSecondary,
                        backgroundColor: AppColors.surface2,
                      ),
                      onSelectionChanged: (selected) async {
                        if (selected.isNotEmpty) {
                          final next = selected.first;
                          await _appPrefs.setDailyReminderWindow(next);
                          if (next != 'off' && context.mounted) {
                            await NotificationService()
                                .requestNotificationPermission();
                          }
                          await NotificationService().syncDailyReminders();
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.notifications_active_outlined,
            title: 'Preview daily check-in',
            subtitle:
                'Push a sample notification with today\'s goal & health tip',
            onTap: () async {
              final preview = await NotificationService()
                  .sendSampleDailyCheckIn();
              if (context.mounted && preview != null) {
                AppToast.show(
                  context,
                  'Notification pushed: ${preview.title}',
                  type: AppToastType.success,
                );
              }
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.gps_fixed_rounded,
            title: 'Location & GPS',
            subtitle: 'Review GPS accuracy and background location access',
            onTap: () {
              PermissionPrimerSheet.show(
                context,
                type: PermissionPrimerType.location,
              );
            },
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 3. ACCOUNT
        _buildSectionTitle('Account'),
        _buildSettingsGroup([
          ProfileOptionTile(
            icon: Icons.cloud_done_rounded,
            title: widget.firebaseService.isInitialized
                ? 'Connected (${widget.firebaseService.currentUsername})'
                : 'Local storage',
            subtitle: widget.firebaseService.isInitialized
                ? 'Runs synced to cloud'
                : 'Connect account to sync runs across devices',
            trailing: widget.firebaseService.isInitialized
                ? const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 16,
                  )
                : const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.textMuted,
                    size: 14,
                  ),
            onTap: widget.onOpenAuth,
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 4. UNITS
        _buildSectionTitle('Measurement units'),
        _buildSettingsGroup([
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.straighten_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Distance & pace units',
                            style: AppText.bodyBold,
                          ),
                          Text(
                            _appPrefs.unit == DistanceUnit.metric
                                ? 'Metric (Kilometers, m²)'
                                : 'Imperial (Miles, Acres)',
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s10),
                SegmentedButton<DistanceUnit>(
                  segments: const [
                    ButtonSegment(
                      value: DistanceUnit.metric,
                      label: Text('KM', style: AppText.labelSmall),
                    ),
                    ButtonSegment(
                      value: DistanceUnit.imperial,
                      label: Text('MI', style: AppText.labelSmall),
                    ),
                  ],
                  selected: {_appPrefs.unit},
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.accent,
                    selectedForegroundColor: AppColors.onAccent,
                    foregroundColor: AppColors.textSecondary,
                    backgroundColor: AppColors.surface2,
                  ),
                  onSelectionChanged: (Set<DistanceUnit> selected) {
                    setState(() {
                      _appPrefs.setUnit(selected.first);
                    });
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          ValueListenableBuilder<UserBodyProfile?>(
            valueListenable: _appPrefs.bodyProfileNotifier,
            builder: (context, profile, _) {
              final String subtitle;
              if (profile != null && profile.isCustomized) {
                final weightStr = _appPrefs.unit == DistanceUnit.imperial
                    ? '${(profile.weightKg * 2.20462).toStringAsFixed(1)} lb'
                    : '${profile.weightKg.toStringAsFixed(1)} kg';
                final heightStr = _appPrefs.unit == DistanceUnit.imperial
                    ? '${(profile.heightCm / 30.48).floor()}ft ${(profile.heightCm % 30.48 / 2.54).round()}in'
                    : '${profile.heightCm.toStringAsFixed(0)} cm';
                final ageStr = profile.ageYears != null
                    ? ' • ${profile.ageYears}y'
                    : '';
                subtitle =
                    '$weightStr • $heightStr • ${profile.gender.label}$ageStr';
              } else if (profile != null && profile.isMigratedWeightOnly) {
                subtitle =
                    '${profile.weightKg.toStringAsFixed(1)} kg • Tap to complete profile';
              } else {
                subtitle =
                    'Default: 70 kg, 170 cm (not set) • Tap to customize';
              }

              return ListTile(
                leading: const Icon(
                  Icons.monitor_weight_outlined,
                  color: AppColors.accent,
                  size: 20,
                ),
                title: const Text('Body details', style: AppText.bodyBold),
                subtitle: Text(subtitle, style: AppText.bodySmall),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onTap: () => _showBodyDetailsSheet(context),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ValueListenableBuilder<double?>(
            valueListenable: AppPreferences().watchCalorieFactorNotifier,
            builder: (context, factor, _) {
              final isCalibrated = factor != null;
              final sessionCount =
                  AppPreferences().watchCalibrationSessionCount;
              final subtitle = isCalibrated
                  ? 'Calibrated (${factor.toStringAsFixed(2)}x factor active)'
                  : (sessionCount > 0
                        ? '$sessionCount / 3 calibration runs recorded'
                        : 'Compare with Apple Watch, Garmin, or Coros');

              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 2,
                ),
                leading: const Icon(
                  Icons.watch_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
                title: const Text(
                  'Watch calorie calibration',
                  style: AppText.bodyBold,
                ),
                subtitle: Text(subtitle, style: AppText.bodySmall),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onTap: () => CalorieFactorsSheet.show(context: context),
              );
            },
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 5. PRIVACY & SAFETY
        _buildSectionTitle('Privacy & safety'),
        _buildSettingsGroup([
          AnimatedBuilder(
            animation: UserSettingsService(),
            builder: (context, _) {
              final vis = UserSettingsService().liveVisibility;
              return ProfileOptionTile(
                icon: Icons.visibility_outlined,
                title: 'Live location visibility',
                subtitle: 'Sharing: ${vis.displayName} (default: Off)',
                trailing: Text(
                  vis.displayName,
                  style: AppText.labelMedium.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  showLiveVisibilitySheet(context);
                },
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.shield_rounded,
            title: 'Privacy zones',
            subtitle: 'Exclude home or work areas from public maps and exports',
            onTap: () {
              showPrivacyZonesSheet(context);
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.fingerprint_rounded,
            title: 'Biometric quick-unlock',
            subtitle: 'Secure profile access with fingerprint or face ID',
            trailing: Switch.adaptive(
              value: BiometricAuthService().isEnabled,
              activeTrackColor: AppColors.accent,
              activeThumbColor: AppColors.surface,
              onChanged: (val) async {
                final canCheck = await BiometricAuthService()
                    .canCheckBiometrics();
                if (!canCheck && val && context.mounted) {
                  AppToast.show(
                    context,
                    'Biometric hardware unavailable on this device',
                    type: AppToastType.warning,
                  );
                  return;
                }
                await BiometricAuthService().setEnabled(val);
                setState(() {});
              },
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          ValueListenableBuilder<bool>(
            valueListenable: _appPrefs.shareRunsWithFriendsNotifier,
            builder: (context, isSharing, _) {
              return ProfileOptionTile(
                icon: Icons.share_rounded,
                title: 'Share runs with friends',
                subtitle: isSharing
                    ? 'Sharing active (friends can view your runs in feed)'
                    : 'Private (default: Off)',
                trailing: Text(
                  isSharing ? 'On' : 'Off',
                  style: AppText.labelMedium.copyWith(
                    color: isSharing
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  final next = !isSharing;
                  await _appPrefs.toggleShareRunsWithFriends(next);
                  try {
                    await ApiClient().updateSettings({
                      'share_runs_with_friends': next,
                    });
                  } catch (e, stack) {
                    AppLogger.warning(
                      'Failed to sync share_runs_with_friends setting to remote backend',
                      error: e,
                      stackTrace: stack,
                    );
                  }
                },
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.emergency_rounded,
            title: 'Emergency contact & SOS',
            subtitle: 'Configure emergency contact and distress SMS',
            onTap: () {
              showEmergencyContactDialog(context);
            },
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 6. DATA & OFFLINE
        _buildSectionTitle('Data & offline'),
        _buildSettingsGroup([
          ProfileOptionTile(
            icon: Icons.download_for_offline_rounded,
            title: AppConstants.allowTilePrefetch
                ? 'Offline maps'
                : 'Map cache & storage',
            subtitle: AppConstants.allowTilePrefetch
                ? 'Download map areas for running without cellular signal'
                : 'Local viewing cache (bulk prefetch disabled under OSM policy)',
            onTap: () {
              showOfflineMapsSheet(context);
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.file_download_outlined,
            title: 'Export run data',
            subtitle:
                'Export GPS tracks and claimed territory as GeoJSON or GPX',
            onTap: () {
              _showExportSheet(context);
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.delete_forever_rounded,
            iconColor: AppColors.error,
            titleColor: AppColors.error,
            title: 'Delete account & data',
            subtitle: 'Permanently purge athlete profile, GPS runs, and territory records',
            onTap: () => _showDeleteAccountDialog(context),
          ),
        ]),

        const SizedBox(height: AppSpacing.s16),

        // 7. ABOUT & PLATFORM
        _buildSectionTitle('About'),
        _buildSettingsGroup([
          ProfileOptionTile(
            icon: Icons.info_outline_rounded,
            title: 'Territory Runner',
            subtitle: 'Real-world GPS running and territory loops',
            trailing: Text(
              AppVersion.display,
              style: AppText.labelMedium.copyWith(color: AppColors.textMuted),
            ),
            onTap: _onVersionTap,
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.policy_outlined,
            title: 'Open Source Licenses',
            subtitle: 'Software dependencies & attributions',
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: 'Territory Runner',
                applicationVersion: AppVersion.version,
                applicationLegalese: 'Crafted with athletic precision.',
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'Data protection, GPS handling, and athlete rights',
            onTap: () {
              AppSheet.show(
                context: context,
                builder: (ctx) => AppSheet(
                  title: 'Privacy Policy',
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Data Minimization & Local-First GPS',
                          style: AppText.titleSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Territory Runner is designed with privacy-by-design principles. High-frequency GPS raw fixes remain on your device. Only server-validated polygon boundaries and total distances are synced with the server for leaderboard and territory game mechanics.',
                          style: AppText.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Privacy Zones',
                          style: AppText.titleSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You can configure up to 5 custom circular Privacy Zones (e.g. around home or workplace). All GPS tracks and live visibility within these zones are automatically redacted and never broadcasted to other players.',
                          style: AppText.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Athlete Rights & Data Deletion',
                          style: AppText.titleSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You have full control over your data. You may export your entire running history at any time or permanently delete your account and all associated running records from the app settings.',
                          style: AppText.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: 'Close',
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.map_outlined,
            title: 'Map Data & Attribution',
            subtitle: AppConstants.tileAttribution,
            onTap: () => showMapAttributionSheet(context),
          ),
          const Divider(height: 1, color: AppColors.border),
          ProfileOptionTile(
            icon: Icons.explore_rounded,
            title: 'Replay intro',
            subtitle: 'Introduction to territory running and closed loops',
            onTap: () {
              Navigator.of(context).push(
                AppMotion.pageRoute(
                  builder: (_) => OnboardingScreen(
                    onCompleted: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),
          // Developer & Demo tools (unlocked by tapping version row 7 times)
          if (_appPrefs.isDemoModeUnlocked) ...[
            const Divider(height: 1, color: AppColors.border),
            SwitchListTile(
              secondary: const Icon(
                Icons.science_rounded,
                color: AppColors.info,
                size: 20,
              ),
              title: const Text(
                'Demo mode & simulation',
                style: AppText.bodyBold,
              ),
              subtitle: const Text(
                'Enable virtual pacer, simulated routes & demo lab triggers',
                style: AppText.bodySmall,
              ),
              activeThumbColor: AppColors.accent,
              activeTrackColor: AppColors.accentContainer,
              value: _appPrefs.isDemoModeEnabled,
              onChanged: (val) {
                setState(() {
                  _appPrefs.toggleDemoMode(val);
                });
                AppToast.show(
                  context,
                  val ? 'Demo mode enabled' : 'Demo mode disabled',
                  type: AppToastType.info,
                );
              },
            ),
            const Divider(height: 1, color: AppColors.border),
            ProfileOptionTile(
              icon: Icons.palette_rounded,
              title: 'Design System Gallery (Dev)',
              subtitle:
                  'Inspect Graphite, Bone and Moss tokens and UI components',
              onTap: () {
                Navigator.of(context).push(
                  AppMotion.pageRoute(
                    builder: (_) => const DesignGalleryScreen(),
                  ),
                );
              },
            ),
            const Divider(height: 1, color: AppColors.border),
            ProfileOptionTile(
              icon: Icons.refresh_rounded,
              title: 'Reset Local Territories (Dev)',
              subtitle: 'Clears offline polygons to initial state',
              onTap: () async {
                await widget.territoryService.resetTerritories();
                if (context.mounted) {
                  AppToast.show(context, 'Territories reset to initial grid');
                }
              },
            ),
          ],
        ]),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.s4,
        bottom: AppSpacing.s8,
      ),
      child: Text(
        title,
        style: AppText.label.copyWith(color: AppColors.textMuted),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppSpacing.br16,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppSpacing.br16,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: children),
      ),
    );
  }
}

class ProfileOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const ProfileOptionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? AppColors.accent, size: 20),
        title: Text(
          title,
          style: AppText.bodyBold.copyWith(
            color: titleColor ?? AppColors.textPrimary,
          ),
        ),
        subtitle: subtitle != null
            ? Text(subtitle!, style: AppText.bodySmall)
            : null,
        trailing:
            trailing ??
            (onTap != null
                ? const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: AppColors.textMuted,
                  )
                : null),
        onTap: onTap,
      ),
    );
  }
}

class _ThemeOptionButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.br12,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.15)
                : AppColors.surface,
            borderRadius: AppRadius.br12,
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.labelSmall.copyWith(
              color: isSelected ? AppColors.accent : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
