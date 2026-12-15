import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Canonical prayer slots displayed in daily schedules.
enum PrayerId {
  fajr('fajr', isObligatory: true),
  sunrise('sunrise', isObligatory: false),
  dhuhr('dhuhr', isObligatory: true),
  asr('asr', isObligatory: true),
  maghrib('maghrib', isObligatory: true),
  isha('isha', isObligatory: true);

  const PrayerId(this.storageKey, {required this.isObligatory});

  final String storageKey;
  final bool isObligatory;

  static List<PrayerId> get obligatory =>
      values.where((PrayerId p) => p.isObligatory).toList(growable: false);

  static PrayerId fromStorageKey(String key) {
    return values.firstWhere(
      (PrayerId p) => p.storageKey == key,
      orElse: () => PrayerId.fajr,
    );
  }
}

/// Daily worship status logged privately by the user.
enum PrayerLogStatus {
  onTime('on_time'),
  late('late'),
  missed('missed'),
  unlogged('unlogged');

  const PrayerLogStatus(this.storageKey);
  final String storageKey;

  static PrayerLogStatus fromStorageKey(String? raw) {
    return values.firstWhere(
      (PrayerLogStatus s) => s.storageKey == raw,
      orElse: () => PrayerLogStatus.unlogged,
    );
  }
}

/// Supported prayer calculation authorities.
enum PrayerCalcMethod {
  mwl('mwl'),
  isna('isna'),
  ummAlQura('umm_al_qura'),
  egyptian('egyptian'),
  karachi('karachi'),
  diyanet('diyanet'),
  jakim('jakim'),
  dubai('dubai'),
  tehran('tehran'),
  moonsighting('moonsighting');

  const PrayerCalcMethod(this.storageKey);
  final String storageKey;

  static PrayerCalcMethod fromStorageKey(String? raw) {
    return values.firstWhere(
      (PrayerCalcMethod m) => m.storageKey == raw,
      orElse: () => PrayerCalcMethod.mwl,
    );
  }
}

/// Juristic school determining Asr shadow ratio.
enum AsrJuristicMethod {
  standard('standard'),
  hanafi('hanafi');

  const AsrJuristicMethod(this.storageKey);
  final String storageKey;

  static AsrJuristicMethod fromStorageKey(String? raw) {
    return values.firstWhere(
      (AsrJuristicMethod m) => m.storageKey == raw,
      orElse: () => AsrJuristicMethod.standard,
    );
  }
}

/// High-latitude twilight adjustment rule.
enum HighLatRuleOption {
  middleOfNight('middle_of_the_night'),
  seventhOfNight('seventh_of_the_night'),
  twilightAngle('twilight_angle');

  const HighLatRuleOption(this.storageKey);
  final String storageKey;

  static HighLatRuleOption fromStorageKey(String? raw) {
    return values.firstWhere(
      (HighLatRuleOption r) => r.storageKey == raw,
      orElse: () => HighLatRuleOption.middleOfNight,
    );
  }
}

/// Notification delivery mode per prayer.
enum PrayerNotifyMode {
  fullAzan('full_azan'),
  shortAlert('short_alert'),
  silent('silent'),
  off('off');

  const PrayerNotifyMode(this.storageKey);
  final String storageKey;

  static PrayerNotifyMode fromStorageKey(String? raw) {
    return values.firstWhere(
      (PrayerNotifyMode m) => m.storageKey == raw,
      orElse: () => PrayerNotifyMode.shortAlert,
    );
  }
}

/// Per-prayer alert rule including optional pre-prayer reminder in minutes.
@immutable
class PrayerNotifyPreference {
  const PrayerNotifyPreference({
    required this.mode,
    this.preReminderMinutes = 0,
  });

  final PrayerNotifyMode mode;
  final int preReminderMinutes;

  PrayerNotifyPreference copyWith({
    PrayerNotifyMode? mode,
    int? preReminderMinutes,
  }) {
    return PrayerNotifyPreference(
      mode: mode ?? this.mode,
      preReminderMinutes: preReminderMinutes ?? this.preReminderMinutes,
    );
  }

  Map<String, Object> toJson() => <String, Object>{
        'mode': mode.storageKey,
        'preMin': preReminderMinutes,
      };

  static PrayerNotifyPreference fromJson(
    Map<String, dynamic> map, {
    PrayerNotifyMode fallbackMode = PrayerNotifyMode.shortAlert,
  }) {
    return PrayerNotifyPreference(
      mode: PrayerNotifyMode.fromStorageKey(map['mode'] as String?),
      preReminderMinutes: (map['preMin'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Map of per-prayer notification rules stored as JSON inside `PrayerSettings`.
@immutable
class PrayerNotifyConfig {
  const PrayerNotifyConfig(this.entries);

  final Map<PrayerId, PrayerNotifyPreference> entries;

  static PrayerNotifyConfig defaults() {
    return const PrayerNotifyConfig(<PrayerId, PrayerNotifyPreference>{
      PrayerId.fajr: PrayerNotifyPreference(
        mode: PrayerNotifyMode.fullAzan,
        preReminderMinutes: 10,
      ),
      PrayerId.sunrise: PrayerNotifyPreference(
        mode: PrayerNotifyMode.off,
        preReminderMinutes: 0,
      ),
      PrayerId.dhuhr: PrayerNotifyPreference(
        mode: PrayerNotifyMode.shortAlert,
        preReminderMinutes: 0,
      ),
      PrayerId.asr: PrayerNotifyPreference(
        mode: PrayerNotifyMode.shortAlert,
        preReminderMinutes: 0,
      ),
      PrayerId.maghrib: PrayerNotifyPreference(
        mode: PrayerNotifyMode.fullAzan,
        preReminderMinutes: 5,
      ),
      PrayerId.isha: PrayerNotifyPreference(
        mode: PrayerNotifyMode.shortAlert,
        preReminderMinutes: 0,
      ),
    });
  }

  PrayerNotifyPreference forPrayer(PrayerId id) {
    return entries[id] ?? const PrayerNotifyPreference(mode: PrayerNotifyMode.off);
  }

  PrayerNotifyConfig withPrayer(PrayerId id, PrayerNotifyPreference pref) {
    final updated = Map<PrayerId, PrayerNotifyPreference>.from(entries);
    updated[id] = pref;
    return PrayerNotifyConfig(Map<PrayerId, PrayerNotifyPreference>.unmodifiable(updated));
  }

  String toJsonString() {
    final payload = <String, Object>{
      for (final entry in entries.entries)
        entry.key.storageKey: entry.value.toJson(),
    };
    return jsonEncode(payload);
  }

  static PrayerNotifyConfig fromJsonString(String? rawJson) {
    final base = Map<PrayerId, PrayerNotifyPreference>.from(defaults().entries);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return PrayerNotifyConfig(base);
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        for (final prayer in PrayerId.values) {
          final item = decoded[prayer.storageKey];
          if (item is Map<String, dynamic>) {
            base[prayer] = PrayerNotifyPreference.fromJson(item);
          }
        }
      }
    } catch (_) {
      return defaults();
    }
    return PrayerNotifyConfig(Map<PrayerId, PrayerNotifyPreference>.unmodifiable(base));
  }
}

/// Calculated daily schedule for all 6 prayer times on a specific date.
@immutable
class DailyPrayerSchedule {
  const DailyPrayerSchedule({
    required this.dateIso,
    required this.timezoneId,
    required this.times,
    required this.qiblaBearingDegrees,
  });

  final String dateIso;
  final String timezoneId;
  final Map<PrayerId, DateTime> times;
  final double qiblaBearingDegrees;

  DateTime timeFor(PrayerId id) => times[id]!;

  /// Determines the next upcoming prayer relative to [now] (or null if after Isha).
  PrayerId? nextPrayerAfter(DateTime now) {
    for (final prayer in PrayerId.values) {
      final time = times[prayer];
      if (time != null && time.isAfter(now)) {
        return prayer;
      }
    }
    return null;
  }

  /// Determines the currently active prayer slot relative to [now].
  PrayerId? currentPrayerAt(DateTime now) {
    PrayerId? active;
    for (final prayer in PrayerId.values) {
      final time = times[prayer];
      if (time != null && !time.isAfter(now)) {
        active = prayer;
      }
    }
    return active;
  }
}

/// Active resolved coordinates and display label for prayer times & Qibla.
@immutable
class ResolvedLocation {
  const ResolvedLocation({
    required this.latitude,
    required this.longitude,
    required this.timezoneId,
    required this.displayName,
    required this.isGps,
    this.cityId,
  });

  final double latitude;
  final double longitude;
  final String timezoneId;
  final String displayName;
  final bool isGps;
  final int? cityId;
}
