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

  group('UserDatabase (Local-first private storage)', () {
    test('seeds baseline preferences, 5 Qada counters, and 4 Tasbeeh presets',
        () async {
      final prefs = await db.userDao.getOrCreatePreferences();
      expect(prefs.localeCode, 'en');
      expect(prefs.paletteId, 'madinah_dawn');
      expect(prefs.onboardingCompleted, isFalse);

      final qadaRows = await db.userDao.watchQadaCounters().first;
      expect(qadaRows.length, 5);
      expect(
        qadaRows.every((QadaCounter c) => c.remainingCount == 0),
        isTrue,
      );

      final progress = await db.userDao.watchReadingProgress().first;
      expect(progress, isNotNull);
      expect(progress!.surahId, 1);
      expect(progress.pageNumber, 1);

      final presets = await db.select(db.tasbeehPresets).get();
      expect(presets.length, 4);
    });

    test('logPrayerStatusAtomic increments and reverses Qada idempotently',
        () async {
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'fajr',
        newStatus: 'missed',
      );
      expect(await db.userDao.watchTotalQadaRemaining().first, 1);

      // Re-saving missed must not double-increment.
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'fajr',
        newStatus: 'missed',
      );
      expect(await db.userDao.watchTotalQadaRemaining().first, 1);

      // Changing back to on_time reverses the auto-increment cleanly.
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'fajr',
        newStatus: 'on_time',
      );
      expect(await db.userDao.watchTotalQadaRemaining().first, 0);
    });

    test('resetAllPrivateData clears logs and restores clean defaults',
        () async {
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'isha',
        newStatus: 'missed',
      );
      expect(await db.userDao.watchTotalQadaRemaining().first, 1);

      await db.userDao.resetAllPrivateData();

      expect(await db.userDao.watchTotalQadaRemaining().first, 0);
      final logs = await db.select(db.prayerLogs).get();
      expect(logs, isEmpty);
    });
  });
}
