import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../data/prayer_calculation_service.dart';
import '../domain/prayer_models.dart';
import 'city_search_sheet.dart';
import 'prayer_l10n.dart';
import 'prayer_providers.dart';
import 'prayer_settings_screen.dart';

/// Main Prayer & Azan tab: next-prayer countdown, schedule, Qibla, and Qada.
class PrayerHubScreen extends ConsumerWidget {
  const PrayerHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);

    final settings = ref.watch(prayerSettingsProvider).asData?.value;
    final schedulePair = ref.watch(prayerSchedulePairProvider);
    final todayLogs = ref.watch(todayPrayerLogsProvider).asData?.value ??
        <PrayerId, PrayerLogStatus>{};
    final totalQada = ref.watch(totalQadaRemainingProvider).asData?.value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navPrayer),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.qiblaTitle,
            onPressed: () => unawaited(context.push('/prayer/qibla')),
            icon: const Icon(Icons.explore_outlined),
          ),
          IconButton(
            tooltip: l10n.qadaTrackerTitle,
            onPressed: () => unawaited(context.push('/prayer/qada')),
            icon: const Icon(Icons.checklist_rounded),
          ),
          IconButton(
            tooltip: l10n.prayerSettingsTitle,
            onPressed: () => unawaited(context.push('/prayer/settings')),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: schedulePair == null
          ? _LocationSetupEmptyState(l10n: l10n)
          : _PrayerScheduleBody(
              settings: settings!,
              todaySchedule: schedulePair.today,
              tomorrowSchedule: schedulePair.tomorrow,
              todayLogs: todayLogs,
              totalQada: totalQada,
              localeCode: locale.languageCode,
              tokens: tokens,
              textTheme: textTheme,
            ),
    );
  }
}

class _LocationSetupEmptyState extends ConsumerWidget {
  const _LocationSetupEmptyState({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        CalmCard(
          padding: const EdgeInsetsDirectional.all(22),
          child: Column(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 30,
                  color: tokens.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.locationSelectTitle,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.locationNotSetPrompt,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => unawaited(showCitySearchSheet(context)),
                  icon: const Icon(Icons.search_rounded),
                  label: Text(l10n.locationSelectTitle),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrayerScheduleBody extends ConsumerWidget {
  const _PrayerScheduleBody({
    required this.settings,
    required this.todaySchedule,
    required this.tomorrowSchedule,
    required this.todayLogs,
    required this.totalQada,
    required this.localeCode,
    required this.tokens,
    required this.textTheme,
  });

  final PrayerSettingsData settings;
  final DailyPrayerSchedule todaySchedule;
  final DailyPrayerSchedule tomorrowSchedule;
  final Map<PrayerId, PrayerLogStatus> todayLogs;
  final int totalQada;
  final String localeCode;
  final ZikrPaletteTokens tokens;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockTickerProvider).asData?.value ?? DateTime.now();
    final nextInfo = PrayerCalculationService.resolveNextPrayer(
      today: todaySchedule,
      tomorrow: tomorrowSchedule,
      now: now,
    );
    final notifyConfig = PrayerNotifyConfig.fromJsonString(
      settings.perPrayerNotifyJson,
    );
    final todayIso = todaySchedule.dateIso;

    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        // Next Prayer Hero Card
        CalmCard(
          backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
          borderColor: tokens.primary.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    l10n.nextPrayerLabel,
                    style: textTheme.labelLarge?.copyWith(color: tokens.primary),
                  ),
                  const Spacer(),
                  ActionChip(
                    avatar: Icon(
                      settings.locationMode == 'gps'
                          ? Icons.my_location_rounded
                          : Icons.location_city_rounded,
                      size: 16,
                      color: tokens.primary,
                    ),
                    label: Text(
                      settings.cityDisplayName ?? l10n.locationSelectTitle,
                    ),
                    onPressed: () => unawaited(showCitySearchSheet(context)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      localizedPrayerName(l10n, nextInfo.prayer),
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  InvariantDirection(
                    child: Text(
                      formatPrayerClock(nextInfo.time, localeCode),
                      style: AppTypography.tabularMetric(
                        base: textTheme.titleLarge ?? const TextStyle(),
                      ).copyWith(color: tokens.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.nextPrayerIn(formatCountdown(nextInfo.remaining)),
                style: AppTypography.tabularMetric(
                  base: textTheme.titleMedium ?? const TextStyle(),
                ).copyWith(color: tokens.accentGold),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => unawaited(context.push('/prayer/qibla')),
                      icon: const Icon(Icons.explore_outlined, size: 18),
                      label: Text(l10n.prayerOpenQibla),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => unawaited(context.push('/prayer/qada')),
                      icon: const Icon(Icons.checklist_rounded, size: 18),
                      label: Text(
                        '${l10n.prayerOpenQada} ($totalQada)',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(l10n.prayerScheduleTitle, style: textTheme.titleMedium),
        const SizedBox(height: 10),

        ...PrayerId.values.map((PrayerId prayer) {
          final isNext = nextInfo.prayer == prayer &&
              nextInfo.time.day == todaySchedule.timeFor(prayer).day;
          final time = todaySchedule.timeFor(prayer);
          final pref = notifyConfig.forPrayer(prayer);
          final status = todayLogs[prayer] ?? PrayerLogStatus.unlogged;

          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: CalmCard(
              borderColor: isNext ? tokens.primary : tokens.borderSubtle,
              backgroundColor:
                  isNext ? tokens.primarySoft.withValues(alpha: 0.35) : null,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    tooltip: localizedNotifyModeName(l10n, pref.mode),
                    onPressed: () => unawaited(
                      showPrayerNotifySheet(
                        context: context,
                        prayer: prayer,
                        currentPref: pref,
                      ),
                    ),
                    icon: Icon(
                      notifyIconForMode(pref.mode),
                      size: 20,
                      color: pref.mode == PrayerNotifyMode.off
                          ? tokens.textMuted
                          : tokens.primary,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          localizedPrayerName(l10n, prayer),
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight:
                                isNext ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        if (prayer.isObligatory)
                          GestureDetector(
                            onTap: () => unawaited(
                              _cyclePrayerStatus(
                                ref: ref,
                                dateIso: todayIso,
                                prayer: prayer,
                                current: status,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(top: 2),
                              child: Text(
                                localizedPrayerStatus(l10n, status),
                                style: textTheme.labelSmall?.copyWith(
                                  color: _statusColor(status, tokens),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  InvariantDirection(
                    child: Text(
                      formatPrayerClock(time, localeCode),
                      style: AppTypography.tabularMetric(
                        base: textTheme.titleMedium ?? const TextStyle(),
                      ).copyWith(
                        color: isNext ? tokens.primary : tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _cyclePrayerStatus({
    required WidgetRef ref,
    required String dateIso,
    required PrayerId prayer,
    required PrayerLogStatus current,
  }) async {
    final next = switch (current) {
      PrayerLogStatus.unlogged => PrayerLogStatus.onTime,
      PrayerLogStatus.onTime => PrayerLogStatus.late,
      PrayerLogStatus.late => PrayerLogStatus.missed,
      PrayerLogStatus.missed => PrayerLogStatus.unlogged,
    };
    await ref.read(prayerControllerProvider.notifier).logPrayerStatus(
          dateIso: dateIso,
          prayer: prayer,
          status: next,
        );
  }

  static Color _statusColor(PrayerLogStatus status, ZikrPaletteTokens tokens) {
    return switch (status) {
      PrayerLogStatus.onTime => tokens.success,
      PrayerLogStatus.late => tokens.warning,
      PrayerLogStatus.missed => tokens.error,
      PrayerLogStatus.unlogged => tokens.textMuted,
    };
  }
}
