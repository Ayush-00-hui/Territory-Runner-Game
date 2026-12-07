import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'sport_loaders.dart';

/// A compact, calm loading indicator for buttons, chips, and tight inline spaces.
/// Uses a crisp minimal [BasketballSpinner] and respects reduced motion.
class InlineLoading extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final Color? color;
  final String semanticsLabel;

  const InlineLoading({
    super.key,
    this.size = 18.0,
    this.strokeWidth = 2.0,
    this.color,
    this.semanticsLabel = 'Loading...',
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? AppColors.primary;

    return Semantics(
      label: semanticsLabel,
      value: 'In progress',
      container: true,
      child: BasketballSpinner(size: size, color: effectiveColor),
    );
  }
}
