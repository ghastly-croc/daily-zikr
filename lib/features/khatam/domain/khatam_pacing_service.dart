import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';
import '../../../core/constants/app_constants.dart';

/// Preset target options for a Khatam reading plan.
enum KhatamPreset {
  thirtyDays('30_days'),
  ramadan('ramadan'),
  custom('custom');

  const KhatamPreset(this.storageKey);
  final String storageKey;

  static KhatamPreset fromStorageKey(String? raw) {
    return values.firstWhere(
      (KhatamPreset p) => p.storageKey == raw,
      orElse: () => KhatamPreset.thirtyDays,
    );
  }
}

/// Dynamic daily snapshot computed from current Mushaf progress & target date.
@immutable
class KhatamPacingSnapshot {
  const KhatamPacingSnapshot({
    required this.totalPages,
    required this.pagesCompleted,
    required this.remainingPages,
    required this.remainingDays,
    required this.todayTargetPages,
    required this.todayStartPage,
    required this.todayEndPage,
    required this.aheadBehindPages,
    required this.isCompleted,
    required this.progressFraction,
  });

  final int totalPages;
  final int pagesCompleted;
  final int remainingPages;
  final int remainingDays;
  final int todayTargetPages;
  final int todayStartPage;
  final int todayEndPage;
  final int aheadBehindPages; // > 0 ahead, < 0 behind, 0 on track
  final bool isCompleted;
  final double progressFraction;
}

/// Pure, deterministic Khatam pacing & Ramadan-window calculation service.
class KhatamPacingService {
  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String formatIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseIso(String iso) => DateTime.parse(iso);

  /// Computes a 30-day window starting from [today].
  static ({DateTime startDate, DateTime targetDate}) computeThirtyDayWindow(
    DateTime today,
  ) {
    final start = dateOnly(today);
    return (startDate: start, targetDate: start.add(const Duration(days: 29)));
  }

  /// Resolves the active or next upcoming Ramadan window via Umm al-Qura Hijri.
  ///
  /// If [today] falls in Ramadan (Hijri month 9) or earlier in the same Hijri
  /// year, targets that year's 29 Ramadan; if past Ramadan, targets next year's.
  static ({DateTime startDate, DateTime targetDate}) computeRamadanWindow(
    DateTime today,
  ) {
    final base = dateOnly(today);
    final hijriNow = HijriCalendar.fromDate(base);
    final targetHijriYear =
        hijriNow.hMonth <= 9 ? hijriNow.hYear : hijriNow.hYear + 1;

    final helper = HijriCalendar();
    final ramadanFirst = dateOnly(
      helper.hijriToGregorian(targetHijriYear, 9, 1),
    );
    final ramadanLength = helper.getDaysInMonth(targetHijriYear, 9);
    final ramadanEnd = dateOnly(
      helper.hijriToGregorian(targetHijriYear, 9, ramadanLength),
    );

    final effectiveStart =
        base.isAfter(ramadanFirst) ? base : ramadanFirst;
    final effectiveEnd =
        ramadanEnd.isBefore(effectiveStart) ? effectiveStart : ramadanEnd;

    return (startDate: effectiveStart, targetDate: effectiveEnd);
  }

  /// Computes today's dynamic page range & ahead/behind pace adjustment.
  ///
  /// [pagesCompleted] represents the total completed Mushaf pages (`0..604`).
  static KhatamPacingSnapshot computeSnapshot({
    required int pagesCompleted,
    required DateTime startDate,
    required DateTime targetDate,
    required DateTime today,
    int totalPages = AppConstants.totalMushafPages,
  }) {
    final safeCompleted = pagesCompleted.clamp(0, totalPages);
    final remainingPages = (totalPages - safeCompleted).clamp(0, totalPages);
    final isCompleted = remainingPages == 0;

    final startDay = dateOnly(startDate);
    final targetDay = dateOnly(targetDate);
    final todayDay = dateOnly(today);

    final totalPlanDays = math.max(1, targetDay.difference(startDay).inDays + 1);
    final elapsedDays =
        todayDay.difference(startDay).inDays.clamp(0, totalPlanDays);
    final expectedByToday =
        ((elapsedDays * totalPages) / totalPlanDays).round();
    final aheadBehind = safeCompleted - expectedByToday;

    final remainingDays =
        math.max(1, targetDay.difference(todayDay).inDays + 1);

    final todayTargetPages =
        isCompleted ? 0 : (remainingPages / remainingDays).ceil();
    final todayStartPage =
        isCompleted ? totalPages : math.min(totalPages, safeCompleted + 1);
    final todayEndPage = isCompleted
        ? totalPages
        : math.min(totalPages, safeCompleted + todayTargetPages);

    return KhatamPacingSnapshot(
      totalPages: totalPages,
      pagesCompleted: safeCompleted,
      remainingPages: remainingPages,
      remainingDays: remainingDays,
      todayTargetPages: todayTargetPages,
      todayStartPage: todayStartPage,
      todayEndPage: todayEndPage,
      aheadBehindPages: aheadBehind,
      isCompleted: isCompleted,
      progressFraction: totalPages == 0 ? 1.0 : safeCompleted / totalPages,
    );
  }

  /// Maps a Mushaf page (`1..604`) to its Juz (`1..30`) using standard boundaries.
  static int juzForPage(int page) {
    const juzStartPages = <int>[
      1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
      201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
      402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
    ];
    final clamped = page.clamp(1, AppConstants.totalMushafPages);
    var juz = 1;
    for (var i = 0; i < juzStartPages.length; i++) {
      if (clamped >= juzStartPages[i]) {
        juz = i + 1;
      } else {
        break;
      }
    }
    return juz;
  }
}
