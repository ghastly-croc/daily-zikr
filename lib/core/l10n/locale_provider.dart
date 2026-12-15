import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../services/preferences_provider.dart';

/// Supported language metadata including native endonym and script direction.
@immutable
class ZikrLanguageOption {
  const ZikrLanguageOption({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.isRtl,
  });

  final String code;
  final String nativeName;
  final String englishName;
  final bool isRtl;
}

abstract final class AppLocales {
  static const List<ZikrLanguageOption> options = <ZikrLanguageOption>[
    ZikrLanguageOption(
      code: 'en',
      nativeName: 'English',
      englishName: 'English',
      isRtl: false,
    ),
    ZikrLanguageOption(
      code: 'ar',
      nativeName: 'العربية',
      englishName: 'Arabic',
      isRtl: true,
    ),
    ZikrLanguageOption(
      code: 'ur',
      nativeName: 'اردو',
      englishName: 'Urdu',
      isRtl: true,
    ),
    ZikrLanguageOption(
      code: 'tr',
      nativeName: 'Türkçe',
      englishName: 'Turkish',
      isRtl: false,
    ),
    ZikrLanguageOption(
      code: 'id',
      nativeName: 'Bahasa Indonesia',
      englishName: 'Indonesian',
      isRtl: false,
    ),
    ZikrLanguageOption(
      code: 'fr',
      nativeName: 'Français',
      englishName: 'French',
      isRtl: false,
    ),
  ];

  static final List<Locale> supportedLocales = options
      .map((ZikrLanguageOption opt) => Locale(opt.code))
      .toList(growable: false);

  static bool isRtlCode(String languageCode) =>
      AppConstants.rtlLanguageCodes.contains(languageCode);

  static ZikrLanguageOption optionForCode(String code) {
    return options.firstWhere(
      (ZikrLanguageOption opt) => opt.code == code,
      orElse: () => options.first,
    );
  }
}

/// Manages active application [Locale] with instant RTL/LTR switching.
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final savedCode = prefs.getString(AppConstants.prefLocaleCode) ?? 'en';
    final safeCode = AppConstants.supportedLanguageCodes.contains(savedCode)
        ? savedCode
        : 'en';
    return Locale(safeCode);
  }

  Future<void> setLocale(String languageCode) async {
    if (!AppConstants.supportedLanguageCodes.contains(languageCode)) return;
    state = Locale(languageCode);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.prefLocaleCode, languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
