import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// App color constants.
///
/// Brand hex values live in `AppTokens` (theme layer) so this file and
/// `AppTheme` share one source of truth. All pre-existing constant names
/// are preserved; the primary family now follows the forest-green brand
/// color and the secondary family follows the teal accent.
class AppColors {
  // Brand (forest green, from AppTokens)
  static const Color brandGreen = AppTokens.brandGreen;
  static const Color brandGreenDark = AppTokens.brandGreenDark;
  static const Color brandGreenLight = AppTokens.brandGreenLight;
  static const Color brandGreenContainer = AppTokens.brandGreenContainer;
  static const Color onBrandGreenContainer = AppTokens.onBrandGreenContainer;

  // Secondary accent (teal, from AppTokens)
  static const Color tealSecondary = AppTokens.tealSecondary;
  static const Color tealSecondaryLight = AppTokens.tealSecondaryLight;
  static const Color tealSecondaryDark = AppTokens.tealSecondaryDark;
  static const Color tealSecondaryContainer = AppTokens.tealSecondaryContainer;

  // Prototype / warning amber (from AppTokens)
  static const Color amberWarning = AppTokens.amberWarning;

  // Legacy indigo accent, preserved for screens that used it directly.
  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoLight = Color(0xFF818CF8);
  static const Color indigoDark = Color(0xFF4F46E5);
  static const Color indigoContainer = Color(0xFFE0E7FF);

  // Primary Palette (forest green brand)
  static const Color primary = AppTokens.brandGreen;
  static const Color primaryLight = AppTokens.brandGreenLight;
  static const Color primaryDark = AppTokens.brandGreenDark;
  static const Color primaryContainer = AppTokens.brandGreenContainer;
  static const Color onPrimaryContainer = AppTokens.onBrandGreenContainer;

  // Secondary Palette (teal accent)
  static const Color secondary = AppTokens.tealSecondary;
  static const Color secondaryLight = AppTokens.tealSecondaryLight;
  static const Color secondaryDark = AppTokens.tealSecondaryDark;
  static const Color secondaryContainer = AppTokens.tealSecondaryContainer;

  // Accent & Gamification (Amber & Orange for XP and Streaks)
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentLight = Color(0xFFFDE68A);
  static const Color accentDark = Color(0xFFD97706);
  static const Color streakOrange = Color(0xFFEA580C);

  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color successContainer = Color(0xFFD1FAE5);
  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color warning = AppTokens.amberWarning;
  static const Color info = Color(0xFF3B82F6);

  // Background & Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color cardBorder = Color(0xFFE2E8F0);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textLight = Colors.white;

  // Camera Overlay Gradients
  static const Color overlayDark = Color(0x99000000);
  static const Color guideBorder = Color(0xFF2DD4BF);
}
