import 'package:daily_zikr/features/khatam/domain/khatam_pacing_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KhatamPacingService', () {
    test('computes initial 30-day target and page range accurately', () {
      final start = DateTime(2026, 12, 1);
      final window = KhatamPacingService.computeThirtyDayWindow(start);

      final snap = KhatamPacingService.computeSnapshot(
        pagesCompleted: 0,
        startDate: window.startDate,
        targetDate: window.targetDate,
        today: start,
      );

      expect(snap.remainingDays, 30);
      expect(snap.remainingPages, 604);
      expect(snap.todayTargetPages, 21); // ceil(604 / 30)
      expect(snap.todayStartPage, 1);
      expect(snap.todayEndPage, 21);
      expect(snap.aheadBehindPages, 0);
      expect(snap.isCompleted, isFalse);
    });

    test('eases daily target when reading ahead of schedule', () {
      final start = DateTime(2026, 12, 1);
      final target = DateTime(2026, 12, 30);
      final day3 = DateTime(2026, 12, 3);

      final snap = KhatamPacingService.computeSnapshot(
        pagesCompleted: 120,
        startDate: start,
        targetDate: target,
        today: day3,
      );

      expect(snap.aheadBehindPages, greaterThan(0));
      expect(snap.todayTargetPages, lessThan(21));
      expect(snap.todayStartPage, 121);
    });

    test('recalculates increased daily target when falling behind', () {
      final start = DateTime(2026, 12, 1);
      final target = DateTime(2026, 12, 30);
      final day16 = DateTime(2026, 12, 16);

      final snap = KhatamPacingService.computeSnapshot(
        pagesCompleted: 40,
        startDate: start,
        targetDate: target,
        today: day16,
      );

      expect(snap.aheadBehindPages, lessThan(0));
      expect(snap.remainingDays, 15);
      expect(snap.remainingPages, 564);
      expect(snap.todayTargetPages, 38); // ceil(564 / 15)
    });

    test('handles completion cleanly at 604 pages', () {
      final start = DateTime(2026, 12, 1);
      final target = DateTime(2026, 12, 30);
      final snap = KhatamPacingService.computeSnapshot(
        pagesCompleted: 604,
        startDate: start,
        targetDate: target,
        today: DateTime(2026, 12, 20),
      );

      expect(snap.isCompleted, isTrue);
      expect(snap.remainingPages, 0);
      expect(snap.todayTargetPages, 0);
      expect(snap.progressFraction, 1.0);
    });

    test('computes valid Ramadan window and Juz boundaries', () {
      final window = KhatamPacingService.computeRamadanWindow(
        DateTime(2026, 12, 15),
      );
      expect(window.targetDate.isAfter(window.startDate), isTrue);

      expect(KhatamPacingService.juzForPage(1), 1);
      expect(KhatamPacingService.juzForPage(22), 2);
      expect(KhatamPacingService.juzForPage(604), 30);
    });
  });
}
