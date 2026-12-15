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
  ContentDatabase._(super.executor);

  /// Constructor accepting a custom [QueryExecutor] (used for in-memory unit tests).
  factory ContentDatabase.forTesting(QueryExecutor executor) {
    return ContentDatabase._(executor);
  }

  /// Opens the bundled read-only SQLite database, copying/updating it from
  /// Flutter assets into [getApplicationSupportDirectory] when version changes.
  factory ContentDatabase.fromBundledAsset(SharedPreferences prefs) {
    return ContentDatabase._(
      LazyDatabase(() async {
        final supportDir = await getApplicationSupportDirectory();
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

        return NativeDatabase(
          dbFile,
          setup: (rawDb) {
            rawDb.execute('PRAGMA query_only = ON;');
          },
        );
      }),
    );
  }

  @override
  int get schemaVersion => 1;
}
