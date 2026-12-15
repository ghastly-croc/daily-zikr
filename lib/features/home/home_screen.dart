import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/database/content_db/content_tables.dart' show Surah;
import '../../core/database/user_db/user_database.dart';
import '../../core_imports.dart';
import '../calendar/domain/hijri_calendar_service.dart';
import '../khatam/domain/khatam_pacing_service.dart';
import '../prayer/data/prayer_calculation_service.dart';
import '../prayer/presentation/prayer_l10n.dart';
import '../prayer/presentation/prayer_providers.dart';
import '../quran/presentation/quran_providers.dart';
import '../settings/widgets/theme_palette_selector.dart';

/// Calm daily dashboard uniting reading resume, prayer preview, and Adhkar.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final themeState = ref.watch(themeProvider);
    final progressAsync = ref.watch(readingProgressProvider);
    final surahsAsync = ref.watch(surahsListProvider);
    final qadaTotalAsync = ref.watch(totalQadaRemainingProvider);
    final locale = ref.watch(localeProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final hijriToday = HijriCalendarService.adjustedHijri(
      DateTime.now(),
      offsetDays: prefs?.hijriOffsetDays ?? 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.homeGreeting,
              style: textTheme.titleLarge,
            ),
            Text(
              HijriCalendarService.formatHijriDate(
                hijriToday,
                locale.languageCode,
              ),
              style: textTheme.bodySmall?.copyWith(color: tokens.accentGold),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => unawaited(context.push('/more/settings')),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          // Continue where you left off (live from Drift UserDB + ContentDB)
          CalmCard(
            backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
            borderColor: tokens.primary.withValues(alpha: 0.25),
            onTap: () {
              final progress = progressAsync.asData?.value;
              unawaited(
                context.push(
                  '/quran/read?page=${progress?.pageNumber ?? 1}&surah=${progress?.surahId ?? 1}&ayah=${progress?.ayahNumber ?? 1}',
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.bookmark_rounded, color: tokens.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.homeContinueReading,
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.primary,
                        ),
                      ),
                    ),
                    DirectionalChevron(color: tokens.primary),
                  ],
                ),
                const SizedBox(height: 12),
                MushafDirection(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
                      style: AppTypography.mushafArabic(
                        fontSize: 24,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                progressAsync.when(
                  data: (progress) {
                    final surahId = progress?.surahId ?? 1;
                    final ayah = progress?.ayahNumber ?? 1;
                    final page = progress?.pageNumber ?? 1;
                    final surahName = surahsAsync.maybeWhen(
                      data: (List<Surah> surahs) {
                        for (final s in surahs) {
                          if (s.id == surahId) return s.nameTranslit;
                        }
                        return 'Al-Fatihah';
                      },
                      orElse: () => 'Al-Fatihah',
                    );
                    return Text(
                      l10n.homeSurahAyahPage(surahName, ayah, page),
                      style: AppTypography.tabularMetric(
                        base: textTheme.bodyMedium ?? const TextStyle(),
                      ),
                    );
                  },
                  loading: () => const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (Object _, StackTrace _) => Text(
                    l10n.homeSurahAyahPage('Al-Fatihah', 1, 1),
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Local-first privacy & theme status chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              Chip(
                avatar: Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: tokens.primary,
                ),
                label: Text(l10n.homeLocalPrivateBadge),
              ),
              Chip(
                avatar: Icon(
                  Icons.palette_outlined,
                  size: 16,
                  color: tokens.accentGold,
                ),
                label: Text(localizedPaletteName(l10n, themeState.paletteId)),
              ),
              qadaTotalAsync.maybeWhen(
                data: (int count) => Chip(
                  avatar: Icon(
                    Icons.history_toggle_off_rounded,
                    size: 16,
                    color: tokens.primary,
                  ),
                  label: Text(
                    '${l10n.qadaSummaryLabel}: ${l10n.totalCountLabel(count)}',
                  ),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(l10n.homeQuickActions, style: textTheme.titleMedium),
          const SizedBox(height: 12),

          const _HomePrayerCard(),
          const SizedBox(height: 12),
          const _HomeKhatamCard(),
          const SizedBox(height: 12),
          const _HomeAdhkarCard(),
        ],
      ),
    );
  }
}

class _HomePrayerCard extends ConsumerWidget {
  const _HomePrayerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final settings = ref.watch(prayerSettingsProvider).asData?.value;
    final schedulePair = ref.watch(prayerSchedulePairProvider);

    if (schedulePair == null || settings == null) {
      return CalmCard(
        onTap: () => context.go('/prayer'),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.access_time_rounded, color: tokens.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.homeNextPrayerTitle, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    l10n.locationNotSetPrompt,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            DirectionalChevron(color: tokens.textMuted),
          ],
        ),
      );
    }

    final now = ref.watch(clockTickerProvider).asData?.value ?? DateTime.now();
    final nextInfo = PrayerCalculationService.resolveNextPrayer(
      today: schedulePair.today,
      tomorrow: schedulePair.tomorrow,
      now: now,
    );

    return CalmCard(
      onTap: () => context.go('/prayer'),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.access_time_filled_rounded, color: tokens.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${localizedPrayerName(l10n, nextInfo.prayer)} · ${formatPrayerClock(nextInfo.time, locale.languageCode)}',
                  style: AppTypography.tabularMetric(
                    base: textTheme.titleMedium ?? const TextStyle(),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.nextPrayerIn(formatCountdown(nextInfo.remaining))} · ${settings.cityDisplayName ?? l10n.locationUsingGps}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.qiblaTitle,
            onPressed: () => unawaited(context.push('/prayer/qibla')),
            icon: Icon(Icons.explore_outlined, color: tokens.primary),
          ),
        ],
      ),
    );
  }
}

class _HomeKhatamCard extends ConsumerWidget {
  const _HomeKhatamCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final plan = ref.watch(activeKhatamPlanProvider).asData?.value;

    if (plan == null) {
      return CalmCard(
        onTap: () => unawaited(context.push('/quran/khatam')),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.track_changes_rounded, color: tokens.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.homeKhatamTitle, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(l10n.khatamSetupTitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            DirectionalChevron(color: tokens.textMuted),
          ],
        ),
      );
    }

    final snap = KhatamPacingService.computeSnapshot(
      pagesCompleted: plan.currentPage,
      startDate: KhatamPacingService.parseIso(plan.startDateIso),
      targetDate: KhatamPacingService.parseIso(plan.targetDateIso),
      today: DateTime.now(),
    );

    return CalmCard(
      onTap: () => unawaited(context.push('/quran/khatam')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.track_changes_rounded, color: tokens.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${l10n.homeKhatamTitle} · ${l10n.khatamPageRange(snap.todayStartPage, snap.todayEndPage)}',
                  style: textTheme.titleSmall,
                ),
              ),
              Text(
                '${(snap.progressFraction * 100).round()}%',
                style: AppTypography.tabularMetric(
                  base: textTheme.labelMedium ?? const TextStyle(),
                ).copyWith(color: tokens.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: snap.progressFraction,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.khatamProgressSummary(snap.pagesCompleted),
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HomeAdhkarCard extends StatelessWidget {
  const _HomeAdhkarCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return CalmCard(
      onTap: () => context.go('/adhkar'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.spa_outlined, color: tokens.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.homeAdhkarTitle, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.adhkarMorning} · ${l10n.adhkarEvening}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              DirectionalChevron(color: tokens.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => unawaited(context.push('/adhkar/tasbeeh')),
                  icon: const Icon(Icons.touch_app_outlined, size: 18),
                  label: Text(l10n.tasbeehTitle),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => unawaited(context.push('/adhkar/hadith')),
                  icon: const Icon(Icons.library_books_outlined, size: 18),
                  label: Text(l10n.hadithTitle),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
