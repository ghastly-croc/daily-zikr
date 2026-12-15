import 'package:daily_zikr/features/prayer/data/prayer_calculation_service.dart';
import 'package:daily_zikr/features/prayer/domain/prayer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrayerCalculationService', () {
    test('calculates strictly ordered daily prayer times for Makkah', () {
      final schedule = PrayerCalculationService.calculateDailySchedule(
        latitude: 21.4225,
        longitude: 39.8262,
        timezoneId: 'Asia/Riyadh',
        localDate: DateTime(2026, 12, 15),
        method: PrayerCalcMethod.ummAlQura,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.middleOfNight,
      );

      final fajr = schedule.timeFor(PrayerId.fajr);
      final sunrise = schedule.timeFor(PrayerId.sunrise);
      final dhuhr = schedule.timeFor(PrayerId.dhuhr);
      final asr = schedule.timeFor(PrayerId.asr);
      final maghrib = schedule.timeFor(PrayerId.maghrib);
      final isha = schedule.timeFor(PrayerId.isha);

      expect(fajr.isBefore(sunrise), isTrue);
      expect(sunrise.isBefore(dhuhr), isTrue);
      expect(dhuhr.isBefore(asr), isTrue);
      expect(asr.isBefore(maghrib), isTrue);
      expect(maghrib.isBefore(isha), isTrue);
    });

    test('Hanafi Asr is strictly later than Standard Shafi Asr', () {
      final standard = PrayerCalculationService.calculateDailySchedule(
        latitude: 24.8607,
        longitude: 67.0011,
        timezoneId: 'Asia/Karachi',
        localDate: DateTime(2026, 6, 15),
        method: PrayerCalcMethod.karachi,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.middleOfNight,
      );
      final hanafi = PrayerCalculationService.calculateDailySchedule(
        latitude: 24.8607,
        longitude: 67.0011,
        timezoneId: 'Asia/Karachi',
        localDate: DateTime(2026, 6, 15),
        method: PrayerCalcMethod.karachi,
        asrMethod: AsrJuristicMethod.hanafi,
        highLatRule: HighLatRuleOption.middleOfNight,
      );

      expect(
        hanafi.timeFor(PrayerId.asr).isAfter(standard.timeFor(PrayerId.asr)),
        isTrue,
      );
    });

    test('supports Diyanet and JAKIM distinct Fajr angles', () {
      final diyanet = PrayerCalculationService.calculateDailySchedule(
        latitude: 41.0082,
        longitude: 28.9784,
        timezoneId: 'Europe/Istanbul',
        localDate: DateTime(2026, 3, 21),
        method: PrayerCalcMethod.diyanet,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.middleOfNight,
      );
      final jakim = PrayerCalculationService.calculateDailySchedule(
        latitude: 3.1390,
        longitude: 101.6869,
        timezoneId: 'Asia/Kuala_Lumpur',
        localDate: DateTime(2026, 3, 21),
        method: PrayerCalcMethod.jakim,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.middleOfNight,
      );

      expect(diyanet.timeFor(PrayerId.fajr).hour, lessThan(7));
      expect(jakim.timeFor(PrayerId.fajr).hour, lessThan(7));
    });

    test('resolveNextPrayer rolls over to tomorrow Fajr after Isha', () {
      final schedules = PrayerCalculationService.calculateMultiDaySchedules(
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneId: 'Europe/London',
        startDate: DateTime(2026, 12, 15),
        days: 2,
        method: PrayerCalcMethod.mwl,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.seventhOfNight,
      );

      final afterIsha = schedules[0].timeFor(PrayerId.isha).add(
            const Duration(minutes: 15),
          );
      final next = PrayerCalculationService.resolveNextPrayer(
        today: schedules[0],
        tomorrow: schedules[1],
        now: afterIsha,
      );

      expect(next.prayer, PrayerId.fajr);
      expect(next.time, schedules[1].timeFor(PrayerId.fajr));
      expect(next.remaining.inHours, greaterThan(4));
    });

    test('calculates accurate Qibla bearings for London and New York', () {
      final londonBearing = PrayerCalculationService.calculateQiblaBearing(
        latitude: 51.5072,
        longitude: -0.1276,
      );
      final nycBearing = PrayerCalculationService.calculateQiblaBearing(
        latitude: 40.7128,
        longitude: -74.0060,
      );

      expect(londonBearing, inInclusiveRange(117.0, 121.0));
      expect(nycBearing, inInclusiveRange(57.0, 60.0));
    });
  });

  group('PrayerNotifyConfig', () {
    test('round-trips per-prayer notification rules cleanly', () {
      final config = PrayerNotifyConfig.defaults().withPrayer(
        PrayerId.asr,
        const PrayerNotifyPreference(
          mode: PrayerNotifyMode.fullAzan,
          preReminderMinutes: 15,
        ),
      );
      final parsed = PrayerNotifyConfig.fromJsonString(config.toJsonString());

      expect(parsed.forPrayer(PrayerId.asr).mode, PrayerNotifyMode.fullAzan);
      expect(parsed.forPrayer(PrayerId.asr).preReminderMinutes, 15);
      expect(parsed.forPrayer(PrayerId.sunrise).mode, PrayerNotifyMode.off);
    });
  });
}
