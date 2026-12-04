import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../services/drone_companion_service.dart';
import '../../../ui/ui.dart';

/// Interactive map layer rendering a hovering tactical scout arrow following the runner.
class DroneCompanionMarker extends StatefulWidget {
  final LatLng? runnerPosition;

  const DroneCompanionMarker({super.key, this.runnerPosition});

  @override
  State<DroneCompanionMarker> createState() => _DroneCompanionMarkerState();
}

class _DroneCompanionMarkerState extends State<DroneCompanionMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hoverController;
  final DroneCompanionService _droneService = DroneCompanionService();

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.runnerPosition == null) return const SizedBox.shrink();

    final palette = context.palette;
    final dronePos = _droneService.computeDronePosition(widget.runnerPosition!);

    return MarkerLayer(
      markers: [
        Marker(
          point: dronePos,
          width: 44.0,
          height: 44.0,
          child: AnimatedBuilder(
            animation: _hoverController,
            builder: (context, child) {
              final t = _hoverController.value * 2 * math.pi;
              // Figure-8 hovering motion following the runner
              final hoverX = math.sin(t) * 3.5;
              final hoverY = math.sin(2 * t) * 2.5;
              final tilt = math.cos(t) * 0.16;

              return Transform.translate(
                offset: Offset(hoverX, hoverY),
                child: Transform.rotate(
                  angle: tilt,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.surface.withValues(alpha: 0.94),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.8),
                        width: 1.4,
                      ),
                      boxShadow: AppElevation.floating,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.near_me_rounded,
                        color: palette.accent,
                        size: 17.0,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
