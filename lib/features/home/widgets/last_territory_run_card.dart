import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/territory_area_label.dart';
import '../../../models/runner_profile.dart';
import '../../../models/territory.dart';
import '../../../services/api_client.dart';
import '../../../services/app_preferences.dart';
import '../../../services/run_log_service.dart';
import '../../../ui/ui.dart';
import '../../history/widgets/run_share_card_modal.dart';
import '../../map/widgets/territory_diorama_modal.dart';

/// Animated hero card on Home showing the athlete's last territory loop,
/// area name, area covered, and social visibility so others can see & compete.
class LastTerritoryRunCard extends StatefulWidget {
  final RunnerProfile profile;
  final List<Territory> territories;
  final VoidCallback? onStartRun;

  const LastTerritoryRunCard({
    super.key,
    required this.profile,
    required this.territories,
    this.onStartRun,
  });

  @override
  State<LastTerritoryRunCard> createState() => _LastTerritoryRunCardState();
}

class _LastTerritoryRunCardState extends State<LastTerritoryRunCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _traceController;
  late final Animation<double> _traceAnim;
  String? _resolvedAreaName;
  String? _lastCellKey;
  double _speedMultiplier = 1.0;
  String? _selectedReaction;

  static const List<String> _reactions = ['🔥', '⚡', '👑', '🏃'];

  @override
  void initState() {
    super.initState();
    _traceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _traceAnim = CurvedAnimation(
      parent: _traceController,
      curve: Curves.easeOutCubic,
    );
    _traceController.forward();
    _syncAreaName();
  }

  void _cycleReplaySpeed() {
    final next = _speedMultiplier == 1.0
        ? 2.0
        : (_speedMultiplier == 2.0 ? 4.0 : 1.0);
    setState(() {
      _speedMultiplier = next;
      _traceController.duration = Duration(milliseconds: (1800 / next).round());
    });
    if (!AppMotion.isReducedMotion(context)) {
      _traceController.forward(from: 0.0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReducedMotion(context)) {
      _traceController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant LastTerritoryRunCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.territories.length != widget.territories.length) {
      if (AppMotion.isReducedMotion(context)) {
        _traceController.value = 1.0;
      } else {
        _traceController.forward(from: 0.0);
      }
      _syncAreaName();
    }
  }

  @override
  void dispose() {
    _traceController.dispose();
    super.dispose();
  }

  _LastRunSnapshot? _buildSnapshot() {
    final entries = RunLogService().runsNotifier.value;
    if (entries.isNotEmpty) {
      final latest = entries.first;
      final pts = latest.samples
          .map((s) => LatLng(s.lat, s.lng))
          .toList(growable: false);
      return _LastRunSnapshot(
        points: pts.isNotEmpty
            ? pts
            : (widget.territories.isNotEmpty
                  ? widget.territories.first.polygon
                  : const []),
        distanceKm: latest.distanceM / 1000.0,
        durationSeconds: latest.movingSeconds,
        areaSqMeters: latest.claimedAreaSqM > 0
            ? latest.claimedAreaSqM
            : (widget.territories.isNotEmpty
                  ? widget.territories.first.areaSqMeters
                  : 0.0),
        capturedAt: latest.startedAt,
        explicitTitle: latest.title,
      );
    }

    if (widget.territories.isNotEmpty) {
      final t = widget.territories.first;
      const dist = Distance();
      double meters = 0.0;
      for (int i = 0; i < t.polygon.length - 1; i++) {
        meters += dist(t.polygon[i], t.polygon[i + 1]);
      }
      if (t.polygon.length > 2) {
        meters += dist(t.polygon.last, t.polygon.first);
      }
      final km = meters / 1000.0;
      return _LastRunSnapshot(
        points: t.polygon,
        distanceKm: km,
        durationSeconds: (km * 330).round(),
        areaSqMeters: t.areaSqMeters,
        capturedAt: t.capturedAt,
      );
    }

    return null;
  }

  Future<void> _syncAreaName() async {
    final snap = _buildSnapshot();
    if (snap == null) return;
    final key = snap.points.isNotEmpty
        ? '${snap.points.first.latitude.toStringAsFixed(3)}:${snap.points.first.longitude.toStringAsFixed(3)}'
        : 'empty';
    if (key == _lastCellKey) return;
    _lastCellKey = key;

    final syncName = TerritoryAreaLabel.resolve(
      explicitName: snap.explicitTitle,
      points: snap.points,
    );
    if (mounted) {
      setState(() => _resolvedAreaName = syncName);
    }

    if (snap.explicitTitle == null && snap.points.isNotEmpty) {
      final place = await TerritoryAreaLabel.resolveAsync(points: snap.points);
      if (!mounted || place == _resolvedAreaName) return;
      setState(() => _resolvedAreaName = place);
    }
  }

  Future<void> _toggleShareWithFriends(bool nextValue) async {
    final prefs = AppPreferences();
    await prefs.toggleShareRunsWithFriends(nextValue);
    try {
      await ApiClient().updateSettings({'share_runs_with_friends': nextValue});
    } catch (_) {
      // Offline-safe: local preference persists and syncs later.
    }
    if (!mounted) return;
    AppToast.show(
      context,
      nextValue
          ? 'Your last territory run is now visible to friends to compete!'
          : 'Run sharing paused.',
      type: AppToastType.success,
    );
  }

  String _formatPace(double distanceKm, int durationSeconds) {
    if (distanceKm <= 0 || durationSeconds <= 0) return "--'--\"";
    final pace = (durationSeconds / 60.0) / distanceKm;
    final min = pace.floor();
    final sec = ((pace - min) * 60).round();
    return "$min'${sec.toString().padLeft(2, '0')}\"";
  }

  @override
  Widget build(BuildContext context) {
    final snap = _buildSnapshot();
    if (snap == null) return const SizedBox.shrink();

    final areaName =
        _resolvedAreaName ??
        TerritoryAreaLabel.resolve(
          explicitName: snap.explicitTitle,
          points: snap.points,
        );
    final areaText = TerritoryAreaLabel.formatAreaSqMeters(snap.areaSqMeters);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.bgDeep],
        ),
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.32),
          width: 1.2,
        ),
        boxShadow: AppElevation.floating,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.br24,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top header: Area name + Visibility toggle chip
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            areaName,
                            style: AppText.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable:
                        AppPreferences().shareRunsWithFriendsNotifier,
                    builder: (context, isShared, _) {
                      return InkWell(
                        onTap: () => _toggleShareWithFriends(!isShared),
                        borderRadius: AppRadius.br8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isShared
                                ? AppColors.accent.withValues(alpha: 0.16)
                                : AppColors.surface2,
                            borderRadius: AppRadius.br8,
                            border: Border.all(
                              color: isShared
                                  ? AppColors.accent.withValues(alpha: 0.45)
                                  : AppColors.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isShared
                                    ? Icons.public_rounded
                                    : Icons.lock_outline_rounded,
                                size: 12,
                                color: isShared
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isShared ? 'Public to rivals' : 'Share to feed',
                                style: AppText.caption.copyWith(
                                  color: isShared
                                      ? AppColors.accent
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.s12),

              // Animated territory loop canvas (tap to replay)
              GestureDetector(
                onTap: () {
                  if (!AppMotion.isReducedMotion(context)) {
                    _traceController.forward(from: 0.0);
                  }
                },
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.bgDeep.withValues(alpha: 0.65),
                    borderRadius: AppRadius.br16,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: CartographicGridPainter(
                            gridColor: AppColors.accent.withValues(alpha: 0.05),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _traceAnim,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: ShareCardMapPainter(
                                points: snap.points,
                                accentColor: AppColors.accent,
                                progress: _traceAnim.value,
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 8,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: _cycleReplaySpeed,
                              borderRadius: AppRadius.br8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.bgDeep.withValues(
                                    alpha: 0.85,
                                  ),
                                  borderRadius: AppRadius.br8,
                                  border: Border.all(
                                    color: AppColors.accent.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  '${_speedMultiplier.toInt()}x',
                                  style: AppText.caption.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.bgDeep.withValues(alpha: 0.8),
                                borderRadius: AppRadius.br8,
                              ),
                              child: Text(
                                'Tap to replay loop',
                                style: AppText.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Scrubbable Timeline Slider
              AnimatedBuilder(
                animation: _traceController,
                builder: (context, _) {
                  return Row(
                    children: [
                      Icon(
                        _traceController.isAnimating
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                        size: 18,
                        color: AppColors.accent,
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 12,
                            ),
                          ),
                          child: Slider(
                            value: _traceController.value.clamp(0.0, 1.0),
                            activeColor: AppColors.accent,
                            inactiveColor: AppColors.surface2,
                            onChanged: (v) {
                              _traceController.stop();
                              _traceController.value = v;
                            },
                          ),
                        ),
                      ),
                      Text(
                        '${(_traceController.value * 100).round()}%',
                        style: AppText.micro.copyWith(
                          color: AppColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: AppSpacing.s6),

              // Metrics row: Distance, Pace, Area Covered
              Row(
                children: [
                  _metricTile(
                    'DISTANCE',
                    '${snap.distanceKm.toStringAsFixed(2)} KM',
                    AppColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  _metricTile(
                    'PACE',
                    '${_formatPace(snap.distanceKm, snap.durationSeconds)} /KM',
                    AppColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  _metricTile('AREA COVERED', areaText, AppColors.accent),
                ],
              ),

              const SizedBox(height: AppSpacing.s12),

              // Actions: Share animated card + Compete / Run again
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Share card',
                      icon: Icons.ios_share_rounded,
                      onPressed: () {
                        RunShareCardModal.show(
                          context: context,
                          distanceKm: snap.distanceKm,
                          durationSeconds: snap.durationSeconds,
                          areaSqMeters: snap.areaSqMeters,
                          points: snap.points,
                          callsign: widget.profile.username,
                          faction: widget.profile.faction,
                          capturedAt: snap.capturedAt,
                          areaName: areaName,
                        );
                      },
                    ),
                  ),
                  if (widget.onStartRun != null) ...[
                    const SizedBox(width: AppSpacing.s10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Run & defend',
                        icon: Icons.directions_run_rounded,
                        onPressed: widget.onStartRun!,
                      ),
                    ),
                  ],
                  const SizedBox(width: AppSpacing.s8),
                  IconButton(
                    tooltip: '3D Territory Diorama',
                    icon: const Icon(
                      Icons.view_in_ar_rounded,
                      color: AppColors.gold,
                    ),
                    onPressed: () {
                      TerritoryDioramaModal.show(
                        context,
                        polygon: snap.points,
                        areaSqMeters: snap.areaSqMeters,
                        title: areaName,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s10),
              // Quick Gen-Z hype reaction bar
              Row(
                children: [
                  Text(
                    'Hype loop',
                    style: AppText.micro.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Wrap(
                      spacing: AppSpacing.s6,
                      runSpacing: AppSpacing.s4,
                      children: _reactions.map((emoji) {
                        final active = _selectedReaction == emoji;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedReaction = active ? null : emoji;
                            });
                          },
                          child: AnimatedContainer(
                            duration: AppMotion.duration(
                              context,
                              AppMotion.fast,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.accent.withValues(alpha: 0.16)
                                  : AppColors.surface,
                              borderRadius: AppRadius.brFull,
                              border: Border.all(
                                color: active
                                    ? AppColors.accent.withValues(alpha: 0.55)
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Text(
                              active ? '$emoji 1' : emoji,
                              style: AppText.micro.copyWith(
                                color: active
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricTile(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.br12,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppText.statSmall.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LastRunSnapshot {
  final List<LatLng> points;
  final double distanceKm;
  final int durationSeconds;
  final double areaSqMeters;
  final DateTime capturedAt;
  final String? explicitTitle;

  const _LastRunSnapshot({
    required this.points,
    required this.distanceKm,
    required this.durationSeconds,
    required this.areaSqMeters,
    required this.capturedAt,
    this.explicitTitle,
  });
}
