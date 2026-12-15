import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/l10n/app_localizations.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/adhkar/domain/adhkar_hadith_models.dart';
import 'package:daily_zikr/features/adhkar/presentation/adhkar_deck_screen.dart';
import 'package:daily_zikr/features/adhkar/presentation/adhkar_providers.dart';
import 'package:daily_zikr/features/tasbeeh/presentation/tasbeeh_screen.dart';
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

  testWidgets('TasbeehScreen counts taps and saves session history',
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
          child: const TasbeehScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0'), findsOneWidget);
      expect(find.text('/ 33'), findsOneWidget);

      await tester.tap(find.text('0'));
      await tester.pump();
      await tester.tap(find.text('1'));
      await tester.pump();

      expect(find.text('2'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save & Reset'),
        200.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save & Reset'));
      await tester.pumpAndSettle();

      // Tap confirmation dialog Save & Reset
      await tester.tap(find.text('Save & Reset').last);
      await tester.pumpAndSettle();

      final sessions = await userDb.select(userDb.tasbeehSessions).get();
      expect(sessions.length, 1);
      expect(sessions.first.countCompleted, 2);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('AdhkarDeckScreen updates tap-to-count badge cleanly',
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

    const cat = DuaCategory(
      id: 1,
      slug: 'morning_adhkar',
      categoryType: 'adhkar',
      moodKey: null,
      sortOrder: 1,
    );
    const dua = DuaEntry(
      id: 2,
      categoryId: 1,
      textAr: 'حَسْبِيَ اللَّهُ',
      transliteration: 'HasbiyAllah',
      repeatTarget: 2,
      sourceRef: 'Abu Dawud 5081',
      audioAsset: null,
    );
    const item = LocalizedDuaItem(
      dua: dua,
      category: cat,
      title: 'Reliance on Allah',
      translation: 'Allah is sufficient for me.',
    );

    try {
      await tester.pumpWidget(
        wrapWithApp(
          child: const AdhkarDeckScreen(categoryId: 1, title: 'Morning Adhkar'),
          prefs: prefs,
          userDb: userDb,
          extraOverrides: <Override>[
            categoryDuasProvider((categoryId: 1, langCode: 'en'))
                .overrideWith((Ref ref) async => const <LocalizedDuaItem>[item]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 / 2'), findsOneWidget);

      await tester.tap(find.text('Reliance on Allah'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);

      await tester.tap(find.text('Reliance on Allah'));
      await tester.pumpAndSettle();
      expect(find.text('Completed'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
