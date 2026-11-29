import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_type.dart';
import '../core/logging/app_logger.dart';
import 'app_preferences.dart';
import 'battery_saver_service.dart';

/// Operational GPS tracking modes balancing positional accuracy and battery longevity.
enum GpsTrackingMode {
  /// Passive idle browsing when not recording a run.
  /// Power-conscious: balanced accuracy, 10s interval, 15m distance filter.
  /// No foreground notification or wake lock.
  idle,

  /// Active high-cadence run recording.
  /// High accuracy: bestForNavigation, 1s interval, 2m distance filter.
  /// Foreground notification with active wake lock.
  activeRun,

  /// Temporary pause during a run session (e.g. traffic light or manual pause).
  /// Balanced accuracy: 5s interval, 10m distance filter.
  /// Notification reflects paused state; wake lock disabled.
  paused,
}

/// Simulation modes for desktop, browser, and indoor development
enum VirtualPacerMode {
  none, // Real GNSS Hardware Stream
  walking, // 5.0 km/h (~1.39 m/s)
  running, // 10.0 km/h (~2.78 m/s)
  sprinting, // 15.0 km/h (~4.17 m/s)
}

/// Operational GPS satellite acquisition status.
enum GpsStatus {
  ready,
  findingGps,
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  error,
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionStreamSubscription;
  final StreamController<Position> _locationController =
      StreamController<Position>.broadcast();
  final ValueNotifier<GpsStatus> gpsStatusNotifier = ValueNotifier<GpsStatus>(
    GpsStatus.findingGps,
  );

  bool _isExplicitSimulation = false;
  bool get isSimulationMode =>
      _isExplicitSimulation ||
      (_pacerMode != VirtualPacerMode.none &&
          AppPreferences().isDemoModeEnabled);
  set isSimulationMode(bool val) {
    _isExplicitSimulation = val;
  }

  VirtualPacerMode _pacerMode = VirtualPacerMode.none;
  GpsTrackingMode _currentTrackingMode = GpsTrackingMode.idle;
  Timer? _simulationTimer;

  // Default simulation start point (e.g., San Francisco)
  double _simLat = 37.7749;
  double _simLng = -122.4194;
  double _simHeading = 45.0; // Moving North-East
  Position? _lastValidPosition;

  Stream<Position> get locationStream => _locationController.stream;
  VirtualPacerMode get pacerMode => _pacerMode;
  GpsTrackingMode get currentTrackingMode => _currentTrackingMode;
  double get simHeading => _simHeading;
  Position? get lastValidPosition => _lastValidPosition;

  /// Checks local storage for first-time permission grant
  Future<bool> isFirstTimePermissionRequest() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool('has_requested_location_permission') ?? false);
  }

  /// Mark that we have requested permission to avoid showing the pre-modal again
  Future<void> markPermissionRequested() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_requested_location_permission', true);
  }

  Future<bool> requestPermission() async {
    final bool isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    if (isTestEnv) {
      gpsStatusNotifier.value = GpsStatus.ready;
      return true;
    }

    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        gpsStatusNotifier.value = GpsStatus.serviceDisabled;
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          gpsStatusNotifier.value = GpsStatus.permissionDenied;
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        gpsStatusNotifier.value = GpsStatus.permissionDeniedForever;
        return false;
      }

      gpsStatusNotifier.value = GpsStatus.ready;
      return true;
    } catch (e) {
      AppLogger.warning(
        'Location permission check failed or unsupported: $e',
        tag: 'LocationService',
      );
      gpsStatusNotifier.value = GpsStatus.error;
      return false;
    }
  }

  Future<Position?> getCurrentLocation() async {
    if (isSimulationMode) {
      return _generateSimulatedPosition();
    }

    final hasPermission = await requestPermission();

    if (!hasPermission) {
      return null;
    }

    try {
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null &&
          isValidFix(lastPos, _lastValidPosition, maxAccuracyMeters: 65.0)) {
        _lastValidPosition = lastPos;
        return lastPos;
      }
    } catch (e) {
      AppLogger.debug(
        'getLastKnownPosition note, proceeding to getCurrentPosition: $e',
        tag: 'LocationService',
      );
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 5),
        ),
      );
      if (isValidFix(pos, _lastValidPosition)) {
        _lastValidPosition = pos;
        return pos;
      }
      return _lastValidPosition ?? pos;
    } catch (e) {
      if (_lastValidPosition != null) {
        return _lastValidPosition;
      }
      return null;
    }
  }

  /// High-Precision Jitter & Multipath Outlier Filtering:
  /// 1. Reject fixes with satellite accuracy dilution > 30 meters.
  /// 2. Suppress stationary GPS wandering (displacement < 1.8m when velocity < 2.0 km/h).
  /// 3. Discard satellite multipath outliers exceeding activity speed ceiling (unless Zero-G mode is active).
  bool isValidFix(
    Position newPos,
    Position? lastPos, {
    bool isZeroG = false,
    ExerciseActivityType exerciseActivity = ExerciseActivityType.running,
    double maxAccuracyMeters = 30.0,
  }) {
    // 1. Accuracy dilution gate: allow initial coarse fix up to 50m to prevent locking delays
    final effectiveMax = lastPos == null
        ? math.max(maxAccuracyMeters, 50.0)
        : maxAccuracyMeters;
    if (newPos.accuracy > effectiveMax) {
      return false;
    }

    if (lastPos == null) {
      return true;
    }

    final double distanceMeters = Geolocator.distanceBetween(
      lastPos.latitude,
      lastPos.longitude,
      newPos.latitude,
      newPos.longitude,
    );

    final double timeDeltaSeconds =
        (newPos.timestamp.difference(lastPos.timestamp).inMilliseconds / 1000.0)
            .abs();
    final double calculatedSpeedKmh = timeDeltaSeconds > 0
        ? (distanceMeters / timeDeltaSeconds) * 3.6
        : 0.0;

    // 2. Stationary jitter gate: ignore small wandering < 1.8m if speed < 2.0 km/h
    if (distanceMeters < 1.8 &&
        (newPos.speed * 3.6 < 2.0 || calculatedSpeedKmh < 2.0)) {
      return false;
    }

    // 3. Activity-specific speed ceiling gate (with 2.0 km/h buffer for GNSS precision noise)
    final maxSpeed = exerciseActivity.maxSpeedKmh + 2.0;
    if (!isZeroG &&
        (calculatedSpeedKmh > maxSpeed ||
            (newPos.speed * 3.6 > maxSpeed && timeDeltaSeconds < 5.0))) {
      return false;
    }

    return true;
  }

  /// Creates platform-optimized location settings with adaptive precision and background execution.
  LocationSettings createLocationSettings({
    GpsTrackingMode mode = GpsTrackingMode.activeRun,
    String notificationTitle = "Territory Runner",
    String notificationText =
        "Tracking your running route in the background...",
    bool? isBatterySaverActive,
  }) {
    final bool batterySaver =
        isBatterySaverActive ?? BatterySaverService().isBatterySaverEnabled;
    final accuracy = (mode == GpsTrackingMode.activeRun)
        ? (batterySaver
              ? LocationAccuracy.high
              : LocationAccuracy.bestForNavigation)
        : LocationAccuracy.medium;
    final int distanceFilter = (mode == GpsTrackingMode.activeRun)
        ? (batterySaver ? 8 : 2)
        : (mode == GpsTrackingMode.paused ? 10 : 15);
    final Duration interval = (mode == GpsTrackingMode.activeRun)
        ? (batterySaver
              ? const Duration(seconds: 3)
              : const Duration(seconds: 1))
        : (mode == GpsTrackingMode.paused
              ? const Duration(seconds: 5)
              : const Duration(seconds: 10));

    final bool showNotification = mode != GpsTrackingMode.idle;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        intervalDuration: interval,
        foregroundNotificationConfig: showNotification
            ? ForegroundNotificationConfig(
                notificationTitle: notificationTitle,
                notificationText: notificationText,
                enableWakeLock: mode == GpsTrackingMode.activeRun,
              )
            : null,
      );
    } else if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      return AppleSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: mode == GpsTrackingMode.paused,
        showBackgroundLocationIndicator: showNotification,
        allowBackgroundLocationUpdates: showNotification,
      );
    } else {
      return LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
      );
    }
  }

  ExerciseActivityType currentActivity = ExerciseActivityType.running;

  /// Dynamic adaptive GPS tracking mode controller.
  /// Switches sensor accuracy and foreground service notification based on workout lifecycle.
  Future<void> setTrackingMode(
    GpsTrackingMode mode, {
    bool isZeroG = false,
    String? liveStatusText,
    ExerciseActivityType? activityType,
  }) async {
    _currentTrackingMode = mode;
    if (activityType != null) {
      currentActivity = activityType;
    }
    AppLogger.info(
      'GPS tracking mode set to: ${mode.name}',
      tag: 'LocationService',
    );

    if (mode == GpsTrackingMode.idle) {
      _positionStreamSubscription?.cancel();
      _positionStreamSubscription = null;
      _simulationTimer?.cancel();
      _simulationTimer = null;
      return;
    }

    final bool isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    if (isSimulationMode || isTestEnv) {
      _startSimulation();
      return;
    }

    final hasPermission = await requestPermission();
    if (!hasPermission) {
      _positionStreamSubscription?.cancel();
      _positionStreamSubscription = null;
      return;
    }

    try {
      final notificationTitle = mode == GpsTrackingMode.paused
          ? "Territory Runner - Run Paused"
          : "Territory Runner - Run Active";
      final notificationText =
          liveStatusText ??
          (mode == GpsTrackingMode.paused
              ? "Run paused — GPS throttled to conserve battery"
              : "Tracking your running route in the background...");

      final locationSettings = createLocationSettings(
        mode: mode,
        notificationTitle: notificationTitle,
        notificationText: notificationText,
      );

      _positionStreamSubscription?.cancel();
      _positionStreamSubscription =
          Geolocator.getPositionStream(locationSettings: locationSettings)
              .listen(
                (Position position) {
                  if (isValidFix(
                    position,
                    _lastValidPosition,
                    isZeroG: isZeroG,
                    exerciseActivity: currentActivity,
                  )) {
                    _lastValidPosition = position;
                    gpsStatusNotifier.value = GpsStatus.ready;
                    _locationController.add(position);
                  }
                },
                onError: (e) {
                  AppLogger.warning(
                    'Hardware GPS stream error: $e',
                    tag: 'LocationService',
                  );
                  gpsStatusNotifier.value = GpsStatus.error;
                },
              );
    } catch (e) {
      AppLogger.warning(
        'Failed to attach location settings: $e',
        tag: 'LocationService',
      );
      gpsStatusNotifier.value = GpsStatus.error;
    }
  }

  /// Backward-compatible entrypoint defaulting to active running tracking.
  void startTracking({
    bool isZeroG = false,
    String? liveStatusText,
    ExerciseActivityType? activityType,
  }) {
    setTrackingMode(
      GpsTrackingMode.activeRun,
      isZeroG: isZeroG,
      liveStatusText: liveStatusText,
      activityType: activityType,
    );
  }

  void stopTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;

    _simulationTimer?.cancel();
    _simulationTimer = null;
  }

  /// Asynchronously pre-warms GNSS and queries last known position
  /// so map and runner location lock instantly without cold-start delay.
  Future<void> warmUpLocation() async {
    final bool isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    if (isSimulationMode || isTestEnv) {
      if (_lastValidPosition == null) {
        final sim = _generateSimulatedPosition();
        _lastValidPosition = sim;
        _locationController.add(sim);
      }
      return;
    }

    try {
      // 1. Instant cache hit: Last Known Position from device OS (<50ms)
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null &&
          isValidFix(lastPos, _lastValidPosition, maxAccuracyMeters: 65.0)) {
        _lastValidPosition = lastPos;
        _locationController.add(lastPos);
      }
    } catch (e) {
      AppLogger.debug(
        'getLastKnownPosition note, proceeding to getCurrentPosition: $e',
        tag: 'LocationService',
      );
    }

    try {
      // 2. Pre-warm hardware GNSS with a fast high-accuracy one-shot fix
      final hasPermission = await requestPermission();
      if (hasPermission && !isSimulationMode) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 4),
          ),
        );
        if (isValidFix(pos, _lastValidPosition, maxAccuracyMeters: 50.0)) {
          _lastValidPosition = pos;
          _locationController.add(pos);
        }
      }
    } catch (e) {
      AppLogger.debug(
        'getLastKnownPosition note, proceeding to getCurrentPosition: $e',
        tag: 'LocationService',
      );
    }
  }

  void setVirtualPacer(VirtualPacerMode mode) {
    if (mode != VirtualPacerMode.none && !AppPreferences().isDemoModeEnabled) {
      mode = VirtualPacerMode.none;
    }
    _pacerMode = mode;
    if (mode == VirtualPacerMode.none) {
      isSimulationMode = false;
      _simulationTimer?.cancel();
      startTracking();
    } else {
      isSimulationMode = true;
      _positionStreamSubscription?.cancel();
      _startSimulation();
    }
  }

  /// Interactive keyboard simulation movement (W/A/S/D and Arrow keys)
  void moveSimulatedRunner({
    double forwardMeters = 0.0,
    double turnDegrees = 0.0,
  }) {
    if (!AppPreferences().isDemoModeEnabled) return;
    _simHeading = (_simHeading + turnDegrees) % 360.0;
    if (_simHeading < 0) _simHeading += 360.0;

    if (forwardMeters != 0.0) {
      final double deltaLat =
          (forwardMeters / 111139.0) * math.cos(_simHeading * math.pi / 180.0);
      final double deltaLng =
          (forwardMeters / (111139.0 * math.cos(_simLat * math.pi / 180.0))) *
          math.sin(_simHeading * math.pi / 180.0);

      _simLat += deltaLat;
      _simLng += deltaLng;

      final double speed = (forwardMeters.abs() / 0.5).clamp(1.0, 6.0);
      final simPos = _generateSimulatedPosition(speedMps: speed);
      _lastValidPosition = simPos;
      _locationController.add(simPos);
    }
  }

  void dispose() {
    stopTracking();
    _locationController.close();
  }

  // --- VIRTUAL PACER & SATELLITE GNSS SIMULATION ENGINE ---

  void _startSimulation() {
    _simulationTimer?.cancel();
    // 1Hz simulation clock
    _simulationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      double targetSpeedMps = 2.78; // Default 10 km/h
      switch (_pacerMode) {
        case VirtualPacerMode.walking:
          targetSpeedMps = 1.39; // 5 km/h
          break;
        case VirtualPacerMode.running:
          targetSpeedMps = 2.78; // 10 km/h
          break;
        case VirtualPacerMode.sprinting:
          targetSpeedMps = 4.17; // 15 km/h
          break;
        case VirtualPacerMode.none:
          targetSpeedMps = 2.78;
          break;
      }

      // Natural micro-oscillation heading drift for lifelike athletic curves
      _simHeading += (math.Random.secure().nextDouble() - 0.5) * 8.0;

      // 1 deg lat ~= 111,139 meters
      final double distanceMeters = targetSpeedMps;
      final double deltaLat =
          (distanceMeters / 111139.0) * math.cos(_simHeading * math.pi / 180.0);
      final double deltaLng =
          (distanceMeters / (111139.0 * math.cos(_simLat * math.pi / 180.0))) *
          math.sin(_simHeading * math.pi / 180.0);

      _simLat += deltaLat;
      _simLng += deltaLng;

      final simPos = _generateSimulatedPosition(speedMps: targetSpeedMps);
      _lastValidPosition = simPos;
      _locationController.add(simPos);
    });
  }

  Position _generateSimulatedPosition({double speedMps = 2.78}) {
    return Position(
      latitude: _simLat,
      longitude: _simLng,
      timestamp: DateTime.now(),
      accuracy: 3.5,
      altitude: 12.0,
      altitudeAccuracy: 1.0,
      heading: _simHeading,
      headingAccuracy: 2.0,
      speed: speedMps,
      speedAccuracy: 0.2,
      isMocked: true,
    );
  }
}
