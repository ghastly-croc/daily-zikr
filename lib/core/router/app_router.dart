import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/adhkar/presentation/adhkar_hub_screen.dart';
import '../../features/calendar/presentation/hijri_calendar_screen.dart';
import '../../features/hadith/presentation/hadith_library_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/khatam/presentation/khatam_planner_screen.dart';
import '../../features/learn/presentation/learn_hub_screen.dart';
import '../../features/more/more_hub_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/paywall/daily_zikr_plus_screen.dart';
import '../../features/prayer/presentation/prayer_hub_screen.dart';
import '../../features/prayer/presentation/prayer_settings_screen.dart';
import '../../features/prayer/presentation/qada_tracker_screen.dart';
import '../../features/qibla/qibla_compass_screen.dart';
import '../../features/quran/presentation/mushaf_reader_screen.dart';
import '../../features/quran/presentation/quran_bookmarks_screen.dart';
import '../../features/quran/presentation/quran_hub_screen.dart';
import '../../features/settings/privacy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/theme_picker_screen.dart';
import '../../features/tasbeeh/presentation/tasbeeh_screen.dart';
import '../../features/zakat/presentation/zakat_calculator_screen.dart';
import '../constants/app_constants.dart';
import '../database/database_providers.dart';
import '../database/user_db/user_database.dart';
import '../services/preferences_provider.dart';
import '../widgets/zikr_scaffold_shell.dart';

/// Tracks whether first-run onboarding has been completed locally.
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getBool(AppConstants.prefOnboardingDone) ?? false;
  }

  Future<void> completeOnboarding() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.prefOnboardingDone, true);
    if (!ref.mounted) return;
    await ref.read(userDatabaseProvider).userDao.updatePreferences(
          const UserPreferencesCompanion(
            onboardingCompleted: Value<bool>(true),
          ),
        );
  }

  Future<void> resetOnboarding() async {
    state = false;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.prefOnboardingDone, false);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

/// Bridges Riverpod [onboardingCompletedProvider] updates to [GoRouter.refresh].
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<bool>(onboardingCompletedProvider, (bool? _, bool __) {
      notifyListeners();
    });
  }
}

/// Application router with stateful 5-tab navigation shell and onboarding guard.
final appRouterProvider = Provider<GoRouter>((Ref ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final done = ref.read(onboardingCompletedProvider);
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!done && !onOnboarding) {
        return '/onboarding';
      }
      if (done && onOnboarding) {
        return '/home';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/onboarding',
        builder: (BuildContext context, GoRouterState state) =>
            const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell navigationShell,
        ) {
          return ZikrScaffoldShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                builder: (BuildContext context, GoRouterState state) =>
                    const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/quran',
                builder: (BuildContext context, GoRouterState state) =>
                    const QuranHubScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'read',
                    builder: (BuildContext context, GoRouterState state) {
                      final page = int.tryParse(
                            state.uri.queryParameters['page'] ?? '',
                          ) ??
                          1;
                      final surah = int.tryParse(
                        state.uri.queryParameters['surah'] ?? '',
                      );
                      final ayah = int.tryParse(
                        state.uri.queryParameters['ayah'] ?? '',
                      );
                      return MushafReaderScreen(
                        initialPage: page,
                        initialSurahId: surah,
                        initialAyahNumber: ayah,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'bookmarks',
                    builder: (BuildContext context, GoRouterState state) =>
                        const QuranBookmarksScreen(),
                  ),
                  GoRoute(
                    path: 'khatam',
                    builder: (BuildContext context, GoRouterState state) =>
                        const KhatamPlannerScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/prayer',
                builder: (BuildContext context, GoRouterState state) =>
                    const PrayerHubScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'qibla',
                    builder: (BuildContext context, GoRouterState state) =>
                        const QiblaCompassScreen(),
                  ),
                  GoRoute(
                    path: 'qada',
                    builder: (BuildContext context, GoRouterState state) =>
                        const QadaTrackerScreen(),
                  ),
                  GoRoute(
                    path: 'calendar',
                    builder: (BuildContext context, GoRouterState state) =>
                        const HijriCalendarScreen(),
                  ),
                  GoRoute(
                    path: 'zakat',
                    builder: (BuildContext context, GoRouterState state) =>
                        const ZakatCalculatorScreen(),
                  ),
                  GoRoute(
                    path: 'learn',
                    builder: (BuildContext context, GoRouterState state) =>
                        const LearnHubScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (BuildContext context, GoRouterState state) =>
                        const PrayerSettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/adhkar',
                builder: (BuildContext context, GoRouterState state) =>
                    const AdhkarHubScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'tasbeeh',
                    builder: (BuildContext context, GoRouterState state) =>
                        const TasbeehScreen(),
                  ),
                  GoRoute(
                    path: 'hadith',
                    builder: (BuildContext context, GoRouterState state) =>
                        const HadithLibraryScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/more',
                builder: (BuildContext context, GoRouterState state) =>
                    const MoreHubScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'calendar',
                    builder: (BuildContext context, GoRouterState state) =>
                        const HijriCalendarScreen(),
                  ),
                  GoRoute(
                    path: 'zakat',
                    builder: (BuildContext context, GoRouterState state) =>
                        const ZakatCalculatorScreen(),
                  ),
                  GoRoute(
                    path: 'learn',
                    builder: (BuildContext context, GoRouterState state) =>
                        const LearnHubScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (BuildContext context, GoRouterState state) =>
                        const SettingsScreen(),
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'themes',
                        builder: (BuildContext context, GoRouterState state) =>
                            const ThemePickerScreen(),
                      ),
                      GoRoute(
                        path: 'privacy',
                        builder: (BuildContext context, GoRouterState state) =>
                            const PrivacyScreen(),
                      ),
                      GoRoute(
                        path: 'plus',
                        builder: (BuildContext context, GoRouterState state) =>
                            const DailyZikrPlusScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
