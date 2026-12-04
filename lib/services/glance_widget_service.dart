import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/utils/territory_area_label.dart';

/// Syncs owned territory area & streak to the native Android home-screen glance widget.
class GlanceWidgetService {
  GlanceWidgetService._internal();
  static final GlanceWidgetService _instance = GlanceWidgetService._internal();
  factory GlanceWidgetService() => _instance;

  static const MethodChannel _channel = MethodChannel(
    'com.territoryrunner.app/glance_widget',
  );

  double? _lastArea;
  int? _lastStreak;

  Future<void> syncSummary({
    required double areaSqMeters,
    required int streakDays,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    if (_lastArea == areaSqMeters && _lastStreak == streakDays) return;
    _lastArea = areaSqMeters;
    _lastStreak = streakDays;

    try {
      final areaLabel = TerritoryAreaLabel.formatAreaSqMeters(areaSqMeters);
      final streakLabel = streakDays > 0
          ? '${streakDays}d streak · Ready to run'
          : 'Ready for your next loop';
      await _channel.invokeMethod('updateWidget', {
        'areaLabel': areaLabel,
        'streakLabel': streakLabel,
      });
    } catch (_) {
      // Safe no-op in tests or unsupported runners.
    }
  }
}
