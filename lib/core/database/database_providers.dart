import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/preferences_provider.dart';
import 'content_db/content_database.dart';
import 'content_db/content_tables.dart' show Surah;
import 'user_db/user_database.dart';

/// Singleton provider for the strictly private local [UserDatabase].
final userDatabaseProvider = Provider<UserDatabase>((Ref ref) {
  final db = UserDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

/// Singleton provider for the bundled read-only [ContentDatabase].
final contentDatabaseProvider = Provider<ContentDatabase>((Ref ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  final db = ContentDatabase.fromBundledAsset(prefs);
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

/// Reactive total private Qada count across the 5 daily prayers.
final totalQadaRemainingProvider = StreamProvider<int>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchTotalQadaRemaining();
});

/// Reactive last-read Qur'an position for the Home "Continue reading" card.
final readingProgressProvider =
    StreamProvider<QuranReadingProgressData?>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchReadingProgress();
});

/// Cached list of all 114 Surahs from the offline content DB.
final surahsListProvider = FutureProvider<List<Surah>>((Ref ref) {
  return ref.watch(contentDatabaseProvider).contentDao.getAllSurahs();
});
