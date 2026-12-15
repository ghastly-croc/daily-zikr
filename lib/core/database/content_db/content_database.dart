import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/app_constants.dart';
import 'content_dao.dart';
import 'content_tables.dart';

part 'content_database.g.dart';

/// Bundled read-only Drift database holding Qur'an, Adhkar, Hadith, Learn, and Cities.
@DriftDatabase(
  tables: <Type>[
    SchemaMeta,
    Surahs,
    Ayahs,
    MushafLines,
    QuranWords,
    WordMeanings,
    QuranTranslations,
    Qaris,
    AyahTimings,
    DuaCategories,
    Duas,
    DuaTranslations,
    Hadiths,
    HadithTranslations,
    LearnLessons,
    WorldCities,
  ],
  daos: <Type>[ContentDao],
)
class ContentDatabase extends _$ContentDatabase {
  ContentDatabase._(
    super.executor, {
    required bool isPrepopulatedReadOnly,
  }) : _isPrepopulatedReadOnly = isPrepopulatedReadOnly;

  final bool _isPrepopulatedReadOnly;

  /// Constructor accepting a custom [QueryExecutor] (used for in-memory unit tests).
  factory ContentDatabase.forTesting(QueryExecutor executor) {
    return ContentDatabase._(executor, isPrepopulatedReadOnly: false);
  }

  /// Opens an already-populated SQLite [dbFile] using the exact same read-only
  /// [MigrationStrategy] as [ContentDatabase.fromBundledAsset].
  factory ContentDatabase.forBundledFile(File dbFile) {
    return ContentDatabase._(
      NativeDatabase(dbFile),
      isPrepopulatedReadOnly: true,
    );
  }

  /// Opens the bundled read-only SQLite database, copying/updating it from
  /// Flutter assets into [getApplicationSupportDirectory] when version changes.
  factory ContentDatabase.fromBundledAsset(SharedPreferences prefs) {
    return ContentDatabase._(
      LazyDatabase(() async {
        final supportDir = await getApplicationSupportDirectory();
        await supportDir.create(recursive: true);
        final dbPath = p.join(supportDir.path, AppConstants.contentDbFileName);
        final dbFile = File(dbPath);
        final installedVersion =
            prefs.getInt(AppConstants.prefContentDbVersion) ?? 0;

        if (!await dbFile.exists() ||
            installedVersion < AppConstants.contentDbVersion) {
          final byteData =
              await rootBundle.load(AppConstants.contentDbAssetPath);
          final bytes = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          final tmpFile = File('$dbPath.tmp');
          await tmpFile.writeAsBytes(bytes, flush: true);
          if (await dbFile.exists()) {
            await dbFile.delete();
          }
          await tmpFile.rename(dbPath);
          await prefs.setInt(
            AppConstants.prefContentDbVersion,
            AppConstants.contentDbVersion,
          );
        }

        // Open read-write through MigrationStrategy so Drift can verify
        // schemaVersion without hitting SQLite code 8, then lock read-only in
        // beforeOpen.
        return NativeDatabase(dbFile);
      }),
      isPrepopulatedReadOnly: true,
    );
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          if (!_isPrepopulatedReadOnly) {
            await m.createAll();
          }
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Pre-populated corpus upgrades replace the file via contentDbVersion.
        },
        beforeOpen: (OpeningDetails details) async {
          if (_isPrepopulatedReadOnly) {
            await customStatement('PRAGMA query_only = ON;');
          }
        },
      );
}
