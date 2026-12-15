import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';
import '../../../features/prayer/data/prayer_calculation_service.dart';
import '../../../features/prayer/domain/prayer_models.dart';
import '../../database/user_db/user_database.dart';
import '../widget_bridge/prayer_widget_bridge.dart';

/// Background task name for refreshing rolling multi-day prayer notifications.
const String prayerRefreshTaskName = 'daily_zikr_refresh_prayer_notifications';

/// Pure immutable representation of a scheduled prayer notification item.
@immutable
class ScheduledPrayerAlert {
  const ScheduledPrayerAlert({
    required this.id,
    required this.prayer,
    required this.scheduledAt,
    required this.mode,
    required this.isPreReminder,
    required this.title,
    required this.body,
  });

  final int id;
  final PrayerId prayer;
  final DateTime scheduledAt;
  final PrayerNotifyMode mode;
  final bool isPreReminder;
  final String title;
  final String body;
}

/// Pure testable rolling-window planner respecting the 64-notification OS ceiling.
List<ScheduledPrayerAlert> buildRollingNotificationPlan({
  required List<DailyPrayerSchedule> schedules,
  required PrayerNotifyConfig config,
  required DateTime now,
  required String Function(PrayerId prayer) prayerLabelBuilder,
  required String Function(String prayerLabel, int minutes) preReminderBodyBuilder,
  required String Function(String prayerLabel) azanBodyBuilder,
  int maxNotifications = 60,
}) {
  final planned = <ScheduledPrayerAlert>[];

  for (var dayIdx = 0; dayIdx < schedules.length; dayIdx++) {
    final schedule = schedules[dayIdx];
    for (final prayer in PrayerId.values) {
      final pref = config.forPrayer(prayer);
      if (pref.mode == PrayerNotifyMode.off) continue;

      final prayerTime = schedule.timeFor(prayer);
      final label = prayerLabelBuilder(prayer);

      if (pref.preReminderMinutes > 0) {
        final preTime =
            prayerTime.subtract(Duration(minutes: pref.preReminderMinutes));
        if (preTime.isAfter(now)) {
          planned.add(
            ScheduledPrayerAlert(
              id: 1000 + (dayIdx * 20) + (prayer.index * 2) + 1,
              prayer: prayer,
              scheduledAt: preTime,
              mode: PrayerNotifyMode.shortAlert,
              isPreReminder: true,
              title: label,
              body: preReminderBodyBuilder(label, pref.preReminderMinutes),
            ),
          );
        }
      }

      if (prayerTime.isAfter(now)) {
        planned.add(
          ScheduledPrayerAlert(
            id: 1000 + (dayIdx * 20) + (prayer.index * 2),
            prayer: prayer,
            scheduledAt: prayerTime,
            mode: pref.mode,
            isPreReminder: false,
            title: label,
            body: azanBodyBuilder(label),
          ),
        );
      }
    }
  }

  planned.sort(
    (ScheduledPrayerAlert a, ScheduledPrayerAlert b) =>
        a.scheduledAt.compareTo(b.scheduledAt),
  );
  if (planned.length > maxNotifications) {
    return planned.sublist(0, maxNotifications);
  }
  return planned;
}

/// Handles local prayer notifications, Android channels, and Azan audio preview.
class PrayerNotificationService {
  PrayerNotificationService();

  static const String channelFullAzan = 'dz_azan_full';
  static const String channelShortAlert = 'dz_alert_short';
  static const String channelSilent = 'dz_silent';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _initialized = false;

  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;

  Future<void> initialize({
    void Function(NotificationResponse)? onTapResponse,
  }) async {
    if (_initialized) return;
    PrayerCalculationService.ensureTimezonesInitialized();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: onTapResponse,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelFullAzan,
          'Full Azan Alerts',
          description: 'Prayer-time notifications with Azan alert tone.',
          importance: Importance.max,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelShortAlert,
          'Short Prayer Alerts',
          description: 'Gentle chime for prayer times and pre-reminders.',
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelSilent,
          'Silent Prayer Reminders',
          description: 'Silent prayer-time banner notifications.',
          importance: Importance.low,
          playSound: false,
        ),
      );
    }

    _initialized = true;
  }

  /// Requests OS notification and exact-alarm permissions safely.
  Future<bool> requestPermissions() async {
    await initialize();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var granted = true;
    if (androidPlugin != null) {
      granted = (await androidPlugin.requestNotificationsPermission()) ?? true;
      await androidPlugin.requestExactAlarmsPermission();
    }

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      final iosGranted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      granted = granted && (iosGranted ?? false);
    }
    return granted;
  }

  /// Cancels stale scheduled notifications and installs a rolling 5-day plan.
  Future<int> rescheduleFromSettings({
    required PrayerSettingsData settings,
    required String Function(PrayerId prayer) prayerLabelBuilder,
    required String Function(String prayerLabel, int minutes) preReminderBodyBuilder,
    required String Function(String prayerLabel) azanBodyBuilder,
  }) async {
    await initialize();
    await _plugin.cancelAll();

    final lat = settings.latitude;
    final lng = settings.longitude;
    if (lat == null || lng == null) {
      return 0;
    }

    final location = PrayerCalculationService.resolveLocation(settings.timezoneId);
    final now = tz.TZDateTime.now(location);
    final schedules = PrayerCalculationService.calculateMultiDaySchedules(
      latitude: lat,
      longitude: lng,
      timezoneId: settings.timezoneId,
      startDate: now,
      days: 5,
      method: PrayerCalcMethod.fromStorageKey(settings.calcMethod),
      asrMethod: AsrJuristicMethod.fromStorageKey(settings.asrMethod),
      highLatRule: HighLatRuleOption.fromStorageKey(settings.highLatRule),
    );

    final config = PrayerNotifyConfig.fromJsonString(settings.perPrayerNotifyJson);
    final plan = buildRollingNotificationPlan(
      schedules: schedules,
      config: config,
      now: now,
      prayerLabelBuilder: prayerLabelBuilder,
      preReminderBodyBuilder: preReminderBodyBuilder,
      azanBodyBuilder: azanBodyBuilder,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canScheduleExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;
    final scheduleMode = canScheduleExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    for (final alert in plan) {
      final scheduledTz = tz.TZDateTime.from(
        alert.scheduledAt.toUtc(),
        location,
      );
      try {
        await _plugin.zonedSchedule(
          alert.id,
          alert.title,
          alert.body,
          scheduledTz,
          _detailsForMode(alert.mode),
          androidScheduleMode: scheduleMode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: alert.prayer.storageKey,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          alert.id,
          alert.title,
          alert.body,
          scheduledTz,
          _detailsForMode(alert.mode),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: alert.prayer.storageKey,
        );
      }
    }
    return plan.length;
  }

  NotificationDetails _detailsForMode(PrayerNotifyMode mode) {
    final (channelId, channelName, importance, priority, playSound) =
        switch (mode) {
      PrayerNotifyMode.fullAzan => (
          channelFullAzan,
          'Full Azan Alerts',
          Importance.max,
          Priority.high,
          true,
        ),
      PrayerNotifyMode.shortAlert => (
          channelShortAlert,
          'Short Prayer Alerts',
          Importance.high,
          Priority.high,
          true,
        ),
      PrayerNotifyMode.silent || PrayerNotifyMode.off => (
          channelSilent,
          'Silent Prayer Reminders',
          Importance.low,
          Priority.low,
          false,
        ),
    };

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: importance,
        priority: priority,
        playSound: playSound,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: playSound,
      ),
    );
  }

  /// Plays Azan or short-alert audio preview via `just_audio`.
  Future<void> playAudioPreview({required bool fullAzan}) async {
    try {
      await _audioPlayer.stop();
      final asset = fullAzan
          ? 'assets/audio/azan_preview.wav'
          : 'assets/audio/short_alert.wav';
      await _audioPlayer.setAsset(asset);
      unawaited(_audioPlayer.play());
    } catch (_) {
      // Ignore audio engine failures on headless/unsupported environments.
    }
  }

  Future<void> stopAudio() => _audioPlayer.stop();

  Future<void> dispose() => _audioPlayer.dispose();

  /// Registers daily background workmanager refresh on Android/iOS.
  static Future<void> registerBackgroundRefresh() async {
    try {
      await Workmanager().initialize(prayerBackgroundDispatcher);
      await Workmanager().registerPeriodicTask(
        prayerRefreshTaskName,
        prayerRefreshTaskName,
        frequency: const Duration(hours: 12),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (_) {
      // Safe no-op in tests or desktop hosts without WorkManager.
    }
  }
}

@pragma('vm:entry-point')
void prayerBackgroundDispatcher() {
  Workmanager().executeTask((String task, Map<String, dynamic>? inputData) async {
    final userDb = UserDatabase();
    final notificationService = PrayerNotificationService();
    try {
      final settings = await userDb.userDao.getOrCreatePrayerSettings();
      final prefs = await userDb.userDao.getOrCreatePreferences();
      await PrayerWidgetBridge.syncFromSettings(
        settings: settings,
        localeCode: prefs.localeCode,
        hijriOffsetDays: prefs.hijriOffsetDays,
        prayerLabelBuilder: (PrayerId p) =>
            p.storageKey[0].toUpperCase() + p.storageKey.substring(1),
      );
      await notificationService.rescheduleFromSettings(
        settings: settings,
        prayerLabelBuilder: (PrayerId p) =>
            p.storageKey[0].toUpperCase() + p.storageKey.substring(1),
        preReminderBodyBuilder: (String name, int mins) =>
            '$name in $mins min',
        azanBodyBuilder: (String name) => 'Time for $name',
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      await notificationService.dispose();
      await userDb.close();
    }
  });
}
