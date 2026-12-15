import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/l10n/app_localizations.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:daily_zikr/core/services/monetization/ad_guardrail.dart';
import 'package:daily_zikr/core/services/monetization/entitlement_service.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/paywall/daily_zikr_plus_screen.dart';
import 'package:daily_zikr/features/settings/privacy_screen.dart';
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

  testWidgets('GuardedAdBanner collapses completely when Plus is active',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'dz_plus_cached': true,
    });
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
          child: const Scaffold(
            body: GuardedAdBanner(zone: AdPlacementZone.settingsFooter),
          ),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(GuardedAdBanner)),
        Size.zero,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('DailyZikrPlusScreen displays Plus Active badge when unlocked',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'dz_plus_cached': true,
    });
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
          child: const DailyZikrPlusScreen(),
          prefs: prefs,
          userDb: userDb,
          extraOverrides: <Override>[
            isPlusActiveProvider.overrideWithValue(true),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Plus Active'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('PrivacyScreen renders offline-first status and sync toggle',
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
          child: const PrivacyScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Local-first storage active'), findsOneWidget);
      expect(find.text('Optional Cloud Backup'), findsOneWidget);
      expect(find.text('Encrypt Sensitive Worship Logs'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
