import 'dart:async';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/content_db/content_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core/services/audio/quran_audio_handler.dart';
import '../../../core/services/audio/quran_download_service.dart';
import '../../khatam/domain/khatam_pacing_service.dart';
import '../domain/quran_models.dart';

/// Watches singleton [UserPreferenceData] for reader mode, font scale, Qari, etc.
final userPreferencesProvider = StreamProvider<UserPreferenceData?>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchPreferences();
});

final quranAudioControllerProvider = Provider<QuranAudioController>((Ref ref) {
  final controller = QuranAudioController();
  ref.onDispose(() => unawaited(controller.dispose()));
  return controller;
});

final quranPlaybackProvider = StreamProvider<QuranPlaybackSnapshot>((Ref ref) {
  final controller = ref.watch(quranAudioControllerProvider);
  return (() async* {
    yield controller.current;
    yield* controller.snapshotStream;
  })();
});

final quranDownloadServiceProvider = Provider<QuranDownloadService>((Ref ref) {
  final userDao = ref.watch(userDatabaseProvider).userDao;
  return QuranDownloadService(userDao);
});

/// Tracks in-flight download progress (`0.0..1.0`) keyed by `qariId_surahId`.
class SurahDownloadProgressNotifier extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => const <String, double>{};

  Future<void> downloadSurah({
    required Qari qari,
    required Surah surah,
  }) async {
    final key = QuranDownloadService.taskKey(qari.id, surah.id);
    if (state.containsKey(key)) return;

    state = <String, double>{...state, key: 0.0};
    try {
      await ref.read(quranDownloadServiceProvider).downloadSurah(
            qari: qari,
            surah: surah,
            onProgress: (double progress) {
              if (!ref.mounted) return;
              state = <String, double>{...state, key: progress};
            },
          );
    } finally {
      if (ref.mounted) {
        final copy = Map<String, double>.from(state)..remove(key);
        state = copy;
      }
    }
  }
}

final surahDownloadProgressProvider =
    NotifierProvider<SurahDownloadProgressNotifier, Map<String, double>>(
  SurahDownloadProgressNotifier.new,
);

final qarisListProvider = FutureProvider<List<Qari>>((Ref ref) {
  return ref.watch(contentDatabaseProvider).contentDao.getAllQaris();
});

final juzIndexProvider = FutureProvider<List<JuzSummary>>((Ref ref) {
  return ref.watch(contentDatabaseProvider).contentDao.getJuzIndex();
});

final quranBookmarksProvider = StreamProvider<List<QuranBookmark>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchQuranBookmarks();
});

final activeKhatamPlanProvider = StreamProvider<KhatamPlan?>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchActiveKhatamPlan();
});

final downloadedSurahsForSelectedQariProvider =
    StreamProvider<Set<int>>((Ref ref) {
  final prefs = ref.watch(userPreferencesProvider).asData?.value;
  final qariId = prefs?.selectedQariId ?? 'alafasy';
  return ref
      .watch(userDatabaseProvider)
      .userDao
      .watchDownloadedAudioForQari(qariId)
      .map(
        (List<DownloadedAudioData> rows) =>
            rows.map((DownloadedAudioData r) => r.surahId).toSet(),
      );
});

typedef MushafPageQuery = ({int page, String editionId, String wordLang});

final mushafPageProvider = FutureProvider.autoDispose
    .family<MushafPageBundle, MushafPageQuery>(
        (Ref ref, MushafPageQuery query) {
  return ref.watch(contentDatabaseProvider).contentDao.getMushafPageBundle(
        query.page,
        editionId: query.editionId,
        wordLangCode: query.wordLang,
      );
});

typedef SurahVersesQuery = ({int surahId, String editionId, String wordLang});

final surahVersesProvider = FutureProvider.autoDispose
    .family<SurahVersesBundle?, SurahVersesQuery>(
        (Ref ref, SurahVersesQuery query) {
  return ref.watch(contentDatabaseProvider).contentDao.getSurahVersesBundle(
        query.surahId,
        editionId: query.editionId,
        wordLangCode: query.wordLang,
      );
});

/// Coordinates reader preferences, bookmarks, playback, and Khatam actions.
class QuranController extends Notifier<void> {
  @override
  void build() {}

  Future<void> setViewMode(QuranViewMode mode) {
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(quranViewMode: Value<String>(mode.storageKey)),
        );
  }

  Future<void> setTranslationEdition(String editionId) {
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(
            translationEditionId: Value<String>(editionId),
          ),
        );
  }

  Future<void> setFontScale(double scale) {
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(
            mushafFontScale: Value<double>(scale.clamp(0.8, 1.5)),
          ),
        );
  }

  Future<void> toggleWordByWord(bool next) {
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(showWordByWord: Value<bool>(next)),
        );
  }

  Future<void> setSelectedQari(String qariId) {
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(selectedQariId: Value<String>(qariId)),
        );
  }

  Future<void> saveReadingPosition({
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    required int juzNumber,
  }) {
    return ref.read(userDatabaseProvider).userDao.saveReadingProgress(
          surahId: surahId,
          ayahNumber: ayahNumber,
          pageNumber: pageNumber,
          juzNumber: juzNumber,
        );
  }

  Future<bool> toggleBookmark({
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    String? label,
  }) {
    return ref.read(userDatabaseProvider).userDao.toggleAyahBookmark(
          surahId: surahId,
          ayahNumber: ayahNumber,
          pageNumber: pageNumber,
          label: label,
        );
  }

  Future<void> playSurah({
    required int surahId,
    int startAtAyah = 1,
  }) async {
    final userDao = ref.read(userDatabaseProvider).userDao;
    final contentDao = ref.read(contentDatabaseProvider).contentDao;

    final prefs = await userDao.getOrCreatePreferences();
    if (!ref.mounted) return;
    final qaris = await contentDao.getAllQaris();
    if (!ref.mounted || qaris.isEmpty) return;

    final qari = qaris.firstWhere(
      (Qari q) => q.id == prefs.selectedQariId,
      orElse: () => qaris.first,
    );
    final surah = await contentDao.getSurahById(surahId);
    if (!ref.mounted || surah == null) return;

    final timings = await contentDao.getTimingsForSurah(
      qariId: qari.id,
      surahId: surah.id,
    );
    if (!ref.mounted) return;

    final downloaded = await userDao.getDownloadedSurahAudio(
      qariId: qari.id,
      surahId: surah.id,
    );
    if (!ref.mounted) return;

    await ref.read(quranAudioControllerProvider).playSurah(
          qari: qari,
          surah: surah,
          timings: timings,
          localFilePath: downloaded?.filePath,
          startAtAyah: startAtAyah,
        );
  }

  Future<void> createKhatamPlan({
    required KhatamPreset preset,
    required String title,
    required DateTime startDate,
    required DateTime targetDate,
  }) async {
    await ref.read(userDatabaseProvider).userDao.createKhatamPlan(
          title: title,
          presetType: preset.storageKey,
          startDateIso: KhatamPacingService.formatIso(startDate),
          targetDateIso: KhatamPacingService.formatIso(targetDate),
        );
  }

  Future<void> updateKhatamPages({
    required String planId,
    required int completedPages,
  }) async {
    await ref.read(userDatabaseProvider).userDao.updateKhatamProgress(
          planId: planId,
          dateIso: KhatamPacingService.formatIso(DateTime.now()),
          completedPages: completedPages,
        );
  }
}

final quranControllerProvider =
    NotifierProvider<QuranController, void>(QuranController.new);
