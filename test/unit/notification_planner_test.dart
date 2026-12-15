import 'package:daily_zikr/core/services/notifications/prayer_notification_service.dart';
import 'package:daily_zikr/features/prayer/data/prayer_calculation_service.dart';
import 'package:daily_zikr/features/prayer/domain/prayer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildRollingNotificationPlan', () {
    test('respects off mode, schedules pre-reminders, and caps at 60 alerts',
        () {
      final schedules = PrayerCalculationService.calculateMultiDaySchedules(
        latitude: 21.4225,
        longitude: 39.8262,
        timezoneId: 'Asia/Riyadh',
        startDate: DateTime(2026, 12, 15),
        days: 8,
        method: PrayerCalcMethod.ummAlQura,
        asrMethod: AsrJuristicMethod.standard,
        highLatRule: HighLatRuleOption.middleOfNight,
      );

      final config = PrayerNotifyConfig.defaults();
      final beforeFajr = schedules.first
          .timeFor(PrayerId.fajr)
          .subtract(const Duration(hours: 1));

      final plan = buildRollingNotificationPlan(
        schedules: schedules,
        config: config,
        now: beforeFajr,
        prayerLabelBuilder: (PrayerId p) => p.storageKey,
        preReminderBodyBuilder: (String p, int m) => '$p in $m',
        azanBodyBuilder: (String p) => 'Time for $p',
      );

      expect(plan.length, lessThanOrEqualTo(60));
      expect(
        plan.any((ScheduledPrayerAlert a) => a.prayer == PrayerId.sunrise),
        isFalse,
      );
      expect(
        plan.any(
          (ScheduledPrayerAlert a) =>
              a.prayer == PrayerId.fajr && a.isPreReminder,
        ),
        isTrue,
      );

      for (var i = 1; i < plan.length; i++) {
        expect(
          plan[i].scheduledAt.isBefore(plan[i - 1].scheduledAt),
          isFalse,
        );
      }
    });
  });
}
