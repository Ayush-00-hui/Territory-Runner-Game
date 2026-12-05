import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ui/ui.dart';

/// Interactive Home companion card ("Aero") with tap-to-hype bounce and Gen-Z quips.
class AeroCompanionCard extends StatefulWidget {
  final int activeStreakDays;
  final int territoryCount;

  const AeroCompanionCard({
    super.key,
    required this.activeStreakDays,
    required this.territoryCount,
  });

  @override
  State<AeroCompanionCard> createState() => _AeroCompanionCardState();
}

class _AeroCompanionCardState extends State<AeroCompanionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnim;
  int _quipIndex = 0;

  static const List<String> _quips = [
    'Main character pace today',
    'One loop keeps the streak glowing',
    'Claim the block, stay golden',
    'Aero is locked onto your stride',
  ];

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _scaleAnim =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 45),
          TweenSequenceItem(tween: Tween(begin: 1.18, end: 1.0), weight: 55),
        ]).animate(
          CurvedAnimation(
            parent: _bounceController,
            curve: Curves.easeOutCubic,
          ),
        );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _hypeAero() {
    HapticFeedback.selectionClick();
    setState(() {
      _quipIndex = (_quipIndex + 1) % _quips.length;
    });
    if (!AppMotion.isReducedMotion(context)) {
      _bounceController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final String moodTitle = widget.activeStreakDays >= 3
        ? 'Aero is hyped (${widget.activeStreakDays}d streak)'
        : (widget.territoryCount > 0
              ? 'Aero is ready to scout'
              : 'Aero wants a first loop');

    return GestureDetector(
      onTap: _hypeAero,
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s12,
        ),
        child: Row(
          children: [
            ScaleTransition(
              scale: _scaleAnim,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.accent.withValues(alpha: 0.14),
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.5),
                  ),
                ),
                child: Icon(
                  Icons.near_me_rounded,
                  size: 18,
                  color: palette.accent,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    moodTitle,
                    style: AppText.labelMedium.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _quips[_quipIndex],
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8,
                vertical: AppSpacing.s4,
              ),
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: AppRadius.brFull,
                border: Border.all(color: palette.border),
              ),
              child: Text(
                'Hype',
                style: AppText.micro.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
