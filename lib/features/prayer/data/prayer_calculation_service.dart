import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../domain/prayer_models.dart';

/// Pure astronomical prayer-time & Qibla calculator backed by `adhan_dart`.
class PrayerCalculationService {
  static bool _tzInitialized = false;

  /// Ensures the `timezone` database is loaded once across isolates/tests.
  static void ensureTimezonesInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }

  /// Resolves a [tz.Location] safely, falling back to UTC if unknown.
  static tz.Location resolveLocation(String timezoneId) {
    ensureTimezonesInitialized();
    try {
      return tz.getLocation(timezoneId);
    } catch (_) {
      return tz.UTC;
    }
  }

  /// Calculates Qibla bearing in degrees clockwise from true North (`0..360`).
  static double calculateQiblaBearing({
    required double latitude,
    required double longitude,
  }) {
    final raw = Qibla.qibla(Coordinates(latitude, longitude));
    final normalized = raw % 360.0;
    return normalized < 0 ? normalized + 360.0 : normalized;
  }

  /// Builds `adhan_dart` [CalculationParameters] for a given method/madhab.
  static CalculationParameters buildParameters({
    required PrayerCalcMethod method,
    required AsrJuristicMethod asrMethod,
    required HighLatRuleOption highLatRule,
  }) {
    final params = switch (method) {
      PrayerCalcMethod.mwl => CalculationMethodParameters.muslimWorldLeague(),
      PrayerCalcMethod.isna => CalculationMethodParameters.northAmerica(),
      PrayerCalcMethod.ummAlQura => CalculationMethodParameters.ummAlQura(),
      PrayerCalcMethod.egyptian => CalculationMethodParameters.egyptian(),
      PrayerCalcMethod.karachi => CalculationMethodParameters.karachi(),
      PrayerCalcMethod.diyanet => CalculationMethodParameters.turkiye(),
      PrayerCalcMethod.jakim => CalculationMethodParameters.singapore(),
      PrayerCalcMethod.dubai => CalculationMethodParameters.dubai(),
      PrayerCalcMethod.tehran => CalculationMethodParameters.tehran(),
      PrayerCalcMethod.moonsighting =>
        CalculationMethodParameters.moonsightingCommittee(),
    };

    params.madhab = asrMethod == AsrJuristicMethod.hanafi
        ? Madhab.hanafi
        : Madhab.shafi;

    params.highLatitudeRule = switch (highLatRule) {
      HighLatRuleOption.middleOfNight => HighLatitudeRule.middleOfTheNight,
      HighLatRuleOption.seventhOfNight => HighLatitudeRule.seventhOfTheNight,
      HighLatRuleOption.twilightAngle => HighLatitudeRule.twilightAngle,
    };

    return params;
  }

  /// Calculates the daily schedule for the calendar date [localDate] in [timezoneId].
  static DailyPrayerSchedule calculateDailySchedule({
    required double latitude,
    required double longitude,
    required String timezoneId,
    required DateTime localDate,
    required PrayerCalcMethod method,
    required AsrJuristicMethod asrMethod,
    required HighLatRuleOption highLatRule,
  }) {
    final location = resolveLocation(timezoneId);
    final tzDate = tz.TZDateTime(
      location,
      localDate.year,
      localDate.month,
      localDate.day,
      12,
    );

    final coords = Coordinates(latitude, longitude);
    final params = buildParameters(
      method: method,
      asrMethod: asrMethod,
      highLatRule: highLatRule,
    );

    final prayerTimes = PrayerTimes(
      coordinates: coords,
      date: tzDate,
      calculationParameters: params,
      precision: true,
    );

    final times = <PrayerId, DateTime>{
      PrayerId.fajr: tz.TZDateTime.from(prayerTimes.fajr, location),
      PrayerId.sunrise: tz.TZDateTime.from(prayerTimes.sunrise, location),
      PrayerId.dhuhr: tz.TZDateTime.from(prayerTimes.dhuhr, location),
      PrayerId.asr: tz.TZDateTime.from(prayerTimes.asr, location),
      PrayerId.maghrib: tz.TZDateTime.from(prayerTimes.maghrib, location),
      PrayerId.isha: tz.TZDateTime.from(prayerTimes.isha, location),
    };

    return DailyPrayerSchedule(
      dateIso: formatDateIso(localDate),
      timezoneId: timezoneId,
      times: times,
      qiblaBearingDegrees: calculateQiblaBearing(
        latitude: latitude,
        longitude: longitude,
      ),
    );
  }

  /// Calculates [days] consecutive daily schedules starting from [startDate].
  static List<DailyPrayerSchedule> calculateMultiDaySchedules({
    required double latitude,
    required double longitude,
    required String timezoneId,
    required DateTime startDate,
    required int days,
    required PrayerCalcMethod method,
    required AsrJuristicMethod asrMethod,
    required HighLatRuleOption highLatRule,
  }) {
    final baseDay = DateTime(startDate.year, startDate.month, startDate.day);
    return List<DailyPrayerSchedule>.generate(days, (int offset) {
      final day = baseDay.add(Duration(days: offset));
      return calculateDailySchedule(
        latitude: latitude,
        longitude: longitude,
        timezoneId: timezoneId,
        localDate: day,
        method: method,
        asrMethod: asrMethod,
        highLatRule: highLatRule,
      );
    });
  }

  /// Resolves the next prayer & countdown, rolling over to tomorrow's Fajr
  /// after today's Isha has passed.
  static ({PrayerId prayer, DateTime time, Duration remaining})
      resolveNextPrayer({
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
    required DateTime now,
  }) {
    final location = resolveLocation(today.timezoneId);
    final zonedNow = tz.TZDateTime.from(now.toUtc(), location);

    final nextToday = today.nextPrayerAfter(zonedNow);
    if (nextToday != null) {
      final target = today.timeFor(nextToday);
      return (
        prayer: nextToday,
        time: target,
        remaining: target.difference(zonedNow),
      );
    }

    final fajrTomorrow = tomorrow.timeFor(PrayerId.fajr);
    return (
      prayer: PrayerId.fajr,
      time: fajrTomorrow,
      remaining: fajrTomorrow.difference(zonedNow),
    );
  }

  static String formatDateIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
