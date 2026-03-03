import 'package:flutter/material.dart';

/// Brand colour constants for the Vivian Loyalty app.
///
/// Standard UI colours (text, surface, divider …) come from the Material 3
/// [ColorScheme] generated via [ColorScheme.fromSeed] in [AppTheme].
/// These constants are only for brand-specific elements such as gradient
/// loyalty cards and tier badges.
class AppColors {
  AppColors._();

  /// Core Vivian palette (mirrors main application)
  static const Color primary = Color(0xFFE91E63);
  static const Color primaryLight = Color(0xFFF8BBD9);
  static const Color primaryDark = Color(0xFFC2185B);

  static const Color secondary = Color(0xFFF5E6DA);
  static const Color secondaryLight = Color(0xFFFFF8F5);
  static const Color secondaryDark = Color(0xFFE8D5C9);

  static const Color accent = Color(0xFFC9A24D);
  static const Color accentLight = Color(0xFFD4B86A);
  static const Color accentDark = Color(0xFFB8923D);

  static const Color background = Color(0xFFFFFBFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF333333);
  static const Color textSecondary = Color(0xFF666666);
  static const Color textLight = Color(0xFF999999);
  static const Color divider = Color(0xFFE0E0E0);

  static const Color white = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFF44336);

  static const Color darkBackground = Color(0xFF0A0A0A);
  static const Color darkSurface = Color(0xFF141414);
  static const Color darkTextPrimary = Color(0xFFF5F5F5);
  static const Color darkTextSecondary = Color(0xFFAAAAAA);
  static const Color darkDivider = Color(0xFF2A2A2A);

  /// Seed kept for compatibility.
  static const Color seed = primary;

  // ── Loyalty brand aliases ────────────────────────────────
  static const Color rose = primary;
  static const Color roseDark = primaryDark;
  static const Color gold = accent;
  static const Color goldLight = accentLight;

  // ── Pre-made gradients ────────────────────────────────────
  static const LinearGradient roseGradient = LinearGradient(
    colors: [rose, roseDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [goldLight, gold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
