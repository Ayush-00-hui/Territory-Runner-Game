import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../models/activity_type.dart';
import '../../../models/interval_workout.dart';
import '../../../models/lap_split.dart';
import '../../../models/pace_target.dart';
import '../../../models/run_goal.dart';
import '../../../models/saved_loop.dart';
import '../../../services/app_preferences.dart';
import '../../../services/arcade_audio_service.dart';
import '../../../services/auto_lap_service.dart';
import '../../../services/auto_pause_engine.dart';
import '../../../services/battery_saver_service.dart';
import '../../../services/countdown_audio_service.dart';
import '../../../services/elevation_incline_service.dart';
import '../../../services/ghost_runner_service.dart';
import '../../../services/gps_distance_filter.dart';
import '../../../services/gps_quality_service.dart';
import '../../../services/interval_workout_service.dart';
import '../../../services/location_service.dart';
import '../../../services/motion_sensor_service.dart';
import '../../../services/run_recovery_service.dart';
import '../../../services/saved_loop_service.dart';
import '../../../services/speed_smoothing_service.dart';
import '../../../services/tactical_loadout_service.dart';
import '../../gameplay/incursion_service.dart';
import '../../gameplay/loot_crate_service.dart';
import '../../gameplay/polygon_enclosure_engine.dart';
import '../../gameplay/territory_service.dart';
import '../../routing/route_service.dart';
import '../map_screen.dart';
import '../notifiers/run_telemetry_notifier.dart';
import 'map_rival_simulation_mixin.dart';

/// Decoupled, headless execution controller for an active or idle run.
class MapRunController extends ChangeNotifier with MapRivalSimulationMixin {
  static const int startupGraceSeconds = 10;
  final LocationService _locationService;
  final PolygonEnclosureEngine _polygonEngine;
  final AutoPauseEngine _autoPauseEngine;
  final RunRecoveryService _runRecoveryService;
  final AppPreferences _appPrefs;
  final TerritoryService _territoryService;
  final SpeedSmoothingPipeline _speedPipeline;
  final ElevationGradePipeline _elevationPipeline;
  final MotionSensorService _motionSensorService;
  final GhostRunnerService _ghostRunnerService;
  final GpsDistanceFilter _distanceFilter;
  final AutoLapService _autoLapService;
  final SavedLoopService _savedLoopService;

  // Real-time Notifiers
  final RunTelemetryNotifier telemetryNotifier = RunTelemetryNotifier();
  final ValueNotifier<LatLng?> liveLocationNotifier = ValueNotifier<LatLng?>(
    null,
  );
  final ValueNotifier<int> runPathUpdateNotifier = ValueNotifier<int>(0);
  final ValueNotifier<GhostTelemetry?> ghostTelemetryNotifier =
      ValueNotifier<GhostTelemetry?>(null);
  final ValueNotifier<LatLng?> ghostLocationNotifier = ValueNotifier<LatLng?>(
    null,
  );
  final ValueNotifier<IntervalWorkoutSnapshot?> workoutSnapshotNotifier =
      ValueNotifier<IntervalWorkoutSnapshot?>(null);
  final ValueNotifier<SavedLoopProgress?> savedLoopProgressNotifier =
      ValueNotifier<SavedLoopProgress?>(null);
  final ValueNotifier<PaceBandEvaluation?> paceBandNotifier =
      ValueNotifier<PaceBandEvaluation?>(null);
  final ValueNotifier<bool> lowBatteryPromptNotifier = ValueNotifier<bool>(
    false,
  );

  // Run & Telemetry State
  bool _isRunActive = false;
  bool _isAutoPaused = false;
  bool _isManualPaused = false;
  bool _isCountingDown = false;
  bool _isCameraFollowLocked = true;
  bool _isBatterySaverActive = false;
  bool _hasPromptedLowBattery = false;
  bool _wasGpsLost = false;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;
  int _elapsedDurationSeconds = 0;
  int _movingDurationSeconds = 0;
  double _runDistanceKm = 0.0;
  int _territoriesClaimedThisRun = 0;
  double _accumulatedRunPreviewArea = 0.0;
  int _accumulatedRunPreviewXp = 0;
  double _currentSpeedKmh = 0.0;
  double? _satelliteAccuracyMeters;
  double? _distanceToClosureMeters;
  double? _proximityToClosure;
  LatLng? _nearestClosurePoint;
  LatLng? _currentLocation;
  String? _highlightedTerritoryId;
  SuggestedRoute? _activeSuggestedRoute;
  SavedLoop? _activeSavedLoop;
  PaceTarget? _activePaceTarget;
  GhostMode _ghostMode = GhostMode.off;
  GhostSelectionResult? _activeGhostResult;
  IntervalWorkoutPlan? _activeWorkoutPlan;
  String? _activeTrainingWorkoutId;
  IntervalWorkoutTimeline? _workoutTimeline;
  bool _closureCueSpokenThisLoop = false;
  RunGoal _activeGoal = const RunGoal(
    type: GoalType.distance,
    targetValue: 5.0,
  );
  bool _goalCompletedAnnounced = false;

  final List<LatLng> _runCoordinates = [];
  final List<Position> _recentPositions = [];
  final List<double> _rollingPaceWindow = [];
  DateTime? _lastGpsFixTime;
  Timer? _runTimer;
  ExerciseActivityType _selectedActivity = ExerciseActivityType.running;

  // Callbacks for UI presentation
  VoidCallback? onGoalCompleted;
  VoidCallback? onGpsSignalRestored;
  ValueChanged<String>? onSpeedAnomalyDetected;
  ValueChanged<String>? onLoopRejected;
  void Function(EnclosedLoopEvent loop, double netAreaSqM, int xpAwarded)?
  onLoopCaptured;

  MapRunController({
    LocationService? locationService,
    PolygonEnclosureEngine? polygonEngine,
    AutoPauseEngine? autoPauseEngine,
    RunRecoveryService? runRecoveryService,
    AppPreferences? appPrefs,
    TerritoryService? territoryService,
    SpeedSmoothingPipeline? speedPipeline,
    ElevationGradePipeline? elevationPipeline,
    MotionSensorService? motionSensorService,
    GhostRunnerService? ghostRunnerService,
    GpsDistanceFilter? distanceFilter,
    AutoLapService? autoLapService,
    SavedLoopService? savedLoopService,
  }) : _locationService = locationService ?? LocationService(),
       _polygonEngine = polygonEngine ?? PolygonEnclosureEngine(),
       _autoPauseEngine = autoPauseEngine ?? AutoPauseEngine(),
       _runRecoveryService = runRecoveryService ?? RunRecoveryService(),
       _appPrefs = appPrefs ?? AppPreferences(),
       _territoryService = territoryService ?? TerritoryService(),
       _speedPipeline = speedPipeline ?? SpeedSmoothingPipeline(),
       _elevationPipeline = elevationPipeline ?? ElevationGradePipeline(),
       _motionSensorService = motionSensorService ?? MotionSensorService(),
       _ghostRunnerService = ghostRunnerService ?? GhostRunnerService(),
       _distanceFilter = distanceFilter ?? GpsDistanceFilter(),
       _autoLapService = autoLapService ?? AutoLapService(),
       _savedLoopService = savedLoopService ?? SavedLoopService();

  // Getters
  bool get isRunActive => _isRunActive;
  bool get isAutoPaused => _isAutoPaused;
  bool get isManualPaused => _isManualPaused;
  bool get isPaused => _isAutoPaused || _isManualPaused;
  bool get isCountingDown => _isCountingDown;
  bool get isCameraFollowLocked => _isCameraFollowLocked;
  bool get isBatterySaverActive => _isBatterySaverActive;
  int get elapsedDurationSeconds => _elapsedDurationSeconds;
  int get movingDurationSeconds => _movingDurationSeconds;
  double get runDistanceKm => _runDistanceKm;
  int get territoriesClaimedThisRun => _territoriesClaimedThisRun;
  double get accumulatedRunPreviewArea => _accumulatedRunPreviewArea;
  int get accumulatedRunPreviewXp => _accumulatedRunPreviewXp;
  double get currentSpeedKmh => _currentSpeedKmh;
  double? get satelliteAccuracyMeters => _satelliteAccuracyMeters;
  double? get distanceToClosureMeters => _distanceToClosureMeters;
  double? get proximityToClosure => _proximityToClosure;
  LatLng? get nearestClosurePoint => _nearestClosurePoint;
  LatLng? get currentLocation => _currentLocation;
  String? get highlightedTerritoryId => _highlightedTerritoryId;
  SuggestedRoute? get activeSuggestedRoute => _activeSuggestedRoute;
  GhostMode get ghostMode => _ghostMode;
  GhostSelectionResult? get activeGhostResult => _activeGhostResult;
  IntervalWorkoutPlan? get activeWorkoutPlan => _activeWorkoutPlan;
  String? get activeTrainingWorkoutId => _activeTrainingWorkoutId;
  IntervalWorkoutTimeline? get workoutTimeline => _workoutTimeline;
  RunGoal get activeGoal => _activeGoal;
  bool get isSimulated => _locationService.isSimulationMode;
  List<LatLng> get runCoordinates => List.unmodifiable(_runCoordinates);
  List<Position> get recentPositions => List.unmodifiable(_recentPositions);
  ExerciseActivityType get selectedActivity => _selectedActivity;

  AutoLapService get autoLapService => _autoLapService;
  SavedLoopService get savedLoopService => _savedLoopService;
  SavedLoop? get activeSavedLoop => _activeSavedLoop;
  PaceTarget? get activePaceTarget => _activePaceTarget;
  List<LapSplit> get completedLaps => _autoLapService.completedLaps;

  void setActiveSavedLoop(SavedLoop? loop) {
    _activeSavedLoop = loop;
    if (loop != null) {
      final distKm = loop.distanceMeters / 1000.0;
      setSuggestedRoute(
        SuggestedRoute(
          polyline: loop.points,
          totalDistanceKm: distKm,
          targetDistanceKm: distKm,
          estimatedNewTerritoryAreaSqM: loop.areaSqMeters,
          targetAreaSqM: loop.areaSqMeters,
        ),
      );
    }
    notifyListeners();
  }

  void setPaceTarget(PaceTarget? target) {
    _activePaceTarget = target;
    notifyListeners();
  }

  ElevationGradePipeline get elevationPipeline => _elevationPipeline;
  SpeedSmoothingPipeline get speedPipeline => _speedPipeline;
  GpsDistanceFilter get distanceFilter => _distanceFilter;
  MotionSensorService get motionSensorService => _motionSensorService;
  double get currentGrade => _elevationPipeline.currentGrade;
  double get cumulativeElevationGainMeters =>
      _elevationPipeline.cumulativeGainMeters;
  double get currentCadenceSpm => _motionSensorService.currentCadenceSpm;
  double? get currentStrideLengthMeters =>
      _motionSensorService.computeStrideLength(_currentSpeedKmh);

  int? get stepCount {
    if (_selectedActivity == ExerciseActivityType.cycling) return null;
    if (_motionSensorService.liveStepCount > 0 &&
        !_motionSensorService.isStepCountEstimated) {
      return _motionSensorService.liveStepCount;
    }
    final meters = _runDistanceKm * 1000.0;
    return (_selectedActivity == ExerciseActivityType.walking
            ? meters / 0.75
            : meters / 1.05)
        .round();
  }

  bool get isStepCountEstimated {
    if (_selectedActivity == ExerciseActivityType.cycling) return true;
    if (_motionSensorService.liveStepCount > 0 &&
        !_motionSensorService.isStepCountEstimated) {
      return false;
    }
    return true;
  }

  void setGoal(RunGoal goal) {
    _activeGoal = goal;
    _goalCompletedAnnounced = false;
    telemetryNotifier.setGoal(goal);
    notifyListeners();
  }

  void setActivity(ExerciseActivityType activity) {
    _selectedActivity = activity;
    _polygonEngine.setActivityType(activity);
    notifyListeners();
  }

  void setCameraFollow(bool val) {
    _isCameraFollowLocked = val;
    notifyListeners();
  }

  void toggleBatterySaver() {
    _isBatterySaverActive = !_isBatterySaverActive;
    notifyListeners();
  }

  void pauseRun() {
    if (!_isRunActive || _isManualPaused) return;
    _isManualPaused = true;
    _locationService.setTrackingMode(GpsTrackingMode.paused);
    telemetryNotifier.setAutoPaused(true);
    _workoutTimeline?.pause();
    notifyListeners();
  }

  void resumeRun() {
    if (!_isRunActive || !_isManualPaused) return;
    _isManualPaused = false;
    _isAutoPaused = false;
    _autoPauseEngine.forceResume();
    _locationService.setTrackingMode(GpsTrackingMode.activeRun);
    telemetryNotifier.setAutoPaused(false);
    _workoutTimeline?.resume();
    notifyListeners();
  }

  void togglePauseResume() {
    if (isPaused) {
      resumeRun();
    } else {
      pauseRun();
    }
  }

  void checkBatteryLevel(int percentage) {
    if (percentage <= 15 &&
        !_hasPromptedLowBattery &&
        !BatterySaverService().isBatterySaverEnabled) {
      _hasPromptedLowBattery = true;
      lowBatteryPromptNotifier.value = true;
      notifyListeners();
    }
  }

  void dismissLowBatteryPrompt() {
    lowBatteryPromptNotifier.value = false;
    notifyListeners();
  }

  void enableEnduranceFromPrompt() {
    lowBatteryPromptNotifier.value = false;
    BatterySaverService().setBatterySaver(true);
    if (!_isBatterySaverActive) {
      toggleBatterySaver();
    }
    notifyListeners();
  }

  void setSuggestedRoute(SuggestedRoute? route) {
    _activeSuggestedRoute = route;
    notifyListeners();
  }

  void setHighlightedTerritory(String? id) {
    _highlightedTerritoryId = id;
    notifyListeners();
  }

  void setGhostSelection(GhostSelectionResult result) {
    _ghostMode = result.mode;
    _activeGhostResult = result;
    if (result.matchedRun != null) {
      final telem = _ghostRunnerService.computeTelemetry(
        ghostRun: result.matchedRun!,
        runnerPosition: _currentLocation,
        runnerMovingSeconds: _movingDurationSeconds,
        runnerElapsedSeconds: _elapsedDurationSeconds,
        isPaused: _isAutoPaused,
      );
      ghostTelemetryNotifier.value = telem;
      ghostLocationNotifier.value = telem.ghostPosition;
    } else {
      ghostTelemetryNotifier.value = null;
      ghostLocationNotifier.value = null;
    }
    notifyListeners();
  }

  void setWorkoutPlan(IntervalWorkoutPlan? plan, {String? trainingWorkoutId}) {
    _activeWorkoutPlan = plan;
    _activeTrainingWorkoutId = trainingWorkoutId;
    if (!_isRunActive) {
      _workoutTimeline = null;
      workoutSnapshotNotifier.value = null;
    }
    notifyListeners();
  }

  void skipWorkoutPhase() {
    _workoutTimeline?.skipPhase(
      currentRunDistanceMeters: _runDistanceKm * 1000.0,
    );
  }

  void startCountdown() {
    _isCountingDown = true;
    notifyListeners();
  }

  void cancelCountdown() {
    _isCountingDown = false;
    notifyListeners();
  }

  void completeCountdown() {
    _isCountingDown = false;
    startRun();
  }

  void startRun() {
    if (_isRunActive) return;
    _polygonEngine.clear();
    _polygonEngine.setActivityType(_selectedActivity);
    _runCoordinates.clear();
    _recentPositions.clear();
    _rollingPaceWindow.clear();
    runPathUpdateNotifier.value++;

    telemetryNotifier.reset();
    telemetryNotifier.setRunActive(true);
    TacticalLoadoutService().activateLoadoutForRun();
    LootCrateService().reset();
    IncursionService().reset();
    _speedPipeline.reset();
    _elevationPipeline.reset();
    _distanceFilter.reset();
    _motionSensorService.start();
    _locationService.setTrackingMode(
      GpsTrackingMode.activeRun,
      liveStatusText: "${_selectedActivity.displayName} in progress...",
      activityType: _selectedActivity,
    );

    _isRunActive = true;
    _isAutoPaused = false;
    _isManualPaused = false;
    _hasPromptedLowBattery = false;
    _wasGpsLost = false;
    _currentSpeedKmh = 0.0;
    _territoriesClaimedThisRun = 0;
    _accumulatedRunPreviewArea = 0.0;
    _accumulatedRunPreviewXp = 0;
    _runDistanceKm = 0.0;
    _elapsedDurationSeconds = 0;
    _movingDurationSeconds = 0;
    _goalCompletedAnnounced = false;
    _closureCueSpokenThisLoop = false;
    _autoPauseEngine.reset();
    _autoLapService.reset();
    savedLoopProgressNotifier.value = null;
    paceBandNotifier.value = null;

    if (_activeWorkoutPlan != null) {
      _workoutTimeline = IntervalWorkoutTimeline(
        plan: _activeWorkoutPlan!,
        initialDistanceM: 0.0,
      );
      _workoutTimeline!.onSnapshotUpdated = (snapshot) {
        workoutSnapshotNotifier.value = snapshot;
      };
      _workoutTimeline!.onPhaseChanged = (phase) {
        unawaited(CountdownAudioService().speakCue('${phase.name} interval'));
      };
      workoutSnapshotNotifier.value = _workoutTimeline!.getSnapshot(
        currentDistanceM: 0.0,
      );
    } else {
      _workoutTimeline = null;
      workoutSnapshotNotifier.value = null;
    }

    _startRunTimer();
    _updateGhostTelemetry();
    unawaited(WakelockPlus.enable().catchError((_) {}));
    _appPrefs.triggerRunStartHaptic();
    MapScreenFeature.isRunActiveNotifier.value = true;
    notifyListeners();
  }

  Map<String, dynamic> stopRun() {
    _runTimer?.cancel();
    unawaited(WakelockPlus.disable().catchError((_) {}));
    _motionSensorService.stop();
    _runRecoveryService.clearRecovery();
    _autoPauseEngine.reset();
    _locationService.setTrackingMode(GpsTrackingMode.idle);
    telemetryNotifier.setRunActive(false);
    _isManualPaused = false;
    lowBatteryPromptNotifier.value = false;

    final finalSeconds = _movingDurationSeconds > 0
        ? _movingDurationSeconds
        : _elapsedDurationSeconds;
    final finalDistance = _runDistanceKm;
    final finalTerritories = _territoriesClaimedThisRun;
    final finalArea = _accumulatedRunPreviewArea;
    final finalXp = _accumulatedRunPreviewXp;

    final startTime = DateTime.now().subtract(
      Duration(seconds: _elapsedDurationSeconds),
    );
    final endTime = DateTime.now();
    final positionsCopy = List<Position>.from(_recentPositions);

    _isRunActive = false;
    MapScreenFeature.isRunActiveNotifier.value = false;
    final completedTrainingWorkoutId = _activeTrainingWorkoutId;
    _activeTrainingWorkoutId = null;

    String? ghostSummary;
    if (_activeGhostResult?.matchedRun != null) {
      final ghost = _activeGhostResult!.matchedRun!;
      final runnerSec = finalSeconds;
      final ghostSec = ghost.movingSeconds > 0
          ? ghost.movingSeconds
          : ghost.totalSeconds;
      final delta = runnerSec - ghostSec;
      final modeLabel = _activeGhostResult!.mode.label;
      if (delta <= -1) {
        ghostSummary = 'Finished ${delta.abs()} s ahead of Ghost ($modeLabel)';
      } else if (delta >= 1) {
        ghostSummary = 'Finished $delta s behind Ghost ($modeLabel)';
      } else {
        ghostSummary = 'Finished on pace with Ghost ($modeLabel)';
      }
    }

    notifyListeners();

    return {
      'durationSeconds': finalSeconds,
      'totalDurationSeconds': _elapsedDurationSeconds,
      'distanceKm': finalDistance,
      'territories': finalTerritories,
      'areaSqm': finalArea,
      'xp': finalXp,
      'isSimulated': isSimulated,
      'stepCount': stepCount,
      'isStepCountEstimated': isStepCountEstimated,
      'elevationGainMeters': _elevationPipeline.cumulativeGainMeters,
      'averageCadenceSpm': _motionSensorService.averageCadenceSpm,
      'cadenceConfidence': _motionSensorService.averageCadenceConfidence,
      'points': List<LatLng>.from(_runCoordinates),
      'positions': positionsCopy,
      'startTime': startTime,
      'endTime': endTime,
      'ghostResult': ghostSummary,
      'ghostRun': _activeGhostResult?.matchedRun,
      'workoutPlan': _activeWorkoutPlan,
      'trainingWorkoutId': completedTrainingWorkoutId,
      'workoutExecutions': _workoutTimeline?.executions,
      'laps': _autoLapService.completedLaps,
      'savedLoop': _activeSavedLoop,
    };
  }

  void sealCurrentShape() {
    if (!_isRunActive) return;
    final loopEvent = _polygonEngine.sealCurrentPath();
    if (loopEvent != null) {
      _handleEnclosedLoop(loopEvent);
      runPathUpdateNotifier.value++;
      notifyListeners();
    } else {
      onLoopRejected?.call(
        _polygonEngine.lastInvalidReason ??
            'Path must form a loop of at least ${_polygonEngine.effectiveMinLoopDistanceMeters.toStringAsFixed(0)}m without crossing itself',
      );
    }
  }

  void processPosition(Position pos) {
    final now = pos.timestamp;
    _satelliteAccuracyMeters = pos.accuracy;

    // Smoothed speed using offline sensing pipeline
    _currentSpeedKmh = _speedPipeline.processPosition(
      pos,
      isAutoPaused: _isAutoPaused,
    );

    // Elevation, grade, and cumulative gain via pipeline
    _elevationPipeline.processPosition(
      pos,
      accumulatedDistanceMeters: _runDistanceKm * 1000.0,
    );

    if (_lastGpsFixTime != null &&
        GpsQualityService.isSignalGap(_lastGpsFixTime!, now)) {
      _wasGpsLost = true;
      if (_runCoordinates.isNotEmpty) {
        final lastCoord = _runCoordinates.last;
        final newCoord = LatLng(pos.latitude, pos.longitude);
        final gapSec =
            (now.difference(_lastGpsFixTime!).inMilliseconds / 1000.0).abs();
        if (GpsQualityService.isUnrealisticJump(lastCoord, newCoord, gapSec)) {
          _lastGpsFixTime = now;
          return;
        }
      }
    } else if (_wasGpsLost && pos.accuracy <= 30.0) {
      _wasGpsLost = false;
      onGpsSignalRestored?.call();
    }
    _lastGpsFixTime = now;

    // Ingest into speed-gated 2D Kalman distance pipeline
    final filterResult = _distanceFilter.processFix(
      pos,
      isAutoPaused: isPaused,
      smoothedSpeedKmh: _currentSpeedKmh,
    );

    final latLng = filterResult.filteredLatLng;
    _currentLocation = latLng;
    liveLocationNotifier.value = latLng;

    if (_isRunActive &&
        _isAutoPaused &&
        !_isManualPaused &&
        _currentLocation != null) {
      final dMeters = Geolocator.distanceBetween(
        _currentLocation!.latitude,
        _currentLocation!.longitude,
        pos.latitude,
        pos.longitude,
      );
      if (dMeters >= 3.0 &&
          _currentSpeedKmh >= AutoPauseEngine.pauseSpeedCeilingKmh) {
        _isAutoPaused = false;
        _autoPauseEngine.forceResume();
        _locationService.setTrackingMode(GpsTrackingMode.activeRun);
        telemetryNotifier.setAutoPaused(false);
      }
    }

    if (_isRunActive && !_isAutoPaused && !_isManualPaused) {
      final completedLap = _autoLapService.processFix(
        totalDistanceMeters: _runDistanceKm * 1000.0,
        movingDurationSeconds: _movingDurationSeconds,
        totalElevationGainMeters: _elevationPipeline.cumulativeGainMeters,
      );
      if (completedLap != null) {
        unawaited(
          CountdownAudioService().speakCue(
            'Kilometer ${completedLap.lapNumber} split in ${completedLap.formattedDuration}',
          ),
        );
      }
      if (_activeSavedLoop != null) {
        final previousProg = savedLoopProgressNotifier.value;
        final prog = _savedLoopService.computeProgress(
          latLng,
          _activeSavedLoop!.points,
        );
        savedLoopProgressNotifier.value = prog;
        if (prog.isOffRoute &&
            (previousProg == null || !previousProg.isOffRoute)) {
          _appPrefs.triggerOffRouteHaptic();
        }
      }
      if (_activePaceTarget != null) {
        final eval = _activePaceTarget!.evaluateSpeed(_currentSpeedKmh);
        final prevEval = paceBandNotifier.value;
        paceBandNotifier.value = eval;
        if (_isRunActive && !_isAutoPaused && !_isManualPaused) {
          if (eval.status != PaceBandStatus.onPace &&
              (prevEval == null || prevEval.status != eval.status)) {
            _appPrefs.triggerPaceBandAlertHaptic();
            unawaited(
              ArcadeAudioService().playPaceBandCue(
                isTooFast: eval.status == PaceBandStatus.tooFast,
                isTooSlow: eval.status == PaceBandStatus.tooSlow,
              ),
            );
          }
        }
      }

      // Coarse fix (> 30m): update visual position but preserve polygon anti-cheat accuracy
      if (pos.accuracy > 30.0 && _runCoordinates.isNotEmpty) {
        _updateTelemetryMetrics();
        return;
      }

      if (_runCoordinates.isNotEmpty) {
        // Accumulate displacement and breadcrumbs only when moving (ZUPT filter rejects stationary wander)
        if (!filterResult.isStationary &&
            filterResult.distanceDeltaMeters >= 1.0) {
          _runDistanceKm += (filterResult.distanceDeltaMeters / 1000.0);
          _workoutTimeline?.tick(
            secondsDelta: 0,
            currentRunDistanceMeters: _runDistanceKm * 1000.0,
          );
          _runCoordinates.add(latLng);
          _recentPositions.add(pos);
          _autoPauseEngine.markMovement();
          runPathUpdateNotifier.value++;

          if (_polygonEngine.currentPath.length >= 3) {
            final candidate = _polygonEngine.findNearestClosureCandidate(
              latLng,
              horizontalAccuracyMeters: pos.accuracy,
            );
            if (candidate != null) {
              _distanceToClosureMeters = candidate.distanceMeters;
              _proximityToClosure = candidate.proximity;
              _nearestClosurePoint = candidate.candidatePoint;
              ArcadeAudioService().playLoopProximityCue(
                candidate.distanceMeters,
              );
              if (candidate.proximity >= 0.80 && !_closureCueSpokenThisLoop) {
                _closureCueSpokenThisLoop = true;
                unawaited(
                  CountdownAudioService().speakCue(
                    'Close to loop start, ${candidate.distanceMeters.round()} meters to claim territory',
                  ),
                );
              }
            } else {
              _distanceToClosureMeters = null;
              _proximityToClosure = null;
              _nearestClosurePoint = null;
            }
          } else {
            _distanceToClosureMeters = null;
            _proximityToClosure = null;
            _nearestClosurePoint = null;
          }

          final loopEvent = _polygonEngine.addPosition(
            latLng,
            pos.timestamp,
            pos.accuracy,
          );
          if (loopEvent != null) {
            _handleEnclosedLoop(loopEvent);
          } else if (_polygonEngine.lastInvalidReason ==
              PolygonEnclosureEngine.signalGapReason) {
            onLoopRejected?.call(_polygonEngine.lastInvalidReason!);
          }
        }
      } else {
        _runCoordinates.add(latLng);
        _recentPositions.add(pos);
        _polygonEngine.addPosition(latLng, pos.timestamp, pos.accuracy);
        _autoPauseEngine.markMovement();
        runPathUpdateNotifier.value++;
      }
    }
    _updateTelemetryMetrics();
  }

  Future<void> _handleEnclosedLoop(EnclosedLoopEvent loopEvent) async {
    _distanceToClosureMeters = null;
    _proximityToClosure = null;
    _nearestClosurePoint = null;
    _closureCueSpokenThisLoop = false;
    final area = loopEvent.areaSqMeters;

    _territoriesClaimedThisRun++;

    await _territoryService.capturePolygonTerritory(
      polygon: loopEvent.polygon,
      areaSqMeters: area,
    );

    final int xp = _territoryService.lastCaptureXp;
    final double netArea = _territoryService.lastCaptureNetAreaSqM > 0
        ? _territoryService.lastCaptureNetAreaSqM
        : area;

    _accumulatedRunPreviewArea += netArea;
    _accumulatedRunPreviewXp += xp;

    if (_isDisposed) return;
    _appPrefs.triggerLoopClosedHaptic();
    onLoopCaptured?.call(loopEvent, netArea, xp);
    if (!_isDisposed) {
      runPathUpdateNotifier.value++;
      notifyListeners();
    }
  }

  void _startRunTimer() {
    _runTimer?.cancel();
    _runTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isRunActive) return;
      _elapsedDurationSeconds++;

      if (_isManualPaused) {
        telemetryNotifier.tick(isAutoPaused: true);
        _updateGhostTelemetry();
        return;
      }

      final transition = (_elapsedDurationSeconds <= startupGraceSeconds)
          ? AutoPauseTransition.none
          : _autoPauseEngine.tick(_currentSpeedKmh);
      if (transition == AutoPauseTransition.paused) {
        _isAutoPaused = true;
        _locationService.setTrackingMode(GpsTrackingMode.paused);
        telemetryNotifier.setAutoPaused(true);
        _workoutTimeline?.pause();
      } else if (transition == AutoPauseTransition.resumed) {
        _isAutoPaused = false;
        _locationService.setTrackingMode(GpsTrackingMode.activeRun);
        telemetryNotifier.setAutoPaused(false);
        _workoutTimeline?.resume();
      }

      if (!_autoPauseEngine.isAutoPaused) {
        _movingDurationSeconds++;
        _workoutTimeline?.tick(
          secondsDelta: 1,
          currentRunDistanceMeters: _runDistanceKm * 1000.0,
        );
      }

      telemetryNotifier.tick(isAutoPaused: _isAutoPaused);
      _updateGhostTelemetry();
      _checkGoalCompletion();

      if (_elapsedDurationSeconds % 5 == 0 && _runCoordinates.length >= 2) {
        _runRecoveryService.saveActiveRun(
          positions: List<Position>.from(_recentPositions),
          coordinates: List<LatLng>.from(_runCoordinates),
          startTime: DateTime.now().subtract(
            Duration(seconds: _elapsedDurationSeconds),
          ),
          elapsedDurationSeconds: _elapsedDurationSeconds,
          movingDurationSeconds: _movingDurationSeconds,
          distanceKm: _runDistanceKm,
          territoriesClaimed: _territoriesClaimedThisRun,
          accumulatedPreviewArea: _accumulatedRunPreviewArea,
          accumulatedPreviewXp: _accumulatedRunPreviewXp,
        );
      }
    });
  }

  void _checkGoalCompletion() {
    if (!_goalCompletedAnnounced && _activeGoal.isActive) {
      final progress = _activeGoal.computeProgress(
        currentDistanceKm: _runDistanceKm,
        currentDurationSeconds: _movingDurationSeconds > 0
            ? _movingDurationSeconds
            : _elapsedDurationSeconds,
        currentAreaSqm: _accumulatedRunPreviewArea,
      );
      if (progress >= 1.0) {
        _goalCompletedAnnounced = true;
        _appPrefs.triggerMilestoneHaptic();
        onGoalCompleted?.call();
      }
    }
  }

  void _updateTelemetryMetrics() {
    telemetryNotifier.updateGps(
      speedKmh: _currentSpeedKmh,
      accuracyMeters: _satelliteAccuracyMeters ?? 10.0,
      distanceKm: _runDistanceKm,
      splitPace: _computeSplitPace(),
      distanceToClosure: _distanceToClosureMeters,
      proximityToClosure: _proximityToClosure,
      currentAreaSqm: _accumulatedRunPreviewArea,
      grade: _elevationPipeline.currentGrade,
      elevationGainMeters: _elevationPipeline.cumulativeGainMeters,
      cadenceSpm: _motionSensorService.currentCadenceSpm,
      strideLengthMeters: _motionSensorService.computeStrideLength(
        _currentSpeedKmh,
      ),
      stepCount: stepCount,
      isStepCountEstimated: isStepCountEstimated,
      currentAltitudeMeters: _elevationPipeline.smoothedAltitude,
    );
    _updateGhostTelemetry();
  }

  void _updateGhostTelemetry() {
    if (_activeGhostResult?.matchedRun != null) {
      final telem = _ghostRunnerService.computeTelemetry(
        ghostRun: _activeGhostResult!.matchedRun!,
        runnerPosition: _currentLocation,
        runnerMovingSeconds: _movingDurationSeconds,
        runnerElapsedSeconds: _elapsedDurationSeconds,
        isPaused: _isAutoPaused,
      );
      ghostTelemetryNotifier.value = telem;
      ghostLocationNotifier.value = telem.ghostPosition;
    }
  }

  String _computeSplitPace() {
    if (_currentSpeedKmh <= 0.5) return '--:--';
    final paceSecPerKm = (3600.0 / _currentSpeedKmh).round();
    final mins = paceSecPerKm ~/ 60;
    final secs = paceSecPerKm % 60;
    return "$mins'${secs.toString().padLeft(2, '0')}\"";
  }

  // Crash Recovery
  bool hasRecoverableRun() => _runRecoveryService.hasRecoverableRun();
  ActiveRunSnapshot? getRecoverableRun() =>
      _runRecoveryService.getRecoverableRun();
  void clearRecovery() => _runRecoveryService.clearRecovery();

  void resumeRecoveredRun(ActiveRunSnapshot snapshot) {
    _polygonEngine.clear();
    _runCoordinates.clear();
    _runCoordinates.addAll(snapshot.coordinates);
    _recentPositions.clear();
    _recentPositions.addAll(snapshot.positions);
    for (final coord in snapshot.coordinates) {
      _polygonEngine.addPosition(coord);
    }
    _runDistanceKm = snapshot.distanceKm;
    _elapsedDurationSeconds = snapshot.elapsedDurationSeconds;
    _movingDurationSeconds = snapshot.movingDurationSeconds;
    _territoriesClaimedThisRun = snapshot.territoriesClaimed;
    _accumulatedRunPreviewArea = snapshot.accumulatedPreviewArea;
    _accumulatedRunPreviewXp = snapshot.accumulatedPreviewXp;
    _isRunActive = true;
    telemetryNotifier.setRunActive(true);
    _motionSensorService.start();
    _locationService.setTrackingMode(
      GpsTrackingMode.activeRun,
      liveStatusText: '${_selectedActivity.displayName} in progress...',
      activityType: _selectedActivity,
    );
    unawaited(WakelockPlus.enable().catchError((_) {}));
    _startRunTimer();
    runPathUpdateNotifier.value++;
    MapScreenFeature.isRunActiveNotifier.value = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _runTimer?.cancel();
    _elevationPipeline.dispose();
    _motionSensorService.stop();
    disposeRivalSimulation();
    telemetryNotifier.dispose();
    liveLocationNotifier.dispose();
    runPathUpdateNotifier.dispose();
    ghostTelemetryNotifier.dispose();
    ghostLocationNotifier.dispose();
    workoutSnapshotNotifier.dispose();
    savedLoopProgressNotifier.dispose();
    paceBandNotifier.dispose();
    lowBatteryPromptNotifier.dispose();
    super.dispose();
  }
}
