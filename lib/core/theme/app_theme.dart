import 'package:flutter/material.dart';
import 'package:love_court/core/enums/heat_level.dart';

/// LOVE Court visual theme.
///
/// Theme: "Warm Court" (Cute, Friendly, Non-threatening)
/// - Primary: Soft Burgundy (Warm authority)
/// - Secondary: Warm Parchment (Paper-like)
/// - Surface: Off-white
/// - Heat Levels: Pastel, distinct but not alarmist
abstract final class AppTheme {
  // Brand Colors (Warm Court)
  static const _primary = Color(0xFF8D5B67); // Soft Burgundy
  static const _onPrimary = Color(0xFFFFFFFF);
  static const _primaryContainer = Color(0xFFFFD9DF);
  static const _onPrimaryContainer = Color(0xFF3B0716);

  static const _secondary = Color(0xFF75565B); // Warm Brown
  static const _onSecondary = Color(0xFFFFFFFF);
  static const _secondaryContainer = Color(0xFFFFDDAF);
  static const _onSecondaryContainer = Color(0xFF2B1700);

  // New Accents
  static const _gold = Color(0xFFC5A065); // Muted Gold

  // Backgrounds
  static const _surface = Color(0xFFFFF8F1); // Warm Off-white
  static const _surfaceVariant = Color(0xFFF2E6D8); // Parchment-like (slightly darker for contrast)

  static const _error = Color(0xFFBA1A1A);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: _primary,
      onPrimary: _onPrimary,
      primaryContainer: _primaryContainer,
      onPrimaryContainer: _onPrimaryContainer,
      secondary: _secondary,
      onSecondary: _onSecondary,
      secondaryContainer: _secondaryContainer,
      onSecondaryContainer: _onSecondaryContainer,
      tertiary: _gold, // Use Gold as Tertiary
      error: _error,
      onError: Colors.white,
      surface: _surface,
      onSurface: Colors.black87,
      surfaceContainerHighest: _surfaceVariant,
      onSurfaceVariant: Colors.black54,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: 'Pretendard',
      
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: _primary,
        foregroundColor: _onPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: _onPrimary,
        ),
      ),
      
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 4, // Soft depth
        shadowColor: const Color(0x1A000000), // Soft shadow
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24), // Radius 24
          side: const BorderSide(color: Color(0xFFEFE0D1), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
      ),
      
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: _onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4, // Button hover feedback (simulated)
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          side: const BorderSide(color: _primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: Color(0xFF4A3B32),
          fontFamily: 'Noto Serif', // Use Serif for Headlines
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4A3B32),
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.6,
          color: Color(0xFF5D4037),
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.6,
          color: Color(0xFF5D4037),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: _surfaceVariant,
        thickness: 1,
        space: 24,
      ),
    );
  }

  /// Maps [HeatLevel] to cute pastel display colors.
  static Color heatLevelColor(HeatLevel level) => switch (level) {
        HeatLevel.green => const Color(0xFFA7D4B6), // Soft Mint
        HeatLevel.yellow => const Color(0xFFFFCCB0), // Soft Peach (Medium)
        HeatLevel.orange => const Color(0xFFF4B886), // Slightly darker peach
        HeatLevel.red => const Color(0xFFEFA3A3), // Soft Rose
      };
}
