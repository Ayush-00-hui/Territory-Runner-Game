import 'package:flutter/material.dart';

/// Territory Runner Design System: Swiss Monochrome Editorial Palette
/// Pure Matte Carbon (#0A0A0C) + Crisp Alabaster Accent (#FAFAFA)
/// + Signal Rival Red (#EF4444) + Muted Slate Surfaces.
/// Zero neon glow; ultra-minimal architectural contrast.
class AppColors {
  AppColors._();

  // 1-3. Core Brand Accent Tokens (Crisp Alabaster #FAFAFA - 17.8:1 AAA on surface)
  static const Color accent = Color(0xFFFAFAFA);
  static const Color onAccent = Color(0xFF0A0A0C);
  static const Color accentContainer = Color(0x1FFAFAFA); // 12% crisp tint
  static const Color primary = accent;
  static const Color onPrimary = onAccent;
  static const Color primaryContainer = accentContainer;

  // 4-13. Core Surfaces & Structural Structure (Pure Matte Carbon)
  static const Color bgDeep = Color(0xFF0A0A0C);
  static const Color bgElevated = Color(0xFF232329);
  static const Color surface = Color(0xFF141417);
  static const Color surface2 = Color(0xFF1C1C21);
  static const Color surfaceGlass = Color(0xF2141417);
  static const Color border = Color(0xFF27272E);
  static const Color borderSubtle = Color(0xFF1F1F25);
  static const Color divider = Color(0x14FFFFFF);
  static const Color scrim = Color(0x99000000);
  static const Color disabled = Color(0xFF52525B);

  // 14-16. Typography Tokens (Alabaster & Neutral Zinc)
  static const Color textPrimary = Color(0xFFFAFAFA);
  static const Color textSecondary = Color(0xFFD4D4D8);
  static const Color textMuted = Color(0xFFA1A1AA);

  // 17-21. Map Territory Tokens (Crisp White/Ice vs Signal Red)
  static const Color mine = Color(0xFFFAFAFA);
  static const Color rival = Color(0xFFEF4444);
  static const Color territoryMineFill = Color(0x2EFAFAFA);
  static const Color territoryMineBorder = mine;
  static const Color territoryRivalFill = Color(0x2EEF4444);
  static const Color territoryRivalBorder = rival;

  // 22-25. Status & Metric Semantics
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF93C5FD);
  static const Color success = Color(0xFF34D399);

  // 26-28. Podium & Milestone Highlights
  static const Color gold = Color(0xFFFBBF24);
  static const Color silver = Color(0xFFE4E4E7);
  static const Color bronze = Color(0xFFD97706);
}
