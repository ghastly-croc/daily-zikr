import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core_imports.dart';
import '../calendar/domain/hijri_calendar_service.dart';
import '../quran/presentation/quran_providers.dart';

/// Utilities & Settings hub (Hijri Calendar, Zakat, Learn, App Settings).
class MoreHubScreen extends ConsumerWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final hijriToday = HijriCalendarService.adjustedHijri(
      DateTime.now(),
      offsetDays: prefs?.hijriOffsetDays ?? 0,
    );

    final utilities = <({
      IconData icon,
      String title,
      String subtitle,
      String route,
    })>[
      (
        icon: Icons.calendar_month_outlined,
        title: l10n.moreCalendarTitle,
        subtitle: HijriCalendarService.formatHijriDate(
          hijriToday,
          locale.languageCode,
        ),
        route: '/more/calendar',
      ),
      (
        icon: Icons.calculate_outlined,
        title: l10n.moreZakatTitle,
        subtitle: l10n.zakatDueLabel,
        route: '/more/zakat',
      ),
      (
        icon: Icons.school_outlined,
        title: l10n.moreLearnTitle,
        subtitle:
            '${l10n.learnTopicWudu} · ${l10n.learnTopicSalah} · ${l10n.learnTopicTajweed}',
        route: '/more/learn',
      ),
      (
        icon: Icons.settings_outlined,
        title: l10n.moreSettingsTitle,
        subtitle: '${l10n.settingsAppearance} · ${l10n.settingsLanguage}',
        route: '/more/settings',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreUtilitiesTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          ...utilities.map((item) {
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 12),
              child: CalmCard(
                onTap: () => unawaited(context.push(item.route)),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: tokens.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(item.title, style: textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(item.subtitle, style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                    DirectionalChevron(color: tokens.textMuted),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          const GuardedAdBanner(zone: AdPlacementZone.utilitiesHub),
        ],
      ),
    );
  }
}
