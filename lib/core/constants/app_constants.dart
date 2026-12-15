/// Core compile-time constants for Daily Zikr.
abstract final class AppConstants {
  static const String appName = 'Daily Zikr';

  /// Current bundled read-only content SQLite schema/data version.
  static const int contentDbVersion = 4;
  static const String contentDbAssetPath =
      'assets/databases/daily_zikr_content.sqlite';
  static const String contentDbFileName = 'daily_zikr_content.sqlite';
  static const String userDbFileName = 'daily_zikr_user.sqlite';

  /// Kaaba coordinates (Masjid al-Haram, Makkah).
  static const double kaabaLatitude = 21.422487;
  static const double kaabaLongitude = 39.826206;

  /// Standard Madani Mushaf total page count.
  static const int totalMushafPages = 604;
  static const int totalSurahs = 114;
  static const int totalJuz = 30;

  /// Default Zakat parameters (editable by user).
  static const double defaultGoldNisabGrams = 87.48;
  static const double defaultSilverNisabGrams = 612.36;
  static const double zakatRate = 0.025;

  /// Hijri offset bounds in days.
  static const int minHijriOffsetDays = -2;
  static const int maxHijriOffsetDays = 2;

  /// Supported app language codes in display order.
  static const List<String> supportedLanguageCodes = <String>[
    'en',
    'ar',
    'ur',
    'tr',
    'id',
    'fr',
  ];

  /// Languages requiring Right-to-Left layout mirroring.
  static const Set<String> rtlLanguageCodes = <String>{'ar', 'ur'};

  /// SharedPreferences keys for fast boot prior to Drift DB readiness.
  static const String prefLocaleCode = 'dz_locale_code';
  static const String prefPaletteId = 'dz_palette_id';
  static const String prefThemeMode = 'dz_theme_mode';
  static const String prefOnboardingDone = 'dz_onboarding_done';
  static const String prefContentDbVersion = 'dz_content_db_version';
}
