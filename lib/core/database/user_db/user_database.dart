import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../../constants/app_constants.dart';
import 'user_dao.dart';
import 'user_tables.dart';

part 'user_database.g.dart';

/// Private, local-first Drift database for user worship logs and settings.
@DriftDatabase(
  tables: <Type>[
    UserPreferences,
    PrayerSettings,
    PrayerLogs,
    QadaCounters,
    QuranReadingProgress,
    QuranBookmarks,
    KhatamPlans,
    KhatamDailyLogs,
    AdhkarDailyProgress,
    TasbeehPresets,
    TasbeehSessions,
    HadithBookmarks,
    ZakatSnapshots,
    LearnProgress,
    DownloadedAudio,
    SyncOutbox,
  ],
  daos: <Type>[UserDao],
)
class UserDatabase extends _$UserDatabase {
  UserDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await seedBaselineDefaults();
        },
      );

  /// Seeds singleton preferences, prayer settings, 5 zeroed Qada counters,
  /// starting Qur'an position, and starter Tasbeeh presets.
  Future<void> seedBaselineDefaults() async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await into(userPreferences).insertOnConflictUpdate(
      UserPreferencesCompanion(
        id: const Value<int>(1),
        updatedAt: Value<int>(now),
      ),
    );

    await into(prayerSettings).insertOnConflictUpdate(
      PrayerSettingsCompanion(
        id: const Value<int>(1),
        updatedAt: Value<int>(now),
      ),
    );

    await into(quranReadingProgress).insertOnConflictUpdate(
      QuranReadingProgressCompanion(
        id: const Value<int>(1),
        surahId: const Value<int>(1),
        ayahNumber: const Value<int>(1),
        pageNumber: const Value<int>(1),
        juzNumber: const Value<int>(1),
        updatedAt: Value<int>(now),
      ),
    );

    for (final prayer in UserDao.canonicalPrayers) {
      await into(qadaCounters).insertOnConflictUpdate(
        QadaCountersCompanion(
          prayerName: Value<String>(prayer),
          remainingCount: const Value<int>(0),
          completedTotal: const Value<int>(0),
          updatedAt: Value<int>(now),
        ),
      );
    }

    final defaultPresets = <TasbeehPresetsCompanion>[
      TasbeehPresetsCompanion(
        id: const Value<String>('preset_subhanallah'),
        phraseAr: const Value<String>('سُبْحَانَ اللَّهِ'),
        transliteration: const Value<String>('SubhanAllah'),
        meaningLocalized: const Value<String>('Glory be to Allah'),
        targetCount: const Value<int>(33),
        isDefault: const Value<bool>(true),
        sortOrder: const Value<int>(1),
        updatedAt: Value<int>(now),
      ),
      TasbeehPresetsCompanion(
        id: const Value<String>('preset_alhamdulillah'),
        phraseAr: const Value<String>('الْحَمْدُ لِلَّهِ'),
        transliteration: const Value<String>('Alhamdulillah'),
        meaningLocalized: const Value<String>('All praise is due to Allah'),
        targetCount: const Value<int>(33),
        isDefault: const Value<bool>(true),
        sortOrder: const Value<int>(2),
        updatedAt: Value<int>(now),
      ),
      TasbeehPresetsCompanion(
        id: const Value<String>('preset_allahuakbar'),
        phraseAr: const Value<String>('اللَّهُ أَكْبَرُ'),
        transliteration: const Value<String>('Allahu Akbar'),
        meaningLocalized: const Value<String>('Allah is the Greatest'),
        targetCount: const Value<int>(34),
        isDefault: const Value<bool>(true),
        sortOrder: const Value<int>(3),
        updatedAt: Value<int>(now),
      ),
      TasbeehPresetsCompanion(
        id: const Value<String>('preset_astaghfirullah'),
        phraseAr: const Value<String>('أَسْتَغْفِرُ اللَّهَ'),
        transliteration: const Value<String>('Astaghfirullah'),
        meaningLocalized: const Value<String>('I seek forgiveness from Allah'),
        targetCount: const Value<int>(100),
        isDefault: const Value<bool>(true),
        sortOrder: const Value<int>(4),
        updatedAt: Value<int>(now),
      ),
    ];

    for (final preset in defaultPresets) {
      await into(tasbeehPresets).insertOnConflictUpdate(preset);
    }
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: AppConstants.userDbFileName,
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
