import 'package:flutter/material.dart';

class ThemePreset {
  final String key;
  final String label;
  final Color primary;
  final Color accent;
  final Color accentLight;

  const ThemePreset({
    required this.key,
    required this.label,
    required this.primary,
    required this.accent,
    required this.accentLight,
  });
}

class AppTheme {
  static const Color primary = Color(0xFF0F172A);
  static const Color accent = Color(0xFFD97706);
  static const Color accentLight = Color(0xFFFEF3C7);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color cardBg = Colors.white;
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFEA580C);
  static const Color danger = Color(0xFFDC2626);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);

  static const List<ThemePreset> presets = [
    ThemePreset(
      key: 'midnightGold',
      label: 'Midnight Gold',
      primary: Color(0xFF0F172A),
      accent: Color(0xFFD97706),
      accentLight: Color(0xFFFEF3C7),
    ),
    ThemePreset(
      key: 'oceanBlue',
      label: 'Ocean Blue',
      primary: Color(0xFF0C4A6E),
      accent: Color(0xFF0284C7),
      accentLight: Color(0xFFE0F2FE),
    ),
    ThemePreset(
      key: 'emeraldGreen',
      label: 'Emerald Green',
      primary: Color(0xFF064E3B),
      accent: Color(0xFF059669),
      accentLight: Color(0xFFD1FAE5),
    ),
    ThemePreset(
      key: 'royalPurple',
      label: 'Royal Purple',
      primary: Color(0xFF3B0764),
      accent: Color(0xFF9333EA),
      accentLight: Color(0xFFF3E8FF),
    ),
    ThemePreset(
      key: 'crimsonSlate',
      label: 'Crimson Slate',
      primary: Color(0xFF450A0A),
      accent: Color(0xFFDC2626),
      accentLight: Color(0xFFFEE2E2),
    ),
  ];

  static const Map<String, IconData> brandIcons = {
    'apartment': Icons.apartment_rounded,
    'home_work': Icons.home_work_rounded,
    'villa': Icons.villa_rounded,
    'bed': Icons.bed_rounded,
    'star': Icons.stars_rounded,
    'holiday': Icons.holiday_village_rounded,
  };

  static IconData iconFor(String key) =>
      brandIcons[key] ?? Icons.apartment_rounded;

  static ThemePreset presetFor(String key) {
    return presets.firstWhere(
      (p) => p.key == key,
      orElse: () => presets.first,
    );
  }

  static ThemeData get lightTheme => themeFor('midnightGold');

  static ThemeData themeFor(String key) {
    final preset = presetFor(key);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: preset.accent,
        primary: preset.primary,
        secondary: preset.accent,
        surface: surface,
      ),
      scaffoldBackgroundColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: preset.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: preset.accent, width: 1.8),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: preset.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
