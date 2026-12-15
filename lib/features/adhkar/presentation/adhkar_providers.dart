import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/content_db/content_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../prayer/data/prayer_calculation_service.dart';
import '../domain/adhkar_hadith_models.dart';

final duaCategoriesProvider = FutureProvider<List<DuaCategory>>((Ref ref) {
  return ref.watch(contentDatabaseProvider).contentDao.getAllDuaCategories();
});

typedef CategoryDuasQuery = ({int categoryId, String langCode});

final categoryDuasProvider = FutureProvider.autoDispose
    .family<List<LocalizedDuaItem>, CategoryDuasQuery>(
        (Ref ref, CategoryDuasQuery query) {
  return ref.watch(contentDatabaseProvider).contentDao.getDuasForCategory(
        query.categoryId,
        langCode: query.langCode,
      );
});

typedef MoodDuasQuery = ({String? moodKey, String langCode});

final moodDuasProvider = FutureProvider.autoDispose
    .family<List<LocalizedDuaItem>, MoodDuasQuery>(
        (Ref ref, MoodDuasQuery query) {
  return ref.watch(contentDatabaseProvider).contentDao.getDuasByType(
        'mood',
        langCode: query.langCode,
        moodKey: query.moodKey,
      );
});

final dailyDuasProvider = FutureProvider.autoDispose
    .family<List<LocalizedDuaItem>, String>((Ref ref, String langCode) {
  return ref
      .watch(contentDatabaseProvider)
      .contentDao
      .getDuasByType('daily', langCode: langCode);
});

final todayAdhkarProgressProvider =
    StreamProvider<Map<int, AdhkarDailyProgressData>>((Ref ref) {
  final todayIso = PrayerCalculationService.formatDateIso(DateTime.now());
  return ref
      .watch(userDatabaseProvider)
      .userDao
      .watchAdhkarProgressForDate(todayIso);
});

final tasbeehPresetsProvider = StreamProvider<List<TasbeehPreset>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchTasbeehPresets();
});

final tasbeehSessionsProvider = StreamProvider<List<TasbeehSession>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchTasbeehSessions();
});

final hadithBookmarkIdsProvider = StreamProvider<Set<int>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchHadithBookmarkIds();
});
