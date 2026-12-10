import 'package:flutter/material.dart';

/// Brand and unit design tokens: the single source of truth for brand hex
/// values consumed by `AppColors` and `AppTheme`.
///
/// The wireframe forest green is the primary brand color, teal is the
/// secondary accent, and amber marks prototype/warning states.
/// This file deliberately imports nothing from the rest of the app so
/// `AppColors` can reference it without creating an import cycle
/// (`AppTheme` already imports `AppColors`).
class AppTokens {
  const AppTokens._();

  /// Primary brand color: wireframe forest green.
  static const Color brandGreen = Color(0xFF2D5016);

  /// Alias matching the Material "primary" role name.
  static const Color primary = brandGreen;

  /// Darker forest green for emphasis on light surfaces.
  static const Color brandGreenDark = Color(0xFF1E360F);

  /// Lighter forest green for accents and highlights.
  static const Color brandGreenLight = Color(0xFF437326);

  /// Pale green tint for primary containers.
  static const Color brandGreenContainer = Color(0xFFDCE8CC);

  /// Text/content color to place on [brandGreenContainer].
  static const Color onBrandGreenContainer = Color(0xFF1E360F);

  /// Secondary brand accent: teal.
  static const Color tealSecondary = Color(0xFF0D9488);

  /// Alias matching the Material "secondary" role name.
  static const Color secondary = tealSecondary;

  /// Short alias for the teal accent.
  static const Color teal = tealSecondary;

  /// Lighter teal.
  static const Color tealSecondaryLight = Color(0xFF14B8A6);

  /// Darker teal, also used for readable teal text on light surfaces.
  static const Color tealSecondaryDark = Color(0xFF0F766E);

  /// Pale teal tint for secondary containers.
  static const Color tealSecondaryContainer = Color(0xFFCCFBF1);

  /// Amber used for prototype and warning states.
  static const Color amberWarning = Color(0xFFF59E0B);

  /// Alias matching the semantic warning role name.
  static const Color warning = amberWarning;

  /// Short alias for the amber warning color.
  static const Color amber = amberWarning;

  // Unit colors, keyed by the `themeToken` strings used in the sign packs
  // (`lib/data/packs/asl_pack.dart` and `lib/data/packs/fsl_pack.dart`).
  static const Color unitTeal = Color(0xFF0D9488);
  static const Color unitIndigo = Color(0xFF6366F1);
  static const Color unitAmber = Color(0xFFF59E0B);
  static const Color unitPink = Color(0xFFEC4899);
  static const Color unitEmerald = Color(0xFF10B981);
  static const Color unitViolet = Color(0xFF8B5CF6);
  static const Color unitRose = Color(0xFFF43F5E);

  /// Deterministic fallback for unknown or empty unit tokens.
  static const Color unitFallbackColor = brandGreen;

  /// Deterministic fallback icon for unknown or empty unit tokens.
  static const IconData unitFallbackIcon = Icons.front_hand;
}

/// Maps a unit `themeToken` (e.g. `teal`, `emerald`) to a Material color.
///
/// Covers every token used in `asl_pack.dart` (`teal`, `indigo`, `amber`,
/// `pink`, `emerald`, `violet`, `rose`) and `fsl_pack.dart` (`teal`).
/// Lookup is case- and whitespace-insensitive; unknown or empty tokens
/// resolve to [AppTokens.unitFallbackColor] and never throw.
Color unitColorForToken(String themeToken) {
  switch (themeToken.trim().toLowerCase()) {
    case 'teal':
      return AppTokens.unitTeal;
    case 'indigo':
      return AppTokens.unitIndigo;
    case 'amber':
      return AppTokens.unitAmber;
    case 'pink':
      return AppTokens.unitPink;
    case 'emerald':
      return AppTokens.unitEmerald;
    case 'violet':
      return AppTokens.unitViolet;
    case 'rose':
      return AppTokens.unitRose;
    default:
      return AppTokens.unitFallbackColor;
  }
}

/// Maps a unit `themeToken` to an icon evocative of the unit that uses it:
///
/// | token     | unit                                  | icon           |
/// |-----------|---------------------------------------|----------------|
/// | `teal`    | Alphabet: Fundamentals / FSL Starter  | `front_hand`   |
/// | `indigo`  | Alphabet: Explorers                   | `explore`      |
/// | `amber`   | Alphabet: Builders                    | `build`        |
/// | `pink`    | Alphabet: Finishers                   | `flag`         |
/// | `emerald` | Counting & Numbers                    | `calculate`    |
/// | `violet`  | Essential Polite Signs (greetings)    | `waving_hand`  |
/// | `rose`    | Everyday Connection (phrases)         | `favorite`     |
///
/// Unknown or empty tokens resolve to [AppTokens.unitFallbackIcon]
/// and never throw.
IconData unitIconForToken(String themeToken) {
  switch (themeToken.trim().toLowerCase()) {
    case 'teal':
      return Icons.front_hand;
    case 'indigo':
      return Icons.explore;
    case 'amber':
      return Icons.build;
    case 'pink':
      return Icons.flag;
    case 'emerald':
      return Icons.calculate;
    case 'violet':
      return Icons.waving_hand;
    case 'rose':
      return Icons.favorite;
    default:
      return AppTokens.unitFallbackIcon;
  }
}
