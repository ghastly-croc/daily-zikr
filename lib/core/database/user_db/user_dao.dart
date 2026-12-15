import 'dart:convert';
import 'package:drift/drift.dart';
import 'user_database.dart';
import 'user_tables.dart';

part 'user_dao.g.dart';

/// Data Access Object for private local-first user worship tables.
@DriftAccessor(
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
)
class UserDao extends DatabaseAccessor<UserDatabase> with _$UserDaoMixin {
  UserDao(super.attachedDatabase);

  static const int _singletonId = 1;
  static const List<String> canonicalPrayers = <String>[
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  // ---------------------------------------------------------------------------
  // Preferences & Onboarding
  // ---------------------------------------------------------------------------

  Stream<UserPreferenceData?> watchPreferences() {
    return (select(userPreferences)
          ..where((UserPreferences t) => t.id.equals(_singletonId)))
        .watchSingleOrNull();
  }

  Future<UserPreferenceData> getOrCreatePreferences() async {
    final existing = await (select(userPreferences)
          ..where((UserPreferences t) => t.id.equals(_singletonId)))
        .getSingleOrNull();
    if (existing != null) return existing;

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final companion = UserPreferencesCompanion.insert(
      id: const Value<int>(_singletonId),
      updatedAt: now,
    );
    await into(userPreferences).insertOnConflictUpdate(companion);
    return (select(userPreferences)
          ..where((UserPreferences t) => t.id.equals(_singletonId)))
        .getSingle();
  }

  Future<void> updatePreferences(UserPreferencesCompanion patch) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (update(userPreferences)
          ..where((UserPreferences t) => t.id.equals(_singletonId)))
        .write(patch.copyWith(updatedAt: Value<int>(now)));
  }

  // ---------------------------------------------------------------------------
  // Reading Progress (Home "Continue where you left off")
  // ---------------------------------------------------------------------------

  Stream<QuranReadingProgressData?> watchReadingProgress() {
    return (select(quranReadingProgress)
          ..where((QuranReadingProgress t) => t.id.equals(_singletonId)))
        .watchSingleOrNull();
  }

  Future<void> saveReadingProgress({
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    required int juzNumber,
    double scrollOffset = 0,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await into(quranReadingProgress).insertOnConflictUpdate(
      QuranReadingProgressCompanion(
        id: const Value<int>(_singletonId),
        surahId: Value<int>(surahId),
        ayahNumber: Value<int>(ayahNumber),
        pageNumber: Value<int>(pageNumber),
        juzNumber: Value<int>(juzNumber),
        scrollOffset: Value<double>(scrollOffset),
        updatedAt: Value<int>(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bookmarks
  // ---------------------------------------------------------------------------

  Stream<List<QuranBookmark>> watchQuranBookmarks() {
    return (select(quranBookmarks)
          ..where((QuranBookmarks t) => t.isDeleted.equals(false))
          ..orderBy(<OrderingTerm Function(QuranBookmarks)>[
            (QuranBookmarks t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// Toggles bookmark for ([surahId], [ayahNumber]); returns true if added.
  Future<bool> toggleAyahBookmark({
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    String? label,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = 'bm_${surahId}_$ayahNumber';
    final existing = await (select(quranBookmarks)
          ..where((QuranBookmarks t) => t.id.equals(id)))
        .getSingleOrNull();

    if (existing != null && !existing.isDeleted) {
      await (update(quranBookmarks)
            ..where((QuranBookmarks t) => t.id.equals(id)))
          .write(
        QuranBookmarksCompanion(
          isDeleted: const Value<bool>(true),
          updatedAt: Value<int>(now),
        ),
      );
      return false;
    }

    await into(quranBookmarks).insertOnConflictUpdate(
      QuranBookmarksCompanion(
        id: Value<String>(id),
        surahId: Value<int>(surahId),
        ayahNumber: Value<int>(ayahNumber),
        pageNumber: Value<int>(pageNumber),
        label: Value<String?>(label),
        colorTag: const Value<String>('emerald'),
        createdAt: Value<int>(existing?.createdAt ?? now),
        updatedAt: Value<int>(now),
        isDeleted: const Value<bool>(false),
      ),
    );
    return true;
  }

  Future<void> deleteBookmark(String id) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (update(quranBookmarks)..where((QuranBookmarks t) => t.id.equals(id)))
        .write(
      QuranBookmarksCompanion(
        isDeleted: const Value<bool>(true),
        updatedAt: Value<int>(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dynamic Khatam Planner
  // ---------------------------------------------------------------------------

  Stream<KhatamPlan?> watchActiveKhatamPlan() {
    return (select(khatamPlans)
          ..where(
            (KhatamPlans t) =>
                t.isActive.equals(true) & t.isDeleted.equals(false),
          )
          ..orderBy(<OrderingTerm Function(KhatamPlans)>[
            (KhatamPlans t) => OrderingTerm.desc(t.updatedAt),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  Stream<List<KhatamDailyLog>> watchKhatamDailyLogs(String planId) {
    return (select(khatamDailyLogs)
          ..where((KhatamDailyLogs t) => t.planId.equals(planId))
          ..orderBy(<OrderingTerm Function(KhatamDailyLogs)>[
            (KhatamDailyLogs t) => OrderingTerm.desc(t.dateIso),
          ]))
        .watch();
  }

  Future<String> createKhatamPlan({
    required String title,
    required String presetType,
    required String startDateIso,
    required String targetDateIso,
    int initialCompletedPages = 0,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final planId = 'khatam_$now';

    await transaction(() async {
      await (update(khatamPlans)..where((KhatamPlans t) => t.isActive.equals(true)))
          .write(
        KhatamPlansCompanion(
          isActive: const Value<bool>(false),
          updatedAt: Value<int>(now),
        ),
      );

      await into(khatamPlans).insert(
        KhatamPlansCompanion(
          id: Value<String>(planId),
          title: Value<String>(title),
          presetType: Value<String>(presetType),
          startDateIso: Value<String>(startDateIso),
          targetDateIso: Value<String>(targetDateIso),
          startPage: const Value<int>(1),
          currentPage: Value<int>(initialCompletedPages.clamp(0, 604)),
          isActive: const Value<bool>(true),
          pacingStrategy: const Value<String>('even'),
          updatedAt: Value<int>(now),
          isDeleted: const Value<bool>(false),
        ),
      );
    });
    return planId;
  }

  Future<void> updateKhatamProgress({
    required String planId,
    required String dateIso,
    required int completedPages,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final clamped = completedPages.clamp(0, 604);

    await transaction(() async {
      final plan = await (select(khatamPlans)
            ..where((KhatamPlans t) => t.id.equals(planId)))
          .getSingleOrNull();
      if (plan == null) return;

      final existingLog = await (select(khatamDailyLogs)
            ..where(
              (KhatamDailyLogs t) =>
                  t.planId.equals(planId) & t.dateIso.equals(dateIso),
            ))
          .getSingleOrNull();

      final delta = clamped - plan.currentPage;
      final prevToday = existingLog?.pagesRead ?? 0;
      final nextToday = (prevToday + delta).clamp(0, 604);

      await (update(khatamPlans)..where((KhatamPlans t) => t.id.equals(planId)))
          .write(
        KhatamPlansCompanion(
          currentPage: Value<int>(clamped),
          updatedAt: Value<int>(now),
        ),
      );

      await into(khatamDailyLogs).insertOnConflictUpdate(
        KhatamDailyLogsCompanion(
          id: Value<String>(existingLog?.id ?? '${planId}_$dateIso'),
          planId: Value<String>(planId),
          dateIso: Value<String>(dateIso),
          pagesRead: Value<int>(nextToday),
          endPage: Value<int>(clamped),
          updatedAt: Value<int>(now),
        ),
      );
    });
  }

  Future<void> deactivateKhatamPlan(String planId) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (update(khatamPlans)..where((KhatamPlans t) => t.id.equals(planId)))
        .write(
      KhatamPlansCompanion(
        isActive: const Value<bool>(false),
        updatedAt: Value<int>(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Offline Downloaded Qur'an Audio Manifest
  // ---------------------------------------------------------------------------

  Stream<List<DownloadedAudioData>> watchDownloadedAudioForQari(String qariId) {
    return (select(downloadedAudio)
          ..where((DownloadedAudio t) => t.qariId.equals(qariId)))
        .watch();
  }

  Future<DownloadedAudioData?> getDownloadedSurahAudio({
    required String qariId,
    required int surahId,
  }) {
    return (select(downloadedAudio)
          ..where(
            (DownloadedAudio t) =>
                t.qariId.equals(qariId) & t.surahId.equals(surahId),
          ))
        .getSingleOrNull();
  }

  Future<void> saveDownloadedAudio({
    required String qariId,
    required int surahId,
    required String filePath,
    required int sizeBytes,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return into(downloadedAudio).insertOnConflictUpdate(
      DownloadedAudioCompanion(
        qariId: Value<String>(qariId),
        surahId: Value<int>(surahId),
        filePath: Value<String>(filePath),
        sizeBytes: Value<int>(sizeBytes),
        downloadedAt: Value<int>(now),
      ),
    );
  }

  Future<void> deleteDownloadedAudio({
    required String qariId,
    required int surahId,
  }) {
    return (delete(downloadedAudio)
          ..where(
            (DownloadedAudio t) =>
                t.qariId.equals(qariId) & t.surahId.equals(surahId),
          ))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Adhkar Daily Tap-to-Count Progress
  // ---------------------------------------------------------------------------

  Stream<Map<int, AdhkarDailyProgressData>> watchAdhkarProgressForDate(
    String dateIso,
  ) {
    return (select(adhkarDailyProgress)
          ..where((AdhkarDailyProgress t) => t.dateIso.equals(dateIso)))
        .watch()
        .map(
          (List<AdhkarDailyProgressData> rows) =>
              <int, AdhkarDailyProgressData>{
            for (final r in rows) r.duaId: r,
          },
        );
  }

  Future<bool> incrementAdhkarTap({
    required String dateIso,
    required int duaId,
    required int targetCount,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    var justCompleted = false;

    await transaction(() async {
      final existing = await (select(adhkarDailyProgress)
            ..where(
              (AdhkarDailyProgress t) =>
                  t.dateIso.equals(dateIso) & t.duaId.equals(duaId),
            ))
          .getSingleOrNull();

      final current = existing?.currentCount ?? 0;
      final next = current >= targetCount ? targetCount : current + 1;
      final completed = next >= targetCount;
      justCompleted = completed && !(existing?.completed ?? false);

      await into(adhkarDailyProgress).insertOnConflictUpdate(
        AdhkarDailyProgressCompanion(
          dateIso: Value<String>(dateIso),
          duaId: Value<int>(duaId),
          currentCount: Value<int>(next),
          targetCount: Value<int>(targetCount),
          completed: Value<bool>(completed),
          updatedAt: Value<int>(now),
        ),
      );
    });

    return justCompleted;
  }

  Future<void> resetAdhkarTap({
    required String dateIso,
    required int duaId,
    required int targetCount,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return into(adhkarDailyProgress).insertOnConflictUpdate(
      AdhkarDailyProgressCompanion(
        dateIso: Value<String>(dateIso),
        duaId: Value<int>(duaId),
        currentCount: const Value<int>(0),
        targetCount: Value<int>(targetCount),
        completed: const Value<bool>(false),
        updatedAt: Value<int>(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tasbeeh Counter Presets & Session History
  // ---------------------------------------------------------------------------

  Stream<List<TasbeehPreset>> watchTasbeehPresets() {
    return (select(tasbeehPresets)
          ..where((TasbeehPresets t) => t.isDeleted.equals(false))
          ..orderBy(<OrderingTerm Function(TasbeehPresets)>[
            (TasbeehPresets t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .watch();
  }

  Future<String> addCustomTasbeehPreset({
    required String phraseAr,
    required String transliteration,
    required String meaningLocalized,
    required int targetCount,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = 'preset_custom_$now';
    await into(tasbeehPresets).insert(
      TasbeehPresetsCompanion(
        id: Value<String>(id),
        phraseAr: Value<String>(phraseAr.trim()),
        transliteration: Value<String>(transliteration.trim()),
        meaningLocalized: Value<String>(meaningLocalized.trim()),
        targetCount: Value<int>(targetCount.clamp(1, 100000)),
        isDefault: const Value<bool>(false),
        sortOrder: Value<int>(100 + (now % 10000)),
        updatedAt: Value<int>(now),
        isDeleted: const Value<bool>(false),
      ),
    );
    return id;
  }

  Stream<List<TasbeehSession>> watchTasbeehSessions({int limit = 25}) {
    return (select(tasbeehSessions)
          ..where((TasbeehSessions t) => t.isDeleted.equals(false))
          ..orderBy(<OrderingTerm Function(TasbeehSessions)>[
            (TasbeehSessions t) => OrderingTerm.desc(t.endedAt),
          ])
          ..limit(limit))
        .watch();
  }

  Future<void> recordTasbeehSession({
    required String presetId,
    required int countCompleted,
    required int targetCount,
    required int startedAtMs,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return into(tasbeehSessions).insert(
      TasbeehSessionsCompanion(
        id: Value<String>('ts_$now'),
        presetId: Value<String>(presetId),
        countCompleted: Value<int>(countCompleted),
        targetCount: Value<int>(targetCount),
        startedAt: Value<int>(startedAtMs),
        endedAt: Value<int>(now),
        updatedAt: Value<int>(now),
        isDeleted: const Value<bool>(false),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Hadith Bookmarks
  // ---------------------------------------------------------------------------

  Stream<Set<int>> watchHadithBookmarkIds() {
    return (select(hadithBookmarks)
          ..where((HadithBookmarks t) => t.isDeleted.equals(false)))
        .watch()
        .map(
          (List<HadithBookmark> rows) =>
              rows.map((HadithBookmark b) => b.hadithId).toSet(),
        );
  }

  Future<bool> toggleHadithBookmark(int hadithId) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final existing = await (select(hadithBookmarks)
          ..where((HadithBookmarks t) => t.hadithId.equals(hadithId)))
        .getSingleOrNull();

    if (existing != null && !existing.isDeleted) {
      await (update(hadithBookmarks)
            ..where((HadithBookmarks t) => t.hadithId.equals(hadithId)))
          .write(
        HadithBookmarksCompanion(
          isDeleted: const Value<bool>(true),
          updatedAt: Value<int>(now),
        ),
      );
      return false;
    }

    await into(hadithBookmarks).insertOnConflictUpdate(
      HadithBookmarksCompanion(
        hadithId: Value<int>(hadithId),
        createdAt: Value<int>(existing?.createdAt ?? now),
        updatedAt: Value<int>(now),
        isDeleted: const Value<bool>(false),
      ),
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // Private Zakat Snapshots & Learn Lesson Progress
  // ---------------------------------------------------------------------------

  Stream<List<ZakatSnapshot>> watchZakatSnapshots() {
    return (select(zakatSnapshots)
          ..where((ZakatSnapshots t) => t.isDeleted.equals(false))
          ..orderBy(<OrderingTerm Function(ZakatSnapshots)>[
            (ZakatSnapshots t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  Future<String> saveZakatSnapshot({
    required String label,
    required String nisabBasis,
    required double goldPricePerGram,
    required double silverPricePerGram,
    required String currencyCode,
    required String assetsJson,
    required double liabilitiesTotal,
    required double netZakatable,
    required double zakatDue,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = 'zak_$now';
    await into(zakatSnapshots).insert(
      ZakatSnapshotsCompanion(
        id: Value<String>(id),
        label: Value<String>(label),
        nisabBasis: Value<String>(nisabBasis),
        goldPricePerGram: Value<double>(goldPricePerGram),
        silverPricePerGram: Value<double>(silverPricePerGram),
        currencyCode: Value<String>(currencyCode),
        assetsJson: Value<String>(assetsJson),
        liabilitiesTotal: Value<double>(liabilitiesTotal),
        netZakatable: Value<double>(netZakatable),
        zakatDue: Value<double>(zakatDue),
        createdAt: Value<int>(now),
        updatedAt: Value<int>(now),
        isDeleted: const Value<bool>(false),
      ),
    );
    return id;
  }

  Future<void> deleteZakatSnapshot(String id) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (update(zakatSnapshots)..where((ZakatSnapshots t) => t.id.equals(id)))
        .write(
      ZakatSnapshotsCompanion(
        isDeleted: const Value<bool>(true),
        updatedAt: Value<int>(now),
      ),
    );
  }

  Stream<Map<int, LearnProgressData>> watchLearnProgressMap() {
    return select(learnProgress).watch().map(
          (List<LearnProgressData> rows) => <int, LearnProgressData>{
            for (final r in rows) r.lessonId: r,
          },
        );
  }

  Future<void> saveLearnProgress({
    required int lessonId,
    required int lastCardIndex,
    required bool completed,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return into(learnProgress).insertOnConflictUpdate(
      LearnProgressCompanion(
        lessonId: Value<int>(lessonId),
        lastCardIndex: Value<int>(lastCardIndex),
        completed: Value<bool>(completed),
        updatedAt: Value<int>(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Opt-In Cloud Sync Outbox & LWW Remote Reconciliation
  // ---------------------------------------------------------------------------

  Future<void> _enqueueIfSyncEnabled({
    required String entityType,
    required String entityId,
    required Map<String, Object?> payload,
    required int nowMs,
    String op = 'upsert',
  }) async {
    final prefs = await (select(userPreferences)
          ..where((UserPreferences t) => t.id.equals(_singletonId)))
        .getSingleOrNull();
    if (prefs?.cloudSyncEnabled != true) return;

    await into(syncOutbox).insert(
      SyncOutboxCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        payloadJson: jsonEncode(payload),
        op: op,
        queuedAt: nowMs,
      ),
    );
  }

  Future<void> enqueueSyncMutation({
    required String entityType,
    required String entityId,
    required Map<String, Object?> payload,
    String op = 'upsert',
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return into(syncOutbox).insert(
      SyncOutboxCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        payloadJson: jsonEncode(payload),
        op: op,
        queuedAt: now,
      ),
    );
  }

  Future<List<SyncOutboxItem>> readPendingSyncOutbox() {
    return (select(syncOutbox)
          ..orderBy(<OrderingTerm Function(SyncOutbox)>[
            (SyncOutbox t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Stream<int> watchPendingOutboxCount() {
    return select(syncOutbox).watch().map((List<SyncOutboxItem> rows) => rows.length);
  }

  Future<void> deleteOutboxItem(int id) {
    return (delete(syncOutbox)..where((SyncOutbox t) => t.id.equals(id))).go();
  }

  Future<void> applyRemoteQadaCounter({
    required String prayerName,
    required int remainingCount,
    required int completedTotal,
    required int updatedAt,
  }) {
    return into(qadaCounters).insertOnConflictUpdate(
      QadaCountersCompanion(
        prayerName: Value<String>(prayerName),
        remainingCount: Value<int>(remainingCount.clamp(0, 999999)),
        completedTotal: Value<int>(completedTotal.clamp(0, 999999)),
        updatedAt: Value<int>(updatedAt),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Prayer Settings, Logs & Atomic Private Qada Counter
  // ---------------------------------------------------------------------------

  Stream<PrayerSettingsData?> watchPrayerSettings() {
    return (select(prayerSettings)
          ..where((PrayerSettings t) => t.id.equals(_singletonId)))
        .watchSingleOrNull();
  }

  Future<PrayerSettingsData> getOrCreatePrayerSettings() async {
    final existing = await (select(prayerSettings)
          ..where((PrayerSettings t) => t.id.equals(_singletonId)))
        .getSingleOrNull();
    if (existing != null) return existing;

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await into(prayerSettings).insertOnConflictUpdate(
      PrayerSettingsCompanion(
        id: const Value<int>(_singletonId),
        updatedAt: Value<int>(now),
      ),
    );
    return (select(prayerSettings)
          ..where((PrayerSettings t) => t.id.equals(_singletonId)))
        .getSingle();
  }

  Future<void> updatePrayerSettings(PrayerSettingsCompanion patch) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await getOrCreatePrayerSettings();
    await (update(prayerSettings)
          ..where((PrayerSettings t) => t.id.equals(_singletonId)))
        .write(patch.copyWith(updatedAt: Value<int>(now)));
  }

  Stream<List<PrayerLogEntry>> watchPrayerLogsForDate(String dateIso) {
    return (select(prayerLogs)
          ..where(
            (PrayerLogs t) =>
                t.dateIso.equals(dateIso) & t.isDeleted.equals(false),
          ))
        .watch();
  }

  Stream<List<QadaCounter>> watchQadaCounters() {
    return select(qadaCounters).watch();
  }

  Stream<int> watchTotalQadaRemaining() {
    return select(qadaCounters).watch().map(
          (List<QadaCounter> rows) => rows.fold<int>(
            0,
            (int sum, QadaCounter row) => sum + row.remainingCount,
          ),
        );
  }

  /// Manually adjusts a prayer's Qada balance (e.g., recording completed Qada
  /// or adjusting an existing backlog).
  Future<void> adjustQadaCounter({
    required String prayerName,
    int deltaRemaining = 0,
    int deltaCompleted = 0,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await transaction(() async {
      final existing = await (select(qadaCounters)
            ..where((QadaCounters t) => t.prayerName.equals(prayerName)))
          .getSingleOrNull();

      final currentRemaining = existing?.remainingCount ?? 0;
      final currentCompleted = existing?.completedTotal ?? 0;

      final nextRemaining = (currentRemaining + deltaRemaining).clamp(0, 999999);
      final nextCompleted = (currentCompleted + deltaCompleted).clamp(0, 999999);

      await into(qadaCounters).insertOnConflictUpdate(
        QadaCountersCompanion(
          prayerName: Value<String>(prayerName),
          remainingCount: Value<int>(nextRemaining),
          completedTotal: Value<int>(nextCompleted),
          updatedAt: Value<int>(now),
        ),
      );
    });
  }

  /// Logs a prayer's status and atomically updates the prayer's Qada counter.
  ///
  /// Marking a prayer `missed` increments `remainingCount` once and sets
  /// `autoIncrementedQada = true`. Changing a previously `missed` log back to
  /// `on_time`, `late`, or `unlogged` reverses that increment without going
  /// below zero.
  Future<void> logPrayerStatusAtomic({
    required String dateIso,
    required String prayerName,
    required String newStatus,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await transaction(() async {
      final existing = await (select(prayerLogs)
            ..where(
              (PrayerLogs t) =>
                  t.dateIso.equals(dateIso) & t.prayerName.equals(prayerName),
            ))
          .getSingleOrNull();

      final wasAutoIncremented = existing?.autoIncrementedQada ?? false;
      final isNowMissed = newStatus == 'missed';
      var nextAutoFlag = wasAutoIncremented;

      final counter = await (select(qadaCounters)
            ..where((QadaCounters t) => t.prayerName.equals(prayerName)))
          .getSingleOrNull();
      final currentRemaining = counter?.remainingCount ?? 0;

      if (!wasAutoIncremented && isNowMissed) {
        await into(qadaCounters).insertOnConflictUpdate(
          QadaCountersCompanion(
            prayerName: Value<String>(prayerName),
            remainingCount: Value<int>(currentRemaining + 1),
            completedTotal: Value<int>(counter?.completedTotal ?? 0),
            updatedAt: Value<int>(now),
          ),
        );
        nextAutoFlag = true;
      } else if (wasAutoIncremented && !isNowMissed) {
        final decremented = currentRemaining > 0 ? currentRemaining - 1 : 0;
        await into(qadaCounters).insertOnConflictUpdate(
          QadaCountersCompanion(
            prayerName: Value<String>(prayerName),
            remainingCount: Value<int>(decremented),
            completedTotal: Value<int>(counter?.completedTotal ?? 0),
            updatedAt: Value<int>(now),
          ),
        );
        nextAutoFlag = false;
      }

      final rowId = existing?.id ?? '${dateIso}_$prayerName';
      await into(prayerLogs).insertOnConflictUpdate(
        PrayerLogsCompanion(
          id: Value<String>(rowId),
          dateIso: Value<String>(dateIso),
          prayerName: Value<String>(prayerName),
          status: Value<String>(newStatus),
          autoIncrementedQada: Value<bool>(nextAutoFlag),
          updatedAt: Value<int>(now),
          isDeleted: const Value<bool>(false),
        ),
      );

      await _enqueueIfSyncEnabled(
        entityType: 'prayer_logs',
        entityId: rowId,
        payload: <String, Object?>{
          'id': rowId,
          'dateIso': dateIso,
          'prayerName': prayerName,
          'status': newStatus,
          'updatedAt': now,
        },
        nowMs: now,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Private Data Wipe & Re-Seed
  // ---------------------------------------------------------------------------

  Future<void> resetAllPrivateData() async {
    await transaction(() async {
      await delete(syncOutbox).go();
      await delete(downloadedAudio).go();
      await delete(learnProgress).go();
      await delete(zakatSnapshots).go();
      await delete(hadithBookmarks).go();
      await delete(tasbeehSessions).go();
      await delete(tasbeehPresets).go();
      await delete(adhkarDailyProgress).go();
      await delete(khatamDailyLogs).go();
      await delete(khatamPlans).go();
      await delete(quranBookmarks).go();
      await delete(quranReadingProgress).go();
      await delete(prayerLogs).go();
      await delete(qadaCounters).go();
      await delete(prayerSettings).go();
      await delete(userPreferences).go();

      await attachedDatabase.seedBaselineDefaults();
    });
  }
}
