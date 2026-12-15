import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../../prayer/data/prayer_calculation_service.dart';
import '../domain/adhkar_hadith_models.dart';
import 'adhkar_deck_screen.dart';
import 'adhkar_providers.dart';

/// Module C hub: Morning/Evening/Post-Salah Adhkar, Mood/Daily Duas, Tasbeeh, Hadith.
class AdhkarHubScreen extends ConsumerStatefulWidget {
  const AdhkarHubScreen({super.key});

  @override
  ConsumerState<AdhkarHubScreen> createState() => _AdhkarHubScreenState();
}

class _AdhkarHubScreenState extends ConsumerState<AdhkarHubScreen> {
  bool _showMoodTab = true;
  String? _selectedMoodKey = 'anxious';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final todayIso = PrayerCalculationService.formatDateIso(DateTime.now());
    final progressMap = ref.watch(todayAdhkarProgressProvider).asData?.value ??
        const <int, AdhkarDailyProgressData>{};

    final adhkarCollections = <({int id, String title, IconData icon})>[
      (id: 1, title: l10n.adhkarMorning, icon: Icons.wb_twilight_rounded),
      (id: 2, title: l10n.adhkarEvening, icon: Icons.nights_stay_outlined),
      (id: 3, title: l10n.adhkarPostSalah, icon: Icons.mosque_outlined),
    ];

    final moods = <({String key, String label})>[
      (key: 'anxious', label: l10n.moodAnxious),
      (key: 'grateful', label: l10n.moodGrateful),
      (key: 'sad', label: l10n.moodSad),
      (key: 'forgiveness', label: l10n.moodForgiveness),
      (key: 'hopeful', label: l10n.moodHopeful),
    ];

    final duasAsync = _showMoodTab
        ? ref.watch(
            moodDuasProvider(
              (moodKey: _selectedMoodKey, langCode: locale.languageCode),
            ),
          )
        : ref.watch(dailyDuasProvider(locale.languageCode));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAdhkar)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          // Morning / Evening / Post-Salah Adhkar Decks
          ...adhkarCollections.map((({int id, String title, IconData icon}) deck) {
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: CalmCard(
                onTap: () => unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => AdhkarDeckScreen(
                        categoryId: deck.id,
                        title: deck.title,
                      ),
                    ),
                  ),
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(deck.icon, color: tokens.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(deck.title, style: textTheme.titleMedium),
                    ),
                    DirectionalChevron(color: tokens.textMuted),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),

          // Quick entries for Tasbeeh Counter & Hadith Library
          Row(
            children: <Widget>[
              Expanded(
                child: CalmCard(
                  backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
                  onTap: () => unawaited(context.push('/adhkar/tasbeeh')),
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.touch_app_outlined, color: tokens.primary),
                      const SizedBox(height: 8),
                      Text(l10n.tasbeehTitle, style: textTheme.titleSmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CalmCard(
                  backgroundColor: tokens.surface,
                  onTap: () => unawaited(context.push('/adhkar/hadith')),
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.library_books_outlined, color: tokens.accentGold),
                      const SizedBox(height: 8),
                      Text(l10n.hadithTitle, style: textTheme.titleSmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Daily Duas vs "Duas for how you feel" Mood Switcher
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                  value: true,
                  label: Text(l10n.adhkarMoodTab),
                ),
                ButtonSegment<bool>(
                  value: false,
                  label: Text(l10n.adhkarDailyTab),
                ),
              ],
              selected: <bool>{_showMoodTab},
              onSelectionChanged: (Set<bool> next) {
                setState(() => _showMoodTab = next.first);
              },
            ),
          ),
          const SizedBox(height: 12),

          if (_showMoodTab) ...<Widget>[
            Text(l10n.adhkarMoodPrompt, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: moods.map((({String key, String label}) m) {
                return ChoiceChip(
                  label: Text(m.label),
                  selected: _selectedMoodKey == m.key,
                  onSelected: (_) => setState(() => _selectedMoodKey = m.key),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 14),
          ],

          duasAsync.when(
            data: (List<LocalizedDuaItem> items) {
              return Column(
                children: items.map((LocalizedDuaItem item) {
                  final prog = progressMap[item.dua.id];
                  final current = prog?.currentCount ?? 0;
                  final target = item.dua.repeatTarget;

                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 12),
                    child: DuaTapCard(
                      item: item,
                      currentCount: current,
                      targetCount: target,
                      tapHint: l10n.adhkarTapToCount,
                      completedLabel: l10n.adhkarCompletedBadge,
                      resetTooltip: l10n.adhkarResetCounter,
                      onTapCount: () async {
                        final done = await ref
                            .read(userDatabaseProvider)
                            .userDao
                            .incrementAdhkarTap(
                              dateIso: todayIso,
                              duaId: item.dua.id,
                              targetCount: target,
                            );
                        await (done
                            ? HapticFeedback.mediumImpact()
                            : HapticFeedback.lightImpact());
                      },
                      onReset: () => unawaited(
                        ref.read(userDatabaseProvider).userDao.resetAdhkarTap(
                              dateIso: todayIso,
                              duaId: item.dua.id,
                              targetCount: target,
                            ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object err, StackTrace _) => Text(err.toString()),
          ),
        ],
      ),
    );
  }
}
