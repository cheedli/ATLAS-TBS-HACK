import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MassarTheme {
  static const Color primaryColor = Color(0xFF6C63FF);
  static const Color secondaryColor = Color(0xFF00D9A6);

  // Dark palette
  static const Color darkBg = Color(0xFF0A0E21);
  static const Color darkCard = Color(0xFF1A1F3A);
  static const Color darkSurface = Color(0xFF252A45);

  // Light palette
  static const Color lightBg = Color(0xFFF5F7FA);
  static const Color lightCard = Colors.white;
  static const Color lightSurface = Color(0xFFEEF0F5);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: darkBg,
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      secondary: secondaryColor,
      surface: darkCard,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: darkBg,
      selectedItemColor: primaryColor,
      unselectedItemColor: Colors.grey,
    ),
  );

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: lightBg,
    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      secondary: secondaryColor,
      surface: lightCard,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
    cardTheme: CardThemeData(
      color: lightCard,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: lightBg,
      selectedItemColor: primaryColor,
      unselectedItemColor: Colors.grey.shade400,
    ),
  );
}

/// Theme-aware color helpers accessible via BuildContext.
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor =>
      isDark ? MassarTheme.darkCard : MassarTheme.lightCard;
  Color get surfaceColor =>
      isDark ? MassarTheme.darkSurface : MassarTheme.lightSurface;
  Color get scaffoldBg =>
      isDark ? MassarTheme.darkBg : MassarTheme.lightBg;
  Color get textPrimary =>
      isDark ? Colors.white : const Color(0xFF1A1A2E);
  Color get textSecondary =>
      isDark ? Colors.grey.shade400 : Colors.grey.shade600;
  Color get textTertiary =>
      isDark ? Colors.grey.shade600 : Colors.grey.shade400;
  Color get dividerThin =>
      isDark ? Colors.white.withAlpha(13) : Colors.grey.shade200;
}
