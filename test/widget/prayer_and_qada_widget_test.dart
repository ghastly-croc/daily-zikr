import 'dart:async';
import 'package:daily_zikr/core/database/database_providers.dart';
import 'package:daily_zikr/core/database/user_db/user_database.dart';
import 'package:daily_zikr/core/l10n/app_localizations.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:daily_zikr/core/services/preferences_provider.dart';
import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:daily_zikr/features/prayer/presentation/prayer_hub_screen.dart';
import 'package:daily_zikr/features/prayer/presentation/prayer_providers.dart';
import 'package:daily_zikr/features/prayer/presentation/qada_tracker_screen.dart';
import 'package:daily_zikr/features/qibla/qibla_compass_screen.dart';
import 'package:drift/drift.dart'
    show DatabaseConnection, Value, driftRuntimeOptions;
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
  }) {
    return ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        userDatabaseProvider.overrideWithValue(userDb),
        clockTickerProvider.overrideWith(
          (Ref ref) => Stream<DateTime>.value(DateTime(2026, 12, 15, 10, 0)),
        ),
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

  testWidgets('PrayerHubScreen displays London prayer timetable',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final userDb = UserDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

    try {
      await userDb.userDao.updatePrayerSettings(
        const PrayerSettingsCompanion(
          locationMode: Value<String>('manual'),
          cityDisplayName: Value<String?>('London, GB'),
          latitude: Value<double?>(51.5072),
          longitude: Value<double?>(-0.1276),
          timezoneId: Value<String>('Europe/London'),
        ),
      );

      await tester.pumpWidget(
        wrapWithApp(
          child: const PrayerHubScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('London, GB'), findsOneWidget);
      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('Fajr'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Maghrib'),
        200.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Maghrib'), findsWidgets);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('QadaTrackerScreen logs Missed and updates private Qada balance',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final userDb = UserDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await userDb.userDao.getOrCreatePrayerSettings();

    try {
      await tester.pumpWidget(
        wrapWithApp(
          child: const QadaTrackerScreen(),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Missed').first);
      await tester.pumpAndSettle();

      final counters = await userDb.select(userDb.qadaCounters).get();
      final totalRemaining = counters.fold<int>(
        0,
        (int sum, QadaCounter row) => sum + row.remainingCount,
      );
      expect(totalRemaining, 1);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });

  testWidgets('QiblaCompassScreen shows calibration prompt & aligned state',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final userDb = UserDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

    final compassController = StreamController<CompassReading>();

    try {
      await userDb.userDao.updatePrayerSettings(
        const PrayerSettingsCompanion(
          locationMode: Value<String>('manual'),
          cityDisplayName: Value<String?>('London, GB'),
          latitude: Value<double?>(51.5072),
          longitude: Value<double?>(-0.1276),
          timezoneId: Value<String>('Europe/London'),
        ),
      );

      await tester.pumpWidget(
        wrapWithApp(
          child: QiblaCompassScreen(compassStream: compassController.stream),
          prefs: prefs,
          userDb: userDb,
        ),
      );
      await tester.pumpAndSettle();

      // Emit low-accuracy heading aligned with London's ~119° Qibla bearing.
      compassController.add(const CompassReading(heading: 119.0, accuracy: -1));
      await tester.pumpAndSettle();

      expect(find.text('Low compass accuracy detected'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Facing the Qibla'),
        150.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Facing the Qibla'), findsOneWidget);
    } finally {
      await compassController.close();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await userDb.close();
    }
  });
}
