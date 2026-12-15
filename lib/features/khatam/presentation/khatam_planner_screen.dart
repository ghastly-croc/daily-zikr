import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../../khatam/domain/khatam_pacing_service.dart';
import '../../quran/presentation/quran_providers.dart';

/// Dynamic Khatam Planner screen supporting 30-day, Ramadan, and custom targets.
class KhatamPlannerScreen extends ConsumerStatefulWidget {
  const KhatamPlannerScreen({super.key});

  @override
  ConsumerState<KhatamPlannerScreen> createState() =>
      _KhatamPlannerScreenState();
}

class _KhatamPlannerScreenState extends ConsumerState<KhatamPlannerScreen> {
  KhatamPreset _selectedPreset = KhatamPreset.thirtyDays;
  DateTime _customTargetDate = DateTime.now().add(const Duration(days: 45));

  ({DateTime startDate, DateTime targetDate}) _resolveWindow(DateTime now) {
    return switch (_selectedPreset) {
      KhatamPreset.thirtyDays => KhatamPacingService.computeThirtyDayWindow(now),
      KhatamPreset.ramadan => KhatamPacingService.computeRamadanWindow(now),
      KhatamPreset.custom => (
          startDate: KhatamPacingService.dateOnly(now),
          targetDate: KhatamPacingService.dateOnly(_customTargetDate),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activePlanAsync = ref.watch(activeKhatamPlanProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.khatamTitle)),
      body: activePlanAsync.when(
        data: (KhatamPlan? plan) {
          if (plan == null) {
            return _buildSetupView(context);
          }
          return _buildActivePlanView(context, plan);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) =>
            Center(child: Text(err.toString())),
      ),
    );
  }

  Widget _buildSetupView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final now = DateTime.now();
    final window = _resolveWindow(now);
    final preview = KhatamPacingService.computeSnapshot(
      pagesCompleted: 0,
      startDate: window.startDate,
      targetDate: window.targetDate,
      today: now,
    );

    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        Text(l10n.khatamSetupTitle, style: textTheme.headlineSmall),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ChoiceChip(
              label: Text(l10n.khatamPreset30Days),
              selected: _selectedPreset == KhatamPreset.thirtyDays,
              onSelected: (_) =>
                  setState(() => _selectedPreset = KhatamPreset.thirtyDays),
            ),
            ChoiceChip(
              label: Text(l10n.khatamPresetRamadan),
              selected: _selectedPreset == KhatamPreset.ramadan,
              onSelected: (_) =>
                  setState(() => _selectedPreset = KhatamPreset.ramadan),
            ),
            ChoiceChip(
              label: Text(l10n.khatamPresetCustom),
              selected: _selectedPreset == KhatamPreset.custom,
              onSelected: (_) =>
                  setState(() => _selectedPreset = KhatamPreset.custom),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CalmCard(
          onTap: _selectedPreset == KhatamPreset.custom
              ? () => unawaited(_pickCustomDate(context))
              : null,
          child: Row(
            children: <Widget>[
              Icon(Icons.event_available_outlined, color: tokens.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.khatamTargetDateLabel,
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat.yMMMd(locale.languageCode)
                          .format(window.targetDate),
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              Text(
                l10n.khatamPagesPerDay(preview.todayTargetPages),
                style: AppTypography.tabularMetric(
                  base: textTheme.labelLarge ?? const TextStyle(),
                ).copyWith(color: tokens.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: () {
              final title = switch (_selectedPreset) {
                KhatamPreset.thirtyDays => l10n.khatamPreset30Days,
                KhatamPreset.ramadan => l10n.khatamPresetRamadan,
                KhatamPreset.custom => l10n.khatamPresetCustom,
              };
              unawaited(
                ref.read(quranControllerProvider.notifier).createKhatamPlan(
                      preset: _selectedPreset,
                      title: title,
                      startDate: window.startDate,
                      targetDate: window.targetDate,
                    ),
              );
            },
            child: Text(l10n.khatamCreatePlan),
          ),
        ),
      ],
    );
  }

  Widget _buildActivePlanView(BuildContext context, KhatamPlan plan) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final readingProgress = ref.watch(readingProgressProvider).asData?.value;

    final today = DateTime.now();
    final snapshot = KhatamPacingService.computeSnapshot(
      pagesCompleted: plan.currentPage,
      startDate: KhatamPacingService.parseIso(plan.startDateIso),
      targetDate: KhatamPacingService.parseIso(plan.targetDateIso),
      today: today,
    );

    final startJuz = KhatamPacingService.juzForPage(snapshot.todayStartPage);
    final endJuz = KhatamPacingService.juzForPage(snapshot.todayEndPage);
    final juzBadge = startJuz == endJuz
        ? l10n.quranJuzLabel(startJuz)
        : '${l10n.quranJuzLabel(startJuz)}–$endJuz';

    final paceStatusText = snapshot.aheadBehindPages > 0
        ? l10n.khatamAheadBy(snapshot.aheadBehindPages)
        : snapshot.aheadBehindPages < 0
            ? l10n.khatamBehindBy(snapshot.aheadBehindPages.abs())
            : l10n.khatamOnTrack;

    final paceStatusColor = snapshot.aheadBehindPages > 0
        ? tokens.success
        : snapshot.aheadBehindPages < 0
            ? tokens.warning
            : tokens.primary;

    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        CalmCard(
          backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
          borderColor: tokens.primary.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      snapshot.isCompleted
                          ? l10n.khatamCompletedTitle
                          : l10n.khatamTodayTarget,
                      style: textTheme.labelLarge?.copyWith(color: tokens.primary),
                    ),
                  ),
                  Text(
                    juzBadge,
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.accentGold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!snapshot.isCompleted)
                Text(
                  l10n.khatamPageRange(
                    snapshot.todayStartPage,
                    snapshot.todayEndPage,
                  ),
                  style: AppTypography.tabularMetric(
                    base: textTheme.headlineMedium ?? const TextStyle(),
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                '${l10n.khatamPagesPerDay(snapshot.todayTargetPages)} · ${DateFormat.yMMMd(locale.languageCode).format(KhatamPacingService.parseIso(plan.targetDateIso))}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: snapshot.progressFraction,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.khatamProgressSummary(snapshot.pagesCompleted),
                      style: textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    '${(snapshot.progressFraction * 100).round()}%',
                    style: AppTypography.tabularMetric(
                      base: textTheme.labelMedium ?? const TextStyle(),
                    ).copyWith(color: tokens.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                paceStatusText,
                style: textTheme.labelMedium?.copyWith(color: paceStatusColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Interactive progress stepper + direct jump into Mushaf page
        CalmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: plan.currentPage > 0
                        ? () => unawaited(
                              ref
                                  .read(quranControllerProvider.notifier)
                                  .updateKhatamPages(
                                    planId: plan.id,
                                    completedPages: plan.currentPage - 1,
                                  ),
                            )
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    label: const Text('-1'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: plan.currentPage < 604
                        ? () => unawaited(
                              ref
                                  .read(quranControllerProvider.notifier)
                                  .updateKhatamPages(
                                    planId: plan.id,
                                    completedPages: plan.currentPage + 1,
                                  ),
                            )
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('+1'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Slider(
                value: plan.currentPage.toDouble(),
                min: 0,
                max: 604,
                divisions: 604,
                label: '${plan.currentPage}',
                onChanged: (double val) {
                  unawaited(
                    ref
                        .read(quranControllerProvider.notifier)
                        .updateKhatamPages(
                          planId: plan.id,
                          completedPages: val.round(),
                        ),
                  );
                },
              ),
              if (readingProgress != null &&
                  readingProgress.pageNumber != plan.currentPage) ...<Widget>[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => unawaited(
                      ref
                          .read(quranControllerProvider.notifier)
                          .updateKhatamPages(
                            planId: plan.id,
                            completedPages: readingProgress.pageNumber,
                          ),
                    ),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(
                      l10n.khatamSyncWithReader(readingProgress.pageNumber),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => unawaited(
                    context.push('/quran/read?page=${snapshot.todayStartPage}'),
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text(
                    l10n.quranPageLabel(snapshot.todayStartPage),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () => unawaited(
            ref.read(userDatabaseProvider).userDao.deactivateKhatamPlan(plan.id),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(l10n.khatamResetPlan),
        ),
      ],
    );
  }

  Future<void> _pickCustomDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _customTargetDate.isAfter(now)
          ? _customTargetDate
          : now.add(const Duration(days: 30)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 1095)),
    );
    if (picked != null && mounted) {
      setState(() => _customTargetDate = picked);
    }
  }
}
