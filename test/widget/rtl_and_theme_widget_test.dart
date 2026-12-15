import 'package:daily_zikr/app.dart';
import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/prayer/presentation/prayer_providers.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('Onboarding switches to Arabic RTL and transitions to Home',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final userDb = UserDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await userDb.userDao.getOrCreatePreferences();

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            sharedPreferencesProvider.overrideWithValue(prefs),
            userDatabaseProvider.overrideWithValue(userDb),
            clockTickerProvider.overrideWith(
              (Ref ref) => Stream<DateTime>.value(DateTime(2026, 12, 15, 10, 0)),
            ),
            surahsListProvider.overrideWith(
              (Ref ref) async => const <Surah>[
                Surah(
                  id: 1,
                  nameAr: 'الفاتحة',
                  nameTranslit: 'Al-Fatihah',
                  revelationType: 'meccan',
                  ayahCount: 7,
                  startPage: 1,
                ),
              ],
            ),
          ],
          child: const DailyZikrApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially English (LTR).
      final initialDirection =
          Directionality.of(tester.element(find.text('Daily Zikr').first));
      expect(initialDirection, TextDirection.ltr);

      // Switch to Arabic and verify RTL layout mirroring immediately.
      await tester.ensureVisible(find.text('العربية'));
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      final rtlDirection =
          Directionality.of(tester.element(find.text('ذِكر اليوم').first));
      expect(rtlDirection, TextDirection.rtl);

      // Step 1 -> Step 2 (Themes)
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();

      // Pick Andalusian Slate palette
      await tester.ensureVisible(find.text('أردواز الأندلس'));
      await tester.tap(find.text('أردواز الأندلس'));
      await tester.pumpAndSettle();

      final tokens = Theme.of(
        tester.element(find.text('أردواز الأندلس')),
      ).extension<ZikrPaletteTokens>();
      expect(tokens?.paletteId, ZikrPaletteId.andalusianSlate);

      // Step 2 -> Step 3 (Privacy) -> Enter Daily Zikr
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ابدأ استخدام ذِكر اليوم'));
      await tester.tap(find.text('ابدأ استخدام ذِكر اليوم'));
      await tester.pumpAndSettle();

      expect(find.text('أكمل من حيث توقفت'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
