import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../../prayer/data/prayer_calculation_service.dart';
import '../domain/adhkar_hadith_models.dart';
import 'adhkar_providers.dart';

/// Sacred Adhkar collection reader with tap-to-count repetition badges (zero ads).
class AdhkarDeckScreen extends ConsumerWidget {
  const AdhkarDeckScreen({
    super.key,
    required this.categoryId,
    required this.title,
  });

  final int categoryId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final duasAsync = ref.watch(
      categoryDuasProvider(
        (categoryId: categoryId, langCode: locale.languageCode),
      ),
    );
    final progressMap = ref.watch(todayAdhkarProgressProvider).asData?.value ??
        const <int, AdhkarDailyProgressData>{};
    final todayIso = PrayerCalculationService.formatDateIso(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: duasAsync.when(
        data: (List<LocalizedDuaItem> items) {
          return ListView.separated(
            padding: const EdgeInsetsDirectional.all(20),
            itemCount: items.length,
            separatorBuilder: (BuildContext _, int _) =>
                const SizedBox(height: 14),
            itemBuilder: (BuildContext context, int index) {
              final item = items[index];
              final prog = progressMap[item.dua.id];
              final current = prog?.currentCount ?? 0;
              final target = item.dua.repeatTarget;

              return DuaTapCard(
                item: item,
                currentCount: current,
                targetCount: target,
                tapHint: l10n.adhkarTapToCount,
                completedLabel: l10n.adhkarCompletedBadge,
                resetTooltip: l10n.adhkarResetCounter,
                onTapCount: () async {
                  final justCompleted = await ref
                      .read(userDatabaseProvider)
                      .userDao
                      .incrementAdhkarTap(
                        dateIso: todayIso,
                        duaId: item.dua.id,
                        targetCount: target,
                      );
                  if (justCompleted) {
                    await HapticFeedback.mediumImpact();
                  } else if (current < target) {
                    await HapticFeedback.lightImpact();
                  }
                },
                onReset: () => unawaited(
                  ref.read(userDatabaseProvider).userDao.resetAdhkarTap(
                        dateIso: todayIso,
                        duaId: item.dua.id,
                        targetCount: target,
                      ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) =>
            Center(child: Text(err.toString())),
      ),
    );
  }
}

/// Reusable interactive card displaying Arabic, transliteration, translation & counter.
class DuaTapCard extends StatelessWidget {
  const DuaTapCard({
    super.key,
    required this.item,
    required this.currentCount,
    required this.targetCount,
    required this.tapHint,
    required this.completedLabel,
    required this.resetTooltip,
    required this.onTapCount,
    required this.onReset,
  });

  final LocalizedDuaItem item;
  final int currentCount;
  final int targetCount;
  final String tapHint;
  final String completedLabel;
  final String resetTooltip;
  final VoidCallback onTapCount;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final completed = currentCount >= targetCount;

    return CalmCard(
      onTap: onTapCount,
      borderColor: completed ? tokens.success : tokens.borderSubtle,
      backgroundColor:
          completed ? tokens.primarySoft.withValues(alpha: 0.25) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.title,
                  style: textTheme.titleSmall?.copyWith(color: tokens.primary),
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: completed ? tokens.success : tokens.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  completed ? completedLabel : '$currentCount / $targetCount',
                  style: AppTypography.tabularMetric(
                    base: textTheme.labelMedium ?? const TextStyle(),
                  ).copyWith(
                    color: completed ? Colors.white : tokens.primary,
                  ),
                ),
              ),
              if (currentCount > 0)
                IconButton(
                  tooltip: resetTooltip,
                  onPressed: onReset,
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: tokens.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          MushafDirection(
            child: Text(
              item.dua.textAr,
              style: AppTypography.adhkarArabic(
                fontSize: 23,
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.dua.transliteration,
            style: textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(item.translation, style: textTheme.bodyMedium),
          if (item.virtue != null && item.virtue!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              item.virtue!,
              style: textTheme.labelSmall?.copyWith(color: tokens.accentGold),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.dua.sourceRef,
                  style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
              ),
              if (!completed)
                Text(
                  tapHint,
                  style: textTheme.labelSmall?.copyWith(color: tokens.primary),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
