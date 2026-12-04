import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/utils/territory_area_label.dart';
import '../../../ui/ui.dart';
import 'run_share_card_painters.dart';
import 'run_share_card_renderer.dart';

/// Animated preview widget for the 1080x1080 share card inside modals and feeds.
class RunShareCardPreview extends StatefulWidget {
  final double distanceKm;
  final int durationSeconds;
  final double areaSqMeters;
  final List<LatLng> points;
  final String callsign;
  final DateTime capturedAt;
  final ShareCardTheme theme;
  final String? areaName;
  final String? recordBadge;

  const RunShareCardPreview({
    super.key,
    required this.distanceKm,
    required this.durationSeconds,
    required this.areaSqMeters,
    required this.points,
    required this.callsign,
    required this.capturedAt,
    required this.theme,
    this.areaName,
    this.recordBadge,
  });

  @override
  State<RunShareCardPreview> createState() => _RunShareCardPreviewState();
}

class _RunShareCardPreviewState extends State<RunShareCardPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _traceController;
  late final Animation<double> _traceAnim;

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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReducedMotion(context)) {
      _traceController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant RunShareCardPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme != widget.theme || oldWidget.points != widget.points) {
      if (AppMotion.isReducedMotion(context)) {
        _traceController.value = 1.0;
      } else {
        _traceController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _traceController.dispose();
    super.dispose();
  }

  void _replayTrace() {
    if (AppMotion.isReducedMotion(context)) return;
    _traceController.forward(from: 0.0);
  }

  String _formatPace() {
    if (widget.distanceKm <= 0) return "--'--\"";
    final double pace = (widget.durationSeconds / 60.0) / widget.distanceKm;
    final int paceMin = pace.floor();
    final int paceSec = ((pace - paceMin) * 60).round();
    return "$paceMin'${paceSec.toString().padLeft(2, '0')}\"";
  }

  String _formatDuration() {
    final mins = widget.durationSeconds ~/ 60;
    final secs = widget.durationSeconds % 60;
    if (mins >= 60) {
      final hrs = mins ~/ 60;
      final rem = mins % 60;
      return '${hrs}H ${rem}M';
    }
    return '${mins}M ${secs.toString().padLeft(2, '0')}S';
  }

  String _formatArea() =>
      TerritoryAreaLabel.formatAreaSqMeters(widget.areaSqMeters);

  String _formatDate() {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final dt = widget.capturedAt;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    Color cardBg;
    Color cardBgSecondary;
    Color accentColor;
    Color borderColor;
    bool hasGridOverlay;

    switch (widget.theme) {
      case ShareCardTheme.athleticDark:
        cardBg = AppColors.bgDeep;
        cardBgSecondary = AppColors.surface;
        accentColor = AppColors.accent;
        borderColor = AppColors.accent.withValues(alpha: 0.35);
        hasGridOverlay = true;
        break;
      case ShareCardTheme.highContrast:
        cardBg = AppColors.bgElevated;
        cardBgSecondary = AppColors.surface2;
        accentColor = AppColors.rival;
        borderColor = AppColors.rival.withValues(alpha: 0.45);
        hasGridOverlay = true;
        break;
      case ShareCardTheme.stealth:
        cardBg = AppColors.surface;
        cardBgSecondary = AppColors.bgDeep;
        accentColor = AppColors.textPrimary;
        borderColor = AppColors.borderSubtle;
        hasGridOverlay = false;
        break;
    }

    final resolvedAreaName = TerritoryAreaLabel.resolve(
      explicitName: widget.areaName,
      points: widget.points,
    );

    return GestureDetector(
      onTap: _replayTrace,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 340, minHeight: 370),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cardBgSecondary, cardBg],
          ),
          borderRadius: AppSpacing.br24,
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: AppElevation.floating,
        ),
        child: ClipRRect(
          borderRadius: AppSpacing.br24,
          child: Stack(
            children: [
              // Subtle cartographic grid backdrop
              if (hasGridOverlay)
                Positioned.fill(
                  child: CustomPaint(
                    painter: CartographicGridPainter(
                      gridColor: accentColor.withValues(alpha: 0.05),
                    ),
                  ),
                ),

              // Animated territory route path painter in center
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 54, 16, 152),
                  child: AnimatedBuilder(
                    animation: _traceAnim,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: ShareCardMapPainter(
                          points: widget.points,
                          accentColor: accentColor,
                          progress: _traceAnim.value,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Content Overlay
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top branding bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'TERRITORY RUNNER',
                                  style: AppText.label.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.15),
                            borderRadius: AppSpacing.br8,
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.play_arrow_rounded,
                                size: 12,
                                color: accentColor,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'Closed loop',
                                style: AppText.label.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 120),

                    // Bottom area name, athlete callsign, and stats section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Territory Area Name Pill & Optional PB Badge
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: AppSpacing.br8,
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 13,
                                    color: accentColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      resolvedAreaName,
                                      style: AppText.caption.copyWith(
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
                            if (widget.recordBadge != null &&
                                widget.recordBadge!.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.gold.withValues(alpha: 0.15),
                                  borderRadius: AppSpacing.br8,
                                  border: Border.all(
                                    color: AppColors.gold.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_rounded,
                                      size: 12,
                                      color: AppColors.gold,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        widget.recordBadge!,
                                        style: AppText.caption.copyWith(
                                          color: AppColors.gold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Runner Callout + Date + Duration
                        Text(
                          widget.callsign.toUpperCase(),
                          style: AppText.headingMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatDuration()} • ${_formatDate()}',
                          style: AppText.caption.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.s10),

                        // High impact athletic 3-stat strip
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgDeep.withValues(alpha: 0.85),
                            borderRadius: AppSpacing.br16,
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatItem(
                                  'DISTANCE',
                                  '${widget.distanceKm.toStringAsFixed(2)} KM',
                                  AppColors.textPrimary,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 26,
                                color: AppColors.divider,
                              ),
                              Expanded(
                                child: _buildStatItem(
                                  'PACE',
                                  '${_formatPace()} /KM',
                                  AppColors.textPrimary,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 26,
                                color: AppColors.divider,
                              ),
                              Expanded(
                                child: _buildStatItem(
                                  'CLAIMED',
                                  _formatArea(),
                                  accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Footer verification line
                        Center(
                          child: Text(
                            'Server-verified territory • Tap card to replay loop',
                            style: AppText.caption.copyWith(
                              color: AppColors.textMuted.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppText.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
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
    );
  }
}
