import 'package:flutter/material.dart';

/// Centralized Dark & Orange iOS-style Premium Theme
class AppTheme {
  // ── Primary Palette (iOS Orange) ─────────────────────────────
  static const Color primary = Color(0xFFFF9500);       // iOS System Orange
  static const Color primaryLight = Color(0xFFFFA733);
  static const Color secondary = Color(0xFF1C1C1E);     // iOS Dark Surface
  static const Color accent = Color(0xFFFF9F0A);

  // ── Background Colors (iOS Dark Mode) ────────────────────────
  static const Color scaffoldBg = Color(0xFF000000);    // Pure Black for OLED
  static const Color cardBg = Color(0xFF1C1C1E);        // iOS Secondary System Background
  static const Color surfaceDark = Color(0xFF2C2C2E);   // iOS Tertiary System Background
  static const Color surfaceMedium = Color(0xFF3A3A3C);

  // ── Text Colors ──────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);   // White Text
  static const Color textSecondary = Color(0xFFEBEBF5); // iOS Secondary Label (approx 60% white)
  static const Color textMuted = Color(0xFF8E8E93);      // iOS System Gray
  static const Color textOnDark = Color(0xFFFFFFFF);     // White Text on Dark
  static const Color textOnDarkMuted = Color(0xFFEBEBF5);

  // ── Input / Form Colors ──────────────────────────────────────
  static const Color inputBg = Color(0xFF2C2C2E);       // iOS Tertiary System Fill
  static const Color inputBorder = Colors.transparent;   // iOS usually no border on inputs
  static const Color inputIcon = Color(0xFF8E8E93);

  // ── Status Colors ────────────────────────────────────────────
  static const Color success = Color(0xFF32D74B);        // iOS Green
  static const Color successLight = Color(0xFF1A3D1E);
  static const Color danger = Color(0xFFFF453A);         // iOS Red
  static const Color dangerLight = Color(0xFF4A1A1A);
  static const Color warning = Color(0xFFFFD60A);        // iOS Yellow
  static const Color warningLight = Color(0xFF4A4100);

  // ── Divider / Shadow ─────────────────────────────────────────
  static const Color divider = Color(0xFF38383A);        // iOS Opaque Separator
  static const Color shadowColor = Color(0x33000000);    // Darker shadow for dark mode

  // ── Box Shadows ──────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.3),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get subtleShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.2),
      blurRadius: 8,
    ),
  ];

  // ── ThemeData ────────────────────────────────────────────────
  static ThemeData get themeData => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: scaffoldBg,
    platform: TargetPlatform.iOS, // Enforces iOS-style page transitions and scrolling
    colorScheme: const ColorScheme.dark(
      primary: primary,
      onPrimary: Colors.white,
      surface: cardBg,
      onSurface: textPrimary,
      secondary: primary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: scaffoldBg, // iOS typically uses scaffold bg for app bar in dark mode
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: primary),
      titleTextStyle: TextStyle(
        color: textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 17, // iOS standard nav bar title size
        letterSpacing: -0.5,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), // iOS standard corner radius
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: cardBg,
      selectedItemColor: primary,
      unselectedItemColor: textMuted,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: primary,
      unselectedLabelColor: textMuted,
      indicatorColor: primary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10), // iOS textfield corner radius
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(color: textMuted),
    ),
    dividerTheme: const DividerThemeData(
      color: divider,
      space: 1,
      thickness: 0.5,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: primary,
      textColor: textPrimary,
    ),
  );
}
