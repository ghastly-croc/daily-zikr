import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/content_db/content_database.dart' show Surah;
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import 'quran_providers.dart';

/// Lists saved Qur'an Ayah/Page bookmarks for instant resumption.
class QuranBookmarksScreen extends ConsumerWidget {
  const QuranBookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final bookmarksAsync = ref.watch(quranBookmarksProvider);
    final surahs = ref.watch(surahsListProvider).asData?.value ?? const <Surah>[];
    final surahNames = <int, String>{
      for (final s in surahs) s.id: s.nameTranslit,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.quranBookmarksTitle)),
      body: bookmarksAsync.when(
        data: (List<QuranBookmark> items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Text(
                  l10n.quranNoBookmarks,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsetsDirectional.all(20),
            itemCount: items.length,
            separatorBuilder: (BuildContext _, int _) =>
                const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final bm = items[index];
              final surahName = surahNames[bm.surahId] ?? 'Surah ${bm.surahId}';

              return CalmCard(
                onTap: () => unawaited(
                  context.push(
                    '/quran/read?page=${bm.pageNumber}&surah=${bm.surahId}&ayah=${bm.ayahNumber}',
                  ),
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.bookmark_rounded, color: tokens.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            bm.label ?? surahName,
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.homeSurahAyahPage(
                              surahName,
                              bm.ayahNumber,
                              bm.pageNumber,
                            ),
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.quranRemoveBookmark,
                      onPressed: () => unawaited(
                        ref
                            .read(userDatabaseProvider)
                            .userDao
                            .deleteBookmark(bm.id),
                      ),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: tokens.textMuted,
                      ),
                    ),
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
    );
  }
}
