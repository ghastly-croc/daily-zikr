import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography scale and script helpers for Daily Zikr.
///
/// Uses [GoogleFonts] with local platform fallbacks so rendering works cleanly
/// both offline (when `.ttf` files are bundled in `assets/fonts/`) and in
/// headless widget tests.
abstract final class AppTypography {
  static const List<String> _arabicFallbacks = <String>[
    'Amiri',
    'Scheherazade New',
    'Noto Naskh Arabic',
    'Geeza Pro',
    'Arial',
  ];

  static const List<String> _urduFallbacks = <String>[
    'Noto Nastaliq Urdu',
    'Jameel Noori Nastaleeq',
    'Noto Naskh Arabic',
  ];

  /// Builds the app's base [TextTheme] tailored to the active [localeCode].
  static TextTheme buildTextTheme({
    required TextTheme base,
    required String localeCode,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final TextTheme themed;
    if (localeCode == 'ar') {
      themed = GoogleFonts.amiriTextTheme(base);
    } else if (localeCode == 'ur') {
      themed = GoogleFonts.notoNaskhArabicTextTheme(base);
    } else {
      themed = GoogleFonts.plusJakartaSansTextTheme(base);
    }

    return themed
        .apply(
          bodyColor: textPrimary,
          displayColor: textPrimary,
        )
        .copyWith(
          headlineLarge: themed.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: localeCode == 'ar' || localeCode == 'ur' ? 0 : -0.5,
          ),
          headlineMedium: themed.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: localeCode == 'ar' || localeCode == 'ur' ? 0 : -0.3,
          ),
          titleLarge: themed.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleMedium: themed.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          bodyMedium: themed.bodyMedium?.copyWith(
            color: textSecondary,
            height: localeCode == 'ur' ? 1.75 : 1.5,
          ),
          bodySmall: themed.bodySmall?.copyWith(
            color: textSecondary,
            height: 1.45,
          ),
        );
  }

  /// Crisp Uthmanic-inspired Arabic style for Qur'an Mushaf & Ayahs.
  ///
  /// Uses generous line height (`2.0`) so Tashkeel/Harakat marks never clip.
  static TextStyle mushafArabic({
    double fontSize = 26,
    Color? color,
    double height = 2.0,
  }) {
    return GoogleFonts.scheherazadeNew(
      fontSize: fontSize,
      height: height,
      fontWeight: FontWeight.w400,
      color: color,
    ).copyWith(
      fontFamilyFallback: const <String>['UthmanicHafs', ..._arabicFallbacks],
    );
  }

  /// Serene classical Arabic style for Duas, Adhkar, and Hadiths.
  static TextStyle adhkarArabic({
    double fontSize = 22,
    Color? color,
    double height = 1.85,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      height: height,
      fontWeight: FontWeight.w400,
      color: color,
    ).copyWith(fontFamilyFallback: _arabicFallbacks);
  }

  /// Dedicated Nastaliq Urdu reading style for longer translations.
  static TextStyle urduBody({
    double fontSize = 17,
    Color? color,
    double height = 1.9,
  }) {
    return GoogleFonts.notoNastaliqUrdu(
      fontSize: fontSize,
      height: height,
      color: color,
    ).copyWith(fontFamilyFallback: _urduFallbacks);
  }

  /// Tabular-figure style for countdowns, prayer times, Tasbeeh, and Nisab.
  static TextStyle tabularMetric({
    required TextStyle base,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return base.copyWith(
      fontWeight: fontWeight,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }
}
