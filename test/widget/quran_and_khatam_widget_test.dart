import 'package:daily_zikr/core/database/content_db/content_database.dart';
import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/l10n/app_localizations.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/khatam/presentation/khatam_planner_screen.dart';
import 'package:daily_zikr/features/quran/domain/quran_models.dart';
import 'package:daily_zikr/features/quran/presentation/mushaf_reader_screen.dart';
import 'package:daily_zikr/features/quran/presentation/quran_providers.dart';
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

  testWidgets('KhatamPlannerScreen creates a 30-day plan and updates pages',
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
          child: const KhatamPlannerScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set Your Khatam Goal'), findsOneWidget);
      await tester.tap(find.text('Start Khatam Plan'));
      await tester.pumpAndSettle();

      expect(find.text("Today's Goal"), findsOneWidget);
      expect(find.text('0 of 604 pages completed'), findsOneWidget);

      await tester.tap(find.text('+1'));
      await tester.pumpAndSettle();

      expect(find.text('1 of 604 pages completed'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('MushafReaderScreen renders RTL page and opens Ayah sheet',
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

    const fatihah = Surah(
      id: 1,
      nameAr: 'الفاتحة',
      nameTranslit: 'Al-Fatihah',
      revelationType: 'meccan',
      ayahCount: 7,
      startPage: 1,
    );
    const ayah1 = Ayah(
      id: 1,
      surahId: 1,
      ayahNumber: 1,
      pageNumber: 1,
      juzNumber: 1,
      hizbNumber: 1,
      rubNumber: 1,
      textUthmani: 'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
      textSimple: 'بسم الله الرحمن الرحيم',
      sajdahType: null,
    );
    const word1 = QuranWord(
      id: 1,
      ayahId: 1,
      wordPosition: 1,
      pageNumber: 1,
      lineNumber: 2,
      textUthmani: 'بِسْمِ',
      transliteration: "bis'mi",
      rootAr: null,
    );

    const sampleBundle = MushafPageBundle(
      pageNumber: 1,
      juzNumber: 1,
      surahsById: <int, Surah>{1: fatihah},
      lines: <MushafLine>[
        MushafLine(
          pageNumber: 1,
          lineNumber: 1,
          lineType: 'surah_header',
          firstWordId: null,
          lastWordId: null,
          surahId: 1,
        ),
        MushafLine(
          pageNumber: 1,
          lineNumber: 2,
          lineType: 'ayah',
          firstWordId: 1,
          lastWordId: 1,
          surahId: null,
        ),
      ],
      ayahs: <Ayah>[ayah1],
      wordsByLine: <int, List<QuranWord>>{
        2: <QuranWord>[word1],
      },
      wordsByAyahId: <int, List<QuranWord>>{
        1: <QuranWord>[word1],
      },
      translationsByAyahId: <int, String>{
        1: 'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
      },
      meaningByWordId: <int, String>{1: 'In (the) name'},
    );

    try {
      await tester.pumpWidget(
        wrapWithApp(
          child: const MushafReaderScreen(initialPage: 1),
          prefs: prefs,
          userDb: userDb,
          extraOverrides: <Override>[
            qarisListProvider.overrideWith((Ref ref) async => const <Qari>[]),
            mushafPageProvider((page: 1, editionId: 'en_sahih', wordLang: 'en'))
                .overrideWith((Ref ref) async => sampleBundle),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page 1'), findsOneWidget);
      expect(find.text('1:1'), findsOneWidget);

      await tester.tap(find.text('1:1'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
        ),
        findsOneWidget,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
