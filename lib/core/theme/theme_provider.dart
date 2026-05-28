import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppThemeState {
  final bool isDarkMode;
  final Color primaryColor;
  final Color secondaryColor;
  final String paletteName;

  AppThemeState({
    required this.isDarkMode,
    required this.primaryColor,
    required this.secondaryColor,
    required this.paletteName,
  });

  AppThemeState copyWith({
    bool? isDarkMode,
    Color? primaryColor,
    Color? secondaryColor,
    String? paletteName,
  }) {
    return AppThemeState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      paletteName: paletteName ?? this.paletteName,
    );
  }
}

extension ThemeGradient on AppThemeState {
  LinearGradient get gradient => LinearGradient(
        colors: [primaryColor, secondaryColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get glowGradient => LinearGradient(
        colors: [primaryColor.withValues(alpha: 0.15), secondaryColor.withValues(alpha: 0.12)],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      );

  // ── Dinamik Arka Plan Renkleri ──────────────────────────────────────────
  /// Ana arka plan: karanlık modda primary rengin çok hafif tonu, açık modda neredeyse beyaz
  Color get backgroundColor {
    if (isDarkMode) {
      // primary rengin çok hafif (4%) bir tonu üzerine neredeyse siyah
      return Color.alphaBlend(
        primaryColor.withValues(alpha: 0.04),
        const Color(0xFF080808),
      );
    } else {
      return Color.alphaBlend(
        primaryColor.withValues(alpha: 0.03),
        const Color(0xFFF8F8F8),
      );
    }
  }

  /// Kart arka planı
  Color get cardColor {
    if (isDarkMode) {
      return Color.alphaBlend(
        primaryColor.withValues(alpha: 0.04),
        const Color(0xFF131313),
      );
    } else {
      return Colors.white;
    }
  }

  /// Kart içi ikinci kat (iç kutular)
  Color get cardInnerColor {
    if (isDarkMode) {
      return Color.alphaBlend(
        primaryColor.withValues(alpha: 0.05),
        const Color(0xFF1A1A1A),
      );
    } else {
      return const Color(0xFFF4F4F4);
    }
  }

  /// Ana yazı rengi
  Color get textColor => isDarkMode ? Colors.white : Colors.black;

  /// İkincil/alt başlık yazı rengi
  Color get subtextColor =>
      isDarkMode ? Colors.white38 : Colors.black45;

  /// Kenarlık rengi
  Color get borderColor {
    if (isDarkMode) {
      return primaryColor.withValues(alpha: 0.06);
    } else {
      return Colors.black.withValues(alpha: 0.07);
    }
  }
}

class ThemeNotifier extends StateNotifier<AppThemeState> {
  ThemeNotifier()
      : super(AppThemeState(
          isDarkMode: true,
          primaryColor: const Color(0xFF4ADE80), // Limon Yeşili
          secondaryColor: const Color(0xFF3B82F6), // Neon Mavi
          paletteName: 'Neon Blast',
        ));

  void toggleThemeMode() {
    state = state.copyWith(isDarkMode: !state.isDarkMode);
  }

  void setThemeMode(bool isDark) {
    state = state.copyWith(isDarkMode: isDark);
  }

  void setDoubleColor(Color primary, Color secondary, String name) {
    state = state.copyWith(
      primaryColor: primary,
      secondaryColor: secondary,
      paletteName: name,
    );
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, AppThemeState>((ref) {
  return ThemeNotifier();
});

// Preset 2-Color Packages
class ColorPreset {
  final String name;
  final Color primary;
  final Color secondary;

  const ColorPreset(this.name, this.primary, this.secondary);
}

const List<ColorPreset> colorPresets = [
  ColorPreset('Neon Blast', Color(0xFF4ADE80), Color(0xFF3B82F6)),
  ColorPreset('Cyber Sunset', Color(0xFF8B5CF6), Color(0xFFEC4899)),
  ColorPreset('Volcano Glow', Color(0xFFFF5722), Color(0xFFEAB308)),
  ColorPreset('Ocean Breeze', Color(0xFF06B6D4), Color(0xFF3B82F6)),
  ColorPreset('Electric Fuchsia', Color(0xFFD946EF), Color(0xFF8B5CF6)),
  ColorPreset('Emerald Mint', Color(0xFF10B981), Color(0xFF4ADE80)),
];
