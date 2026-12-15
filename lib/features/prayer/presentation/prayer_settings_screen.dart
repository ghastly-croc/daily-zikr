import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core_imports.dart';
import '../domain/prayer_models.dart';
import 'prayer_l10n.dart';
import 'prayer_providers.dart';

/// Configures calculation method, Asr madhab, high latitude, and per-prayer Azan alerts.
class PrayerSettingsScreen extends ConsumerWidget {
  const PrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(prayerSettingsProvider).asData?.value;
    final controller = ref.read(prayerControllerProvider.notifier);
    final notificationService = ref.watch(prayerNotificationServiceProvider);

    final activeMethod = PrayerCalcMethod.fromStorageKey(settings?.calcMethod);
    final activeAsr = AsrJuristicMethod.fromStorageKey(settings?.asrMethod);
    final activeHighLat =
        HighLatRuleOption.fromStorageKey(settings?.highLatRule);
    final notifyConfig =
        PrayerNotifyConfig.fromJsonString(settings?.perPrayerNotifyJson);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.prayerSettingsTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          Text(l10n.calcMethodTitle, style: textTheme.titleMedium),
          const SizedBox(height: 10),
          CalmCard(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<PrayerCalcMethod>(
                isExpanded: true,
                value: activeMethod,
                items: PrayerCalcMethod.values
                    .map(
                      (PrayerCalcMethod method) =>
                          DropdownMenuItem<PrayerCalcMethod>(
                        value: method,
                        child: Text(localizedCalcMethodName(l10n, method)),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (PrayerCalcMethod? next) {
                  if (next != null) {
                    unawaited(controller.updateCalculationMethod(next, l10n));
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.asrMethodTitle, style: textTheme.titleMedium),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AsrJuristicMethod>(
              showSelectedIcon: false,
              segments: <ButtonSegment<AsrJuristicMethod>>[
                ButtonSegment<AsrJuristicMethod>(
                  value: AsrJuristicMethod.standard,
                  label: Text(l10n.asrMethodStandard),
                ),
                ButtonSegment<AsrJuristicMethod>(
                  value: AsrJuristicMethod.hanafi,
                  label: Text(l10n.asrMethodHanafi),
                ),
              ],
              selected: <AsrJuristicMethod>{activeAsr},
              onSelectionChanged: (Set<AsrJuristicMethod> next) {
                unawaited(controller.updateAsrMethod(next.first, l10n));
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.highLatTitle, style: textTheme.titleMedium),
          const SizedBox(height: 10),
          CalmCard(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<HighLatRuleOption>(
                isExpanded: true,
                value: activeHighLat,
                items: HighLatRuleOption.values
                    .map(
                      (HighLatRuleOption rule) =>
                          DropdownMenuItem<HighLatRuleOption>(
                        value: rule,
                        child: Text(localizedHighLatRuleName(l10n, rule)),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (HighLatRuleOption? next) {
                  if (next != null) {
                    unawaited(controller.updateHighLatRule(next, l10n));
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.notifySettingsTitle,
                  style: textTheme.titleMedium,
                ),
              ),
              StreamBuilder<PlayerState>(
                stream: notificationService.playerStateStream,
                builder: (
                  BuildContext context,
                  AsyncSnapshot<PlayerState> snap,
                ) {
                  final isPlaying = snap.data?.playing == true &&
                      snap.data?.processingState != ProcessingState.completed;
                  return TextButton.icon(
                    onPressed: () {
                      if (isPlaying) {
                        unawaited(notificationService.stopAudio());
                      } else {
                        unawaited(
                          notificationService.playAudioPreview(fullAzan: true),
                        );
                      }
                    },
                    icon: Icon(
                      isPlaying
                          ? Icons.stop_circle_outlined
                          : Icons.volume_up_outlined,
                      size: 18,
                    ),
                    label: Text(
                      isPlaying
                          ? l10n.notifyStopAudio
                          : l10n.notifyTestAzanAudio,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...PrayerId.values.map((PrayerId prayer) {
            final pref = notifyConfig.forPrayer(prayer);
            final preLabel = pref.preReminderMinutes > 0
                ? l10n.notifyPreReminderMinutes(pref.preReminderMinutes)
                : l10n.notifyPreReminderOff;

            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: CalmCard(
                onTap: () => unawaited(
                  showPrayerNotifySheet(
                    context: context,
                    prayer: prayer,
                    currentPref: pref,
                  ),
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      notifyIconForMode(pref.mode),
                      color: pref.mode == PrayerNotifyMode.off
                          ? tokens.textMuted
                          : tokens.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            localizedPrayerName(l10n, prayer),
                            style: textTheme.titleSmall,
                          ),
                          Text(
                            '${localizedNotifyModeName(l10n, pref.mode)} · ${l10n.notifyPreReminder}: $preLabel',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    DirectionalChevron(color: tokens.textMuted),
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

IconData notifyIconForMode(PrayerNotifyMode mode) {
  return switch (mode) {
    PrayerNotifyMode.fullAzan => Icons.volume_up_rounded,
    PrayerNotifyMode.shortAlert => Icons.notifications_active_outlined,
    PrayerNotifyMode.silent => Icons.notifications_paused_outlined,
    PrayerNotifyMode.off => Icons.notifications_off_outlined,
  };
}

/// Opens a focused bottom sheet to configure one prayer's alert & pre-reminder.
Future<void> showPrayerNotifySheet({
  required BuildContext context,
  required PrayerId prayer,
  required PrayerNotifyPreference currentPref,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => _PrayerNotifySheet(
      prayer: prayer,
      initialPref: currentPref,
    ),
  );
}

class _PrayerNotifySheet extends ConsumerStatefulWidget {
  const _PrayerNotifySheet({
    required this.prayer,
    required this.initialPref,
  });

  final PrayerId prayer;
  final PrayerNotifyPreference initialPref;

  @override
  ConsumerState<_PrayerNotifySheet> createState() => _PrayerNotifySheetState();
}

class _PrayerNotifySheetState extends ConsumerState<_PrayerNotifySheet> {
  late PrayerNotifyPreference _pref;

  @override
  void initState() {
    super.initState();
    _pref = widget.initialPref;
  }

  Future<void> _save(PrayerNotifyPreference next) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _pref = next);
    final scheduledCount = await ref
        .read(prayerControllerProvider.notifier)
        .updatePrayerNotificationPreference(
          prayer: widget.prayer,
          preference: next,
          l10n: l10n,
        );
    if (!mounted) return;
    if (scheduledCount > 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.notifyScheduledNotice(scheduledCount))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    const preOptions = <int>[0, 5, 10, 15, 30];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              localizedPrayerName(l10n, widget.prayer),
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PrayerNotifyMode.values.map((PrayerNotifyMode mode) {
                final selected = _pref.mode == mode;
                return ChoiceChip(
                  label: Text(localizedNotifyModeName(l10n, mode)),
                  selected: selected,
                  onSelected: (_) => unawaited(
                    _save(_pref.copyWith(mode: mode)),
                  ),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.notifyPreReminder,
              style: textTheme.titleSmall?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: preOptions.map((int mins) {
                final selected = _pref.preReminderMinutes == mins;
                return ChoiceChip(
                  label: Text(
                    mins == 0
                        ? l10n.notifyPreReminderOff
                        : l10n.notifyPreReminderMinutes(mins),
                  ),
                  selected: selected,
                  onSelected: (_) => unawaited(
                    _save(_pref.copyWith(preReminderMinutes: mins)),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}
