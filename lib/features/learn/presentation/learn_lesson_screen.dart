import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/content_db/content_database.dart';
import '../../../core_imports.dart';
import '../domain/learn_models.dart';

/// Swipeable card-based interactive lesson view tracking completion locally.
class LearnLessonScreen extends ConsumerStatefulWidget {
  const LearnLessonScreen({
    super.key,
    required this.lesson,
    required this.title,
    required this.cards,
    this.initialIndex = 0,
  });

  final LearnLesson lesson;
  final String title;
  final List<LearnCardStep> cards;
  final int initialIndex;

  @override
  ConsumerState<LearnLessonScreen> createState() => _LearnLessonScreenState();
}

class _LearnLessonScreenState extends ConsumerState<LearnLessonScreen> {
  late final PageController _pageController;
  late int _index;

  @override
  void initState() {
    super.initState();
    final safeMax = widget.cards.isEmpty ? 0 : widget.cards.length - 1;
    _index = widget.initialIndex.clamp(0, safeMax);
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _saveProgress({required bool completed}) {
    return ref.read(userDatabaseProvider).userDao.saveLearnProgress(
          lessonId: widget.lesson.id,
          lastCardIndex: _index,
          completed: completed,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final total = widget.cards.length;
    final isLast = total == 0 || _index >= total - 1;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: total == 0
            ? const SizedBox.shrink()
            : Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
                    child: Column(
                      children: <Widget>[
                        LinearProgressIndicator(
                          value: (_index + 1) / total,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.learnStepProgress(_index + 1, total),
                          style: textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: total,
                      onPageChanged: (int next) {
                        setState(() => _index = next);
                        unawaited(_saveProgress(completed: next >= total - 1));
                      },
                      itemBuilder: (BuildContext context, int idx) {
                        final card = widget.cards[idx];
                        return Padding(
                          padding: const EdgeInsetsDirectional.all(20),
                          child: CalmCard(
                            padding: const EdgeInsetsDirectional.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  card.title,
                                  style: textTheme.headlineSmall?.copyWith(
                                    color: tokens.primary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  card.body,
                                  style: textTheme.bodyLarge?.copyWith(
                                    height: 1.65,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 20),
                    child: Row(
                      children: <Widget>[
                        OutlinedButton(
                          onPressed: _index > 0
                              ? () => unawaited(
                                    _pageController.previousPage(
                                      duration:
                                          const Duration(milliseconds: 240),
                                      curve: Curves.easeOut,
                                    ),
                                  )
                              : null,
                          child: Text(l10n.learnPrevCard),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: () {
                            if (isLast) {
                              unawaited(
                                _saveProgress(completed: true).then((_) {
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                }),
                              );
                            } else {
                              unawaited(
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOut,
                                ),
                              );
                            }
                          },
                          child: Text(
                            isLast
                                ? l10n.learnMarkCompleted
                                : l10n.learnNextCard,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
