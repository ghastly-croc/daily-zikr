import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../data/prayer_calculation_service.dart';
import '../domain/prayer_models.dart';
import 'prayer_l10n.dart';
import 'prayer_providers.dart';

/// Daily Prayer Tracker (On Time / Late / Missed) and Private Qada Log.
class QadaTrackerScreen extends ConsumerWidget {
  const QadaTrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);

    final selectedDate = ref.watch(selectedTrackerDateProvider);
    final dateNotifier = ref.read(selectedTrackerDateProvider.notifier);
    final dateIso = PrayerCalculationService.formatDateIso(selectedDate);
    final logsMap = ref.watch(selectedDatePrayerLogsProvider).asData?.value ??
        <PrayerId, PrayerLogStatus>{};
    final qadaCounters =
        ref.watch(qadaCountersListProvider).asData?.value ?? <QadaCounter>[];
    final controller = ref.read(prayerControllerProvider.notifier);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final canGoForward = selectedDate.isBefore(today);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.qadaTrackerTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          CalmCard(
            backgroundColor: tokens.primarySoft.withValues(alpha: 0.35),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.lock_outline_rounded, size: 18, color: tokens.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${l10n.qadaTrackerSubtitle}. ${l10n.qadaAutoTrackedHint}',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Date switcher for daily prayer status logging
          Row(
            children: <Widget>[
              Text(l10n.prayerTrackerTitle, style: textTheme.titleMedium),
              const Spacer(),
              IconButton(
                onPressed: () => dateNotifier.shiftDays(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat.yMMMd(locale.languageCode).format(selectedDate),
                style: textTheme.titleSmall,
              ),
              IconButton(
                onPressed: canGoForward ? () => dateNotifier.shiftDays(1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...PrayerId.obligatory.map((PrayerId prayer) {
            final status = logsMap[prayer] ?? PrayerLogStatus.unlogged;
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: CalmCard(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      localizedPrayerName(l10n, prayer),
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <PrayerLogStatus>[
                        PrayerLogStatus.onTime,
                        PrayerLogStatus.late,
                        PrayerLogStatus.missed,
                      ].map((PrayerLogStatus option) {
                        final isSelected = status == option;
                        return ChoiceChip(
                          label: Text(localizedPrayerStatus(l10n, option)),
                          selected: isSelected,
                          onSelected: (bool tapped) {
                            final nextStatus =
                                tapped ? option : PrayerLogStatus.unlogged;
                            unawaited(
                              controller.logPrayerStatus(
                                dateIso: dateIso,
                                prayer: prayer,
                                status: nextStatus,
                              ),
                            );
                          },
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 20),
          Text(l10n.qadaSummaryLabel, style: textTheme.titleMedium),
          const SizedBox(height: 10),

          ...qadaCounters.map((QadaCounter counter) {
            final prayer = PrayerId.fromStorageKey(counter.prayerName);
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: CalmCard(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            localizedPrayerName(l10n, prayer),
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.qadaCompletedLabel(counter.completedTotal),
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          '${counter.remainingCount}',
                          style: AppTypography.tabularMetric(
                            base: textTheme.titleLarge ?? const TextStyle(),
                          ).copyWith(color: tokens.primary),
                        ),
                        Text(
                          l10n.qadaRemainingLabel,
                          style: textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      tooltip: l10n.qadaCompleteOne,
                      onPressed: counter.remainingCount > 0
                          ? () => unawaited(controller.completeOneQada(prayer))
                          : null,
                      icon: const Icon(Icons.check_rounded, size: 18),
                    ),
                    const SizedBox(width: 4),
                    IconButton.outlined(
                      tooltip: l10n.qadaAddOne,
                      onPressed: () =>
                          unawaited(controller.addOneMissedQada(prayer)),
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
