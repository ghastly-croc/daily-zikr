import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_palettes.dart';
import 'core/theme/theme_provider.dart';

/// Root Material 3 router application wired to theme, locale, and RTL state.
class DailyZikrApp extends ConsumerWidget {
  const DailyZikrApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appName,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocales.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      themeMode: themeState.themeMode,
      theme: AppPalettes.themeFor(
        paletteId: themeState.paletteId,
        brightness: Brightness.light,
        localeCode: locale.languageCode,
      ),
      darkTheme: AppPalettes.themeFor(
        paletteId: themeState.paletteId,
        brightness: Brightness.dark,
        localeCode: locale.languageCode,
      ),
    );
  }
}
