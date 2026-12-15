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

  group('Adhkar, Tasbeeh & Hadith Bookmarks DB', () {
    test('increments and resets Adhkar tap counts up to target', () async {
      final firstDone = await db.userDao.incrementAdhkarTap(
        dateIso: '2026-12-15',
        duaId: 5,
        targetCount: 2,
      );
      expect(firstDone, isFalse);

      final secondDone = await db.userDao.incrementAdhkarTap(
        dateIso: '2026-12-15',
        duaId: 5,
        targetCount: 2,
      );
      expect(secondDone, isTrue);

      var map = await db.userDao.watchAdhkarProgressForDate('2026-12-15').first;
      expect(map[5]?.currentCount, 2);
      expect(map[5]?.completed, isTrue);

      await db.userDao.resetAdhkarTap(
        dateIso: '2026-12-15',
        duaId: 5,
        targetCount: 2,
      );
      map = await db.userDao.watchAdhkarProgressForDate('2026-12-15').first;
      expect(map[5]?.currentCount, 0);
      expect(map[5]?.completed, isFalse);
    });

    test('adds custom Tasbeeh preset and records session history', () async {
      final presetId = await db.userDao.addCustomTasbeehPreset(
        phraseAr: 'لا حول ولا قوة إلا بالله',
        transliteration: 'La hawla wa la quwwata illa billah',
        meaningLocalized: 'There is no power nor strength except through Allah',
        targetCount: 99,
      );

      final presets = await db.userDao.watchTasbeehPresets().first;
      expect(presets.any((TasbeehPreset p) => p.id == presetId), isTrue);

      await db.userDao.recordTasbeehSession(
        presetId: presetId,
        countCompleted: 33,
        targetCount: 99,
        startedAtMs: DateTime.now().toUtc().millisecondsSinceEpoch - 5000,
      );

      final sessions = await db.userDao.watchTasbeehSessions().first;
      expect(sessions.length, 1);
      expect(sessions.first.countCompleted, 33);
    });

    test('toggles Hadith bookmarks cleanly', () async {
      final added = await db.userDao.toggleHadithBookmark(1);
      expect(added, isTrue);
      expect((await db.userDao.watchHadithBookmarkIds().first).contains(1), isTrue);

      final removed = await db.userDao.toggleHadithBookmark(1);
      expect(removed, isFalse);
      expect((await db.userDao.watchHadithBookmarkIds().first).contains(1), isFalse);
    });
  });
}
