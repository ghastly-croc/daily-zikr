import 'dart:async';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../core/database/content_db/content_database.dart' show WorldCity;
import '../../../core/database/database_providers.dart';
import '../../../core/database/user_db/user_dao.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/location/location_service.dart';
import '../../../core/services/notifications/prayer_notification_service.dart';
import '../../../core/services/widget_bridge/prayer_widget_bridge.dart';
import '../data/prayer_calculation_service.dart';
import '../domain/prayer_models.dart';
import 'prayer_l10n.dart';

final locationServiceProvider = Provider<LocationService>((Ref ref) {
  return LocationService(ref.watch(contentDatabaseProvider).contentDao);
});

final prayerNotificationServiceProvider =
    Provider<PrayerNotificationService>((Ref ref) {
  final service = PrayerNotificationService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final prayerSettingsProvider = StreamProvider<PrayerSettingsData?>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchPrayerSettings();
});

/// Emits current [DateTime] every second for live countdown & day rollover.
final clockTickerProvider = StreamProvider<DateTime>((Ref ref) async* {
  yield DateTime.now();
  await for (final int _ in Stream<int>.periodic(
    const Duration(seconds: 1),
    (int tick) => tick,
  )) {
    yield DateTime.now();
  }
});

/// Computed today & tomorrow prayer schedules for the active user location.
final prayerSchedulePairProvider =
    Provider<({DailyPrayerSchedule today, DailyPrayerSchedule tomorrow})?>(
        (Ref ref) {
  final settings = ref.watch(prayerSettingsProvider).asData?.value;
  if (settings == null ||
      settings.latitude == null ||
      settings.longitude == null) {
    return null;
  }

  final now = ref.watch(clockTickerProvider).asData?.value ?? DateTime.now();
  final location = PrayerCalculationService.resolveLocation(settings.timezoneId);
  final locationNow = tz.TZDateTime.from(now.toUtc(), location);

  final schedules = PrayerCalculationService.calculateMultiDaySchedules(
    latitude: settings.latitude!,
    longitude: settings.longitude!,
    timezoneId: settings.timezoneId,
    startDate: DateTime(
      locationNow.year,
      locationNow.month,
      locationNow.day,
    ),
    days: 2,
    method: PrayerCalcMethod.fromStorageKey(settings.calcMethod),
    asrMethod: AsrJuristicMethod.fromStorageKey(settings.asrMethod),
    highLatRule: HighLatRuleOption.fromStorageKey(settings.highLatRule),
  );

  return (today: schedules[0], tomorrow: schedules[1]);
});

/// Selected date in Prayer Tracker & Qada screen.
class SelectedTrackerDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void shiftDays(int delta) {
    state = state.add(Duration(days: delta));
  }

  void setDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

final selectedTrackerDateProvider =
    NotifierProvider<SelectedTrackerDateNotifier, DateTime>(
  SelectedTrackerDateNotifier.new,
);

/// Watches prayer log statuses for [selectedTrackerDateProvider].
final selectedDatePrayerLogsProvider =
    StreamProvider<Map<PrayerId, PrayerLogStatus>>((Ref ref) {
  final date = ref.watch(selectedTrackerDateProvider);
  final dateIso = PrayerCalculationService.formatDateIso(date);
  return ref
      .watch(userDatabaseProvider)
      .userDao
      .watchPrayerLogsForDate(dateIso)
      .map(_mapLogEntries);
});

/// Watches today's prayer log statuses.
final todayPrayerLogsProvider =
    StreamProvider<Map<PrayerId, PrayerLogStatus>>((Ref ref) {
  final dateIso = PrayerCalculationService.formatDateIso(DateTime.now());
  return ref
      .watch(userDatabaseProvider)
      .userDao
      .watchPrayerLogsForDate(dateIso)
      .map(_mapLogEntries);
});

Map<PrayerId, PrayerLogStatus> _mapLogEntries(List<PrayerLogEntry> rows) {
  final result = <PrayerId, PrayerLogStatus>{
    for (final p in PrayerId.obligatory) p: PrayerLogStatus.unlogged,
  };
  for (final row in rows) {
    final prayer = PrayerId.fromStorageKey(row.prayerName);
    if (prayer.isObligatory) {
      result[prayer] = PrayerLogStatus.fromStorageKey(row.status);
    }
  }
  return result;
}

/// Watches private Qada counters ordered Fajr..Isha.
final qadaCountersListProvider = StreamProvider<List<QadaCounter>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchQadaCounters().map(
    (List<QadaCounter> rows) {
      final order = <String, int>{
        for (var i = 0; i < UserDao.canonicalPrayers.length; i++)
          UserDao.canonicalPrayers[i]: i,
      };
      final sorted = List<QadaCounter>.from(rows)
        ..sort(
          (QadaCounter a, QadaCounter b) =>
              (order[a.prayerName] ?? 99).compareTo(order[b.prayerName] ?? 99),
        );
      return sorted;
    },
  );
});

/// Coordinates mutations across Prayer location, method, alerts, and Qada.
class PrayerController extends Notifier<void> {
  @override
  void build() {}

  Future<GpsDetectOutcome> detectGpsAndUpdate(AppLocalizations l10n) async {
    final result = await ref.read(locationServiceProvider).detectGpsLocation();
    if (!ref.mounted) return result.outcome;
    final loc = result.location;
    if (result.outcome == GpsDetectOutcome.success && loc != null) {
      await ref.read(userDatabaseProvider).userDao.updatePrayerSettings(
            PrayerSettingsCompanion(
              locationMode: const Value<String>('gps'),
              cityId: Value<int?>(loc.cityId),
              cityDisplayName: Value<String?>(loc.displayName),
              latitude: Value<double?>(loc.latitude),
              longitude: Value<double?>(loc.longitude),
              timezoneId: Value<String>(loc.timezoneId),
            ),
          );
      if (!ref.mounted) return result.outcome;
      await rescheduleNotifications(l10n);
    }
    return result.outcome;
  }

  Future<void> selectManualCity(WorldCity city, AppLocalizations l10n) async {
    await ref.read(userDatabaseProvider).userDao.updatePrayerSettings(
          PrayerSettingsCompanion(
            locationMode: const Value<String>('manual'),
            cityId: Value<int?>(city.id),
            cityDisplayName:
                Value<String?>('${city.nameAscii}, ${city.countryCode}'),
            latitude: Value<double?>(city.latitude),
            longitude: Value<double?>(city.longitude),
            timezoneId: Value<String>(city.timezoneId),
          ),
        );
    if (!ref.mounted) return;
    await rescheduleNotifications(l10n);
  }

  Future<void> updateCalculationMethod(
    PrayerCalcMethod method,
    AppLocalizations l10n,
  ) async {
    await ref.read(userDatabaseProvider).userDao.updatePrayerSettings(
          PrayerSettingsCompanion(
            calcMethod: Value<String>(method.storageKey),
          ),
        );
    if (!ref.mounted) return;
    await rescheduleNotifications(l10n);
  }

  Future<void> updateAsrMethod(
    AsrJuristicMethod method,
    AppLocalizations l10n,
  ) async {
    await ref.read(userDatabaseProvider).userDao.updatePrayerSettings(
          PrayerSettingsCompanion(
            asrMethod: Value<String>(method.storageKey),
          ),
        );
    if (!ref.mounted) return;
    await rescheduleNotifications(l10n);
  }

  Future<void> updateHighLatRule(
    HighLatRuleOption rule,
    AppLocalizations l10n,
  ) async {
    await ref.read(userDatabaseProvider).userDao.updatePrayerSettings(
          PrayerSettingsCompanion(
            highLatRule: Value<String>(rule.storageKey),
          ),
        );
    if (!ref.mounted) return;
    await rescheduleNotifications(l10n);
  }

  Future<int> updatePrayerNotificationPreference({
    required PrayerId prayer,
    required PrayerNotifyPreference preference,
    required AppLocalizations l10n,
  }) async {
    final dao = ref.read(userDatabaseProvider).userDao;
    final current = await dao.getOrCreatePrayerSettings();
    final config = PrayerNotifyConfig.fromJsonString(current.perPrayerNotifyJson)
        .withPrayer(prayer, preference);

    if (preference.mode != PrayerNotifyMode.off) {
      await ref.read(prayerNotificationServiceProvider).requestPermissions();
    }
    if (!ref.mounted) return 0;

    await dao.updatePrayerSettings(
      PrayerSettingsCompanion(
        perPrayerNotifyJson: Value<String>(config.toJsonString()),
      ),
    );
    if (!ref.mounted) return 0;
    return rescheduleNotifications(l10n);
  }

  Future<int> rescheduleNotifications(AppLocalizations l10n) async {
    final userDao = ref.read(userDatabaseProvider).userDao;
    final settings = await userDao.getOrCreatePrayerSettings();
    if (!ref.mounted) return 0;
    final prefs = await userDao.getOrCreatePreferences();
    if (!ref.mounted) return 0;
    final localeCode = ref.read(localeProvider).languageCode;

    try {
      await PrayerWidgetBridge.syncFromSettings(
        settings: settings,
        localeCode: localeCode,
        hijriOffsetDays: prefs.hijriOffsetDays,
        prayerLabelBuilder: (PrayerId p) => localizedPrayerName(l10n, p),
      );
    } catch (_) {}
    if (!ref.mounted) return 0;

    try {
      return await ref
          .read(prayerNotificationServiceProvider)
          .rescheduleFromSettings(
            settings: settings,
            prayerLabelBuilder: (PrayerId p) => localizedPrayerName(l10n, p),
            preReminderBodyBuilder: (String name, int mins) =>
                '$name · ${l10n.notifyPreReminderMinutes(mins)}',
            azanBodyBuilder: (String name) => name,
          );
    } catch (_) {
      return 0;
    }
  }

  Future<void> logPrayerStatus({
    required String dateIso,
    required PrayerId prayer,
    required PrayerLogStatus status,
  }) async {
    if (!prayer.isObligatory) return;
    await ref.read(userDatabaseProvider).userDao.logPrayerStatusAtomic(
          dateIso: dateIso,
          prayerName: prayer.storageKey,
          newStatus: status.storageKey,
        );
  }

  Future<void> completeOneQada(PrayerId prayer) async {
    if (!prayer.isObligatory) return;
    await ref.read(userDatabaseProvider).userDao.adjustQadaCounter(
          prayerName: prayer.storageKey,
          deltaRemaining: -1,
          deltaCompleted: 1,
        );
  }

  Future<void> addOneMissedQada(PrayerId prayer) async {
    if (!prayer.isObligatory) return;
    await ref.read(userDatabaseProvider).userDao.adjustQadaCounter(
          prayerName: prayer.storageKey,
          deltaRemaining: 1,
        );
  }
}

final prayerControllerProvider =
    NotifierProvider<PrayerController, void>(PrayerController.new);
