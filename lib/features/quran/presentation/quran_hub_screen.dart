import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/content_db/content_database.dart' show Surah;
import '../../../core_imports.dart';
import '../../khatam/domain/khatam_pacing_service.dart';
import '../domain/quran_models.dart';
import 'quran_providers.dart';

/// Qur'an tab hub: Resume card, Khatam summary, Search (FTS5), Surah & Juz index.
class QuranHubScreen extends ConsumerStatefulWidget {
  const QuranHubScreen({super.key});

  @override
  ConsumerState<QuranHubScreen> createState() => _QuranHubScreenState();
}

class _QuranHubScreenState extends ConsumerState<QuranHubScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showJuz = false;
  List<QuranSearchResult>? _searchResults;
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searchResults = null;
        _searching = false;
      });
      return;
    }

    setState(() => _searching = true);
    final hits = await ref
        .read(contentDatabaseProvider)
        .contentDao
        .searchQuranFts(trimmed);
    if (!mounted) return;
    setState(() {
      _searchResults = hits;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    final surahsAsync = ref.watch(surahsListProvider);
    final juzAsync = ref.watch(juzIndexProvider);
    final progress = ref.watch(readingProgressProvider).asData?.value;
    final khatamPlan = ref.watch(activeKhatamPlanProvider).asData?.value;
    final downloadedSet =
        ref.watch(downloadedSurahsForSelectedQariProvider).asData?.value ??
            const <int>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navQuran),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.quranBookmarksTitle,
            onPressed: () => unawaited(context.push('/quran/bookmarks')),
            icon: const Icon(Icons.bookmarks_outlined),
          ),
          IconButton(
            tooltip: l10n.khatamTitle,
            onPressed: () => unawaited(context.push('/quran/khatam')),
            icon: const Icon(Icons.track_changes_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          // Search Bar (FTS5 across Arabic + 6 translations)
          TextField(
            controller: _searchController,
            onChanged: (String v) => unawaited(_runSearch(v)),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        unawaited(_runSearch(''));
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              hintText: l10n.quranSearchHint,
              filled: true,
              fillColor: tokens.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: tokens.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: tokens.borderSubtle),
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (_searching)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_searchResults != null)
            _buildSearchResults(context, _searchResults!)
          else ...<Widget>[
            // Continue Reading & Khatam quick cards
            CalmCard(
              backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
              borderColor: tokens.primary.withValues(alpha: 0.28),
              onTap: () => unawaited(
                context.push(
                  '/quran/read?page=${progress?.pageNumber ?? 1}&surah=${progress?.surahId ?? 1}&ayah=${progress?.ayahNumber ?? 1}',
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.menu_book_rounded, color: tokens.primary, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.homeContinueReading,
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.quranPageLabel(progress?.pageNumber ?? 1),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => unawaited(
                      context.push(
                        '/quran/read?page=${progress?.pageNumber ?? 1}&surah=${progress?.surahId ?? 1}&ayah=${progress?.ayahNumber ?? 1}',
                      ),
                    ),
                    child: Text(l10n.quranContinueReadingButton),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            CalmCard(
              onTap: () => unawaited(context.push('/quran/khatam')),
              child: Row(
                children: <Widget>[
                  Icon(Icons.track_changes_rounded, color: tokens.accentGold),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Builder(
                      builder: (BuildContext context) {
                        if (khatamPlan == null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(l10n.khatamTitle, style: textTheme.titleSmall),
                              Text(
                                l10n.khatamSetupTitle,
                                style: textTheme.bodySmall,
                              ),
                            ],
                          );
                        }
                        final snap = KhatamPacingService.computeSnapshot(
                          pagesCompleted: khatamPlan.currentPage,
                          startDate: KhatamPacingService.parseIso(
                            khatamPlan.startDateIso,
                          ),
                          targetDate: KhatamPacingService.parseIso(
                            khatamPlan.targetDateIso,
                          ),
                          today: DateTime.now(),
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${l10n.khatamTodayTarget}: ${l10n.khatamPageRange(snap.todayStartPage, snap.todayEndPage)}',
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              l10n.khatamProgressSummary(snap.pagesCompleted),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  DirectionalChevron(color: tokens.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(l10n.quranJumpToSurah),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(l10n.quranJumpToJuz),
                  ),
                ],
                selected: <bool>{_showJuz},
                onSelectionChanged: (Set<bool> next) {
                  setState(() => _showJuz = next.first);
                },
              ),
            ),
            const SizedBox(height: 14),

            if (_showJuz)
              juzAsync.when(
                data: (List<JuzSummary> juzList) => Column(
                  children: juzList.map((JuzSummary juz) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 10),
                      child: CalmCard(
                        onTap: () => unawaited(
                          context.push(
                            '/quran/read?page=${juz.startPage}&surah=${juz.startSurahId}',
                          ),
                        ),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: tokens.primarySoft,
                              child: Text(
                                '${juz.juzNumber}',
                                style: AppTypography.tabularMetric(
                                  base: textTheme.labelMedium ??
                                      const TextStyle(),
                                ).copyWith(color: tokens.primary),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                l10n.quranJuzLabel(juz.juzNumber),
                                style: textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              l10n.khatamPageRange(juz.startPage, juz.endPage),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object e, StackTrace _) => Text(e.toString()),
              )
            else
              surahsAsync.when(
                data: (List<Surah> surahs) => Column(
                  children: surahs.map((Surah surah) {
                    final isDownloaded = downloadedSet.contains(surah.id);
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 10),
                      child: CalmCard(
                        onTap: () => unawaited(
                          context.push(
                            '/quran/read?page=${surah.startPage}&surah=${surah.id}',
                          ),
                        ),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: tokens.primarySoft,
                              child: Text(
                                '${surah.id}',
                                style: AppTypography.tabularMetric(
                                  base: textTheme.labelMedium ??
                                      const TextStyle(),
                                ).copyWith(color: tokens.primary),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    surah.nameTranslit,
                                    style: textTheme.titleSmall,
                                  ),
                                  Text(
                                    l10n.quranSurahSubtitle(
                                      surah.ayahCount,
                                      surah.startPage,
                                    ),
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (isDownloaded)
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 8),
                                child: Icon(
                                  Icons.offline_pin_rounded,
                                  size: 18,
                                  color: tokens.success,
                                ),
                              ),
                            MushafDirection(
                              child: Text(
                                surah.nameAr,
                                style: AppTypography.adhkarArabic(
                                  fontSize: 20,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, StackTrace _) => Text(err.toString()),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    List<QuranSearchResult> hits,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.zikrTokens;

    return Column(
      children: hits.map((QuranSearchResult hit) {
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 10),
          child: CalmCard(
            onTap: () => unawaited(
              context.push(
                '/quran/read?page=${hit.ayah.pageNumber}&surah=${hit.ayah.surahId}&ayah=${hit.ayah.ayahNumber}',
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${hit.surah.nameTranslit} · ${hit.ayah.surahId}:${hit.ayah.ayahNumber}',
                  style: textTheme.labelMedium?.copyWith(color: tokens.primary),
                ),
                const SizedBox(height: 6),
                MushafDirection(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      hit.ayah.textUthmani,
                      style: AppTypography.mushafArabic(
                        fontSize: 21,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
                if (hit.langCode != 'ar') ...<Widget>[
                  const SizedBox(height: 6),
                  Text(hit.matchedText, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}
