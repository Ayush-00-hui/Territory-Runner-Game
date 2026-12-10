import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'arcade_audio_service.dart';

enum NavCueDirection {
  onTrack,
  turnLeft,
  turnRight,
  sharpTurnLeft,
  sharpTurnRight,
  loopClosing,
}

class AudioHapticCue {
  final NavCueDirection direction;
  final double bearingDeltaDeg;
  final double distanceToNextMeters;
  final String spokenLabel;

  const AudioHapticCue({
    required this.direction,
    required this.bearingDeltaDeg,
    required this.distanceToNextMeters,
    required this.spokenLabel,
  });
}

/// Eyes-free audio + distinct haptic guidance for low-vision runners
/// following a [SavedLoop] or planned [LatLng] route.
class AudioHapticNavService {
  static final AudioHapticNavService _instance =
      AudioHapticNavService._internal();
  factory AudioHapticNavService() => _instance;
  AudioHapticNavService._internal();

  final ValueNotifier<bool> enabledNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<AudioHapticCue?> lastCueNotifier =
      ValueNotifier<AudioHapticCue?>(null);

  DateTime? _lastCueAt;

  void setEnabled(bool enabled) {
    enabledNotifier.value = enabled;
    if (!enabled) {
      lastCueNotifier.value = null;
    }
  }

  /// Computes directional cue from [currentPos] + [currentHeadingDeg] toward
  /// the nearest forward vertex in [loopPoints].
  AudioHapticCue evaluateGuidance({
    required LatLng currentPos,
    required double currentHeadingDeg,
    required List<LatLng> loopPoints,
    bool emitSignals = true,
  }) {
    if (loopPoints.length < 2) {
      return const AudioHapticCue(
        direction: NavCueDirection.onTrack,
        bearingDeltaDeg: 0,
        distanceToNextMeters: 0,
        spokenLabel: 'On track',
      );
    }

    const dist = Distance();
    int nearestIdx = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < loopPoints.length; i++) {
      final d = dist(currentPos, loopPoints[i]);
      if (d < bestDist) {
        bestDist = d;
        nearestIdx = i;
      }
    }

    final int targetIdx = (nearestIdx + 1) % loopPoints.length;
    final LatLng targetPt = loopPoints[targetIdx];
    final double targetDist = dist(currentPos, targetPt);

    final double targetBearing = _bearingDeg(currentPos, targetPt);
    double delta = (targetBearing - currentHeadingDeg + 540.0) % 360.0 - 180.0;

    final double startDist = dist(currentPos, loopPoints.first);
    final NavCueDirection dir;
    final String label;
    if (nearestIdx > loopPoints.length ~/ 2 && startDist <= 35.0) {
      dir = NavCueDirection.loopClosing;
      label = 'Loop closing in ${startDist.round()} m';
    } else if (delta.abs() <= 20.0) {
      dir = NavCueDirection.onTrack;
      label = 'Straight ahead ${targetDist.round()} m';
    } else if (delta < -65.0) {
      dir = NavCueDirection.sharpTurnLeft;
      label = 'Sharp left in ${targetDist.round()} m';
    } else if (delta < 0) {
      dir = NavCueDirection.turnLeft;
      label = 'Bear left in ${targetDist.round()} m';
    } else if (delta > 65.0) {
      dir = NavCueDirection.sharpTurnRight;
      label = 'Sharp right in ${targetDist.round()} m';
    } else {
      dir = NavCueDirection.turnRight;
      label = 'Bear right in ${targetDist.round()} m';
    }

    final cue = AudioHapticCue(
      direction: dir,
      bearingDeltaDeg: delta,
      distanceToNextMeters: targetDist,
      spokenLabel: label,
    );
    lastCueNotifier.value = cue;

    if (emitSignals && enabledNotifier.value) {
      _dispatchPattern(cue);
    }
    return cue;
  }

  void _dispatchPattern(AudioHapticCue cue) {
    final now = DateTime.now();
    if (_lastCueAt != null && now.difference(_lastCueAt!).inSeconds < 4) {
      return;
    }
    _lastCueAt = now;

    switch (cue.direction) {
      case NavCueDirection.onTrack:
        HapticFeedback.selectionClick();
        break;
      case NavCueDirection.turnLeft:
      case NavCueDirection.sharpTurnLeft:
        HapticFeedback.mediumImpact();
        ArcadeAudioService().playPaceBandCue(isTooFast: false, isTooSlow: true);
        break;
      case NavCueDirection.turnRight:
      case NavCueDirection.sharpTurnRight:
        HapticFeedback.heavyImpact();
        ArcadeAudioService().playPaceBandCue(isTooFast: true, isTooSlow: false);
        break;
      case NavCueDirection.loopClosing:
        HapticFeedback.heavyImpact();
        ArcadeAudioService().playLoopProximityCue(0.95);
        break;
    }
  }

  double _bearingDeg(LatLng from, LatLng to) {
    final lat1 = from.latitude * math.pi / 180.0;
    final lat2 = to.latitude * math.pi / 180.0;
    final dLng = (to.longitude - from.longitude) * math.pi / 180.0;
    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
  }
}
