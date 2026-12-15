import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late UserDatabase db;

  setUp(() {
    db = UserDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Qur\'an Bookmarks, Khatam Plans & Offline Audio Manifest', () {
    test('toggles bookmarks on and off cleanly', () async {
      final added = await db.userDao.toggleAyahBookmark(
        surahId: 2,
        ayahNumber: 255,
        pageNumber: 42,
        label: 'Ayat al-Kursi',
      );
      expect(added, isTrue);

      var list = await db.userDao.watchQuranBookmarks().first;
      expect(list.length, 1);
      expect(list.first.label, 'Ayat al-Kursi');

      final removed = await db.userDao.toggleAyahBookmark(
        surahId: 2,
        ayahNumber: 255,
        pageNumber: 42,
      );
      expect(removed, isFalse);

      list = await db.userDao.watchQuranBookmarks().first;
      expect(list, isEmpty);
    });

    test('creates Khatam plan and logs daily progress atomically', () async {
      final planId = await db.userDao.createKhatamPlan(
        title: '30 Days',
        presetType: '30_days',
        startDateIso: '2026-12-01',
        targetDateIso: '2026-12-30',
      );

      await db.userDao.updateKhatamProgress(
        planId: planId,
        dateIso: '2026-12-01',
        completedPages: 25,
      );

      final active = await db.userDao.watchActiveKhatamPlan().first;
      expect(active, isNotNull);
      expect(active!.currentPage, 25);

      final logs = await db.userDao.watchKhatamDailyLogs(planId).first;
      expect(logs.length, 1);
      expect(logs.first.pagesRead, 25);
      expect(logs.first.endPage, 25);
    });

    test('saves and removes offline downloaded Surah audio records', () async {
      await db.userDao.saveDownloadedAudio(
        qariId: 'alafasy',
        surahId: 1,
        filePath: '/tmp/alafasy/1.mp3',
        sizeBytes: 512000,
      );

      final item = await db.userDao.getDownloadedSurahAudio(
        qariId: 'alafasy',
        surahId: 1,
      );
      expect(item, isNotNull);
      expect(item!.sizeBytes, 512000);

      await db.userDao.deleteDownloadedAudio(qariId: 'alafasy', surahId: 1);
      final deleted = await db.userDao.getDownloadedSurahAudio(
        qariId: 'alafasy',
        surahId: 1,
      );
      expect(deleted, isNull);
    });
  });
}
