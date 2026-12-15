import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/content_db/content_database.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../domain/learn_models.dart';
import 'learn_lesson_screen.dart';

final learnLessonsProvider = FutureProvider<List<LearnLesson>>((Ref ref) {
  return ref.watch(contentDatabaseProvider).contentDao.getAllLearnLessons();
});

final learnProgressMapProvider =
    StreamProvider<Map<int, LearnProgressData>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchLearnProgressMap();
});

/// Card-based Islamic essentials directory (Wudu, Salah, Pillars, Tajweed).
class LearnHubScreen extends ConsumerWidget {
  const LearnHubScreen({super.key});

  static String localizedTopicTitle(AppLocalizations l10n, String slug) {
    return switch (slug) {
      'wudu' => l10n.learnTopicWudu,
      'salah' => l10n.learnTopicSalah,
      'pillars' => l10n.learnTopicPillars,
      'tajweed' => l10n.learnTopicTajweed,
      _ => slug,
    };
  }

  static IconData topicIcon(String slug) {
    return switch (slug) {
      'wudu' => Icons.water_drop_outlined,
      'salah' => Icons.mosque_outlined,
      'pillars' => Icons.account_balance_outlined,
      'tajweed' => Icons.record_voice_over_outlined,
      _ => Icons.school_outlined,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final lessonsAsync = ref.watch(learnLessonsProvider);
    final progressMap = ref.watch(learnProgressMapProvider).asData?.value ??
        const <int, LearnProgressData>{};

    return Scaffold(
      appBar: AppBar(title: Text(l10n.learnTitle)),
      body: Column(
        children: <Widget>[
          Expanded(
            child: lessonsAsync.when(
              data: (List<LearnLesson> lessons) {
                return ListView.separated(
                  padding: const EdgeInsetsDirectional.all(20),
                  itemCount: lessons.length,
                  separatorBuilder: (BuildContext _, int _) =>
                      const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final lesson = lessons[index];
                    final title = localizedTopicTitle(l10n, lesson.topicSlug);
                    final cards = parseLearnCards(
                      lesson.cardsJsonLocalized,
                      locale.languageCode,
                    );
                    final prog = progressMap[lesson.id];
                    final completed = prog?.completed ?? false;

                    return CalmCard(
                      onTap: () => unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => LearnLessonScreen(
                              lesson: lesson,
                              title: title,
                              cards: cards,
                              initialIndex: prog?.lastCardIndex ?? 0,
                            ),
                          ),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              topicIcon(lesson.topicSlug),
                              color: tokens.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(title, style: textTheme.titleMedium),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.learnStepProgress(
                                    completed
                                        ? cards.length
                                        : ((prog?.lastCardIndex ?? 0) + 1)
                                            .clamp(1, cards.length),
                                    cards.length,
                                  ),
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (completed)
                            Chip(
                              backgroundColor: tokens.primarySoft,
                              label: Text(
                                l10n.learnCompletedBadge,
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.primary,
                                ),
                              ),
                            )
                          else
                            DirectionalChevron(color: tokens.textMuted),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object err, StackTrace _) =>
                  Center(child: Text(err.toString())),
            ),
          ),
          const GuardedAdBanner(zone: AdPlacementZone.learnHubFooter),
        ],
      ),
    );
  }
}
