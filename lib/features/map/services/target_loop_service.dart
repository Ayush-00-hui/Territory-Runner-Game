import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Holds an optional active target polygon outline on the map so a runner
/// can trace and contest/defend a specific territory loop outdoors.
class TargetLoopService {
  TargetLoopService._internal();
  static final TargetLoopService _instance = TargetLoopService._internal();
  factory TargetLoopService() => _instance;

  final ValueNotifier<List<LatLng>?> targetLoopNotifier =
      ValueNotifier<List<LatLng>?>(null);
  String? _targetAreaName;

  String? get targetAreaName => _targetAreaName;

  void setTargetLoop(List<LatLng> points, {String? areaName}) {
    if (points.length < 3) return;
    _targetAreaName = areaName;
    targetLoopNotifier.value = List<LatLng>.unmodifiable(points);
  }

  void clear() {
    _targetAreaName = null;
    targetLoopNotifier.value = null;
  }
}
