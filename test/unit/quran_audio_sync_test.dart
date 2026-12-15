import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:daily_zikr/core/services/audio/quran_audio_handler.dart';
import 'package:daily_zikr/features/quran/domain/quran_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuranAudioController.findActiveAyahNumber', () {
    const timings = <AyahTiming>[
      AyahTiming(qariId: 'alafasy', surahId: 1, ayahNumber: 1, startMs: 0, endMs: 5000),
      AyahTiming(qariId: 'alafasy', surahId: 1, ayahNumber: 2, startMs: 5000, endMs: 11200),
      AyahTiming(qariId: 'alafasy', surahId: 1, ayahNumber: 3, startMs: 11200, endMs: 16500),
    ];

    test('binary-searches exact active ayah from playback milliseconds', () {
      expect(QuranAudioController.findActiveAyahNumber(timings, 0), 1);
      expect(QuranAudioController.findActiveAyahNumber(timings, 4999), 1);
      expect(QuranAudioController.findActiveAyahNumber(timings, 5000), 2);
      expect(QuranAudioController.findActiveAyahNumber(timings, 12000), 3);
      expect(QuranAudioController.findActiveAyahNumber(timings, 19000), 3);
      expect(QuranAudioController.findActiveAyahNumber(const <AyahTiming>[], 500), isNull);
    });
  });

  group('QuranTranslationEdition', () {
    test('maps all 6 app locales to offline translation editions', () {
      for (final lang in const <String>['en', 'ar', 'ur', 'tr', 'id', 'fr']) {
        final edition = QuranTranslationEdition.defaultForLocale(lang);
        expect(edition.langCode, lang);
      }
      expect(
        QuranTranslationEdition.byId('fr_hamidullah').langCode,
        'fr',
      );
    });
  });
}
