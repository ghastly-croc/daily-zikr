import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/l10n/app_localizations.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/calendar/presentation/hijri_calendar_screen.dart';
import 'package:daily_zikr/features/learn/presentation/learn_hub_screen.dart';
import 'package:daily_zikr/features/zakat/presentation/zakat_calculator_screen.dart';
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

  Widget wrapWithApp({
    required Widget child,
    required SharedPreferences prefs,
    required UserDatabase userDb,
    List<Override> extraOverrides = const <Override>[],
  }) {
    return ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        userDatabaseProvider.overrideWithValue(userDb),
        ...extraOverrides,
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocales.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppPalettes.themeFor(
          paletteId: ZikrPaletteId.madinahDawn,
          brightness: Brightness.light,
        ),
        home: child,
      ),
    );
  }

  testWidgets('ZakatCalculatorScreen calculates 2.5% and saves snapshot',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final userDb = UserDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    debugPrint('[ZAKAT] 1 before getOrCreatePreferences');
    await userDb.userDao.getOrCreatePreferences();
    debugPrint('[ZAKAT] 2 after getOrCreatePreferences');

    try {
      await tester.pumpWidget(
        wrapWithApp(
          child: const ZakatCalculatorScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      debugPrint('[ZAKAT] 3 after pumpWidget');
      await tester.pumpAndSettle();
      debugPrint('[ZAKAT] 4 after settle 1');

      await tester.enterText(
        find.widgetWithText(TextField, 'Cash & Bank Balances'),
        '10000',
      );
      await tester.pumpAndSettle();
      debugPrint('[ZAKAT] 5 after enterText');

      expect(find.text('USD 250.00'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save Private Snapshot'),
        300.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      debugPrint('[ZAKAT] 6 after scrollUntilVisible');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Private Snapshot'));
      await tester.pumpAndSettle();
      debugPrint('[ZAKAT] 7 after tap Save');

      final snaps = await userDb.userDao.watchZakatSnapshots().first;
      debugPrint('[ZAKAT] 8 after watchZakatSnapshots');
      expect(snaps.length, 1);
      expect(snaps.first.zakatDue, closeTo(250.0, 0.01));
    } finally {
      debugPrint('[ZAKAT] 9a finally unmount');
      await tester.pumpWidget(const SizedBox.shrink());
      debugPrint('[ZAKAT] 9b after pumpWidget');
      await tester.pump();
      debugPrint('[ZAKAT] 9c after pump');
      await userDb.close();
      debugPrint('[ZAKAT] 10 finally closed');
    }
  });

  testWidgets('HijriCalendarScreen adjusts ±2 day offset cleanly',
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
        wrapWithApp(
          child: const HijriCalendarScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+0 day(s)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      expect(find.text('+1 day(s)'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('LearnHubScreen opens lesson cards and marks completed',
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

    const lesson = LearnLesson(
      id: 1,
      topicSlug: 'wudu',
      orderIndex: 1,
      cardsJsonLocalized:
          '{"en":[{"title":"Step 1","body":"Intention"},{"title":"Step 2","body":"Wash hands"}]}',
    );

    try {
      await tester.pumpWidget(
        wrapWithApp(
          child: const LearnHubScreen(),
          prefs: prefs,
          userDb: userDb,
          extraOverrides: <Override>[
            learnLessonsProvider
                .overrideWith((Ref ref) async => const <LearnLesson>[lesson]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('How to Perform Wudu'));
      await tester.pumpAndSettle();

      expect(find.text('Step 1'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Step 2'), findsOneWidget);
      await tester.tap(find.text('Mark Completed'));
      await tester.pumpAndSettle();

      expect(find.text('Completed'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
