import 'dart:io';

import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('bundled content SQLite opens read-only without PRAGMA user_version error',
      () async {
    final assetFile = File('assets/databases/daily_zikr_content.sqlite');
    expect(assetFile.existsSync(), isTrue);

    final tempDir = Directory.systemTemp.createTempSync('daily_zikr_content_');
    final copyFile = File(p.join(tempDir.path, 'daily_zikr_content.sqlite'));
    assetFile.copySync(copyFile.path);

    final db = ContentDatabase.forBundledFile(copyFile);
    try {
      final dao = db.contentDao;

      final surahs = await dao.getAllSurahs();
      expect(surahs.length, 114);

      final page1 = await dao.getMushafPageBundle(1, editionId: 'en_sahih');
      expect(page1.ayahs.length, 7);
      expect(page1.lines, isNotEmpty);

      final quranHits = await dao.searchQuranFts('Merciful', langCode: 'en');
      expect(quranHits, isNotEmpty);

      final morning = await dao.getDuasForCategory(1, langCode: 'en');
      final evening = await dao.getDuasForCategory(2, langCode: 'en');
      expect(morning, isNotEmpty);
      expect(evening, isNotEmpty);

      final defaultCities = await dao.searchCitiesFts('');
      expect(defaultCities.length, 20);

      final london = await dao.searchCitiesFts('London');
      expect(london.any((c) => c.nameAscii == 'London'), isTrue);

      final newYork = await dao.searchCitiesFts('New York');
      expect(newYork.any((c) => c.nameAscii == 'New York'), isTrue);

      final istanbul = await dao.searchCitiesFts('İstanbul');
      expect(istanbul.any((c) => c.nameAscii == 'Istanbul'), isTrue);

      final nearest = await dao.findNearestCity(21.4225, 39.8262);
      expect(nearest?.nameAscii, 'Makkah');

      final hadiths = await dao.getHadiths(langCode: 'en');
      expect(hadiths.length, greaterThanOrEqualTo(80));

      final lessons = await dao.getAllLearnLessons();
      expect(lessons.length, 4);

      await expectLater(
        () => db.customStatement('PRAGMA user_version = 1;'),
        throwsException,
      );
    } finally {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
