import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'arcade_audio_service.dart';

enum CadenceDjBand { onTarget, tooSlow, tooFast }

/// Synthesized target-cadence beat & haptic metronome ("Cadence DJ").
/// Adapts beat feel automatically when live cadence drifts from target SPM.
class CadenceDjService {
  static final CadenceDjService _instance = CadenceDjService._internal();
  factory CadenceDjService() => _instance;
  CadenceDjService._internal();

  final ValueNotifier<bool> isActiveNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> targetSpmNotifier = ValueNotifier<int>(170);
  final ValueNotifier<CadenceDjBand> bandNotifier =
      ValueNotifier<CadenceDjBand>(CadenceDjBand.onTarget);

  Timer? _beatTimer;
  int _beatIndex = 0;

  void start({int targetSpm = 170}) {
    final clamped = targetSpm.clamp(120, 210);
    targetSpmNotifier.value = clamped;
    isActiveNotifier.value = true;
    _restartTimer(clamped);
  }

  void setTargetSpm(int targetSpm) {
    final clamped = targetSpm.clamp(120, 210);
    targetSpmNotifier.value = clamped;
    if (isActiveNotifier.value) {
      _restartTimer(clamped);
    }
  }

  /// Evaluates live cadence against [targetSpmNotifier] and updates beat feel.
  CadenceDjBand updateLiveCadence(double liveSpm) {
    final target = targetSpmNotifier.value.toDouble();
    final CadenceDjBand next;
    if (liveSpm <= 0 || (liveSpm - target).abs() <= 8.0) {
      next = CadenceDjBand.onTarget;
    } else if (liveSpm < target - 8.0) {
      next = CadenceDjBand.tooSlow;
    } else {
      next = CadenceDjBand.tooFast;
    }
    if (bandNotifier.value != next) {
      bandNotifier.value = next;
      if (isActiveNotifier.value) {
        ArcadeAudioService().playPaceBandCue(
          isTooFast: next == CadenceDjBand.tooFast,
          isTooSlow: next == CadenceDjBand.tooSlow,
        );
      }
    }
    return next;
  }

  void _restartTimer(int spm) {
    _beatTimer?.cancel();
    final intervalMs = (60000 / spm).round().clamp(260, 600);
    _beatTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      if (!isActiveNotifier.value) return;
      _beatIndex++;
      // Downbeat emphasis every 4 steps
      if (_beatIndex % 4 == 0) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.selectionClick();
      }
      if (bandNotifier.value != CadenceDjBand.onTarget && _beatIndex % 8 == 0) {
        ArcadeAudioService().playPaceBandCue(
          isTooFast: bandNotifier.value == CadenceDjBand.tooFast,
          isTooSlow: bandNotifier.value == CadenceDjBand.tooSlow,
        );
      }
    });
  }

  void stop() {
    _beatTimer?.cancel();
    _beatTimer = null;
    isActiveNotifier.value = false;
    _beatIndex = 0;
  }
}
