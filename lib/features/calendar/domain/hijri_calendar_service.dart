import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';
import '../../../core/constants/app_constants.dart';

/// Highlighted Islamic dates and sunnah fasting days.
enum IslamicEventType {
  muharram1,
  ashura,
  ramadan1,
  laylatAlQadr,
  eidAlFitr,
  arafah,
  eidAlAdha,
  whiteDays,
}

/// One calendar cell pairing a Gregorian date with its adjusted Hijri date.
@immutable
class DualCalendarDay {
  const DualCalendarDay({
    required this.gregorian,
    required this.hijri,
    this.eventType,
  });

  final DateTime gregorian;
  final HijriCalendar hijri;
  final IslamicEventType? eventType;
}

/// Pure service for dual Gregorian/Hijri conversions with ±2 day offset.
class HijriCalendarService {
  static const List<String> _monthNamesEn = <String>[
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  static const List<String> _monthNamesAr = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  /// Computes adjusted [HijriCalendar] for [gregorian] shifted by [offsetDays].
  static HijriCalendar adjustedHijri(
    DateTime gregorian, {
    int offsetDays = 0,
  }) {
    final clampedOffset = offsetDays.clamp(
      AppConstants.minHijriOffsetDays,
      AppConstants.maxHijriOffsetDays,
    );
    final adjustedDate = DateTime(
      gregorian.year,
      gregorian.month,
      gregorian.day,
    ).add(Duration(days: clampedOffset));
    return HijriCalendar.fromDate(adjustedDate);
  }

  /// Identifies major Islamic occasions and White Days (13, 14, 15).
  static IslamicEventType? eventForHijri(int hMonth, int hDay) {
    if (hMonth == 1 && hDay == 1) return IslamicEventType.muharram1;
    if (hMonth == 1 && hDay == 10) return IslamicEventType.ashura;
    if (hMonth == 9 && hDay == 1) return IslamicEventType.ramadan1;
    if (hMonth == 9 && (hDay == 21 || hDay == 23 || hDay == 25 || hDay == 27 || hDay == 29)) {
      return IslamicEventType.laylatAlQadr;
    }
    if (hMonth == 10 && hDay == 1) return IslamicEventType.eidAlFitr;
    if (hMonth == 12 && hDay == 9) return IslamicEventType.arafah;
    if (hMonth == 12 && hDay == 10) return IslamicEventType.eidAlAdha;
    if (hDay == 13 || hDay == 14 || hDay == 15) return IslamicEventType.whiteDays;
    return null;
  }

  /// Builds all days in the requested Gregorian month with Hijri conversions.
  static List<DualCalendarDay> buildGregorianMonthDays({
    required int year,
    required int month,
    int offsetDays = 0,
  }) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return List<DualCalendarDay>.generate(daysInMonth, (int idx) {
      final greg = DateTime(year, month, idx + 1);
      final hijri = adjustedHijri(greg, offsetDays: offsetDays);
      return DualCalendarDay(
        gregorian: greg,
        hijri: hijri,
        eventType: eventForHijri(hijri.hMonth, hijri.hDay),
      );
    });
  }

  static String formatHijriDate(HijriCalendar h, String localeCode) {
    final monthIndex = (h.hMonth - 1).clamp(0, 11);
    final monthName = (localeCode == 'ar' || localeCode == 'ur')
        ? _monthNamesAr[monthIndex]
        : _monthNamesEn[monthIndex];
    final suffix = (localeCode == 'ar' || localeCode == 'ur') ? 'هـ' : 'AH';
    return '${h.hDay} $monthName ${h.hYear} $suffix';
  }
}
