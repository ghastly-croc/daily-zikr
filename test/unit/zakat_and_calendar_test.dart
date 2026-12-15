import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/services/widget_bridge/prayer_widget_bridge.dart';
import 'package:daily_zikr/features/calendar/domain/hijri_calendar_service.dart';
import 'package:daily_zikr/features/learn/domain/learn_models.dart';
import 'package:daily_zikr/features/prayer/domain/prayer_models.dart';
import 'package:daily_zikr/features/zakat/domain/zakat_calculator_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  group('ZakatCalculatorService', () {
    test('calculates 2.5% Zakat accurately when above silver Nisab', () {
      final result = ZakatCalculatorService.calculate(
        const ZakatInput(
          currencyCode: 'USD',
          nisabBasis: NisabBasis.silver,
          goldPricePerGram: 85.0,
          silverPricePerGram: 1.0, // Silver Nisab = 612.36
          cashAmount: 5000.0,
          goldGrams: 10.0, // 850.0
          investmentsAmount: 4150.0,
          liabilitiesAmount: 1000.0,
        ),
      );

      expect(result.totalAssets, closeTo(10000.0, 0.01));
      expect(result.netZakatableWealth, closeTo(9000.0, 0.01));
      expect(result.nisabThreshold, closeTo(612.36, 0.01));
      expect(result.isAboveNisab, isTrue);
      expect(result.zakatDue, closeTo(225.0, 0.01));
    });

    test('returns 0 due when below Gold Nisab', () {
      final result = ZakatCalculatorService.calculate(
        const ZakatInput(
          currencyCode: 'USD',
          nisabBasis: NisabBasis.gold,
          goldPricePerGram: 100.0, // Gold Nisab = 8748.0
          silverPricePerGram: 1.0,
          cashAmount: 4000.0,
        ),
      );

      expect(result.isAboveNisab, isFalse);
      expect(result.zakatDue, 0.0);
    });
  });

  group('HijriCalendarService', () {
    test('applies clamped ±2 day offset and flags Islamic occasions', () {
      final base = HijriCalendarService.adjustedHijri(
        DateTime(2026, 12, 15),
        offsetDays: 0,
      );
      final plusTwo = HijriCalendarService.adjustedHijri(
        DateTime(2026, 12, 15),
        offsetDays: 5, // clamps to +2
      );
      expect(plusTwo.hDay == base.hDay + 2 || plusTwo.hMonth != base.hMonth, isTrue);

      expect(HijriCalendarService.eventForHijri(9, 1), IslamicEventType.ramadan1);
      expect(HijriCalendarService.eventForHijri(10, 1), IslamicEventType.eidAlFitr);
      expect(HijriCalendarService.eventForHijri(12, 10), IslamicEventType.eidAlAdha);
      expect(HijriCalendarService.eventForHijri(3, 14), IslamicEventType.whiteDays);

      final monthDays = HijriCalendarService.buildGregorianMonthDays(
        year: 2026,
        month: 12,
      );
      expect(monthDays.length, 31);
    });
  });

  group('PrayerWidgetBridge & Learn JSON parsing', () {
    test('builds complete home widget payload for Makkah', () {
      const settings = PrayerSettingsData(
        id: 1,
        locationMode: 'manual',
        cityId: 1,
        cityDisplayName: 'Makkah, SA',
        latitude: 21.4225,
        longitude: 39.8262,
        timezoneId: 'Asia/Riyadh',
        calcMethod: 'umm_al_qura',
        asrMethod: 'standard',
        highLatRule: 'middle_of_the_night',
        perPrayerNotifyJson: '{}',
        updatedAt: 0,
      );

      final payload = PrayerWidgetBridge.buildWidgetPayload(
        settings: settings,
        now: DateTime(2026, 12, 15, 10, 0),
        localeCode: 'en',
        hijriOffsetDays: 0,
        prayerLabelBuilder: (PrayerId p) => p.storageKey,
      );

      expect(payload['dz_city_name'], 'Makkah, SA');
      expect(payload['dz_next_prayer_name'], isNotEmpty);
      expect(int.tryParse(payload['dz_next_prayer_epoch_ms'] ?? ''), isNotNull);
      expect(payload['dz_fajr_time'], isNotEmpty);
      expect(payload['dz_isha_time'], isNotEmpty);
    });

    test('parses localized Learn cards with English fallback', () {
      const jsonStr =
          '{"en":[{"title":"Step 1","body":"Make intention"}],"ar":[{"title":"النية","body":"استحضر النية"}]}';
      final arCards = parseLearnCards(jsonStr, 'ar');
      final trFallback = parseLearnCards(jsonStr, 'tr');

      expect(arCards.single.title, 'النية');
      expect(trFallback.single.title, 'Step 1');
    });
  });

  group('UserDatabase Zakat & Learn persistence', () {
    test('saves Zakat snapshots and Learn lesson progress', () async {
      final db = UserDatabase(NativeDatabase.memory());
      addTearDown(() async => db.close());

      await db.userDao.saveZakatSnapshot(
        label: 'Annual Zakat',
        nisabBasis: 'silver',
        goldPricePerGram: 85,
        silverPricePerGram: 1.05,
        currencyCode: 'USD',
        assetsJson: '{"cash":10000}',
        liabilitiesTotal: 0,
        netZakatable: 10000,
        zakatDue: 250,
      );
      final snaps = await db.userDao.watchZakatSnapshots().first;
      expect(snaps.length, 1);
      expect(snaps.first.zakatDue, 250);

      await db.userDao.saveLearnProgress(
        lessonId: 1,
        lastCardIndex: 3,
        completed: true,
      );
      final map = await db.userDao.watchLearnProgressMap().first;
      expect(map[1]?.completed, isTrue);
    });
  });
}
