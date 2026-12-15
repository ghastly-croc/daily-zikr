import 'package:intl/intl.dart';
import '../../../core/l10n/app_localizations.dart';
import '../domain/prayer_models.dart';

String localizedPrayerName(AppLocalizations l10n, PrayerId id) {
  return switch (id) {
    PrayerId.fajr => l10n.prayerFajr,
    PrayerId.sunrise => l10n.prayerSunrise,
    PrayerId.dhuhr => l10n.prayerDhuhr,
    PrayerId.asr => l10n.prayerAsr,
    PrayerId.maghrib => l10n.prayerMaghrib,
    PrayerId.isha => l10n.prayerIsha,
  };
}

String localizedPrayerStatus(AppLocalizations l10n, PrayerLogStatus status) {
  return switch (status) {
    PrayerLogStatus.onTime => l10n.prayerStatusOnTime,
    PrayerLogStatus.late => l10n.prayerStatusLate,
    PrayerLogStatus.missed => l10n.prayerStatusMissed,
    PrayerLogStatus.unlogged => l10n.prayerStatusUnlogged,
  };
}

String localizedCalcMethodName(AppLocalizations l10n, PrayerCalcMethod method) {
  return switch (method) {
    PrayerCalcMethod.mwl => l10n.calcMethodMwl,
    PrayerCalcMethod.isna => l10n.calcMethodIsna,
    PrayerCalcMethod.ummAlQura => l10n.calcMethodUmmAlQura,
    PrayerCalcMethod.egyptian => l10n.calcMethodEgyptian,
    PrayerCalcMethod.karachi => l10n.calcMethodKarachi,
    PrayerCalcMethod.diyanet => l10n.calcMethodDiyanet,
    PrayerCalcMethod.jakim => l10n.calcMethodJakim,
    PrayerCalcMethod.dubai => l10n.calcMethodDubai,
    PrayerCalcMethod.tehran => l10n.calcMethodTehran,
    PrayerCalcMethod.moonsighting => l10n.calcMethodMoonsighting,
  };
}

String localizedAsrMethodName(AppLocalizations l10n, AsrJuristicMethod method) {
  return switch (method) {
    AsrJuristicMethod.standard => l10n.asrMethodStandard,
    AsrJuristicMethod.hanafi => l10n.asrMethodHanafi,
  };
}

String localizedHighLatRuleName(AppLocalizations l10n, HighLatRuleOption rule) {
  return switch (rule) {
    HighLatRuleOption.middleOfNight => l10n.highLatMiddleOfNight,
    HighLatRuleOption.seventhOfNight => l10n.highLatSeventhOfNight,
    HighLatRuleOption.twilightAngle => l10n.highLatTwilightAngle,
  };
}

String localizedNotifyModeName(AppLocalizations l10n, PrayerNotifyMode mode) {
  return switch (mode) {
    PrayerNotifyMode.fullAzan => l10n.notifyModeFullAzan,
    PrayerNotifyMode.shortAlert => l10n.notifyModeShortAlert,
    PrayerNotifyMode.silent => l10n.notifyModeSilent,
    PrayerNotifyMode.off => l10n.notifyModeOff,
  };
}

String formatPrayerClock(DateTime dt, String localeCode) {
  return DateFormat.jm(localeCode).format(dt);
}

String formatCountdown(Duration d) {
  final totalSeconds = d.isNegative ? 0 : d.inSeconds;
  final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
  final mins = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final secs = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$mins:$secs';
}
