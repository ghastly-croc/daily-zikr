import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../../../features/calendar/domain/hijri_calendar_service.dart';
import '../../../features/prayer/data/prayer_calculation_service.dart';
import '../../../features/prayer/domain/prayer_models.dart';
import '../../database/user_db/user_database.dart';

/// Serializes next-prayer countdown and daily prayer summary to native widgets.
class PrayerWidgetBridge {
  static const String appGroupId = 'group.com.dailyzikr.widgets';
  static const String androidWidgetName = 'PrayerWidgetProvider';
  static const String iOSWidgetName = 'DailyZikrWidget';

  /// Pure payload generator verified in unit tests.
  static Map<String, String> buildWidgetPayload({
    required PrayerSettingsData settings,
    required DateTime now,
    required String localeCode,
    required int hijriOffsetDays,
    required String Function(PrayerId prayer) prayerLabelBuilder,
  }) {
    final lat = settings.latitude;
    final lng = settings.longitude;
    if (lat == null || lng == null) {
      return const <String, String>{};
    }

    final schedules = PrayerCalculationService.calculateMultiDaySchedules(
      latitude: lat,
      longitude: lng,
      timezoneId: settings.timezoneId,
      startDate: now,
      days: 2,
      method: PrayerCalcMethod.fromStorageKey(settings.calcMethod),
      asrMethod: AsrJuristicMethod.fromStorageKey(settings.asrMethod),
      highLatRule: HighLatRuleOption.fromStorageKey(settings.highLatRule),
    );

    final nextInfo = PrayerCalculationService.resolveNextPrayer(
      today: schedules[0],
      tomorrow: schedules[1],
      now: now,
    );

    final fmt = DateFormat.localeExists(localeCode)
        ? DateFormat.jm(localeCode)
        : DateFormat.jm();
    final hijriToday =
        HijriCalendarService.adjustedHijri(now, offsetDays: hijriOffsetDays);

    return <String, String>{
      'dz_city_name': settings.cityDisplayName ?? 'Daily Zikr',
      'dz_hijri_date':
          HijriCalendarService.formatHijriDate(hijriToday, localeCode),
      'dz_next_prayer_name': prayerLabelBuilder(nextInfo.prayer),
      'dz_next_prayer_time': fmt.format(nextInfo.time),
      'dz_next_prayer_epoch_ms':
          nextInfo.time.toUtc().millisecondsSinceEpoch.toString(),
      'dz_fajr_time': fmt.format(schedules[0].timeFor(PrayerId.fajr)),
      'dz_dhuhr_time': fmt.format(schedules[0].timeFor(PrayerId.dhuhr)),
      'dz_asr_time': fmt.format(schedules[0].timeFor(PrayerId.asr)),
      'dz_maghrib_time': fmt.format(schedules[0].timeFor(PrayerId.maghrib)),
      'dz_isha_time': fmt.format(schedules[0].timeFor(PrayerId.isha)),
    };
  }

  /// Saves latest prayer data and triggers Android AppWidget / iOS WidgetKit update.
  static Future<void> syncFromSettings({
    required PrayerSettingsData settings,
    required String localeCode,
    required int hijriOffsetDays,
    required String Function(PrayerId prayer) prayerLabelBuilder,
  }) async {
    if (kIsWeb) return;
    await initializeDateFormatting(localeCode);
    final payload = buildWidgetPayload(
      settings: settings,
      now: DateTime.now(),
      localeCode: localeCode,
      hijriOffsetDays: hijriOffsetDays,
      prayerLabelBuilder: prayerLabelBuilder,
    );
    if (payload.isEmpty) return;

    try {
      if (Platform.isIOS) {
        await HomeWidget.setAppGroupId(appGroupId);
      }
      for (final entry in payload.entries) {
        await HomeWidget.saveWidgetData<String>(entry.key, entry.value);
      }
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {
      // Safe no-op in tests or unsupported desktop hosts.
    }
  }
}
