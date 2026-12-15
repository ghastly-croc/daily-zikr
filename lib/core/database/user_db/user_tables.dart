import 'package:drift/drift.dart';

/// Singleton local preferences synced with boot SharedPreferences.
@DataClassName('UserPreferenceData')
class UserPreferences extends Table {
  IntColumn get id => integer()();
  TextColumn get localeCode => text().withDefault(const Constant('en'))();
  TextColumn get paletteId =>
      text().withDefault(const Constant('madinah_dawn'))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  IntColumn get hijriOffsetDays => integer().withDefault(const Constant(0))();
  TextColumn get quranViewMode =>
      text().withDefault(const Constant('mushaf'))();
  RealColumn get mushafFontScale => real().withDefault(const Constant(1.0))();
  TextColumn get translationEditionId =>
      text().withDefault(const Constant('en_sahih'))();
  BoolColumn get showWordByWord =>
      boolean().withDefault(const Constant(false))();
  TextColumn get selectedQariId =>
      text().withDefault(const Constant('alafasy'))();
  BoolColumn get cloudSyncEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Singleton prayer calculation & per-prayer notification configuration.
@DataClassName('PrayerSettingsData')
class PrayerSettings extends Table {
  IntColumn get id => integer()();
  TextColumn get locationMode => text().withDefault(const Constant('gps'))();
  IntColumn get cityId => integer().nullable()();
  TextColumn get cityDisplayName => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get timezoneId => text().withDefault(const Constant('UTC'))();
  TextColumn get calcMethod => text().withDefault(const Constant('mwl'))();
  TextColumn get asrMethod => text().withDefault(const Constant('standard'))();
  TextColumn get highLatRule =>
      text().withDefault(const Constant('middle_of_the_night'))();
  TextColumn get perPrayerNotifyJson => text().withDefault(
        const Constant(
          '{"fajr":{"mode":"full_azan","preMin":10},"dhuhr":{"mode":"short_alert","preMin":0},"asr":{"mode":"short_alert","preMin":0},"maghrib":{"mode":"full_azan","preMin":5},"isha":{"mode":"short_alert","preMin":0}}',
        ),
      )();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Strictly private daily prayer log per date and prayer name.
@DataClassName('PrayerLogEntry')
class PrayerLogs extends Table {
  TextColumn get id => text()();
  TextColumn get dateIso => text()();
  TextColumn get prayerName => text()();
  TextColumn get status => text()(); // on_time | late | missed | unlogged
  BoolColumn get autoIncrementedQada =>
      boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
        <Column<Object>>{dateIso, prayerName},
      ];
}

/// Strictly private Qada balance per prayer.
@DataClassName('QadaCounter')
class QadaCounters extends Table {
  TextColumn get prayerName => text()();
  IntColumn get remainingCount => integer().withDefault(const Constant(0))();
  IntColumn get completedTotal => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{prayerName};
}

/// Tracks latest Qur'an position for the Home "Continue reading" card.
@DataClassName('QuranReadingProgressData')
class QuranReadingProgress extends Table {
  IntColumn get id => integer()();
  IntColumn get surahId => integer().withDefault(const Constant(1))();
  IntColumn get ayahNumber => integer().withDefault(const Constant(1))();
  IntColumn get pageNumber => integer().withDefault(const Constant(1))();
  IntColumn get juzNumber => integer().withDefault(const Constant(1))();
  RealColumn get scrollOffset => real().withDefault(const Constant(0.0))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Multi-bookmark support for Mushaf pages and specific Ayahs.
@DataClassName('QuranBookmark')
class QuranBookmarks extends Table {
  TextColumn get id => text()();
  IntColumn get surahId => integer()();
  IntColumn get ayahNumber => integer()();
  IntColumn get pageNumber => integer()();
  TextColumn get label => text().nullable()();
  TextColumn get colorTag => text().withDefault(const Constant('emerald'))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Active & historical Khatam plans.
@DataClassName('KhatamPlan')
class KhatamPlans extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get presetType => text()(); // 30_days | ramadan | custom
  TextColumn get startDateIso => text()();
  TextColumn get targetDateIso => text()();
  IntColumn get startPage => integer().withDefault(const Constant(1))();
  IntColumn get currentPage => integer().withDefault(const Constant(1))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get pacingStrategy =>
      text().withDefault(const Constant('even'))(); // even | catch_up
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Daily Khatam progress checkpoints for dynamic pacing recalculation.
@DataClassName('KhatamDailyLog')
class KhatamDailyLogs extends Table {
  TextColumn get id => text()();
  TextColumn get planId =>
      text().references(KhatamPlans, #id, onDelete: KeyAction.cascade)();
  TextColumn get dateIso => text()();
  IntColumn get pagesRead => integer().withDefault(const Constant(0))();
  IntColumn get endPage => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
        <Column<Object>>{planId, dateIso},
      ];
}

/// Daily tap-to-count progress for Morning/Evening/Post-Salah Adhkar.
@DataClassName('AdhkarDailyProgressData')
class AdhkarDailyProgress extends Table {
  TextColumn get dateIso => text()();
  IntColumn get duaId => integer()();
  IntColumn get currentCount => integer().withDefault(const Constant(0))();
  IntColumn get targetCount => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{dateIso, duaId};
}

/// Customizable Dhikr phrases & presets for Tasbeeh Counter.
@DataClassName('TasbeehPreset')
class TasbeehPresets extends Table {
  TextColumn get id => text()();
  TextColumn get phraseAr => text()();
  TextColumn get transliteration => text()();
  TextColumn get meaningLocalized => text()();
  IntColumn get targetCount => integer().withDefault(const Constant(33))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Historical Tasbeeh session log.
@DataClassName('TasbeehSession')
class TasbeehSessions extends Table {
  TextColumn get id => text()();
  TextColumn get presetId => text()();
  IntColumn get countCompleted => integer()();
  IntColumn get targetCount => integer()();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Saved Hadith bookmarks.
@DataClassName('HadithBookmark')
class HadithBookmarks extends Table {
  IntColumn get hadithId => integer()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{hadithId};
}

/// Private saved Zakat calculation snapshots.
@DataClassName('ZakatSnapshot')
class ZakatSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get label => text()();
  TextColumn get nisabBasis => text()(); // gold | silver
  RealColumn get goldPricePerGram => real()();
  RealColumn get silverPricePerGram => real()();
  TextColumn get currencyCode => text()();
  TextColumn get assetsJson => text()();
  RealColumn get liabilitiesTotal => real()();
  RealColumn get netZakatable => real()();
  RealColumn get zakatDue => real()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Completion tracking for bite-sized Learn cards.
@DataClassName('LearnProgressData')
class LearnProgress extends Table {
  IntColumn get lessonId => integer()();
  IntColumn get lastCardIndex => integer().withDefault(const Constant(0))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{lessonId};
}

/// Local offline audio download manifest.
@DataClassName('DownloadedAudioData')
class DownloadedAudio extends Table {
  TextColumn get qariId => text()();
  IntColumn get surahId => integer()();
  TextColumn get filePath => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get downloadedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{qariId, surahId};
}

/// Offline-first sync outbox drained only when optional Cloud Sync is enabled.
@DataClassName('SyncOutboxItem')
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get payloadJson => text()();
  TextColumn get op => text()(); // upsert | delete
  IntColumn get queuedAt => integer()();
}
