import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:drift/drift.dart' hide isNotNull;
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

  group('Prayer settings, daily logs & manual Qada adjustments', () {
    test('persists and watches prayer settings updates', () async {
      await db.userDao.updatePrayerSettings(
        const PrayerSettingsCompanion(
          locationMode: Value<String>('manual'),
          cityDisplayName: Value<String?>('Istanbul, TR'),
          latitude: Value<double?>(41.0082),
          longitude: Value<double?>(28.9784),
          timezoneId: Value<String>('Europe/Istanbul'),
          calcMethod: Value<String>('diyanet'),
          asrMethod: Value<String>('hanafi'),
        ),
      );

      final settings = await db.userDao.watchPrayerSettings().first;
      expect(settings, isNotNull);
      expect(settings!.cityDisplayName, 'Istanbul, TR');
      expect(settings.calcMethod, 'diyanet');
      expect(settings.asrMethod, 'hanafi');
    });

    test('adjustQadaCounter tracks completed Qada and clamps at zero',
        () async {
      await db.userDao.adjustQadaCounter(
        prayerName: 'dhuhr',
        deltaRemaining: 2,
      );
      await db.userDao.adjustQadaCounter(
        prayerName: 'dhuhr',
        deltaRemaining: -1,
        deltaCompleted: 1,
      );

      var rows = await db.userDao.watchQadaCounters().first;
      var dhuhr = rows.firstWhere((QadaCounter c) => c.prayerName == 'dhuhr');
      expect(dhuhr.remainingCount, 1);
      expect(dhuhr.completedTotal, 1);

      // Decrement past zero clamps safely.
      await db.userDao.adjustQadaCounter(
        prayerName: 'dhuhr',
        deltaRemaining: -5,
        deltaCompleted: 1,
      );
      rows = await db.userDao.watchQadaCounters().first;
      dhuhr = rows.firstWhere((QadaCounter c) => c.prayerName == 'dhuhr');
      expect(dhuhr.remainingCount, 0);
      expect(dhuhr.completedTotal, 2);
    });

    test('watchPrayerLogsForDate streams status updates for a specific date',
        () async {
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'asr',
        newStatus: 'on_time',
      );
      await db.userDao.logPrayerStatusAtomic(
        dateIso: '2026-12-15',
        prayerName: 'maghrib',
        newStatus: 'late',
      );

      final logs =
          await db.userDao.watchPrayerLogsForDate('2026-12-15').first;
      expect(logs.length, 2);
      expect(
        logs.firstWhere((PrayerLogEntry e) => e.prayerName == 'asr').status,
        'on_time',
      );
    });
  });
}
