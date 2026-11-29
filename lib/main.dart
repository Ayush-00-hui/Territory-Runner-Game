import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/onboarding/onboarding_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/map/map_screen.dart';
import 'models/territory.dart';
import 'models/runner_profile.dart';
import 'models/training_plan.dart';

import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import 'features/coach/llm_coach_service.dart';
import 'features/coach/pace_prediction_service.dart';
import 'features/gameplay/territory_service.dart';
import 'features/home/home_screen.dart';
import 'features/routing/route_service.dart';
import 'services/api_client.dart';
import 'services/app_preferences.dart';
import 'services/avatar_service.dart';
import 'services/battery_saver_service.dart';
import 'services/exploration_service.dart';
import 'services/export_service.dart';
import 'services/firebase_service.dart';
import 'services/gallery_saver_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/privacy_zone_service.dart';
import 'services/run_log_service.dart';
import 'services/run_recovery_service.dart';
import 'services/safety_service.dart';
import 'services/sync_queue.dart';
import 'services/tile_cache_service.dart';
import 'services/training_plan_service.dart';
import 'services/user_settings_service.dart';
import 'services/websocket_service.dart';
import 'ui/ui.dart';
export 'ui/ui.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Configure edge-to-edge system UI styling for Android 15/16 and modern devices
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );

      // 1. Intercept Flutter framework rendering and layout errors
      FlutterError.onError = (FlutterErrorDetails details) {
        AppLogger.error(
          'FlutterError: ${details.exceptionAsString()}',
          tag: 'FlutterError',
          error: details.exception,
          stackTrace: details.stack,
        );
        if (kDebugMode) {
          FlutterError.dumpErrorToConsole(details);
        }
      };

      // 2. Present calm, non-red fallback screen
      ErrorWidget.builder = (FlutterErrorDetails details) {
        return CalmErrorScreen(details: details);
      };

      // 3. Intercept uncaught platform and asynchronous dispatcher errors
      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        AppLogger.error(
          'PlatformDispatcher unhandled error: $error',
          tag: 'PlatformDispatcher',
          error: error,
          stackTrace: stack,
        );
        return true; // Marked as handled
      };

      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(TerritoryAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(RunnerProfileAdapter());
      }
      await Hive.openBox<Territory>('territories_v3');
      await Hive.openBox<RunnerProfile>('profile');
      await RunRecoveryService().init();
      await RunLogService().init();
      await ExplorationService().init();
      await AvatarService.instance.init();
      await Hive.openBox<String>(TrainingPlanService.boxName);
      await AppPreferences().init();
      await SyncQueueService().ensureInitialized();

      // Load package metadata
      unawaited(AppVersion.init());

      // Immediately render UI — zero splash screen blocking!
      runApp(
        MultiProvider(
          providers: [
            Provider<LocationService>(create: (_) => LocationService()),
            Provider<TerritoryService>(create: (_) => TerritoryService()),
            Provider<ApiClient>(create: (_) => ApiClient()),
            Provider<RunRecoveryService>(create: (_) => RunRecoveryService()),
            Provider<RunLogService>(create: (_) => RunLogService()),
            Provider<SyncQueueService>(create: (_) => SyncQueueService()),
            Provider<WebSocketService>(create: (_) => WebSocketService()),
            Provider<RouteService>(create: (_) => RouteService()),
            Provider<LLMCoachService>(create: (_) => LLMCoachService()),
            Provider<PacePredictionService>(
              create: (_) => PacePredictionService(),
            ),
            Provider<AppPreferences>(create: (_) => AppPreferences()),
            Provider<FirebaseService>(create: (_) => FirebaseService()),
            Provider<NotificationService>(create: (_) => NotificationService()),
            Provider<UserSettingsService>(create: (_) => UserSettingsService()),
            Provider<TileCacheService>(create: (_) => TileCacheService()),
            Provider<SafetyService>(create: (_) => SafetyService()),
            Provider<PrivacyZoneService>(create: (_) => PrivacyZoneService()),
            Provider<GallerySaverService>(create: (_) => GallerySaverService()),
            Provider<ExportService>(create: (_) => ExportService()),
            Provider<BatterySaverService>(create: (_) => BatterySaverService()),
            ChangeNotifierProvider<MapRunController>(
              create: (_) => MapRunController(),
            ),
          ],
          child: const TerritoryApp(),
        ),
      );

      // Initialize Firebase and push notifications asynchronously in background
      _initServicesAsync();
    },
    (Object error, StackTrace stack) {
      AppLogger.error(
        'Zone-level unhandled exception: $error',
        tag: 'ZoneGuard',
        error: error,
        stackTrace: stack,
      );
    },
  );
}

void _initServicesAsync() async {
  try {
    await FirebaseService().initialize().timeout(const Duration(seconds: 3));
    // Enable Crashlytics in production when Firebase is initialized
    AppLogger.setCrashlyticsEnabled(true);
  } catch (e, st) {
    AppLogger.warning(
      'Firebase init skipped/timed out: $e',
      tag: 'main',
      error: e,
      stackTrace: st,
    );
  }
  try {
    await NotificationService().initialize().timeout(
      const Duration(seconds: 3),
    );
  } catch (e, st) {
    AppLogger.warning(
      'NotificationService init skipped/timed out: $e',
      tag: 'main',
      error: e,
      stackTrace: st,
    );
  }
  try {
    await UserSettingsService().init().timeout(const Duration(seconds: 3));
  } catch (e, st) {
    AppLogger.warning(
      'UserSettingsService init skipped/timed out: $e',
      tag: 'main',
      error: e,
      stackTrace: st,
    );
  }
  try {
    await PrivacyZoneService().loadZones().timeout(const Duration(seconds: 3));
  } catch (e, st) {
    AppLogger.warning(
      'PrivacyZoneService init skipped/timed out: $e',
      tag: 'main',
      error: e,
      stackTrace: st,
    );
  }
}

/// Deprecated in U1 for instant, zero-delay run start.
/// Tapping start tracking activates the HUD in one frame (<100ms) with quiet inline status.
@Deprecated('Use instant inline HUD activation instead (U1)')
void showRunStartAnimation(BuildContext context) {}

class TerritoryApp extends StatefulWidget {
  const TerritoryApp({super.key});

  @override
  State<TerritoryApp> createState() => _TerritoryAppState();
}

class _TerritoryAppState extends State<TerritoryApp> {
  bool _isAuthenticated = false;
  bool _hasCompletedOnboarding = true;
  late final FirebaseService _firebaseService;

  @override
  void initState() {
    super.initState();
    _firebaseService = FirebaseService();
    // Only bypass to MainScreen if genuinely signed in with Firebase/Google
    _isAuthenticated = _firebaseService.isSignedIn;
    _firebaseService.authStateVersionNotifier.addListener(_onAuthStateSignal);

    // Check onboarding completion for unauthenticated runners
    SharedPreferences.getInstance().then((prefs) {
      final completed =
          prefs.getBool(OnboardingScreen.prefsKeyCompleted) ?? false;
      if (mounted && !completed && !_isAuthenticated) {
        setState(() {
          _hasCompletedOnboarding = false;
        });
      }
    });
  }

  void _onAuthStateSignal() {
    if (!mounted) return;
    final signedIn = _firebaseService.isSignedIn;
    if (_isAuthenticated != signedIn) {
      setState(() {
        _isAuthenticated = signedIn;
      });
    }
  }

  @override
  void dispose() {
    _firebaseService.authStateVersionNotifier.removeListener(
      _onAuthStateSignal,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget homeWidget;
    if (_isAuthenticated) {
      homeWidget = const MainScreen();
    } else if (!_hasCompletedOnboarding) {
      homeWidget = OnboardingScreen(
        onCompleted: () {
          setState(() {
            _hasCompletedOnboarding = true;
          });
        },
      );
    } else {
      homeWidget = AuthScreen(
        onAuthenticated: () {
          setState(() {
            _isAuthenticated = true;
          });
        },
      );
    }

    return ValueListenableBuilder<AppThemePreference>(
      valueListenable: AppPreferences().themePreferenceNotifier,
      builder: (context, themePref, _) {
        return MaterialApp(
          scaffoldMessengerKey: AppToast.messengerKey,
          title: 'Territory Runner',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: AppPreferences().flutterThemeMode,
          home: AppIntroGate(child: homeWidget),
        );
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final Set<int> _loadedTabs = {0};
  StreamSubscription<String>? _notificationSub;
  final ScrollController _homeScrollController = ScrollController();
  final ScrollController _profileScrollController = ScrollController();

  void _onTabSelected(int index) {
    if (!mounted) return;
    if (_selectedIndex == index) {
      // Tapping the active tab scrolls to top
      if (index == 0 && _homeScrollController.hasClients) {
        _homeScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else if (index == 2 && _profileScrollController.hasClients) {
        _profileScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    setState(() {
      AppPreferences().triggerTabSwitchHaptic();
      _selectedIndex = index;
      _loadedTabs.add(index);
    });
  }

  @override
  void initState() {
    super.initState();
    _notificationSub = NotificationService().onAttackedTerritoryTapped.listen((
      _,
    ) {
      _onTabSelected(1);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Ensure returning signed-in runner has permanent unique Runner ID synced from backend
      if (FirebaseService().isSignedIn) {
        unawaited(TerritoryService().syncIdentityWithBackend());
      }
      // Opt-in flow: only prompt for notifications if user has claimed territory
      if (TerritoryService().getCapturedTerritories().isNotEmpty) {
        NotificationService().showPermissionPrimerIfNeeded(context);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-cache core image assets to prevent raster decode jank during runs and tab transitions
    unawaited(
      precacheImage(const AssetImage('assets/icons/logo.png'), context),
    );
    unawaited(
      precacheImage(
        const AssetImage('assets/icons/logo_foreground.png'),
        context,
      ),
    );
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    _homeScrollController.dispose();
    _profileScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: MapScreenFeature.isRunActiveNotifier,
      builder: (context, isRunActive, _) {
        AppToast.bottomOffset = isRunActive ? 0.0 : 76.0;

        return PopScope(
          canPop: !isRunActive && _selectedIndex == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (isRunActive) {
              // Active run exit is guarded by MapScreen confirmation
              return;
            }
            if (_selectedIndex != 0) {
              setState(() => _selectedIndex = 0);
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.bgDeep,
            body: IndexedStack(
              index: _selectedIndex,
              children: [
                TickerMode(
                  enabled: _selectedIndex == 0,
                  child: _loadedTabs.contains(0)
                      ? HomeScreen(
                          isActive: _selectedIndex == 0,
                          onStartRun: () => _onTabSelected(1),
                          onStartWorkout: (PlanWorkoutDay day) {
                            try {
                              Provider.of<MapRunController>(
                                context,
                                listen: false,
                              ).setWorkoutPlan(
                                day.intervalPlan,
                                trainingWorkoutId: day.id,
                              );
                            } catch (e, stack) {
                              AppLogger.warning(
                                'Failed to load workout plan into MapRunController',
                                error: e,
                                stackTrace: stack,
                              );
                            }
                            _onTabSelected(1);
                          },
                          scrollController: _homeScrollController,
                        )
                      : const SizedBox.shrink(),
                ),
                TickerMode(
                  enabled: _selectedIndex == 1,
                  child: _loadedTabs.contains(1)
                      ? MapScreenFeature(isActive: _selectedIndex == 1)
                      : const SizedBox.shrink(),
                ),
                TickerMode(
                  enabled: _selectedIndex == 2,
                  child: _loadedTabs.contains(2)
                      ? ProfilePage(scrollController: _profileScrollController)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            bottomNavigationBar: AnimatedSlide(
              offset: isRunActive ? const Offset(0, 1.2) : Offset.zero,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: AnimatedOpacity(
                opacity: isRunActive ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 180),
                child: isRunActive
                    ? const SizedBox(height: 0)
                    : _buildPremiumBottomNav(context),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPremiumBottomNav(BuildContext context) {
    final palette = context.palette;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s20,
        0,
        AppSpacing.s20,
        bottomPad > 0 ? bottomPad + AppSpacing.s4 : AppSpacing.s12,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0),
          child: Container(
            height: 64.0,
            decoration: BoxDecoration(
              color: palette.surfaceGlass,
              borderRadius: BorderRadius.circular(34.0),
              border: Border.all(
                color: palette.borderSubtle.withValues(alpha: 0.8),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: palette.isLight ? 0.08 : 0.35,
                  ),
                  blurRadius: 20.0,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s6,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Home Tab
                Expanded(
                  child: _buildNavTab(
                    index: 0,
                    icon: Icons.home_rounded,
                    label: 'Home',
                  ),
                ),

                // Prominent Centre Run Action Button
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s10,
                  ),
                  child: Semantics(
                    container: true,
                    button: true,
                    label: 'Start run',
                    excludeSemantics: true,
                    child: _CenterRunAction(
                      isSelected: _selectedIndex == 1,
                      onTap: () {
                        _onTabSelected(1);
                      },
                    ),
                  ),
                ),

                // Profile Tab
                Expanded(
                  child: _buildNavTab(
                    index: 2,
                    icon: Icons.person_rounded,
                    label: 'Profile',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final palette = context.palette;
    final bool isSelected = _selectedIndex == index;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        onTap: () {
          if (_selectedIndex != index) {
            _onTabSelected(index);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          decoration: BoxDecoration(
            color: isSelected
                ? palette.accent.withValues(
                    alpha: palette.isLight ? 0.15 : 0.20,
                  )
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24.0),
            border: isSelected
                ? Border.all(
                    color: palette.accent.withValues(alpha: 0.35),
                    width: 1.0,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? palette.accent : palette.textMuted,
              ),
              const SizedBox(width: AppSpacing.s6),
              Text(
                label,
                style: AppText.labelSmall.copyWith(
                  color: isSelected ? palette.accent : palette.textMuted,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterRunAction extends StatefulWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _CenterRunAction({required this.isSelected, required this.onTap});

  @override
  State<_CenterRunAction> createState() => _CenterRunActionState();
}

class _CenterRunActionState extends State<_CenterRunAction> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scale = _isPressed ? AppMotion.pressScale : 1.0;
    final isSelected = widget.isSelected;

    return AnimatedScale(
      scale: scale,
      duration: AppMotion.duration(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            color: isSelected ? palette.accent : palette.surface2,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? palette.accent : palette.border,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.directions_run_rounded,
                size: 20,
                color: isSelected ? palette.onAccent : palette.accent,
              ),
              const SizedBox(width: AppSpacing.s6),
              Text(
                'Run',
                style: AppText.labelMedium.copyWith(
                  color: isSelected ? palette.onAccent : palette.textPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
