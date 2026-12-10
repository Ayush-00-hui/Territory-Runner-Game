import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/logging/app_logger.dart';

import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

enum DeadMansSwitchStatus { monitoring, promptingCheckIn, alertPrepared }

/// Monitors unexpected stationary stops (>= 5 min) or overdue planned runs
/// during an active session ("Dead-Man's Switch").
class DeadMansSwitchMonitor {
  final ValueNotifier<DeadMansSwitchStatus> statusNotifier =
      ValueNotifier<DeadMansSwitchStatus>(DeadMansSwitchStatus.monitoring);
  final ValueNotifier<int> countdownSecondsNotifier = ValueNotifier<int>(60);

  DateTime? _lastMovementAt;
  Timer? _countdownTimer;
  Duration stationaryThreshold;
  Duration? plannedMaxDuration;

  DeadMansSwitchMonitor({
    this.stationaryThreshold = const Duration(minutes: 5),
    this.plannedMaxDuration,
  });

  void recordMovement({DateTime? now}) {
    _lastMovementAt = now ?? DateTime.now();
    if (statusNotifier.value != DeadMansSwitchStatus.monitoring) {
      confirmOkay();
    }
  }

  /// Evaluates whether the runner has been unexpectedly stationary or overdue.
  DeadMansSwitchStatus evaluate({
    required Duration elapsed,
    required bool isIntentionallyPaused,
    DateTime? now,
    VoidCallback? onAlertPrepared,
  }) {
    if (isIntentionallyPaused) return statusNotifier.value;
    final t = now ?? DateTime.now();
    _lastMovementAt ??= t;

    final bool stationaryTooLong =
        t.difference(_lastMovementAt!) >= stationaryThreshold;
    final bool overdue =
        plannedMaxDuration != null && elapsed > plannedMaxDuration!;

    if ((stationaryTooLong || overdue) &&
        statusNotifier.value == DeadMansSwitchStatus.monitoring) {
      statusNotifier.value = DeadMansSwitchStatus.promptingCheckIn;
      countdownSecondsNotifier.value = 60;
      _countdownTimer?.cancel();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final next = countdownSecondsNotifier.value - 1;
        countdownSecondsNotifier.value = next;
        if (next <= 0) {
          timer.cancel();
          statusNotifier.value = DeadMansSwitchStatus.alertPrepared;
          onAlertPrepared?.call();
        }
      });
    }
    return statusNotifier.value;
  }

  void confirmOkay() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _lastMovementAt = DateTime.now();
    countdownSecondsNotifier.value = 60;
    statusNotifier.value = DeadMansSwitchStatus.monitoring;
  }

  void dispose() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }
}

/// Runner safety and emergency SOS service providing one-tap emergency
/// dialing, GPS coordinate distress SMS, location sharing, and loud audio sirens.
class SafetyService {
  static final SafetyService _instance = SafetyService._internal();
  factory SafetyService() => _instance;

  SafetyService._internal();

  static const String _prefContactName = 'sos_emergency_contact_name';
  static const String _prefContactPhone = 'sos_emergency_contact_phone';
  static const String _prefCustomMessage = 'sos_custom_message_template';

  String _contactName = '';
  String _contactPhone = '';
  String _customMessage = '';
  bool _isLoaded = false;

  AudioPlayer? _sirenPlayer;
  bool _isSirenPlaying = false;
  bool get isSirenPlaying => _isSirenPlaying;

  void resetForTesting() {
    _contactName = '';
    _contactPhone = '';
    _customMessage = '';
    _isLoaded = false;
    _isSirenPlaying = false;
  }

  String get contactName => _contactName;
  String get contactPhone => _contactPhone;
  String get customMessage => _customMessage;
  bool get hasContactConfigured => _contactPhone.trim().isNotEmpty;

  /// Loads emergency safety preferences from storage
  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _contactName = prefs.getString(_prefContactName) ?? '';
      _contactPhone = prefs.getString(_prefContactPhone) ?? '';
      _customMessage = prefs.getString(_prefCustomMessage) ?? 'EMERGENCY: I am running and need assistance. My current GPS coordinates are:';
      _isLoaded = true;
    } catch (e) {
      AppLogger.error(
        'Error loading safety settings: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
  }

  /// Updates emergency contact credentials
  Future<void> saveSettings({
    required String name,
    required String phone,
    String? message,
  }) async {
    _contactName = name.trim();
    _contactPhone = phone.trim();
    if (message != null) {
      _customMessage = message.trim();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefContactName, _contactName);
      await prefs.setString(_prefContactPhone, _contactPhone);
      await prefs.setString(_prefCustomMessage, _customMessage);
    } catch (e) {
      AppLogger.error(
        'Error saving safety settings: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
  }

  /// Launches system phone dialer to call local emergency services
  Future<bool> callEmergencyServices({String dialNumber = '911'}) async {
    final uri = Uri.parse('tel:$dialNumber');
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
    } catch (e) {
      AppLogger.error(
        'Failed to dial emergency services: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
    return false;
  }

  /// Formats and opens SMS composer addressed to the saved emergency contact with GPS location link
  Future<bool> sendEmergencySms({required LatLng position}) async {
    if (!_isLoaded) await loadSettings();

    final locationUrl =
        'https://maps.google.com/?q=${position.latitude.toStringAsFixed(6)},${position.longitude.toStringAsFixed(6)}';
    final body =
        '$_customMessage\n$locationUrl\n(Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)})';

    final query = Uri.encodeComponent(body);
    final phone = _contactPhone.isNotEmpty ? _contactPhone : '';
    final uri = Uri.parse('sms:$phone?body=$query');

    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
    } catch (e) {
      AppLogger.error(
        'Failed to launch SMS composer: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
    return false;
  }

  /// Formats and launches WhatsApp distress dispatch to saved emergency contact with GPS map link
  Future<bool> sendWhatsAppDistress({
    required LatLng position,
    String? batteryStatus,
  }) async {
    if (!_isLoaded) await loadSettings();
    if (_contactPhone.isEmpty) return false;

    final locationUrl =
        'https://maps.google.com/?q=${position.latitude.toStringAsFixed(6)},${position.longitude.toStringAsFixed(6)}';
    final batteryInfo = batteryStatus != null
        ? '\nBattery level: $batteryStatus'
        : '';
    final body =
        '$_customMessage\n$locationUrl\n(Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)})$batteryInfo';

    final cleanPhone = _contactPhone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(body)}',
    );

    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      AppLogger.error(
        'Failed to launch WhatsApp distress: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
    return false;
  }

  /// Shares current GPS coordinates and map link via standard system share sheet
  Future<void> shareLiveLocation({required LatLng position}) async {
    final locationUrl =
        'https://maps.google.com/?q=${position.latitude.toStringAsFixed(6)},${position.longitude.toStringAsFixed(6)}';
    final text =
        'Distress alert: Territory Runner\n'
        'My current GPS location:\n$locationUrl\n'
        'Latitude: ${position.latitude.toStringAsFixed(6)}\n'
        'Longitude: ${position.longitude.toStringAsFixed(6)}\n'
        'Time: ${DateTime.now().toUtc().toIso8601String()}';

    await SharePlus.instance.share(ShareParams(text: text));
  }

  /// Triggers a loud audio siren beacon to deter threats or alert passersby
  Future<void> playSafetySiren() async {
    if (_isSirenPlaying) return;
    _isSirenPlaying = true;
    try {
      _sirenPlayer ??= AudioPlayer();
      await _sirenPlayer!.setReleaseMode(ReleaseMode.loop);
      await _sirenPlayer!.setVolume(1.0);
      await _sirenPlayer!.play(AssetSource('audio/sos_siren.wav'));
    } catch (e) {
      _isSirenPlaying = false;
      AppLogger.error(
        'Error playing siren: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
  }

  /// Silences the audio siren beacon
  Future<void> stopSafetySiren() async {
    _isSirenPlaying = false;
    try {
      if (_sirenPlayer != null) {
        await _sirenPlayer!.stop();
      }
    } catch (e) {
      AppLogger.error(
        'Error stopping siren: $e',
        tag: 'SafetyService',
        error: e,
      );
    }
  }

  @Deprecated('Use playSafetySiren instead')
  Future<void> playTacticalSiren() => playSafetySiren();

  @Deprecated('Use stopSafetySiren instead')
  Future<void> stopTacticalSiren() => stopSafetySiren();

  Future<void> dispose() async {
    await stopSafetySiren();
    await _sirenPlayer?.dispose();
    _sirenPlayer = null;
  }
}
