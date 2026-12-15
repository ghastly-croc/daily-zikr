import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/content_db/content_database.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core/services/audio/quran_audio_handler.dart';
import '../../../core/services/audio/quran_download_service.dart';
import '../../../core_imports.dart';
import '../domain/quran_models.dart';
import 'quran_providers.dart';

/// Sacred Madani Mushaf (604-page RTL) & Verse-by-Verse reader (zero ads).
class MushafReaderScreen extends ConsumerStatefulWidget {
  const MushafReaderScreen({
    super.key,
    this.initialPage = 1,
    this.initialSurahId,
    this.initialAyahNumber,
  });

  final int initialPage;
  final int? initialSurahId;
  final int? initialAyahNumber;

  @override
  ConsumerState<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends ConsumerState<MushafReaderScreen> {
  late final PageController _pageController;
  late int _currentPage;
  late int _currentSurahId;
  int? _lastSavedPage;
  int? _lastSyncedAyah;

  @override
  void initState() {
    super.initState();
    _currentPage =
        widget.initialPage.clamp(1, AppConstants.totalMushafPages);
    _currentSurahId = widget.initialSurahId ?? 1;
    _pageController = PageController(initialPage: _currentPage - 1);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final playback = ref.watch(quranPlaybackProvider).asData?.value;

    final viewMode = QuranViewMode.fromStorageKey(prefs?.quranViewMode);
    final editionId = prefs?.translationEditionId ??
        QuranTranslationEdition.defaultForLocale(locale.languageCode)
            .editionId;
    final fontScale = prefs?.mushafFontScale ?? 1.0;
    final showWordByWord = prefs?.showWordByWord ?? false;

    // Auto-turn Mushaf page during synchronized recitation playback.
    if (playback != null &&
        playback.hasTrack &&
        playback.isPlaying &&
        playback.surahId != null &&
        playback.activeAyahNumber != null &&
        playback.activeAyahNumber != _lastSyncedAyah &&
        viewMode == QuranViewMode.mushaf) {
      _lastSyncedAyah = playback.activeAyahNumber;
      unawaited(_syncMushafPageToPlayingAyah(playback.surahId!, playback.activeAyahNumber!));
    }

    final bookmarks = ref.watch(quranBookmarksProvider).asData?.value ??
        const <QuranBookmark>[];
    final bookmarkedKeys = <String>{
      for (final b in bookmarks) '${b.surahId}:${b.ayahNumber}',
    };

    return Scaffold(
      backgroundColor: tokens.mushafPaper,
      appBar: AppBar(
        backgroundColor: tokens.mushafPaper,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              viewMode == QuranViewMode.mushaf
                  ? l10n.quranPageLabel(_currentPage)
                  : l10n.navQuran,
              style: textTheme.titleMedium,
            ),
            Text(
              viewMode == QuranViewMode.mushaf
                  ? l10n.quranMushafMode
                  : l10n.quranVerseMode,
              style: textTheme.labelSmall,
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: viewMode == QuranViewMode.mushaf
                ? l10n.quranVerseMode
                : l10n.quranMushafMode,
            onPressed: () {
              final next = viewMode == QuranViewMode.mushaf
                  ? QuranViewMode.verse
                  : QuranViewMode.mushaf;
              unawaited(
                ref.read(quranControllerProvider.notifier).setViewMode(next),
              );
            },
            icon: Icon(
              viewMode == QuranViewMode.mushaf
                  ? Icons.view_agenda_outlined
                  : Icons.auto_stories_outlined,
            ),
          ),
          IconButton(
            tooltip: l10n.quranAudioPlaySurah,
            onPressed: () => unawaited(
              ref
                  .read(quranControllerProvider.notifier)
                  .playSurah(surahId: _currentSurahId),
            ),
            icon: const Icon(Icons.play_circle_outline_rounded),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => unawaited(_showReaderSettingsSheet(context)),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: viewMode == QuranViewMode.mushaf
                ? MushafDirection(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: AppConstants.totalMushafPages,
                      onPageChanged: (int pageIndex) {
                        final nextPage = pageIndex + 1;
                        setState(() => _currentPage = nextPage);
                      },
                      itemBuilder: (BuildContext context, int index) {
                        final pageNum = index + 1;
                        return _MushafPageCanvas(
                          pageNumber: pageNum,
                          editionId: editionId,
                          wordLang: locale.languageCode,
                          fontScale: fontScale,
                          activePlayingSurah: playback?.surahId,
                          activePlayingAyah: playback?.activeAyahNumber,
                          bookmarkedKeys: bookmarkedKeys,
                          onPageMetaResolved: (int surahId, int ayahNum, int juzNum) {
                            if (mounted &&
                                pageNum == _currentPage &&
                                _lastSavedPage != pageNum) {
                              _lastSavedPage = pageNum;
                              _currentSurahId = surahId;
                              unawaited(
                                ref
                                    .read(quranControllerProvider.notifier)
                                    .saveReadingPosition(
                                      surahId: surahId,
                                      ayahNumber: ayahNum,
                                      pageNumber: pageNum,
                                      juzNumber: juzNum,
                                    ),
                              );
                            }
                          },
                          onTapWord: (QuranWord word, String? meaning) =>
                              unawaited(
                            _showWordMeaningSheet(context, word, meaning),
                          ),
                          onInspectAyah: (
                            Ayah ayah,
                            Surah? surah,
                            String? translation,
                          ) =>
                              unawaited(
                            _showAyahActionsSheet(
                              context: context,
                              ayah: ayah,
                              surahName: surah?.nameTranslit ??
                                  'Surah ${ayah.surahId}',
                              translation: translation,
                              isBookmarked: bookmarkedKeys
                                  .contains('${ayah.surahId}:${ayah.ayahNumber}'),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : _VerseByVerseReader(
                    surahId: _currentSurahId,
                    editionId: editionId,
                    wordLang: locale.languageCode,
                    fontScale: fontScale,
                    showWordByWord: showWordByWord,
                    activePlayingSurah: playback?.surahId,
                    activePlayingAyah: playback?.activeAyahNumber,
                    bookmarkedKeys: bookmarkedKeys,
                    onTapWord: (QuranWord word, String? meaning) =>
                        unawaited(_showWordMeaningSheet(context, word, meaning)),
                    onToggleBookmark: (Ayah ayah, Surah surah) => unawaited(
                      ref.read(quranControllerProvider.notifier).toggleBookmark(
                            surahId: ayah.surahId,
                            ayahNumber: ayah.ayahNumber,
                            pageNumber: ayah.pageNumber,
                            label: '${surah.nameTranslit} ${ayah.ayahNumber}',
                          ),
                    ),
                    onPlayFromAyah: (Ayah ayah) => unawaited(
                      ref.read(quranControllerProvider.notifier).playSurah(
                            surahId: ayah.surahId,
                            startAtAyah: ayah.ayahNumber,
                          ),
                    ),
                  ),
          ),
          if (playback != null && playback.hasTrack)
            _QuranMiniPlayerBar(snapshot: playback),
        ],
      ),
    );
  }

  Future<void> _syncMushafPageToPlayingAyah(int surahId, int ayahNum) async {
    final ayahs = await ref
        .read(contentDatabaseProvider)
        .contentDao
        .getAyahsForSurah(surahId);
    for (final a in ayahs) {
      if (a.ayahNumber == ayahNum) {
        if (mounted && a.pageNumber != _currentPage && _pageController.hasClients) {
          await _pageController.animateToPage(
            a.pageNumber - 1,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
        break;
      }
    }
  }

  Future<void> _showWordMeaningSheet(
    BuildContext context,
    QuranWord word,
    String? meaning,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MushafDirection(
                  child: Text(
                    word.textUthmani,
                    style: AppTypography.mushafArabic(
                      fontSize: 34,
                      color: tokens.primary,
                    ),
                  ),
                ),
                if (word.transliteration.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    word.transliteration,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                CalmCard(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.quranWordMeaningLabel,
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              meaning ?? '—',
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAyahActionsSheet({
    required BuildContext context,
    required Ayah ayah,
    required String surahName,
    required String? translation,
    required bool isBookmarked,
  }) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.homeSurahAyahPage(
                    surahName,
                    ayah.ayahNumber,
                    ayah.pageNumber,
                  ),
                  style: textTheme.titleMedium?.copyWith(color: tokens.primary),
                ),
                const SizedBox(height: 10),
                if (translation != null)
                  Text(translation, style: textTheme.bodyMedium),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            ref
                                .read(quranControllerProvider.notifier)
                                .toggleBookmark(
                                  surahId: ayah.surahId,
                                  ayahNumber: ayah.ayahNumber,
                                  pageNumber: ayah.pageNumber,
                                  label: '$surahName ${ayah.ayahNumber}',
                                ),
                          );
                        },
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark_remove_outlined
                              : Icons.bookmark_add_outlined,
                        ),
                        label: Text(
                          isBookmarked
                              ? l10n.quranRemoveBookmark
                              : l10n.quranAddBookmark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            ref
                                .read(quranControllerProvider.notifier)
                                .playSurah(
                                  surahId: ayah.surahId,
                                  startAtAyah: ayah.ayahNumber,
                                ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(l10n.quranAudioPlaySurah),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showReaderSettingsSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext _) => _ReaderSettingsSheet(surahId: _currentSurahId),
    );
  }
}

class _MushafPageCanvas extends ConsumerWidget {
  const _MushafPageCanvas({
    required this.pageNumber,
    required this.editionId,
    required this.wordLang,
    required this.fontScale,
    required this.activePlayingSurah,
    required this.activePlayingAyah,
    required this.bookmarkedKeys,
    required this.onPageMetaResolved,
    required this.onTapWord,
    required this.onInspectAyah,
  });

  final int pageNumber;
  final String editionId;
  final String wordLang;
  final double fontScale;
  final int? activePlayingSurah;
  final int? activePlayingAyah;
  final Set<String> bookmarkedKeys;
  final void Function(int surahId, int ayahNum, int juzNum) onPageMetaResolved;
  final void Function(QuranWord word, String? meaning) onTapWord;
  final void Function(Ayah ayah, Surah? surah, String? translation)
      onInspectAyah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final bundleAsync = ref.watch(
      mushafPageProvider(
        (page: pageNumber, editionId: editionId, wordLang: wordLang),
      ),
    );

    return bundleAsync.when(
      data: (MushafPageBundle bundle) {
        if (bundle.ayahs.isNotEmpty) {
          final first = bundle.ayahs.first;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onPageMetaResolved(first.surahId, first.ayahNumber, first.juzNumber);
          });
        }

        final ayahById = <int, Ayah>{
          for (final a in bundle.ayahs) a.id: a,
        };

        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 24),
          children: <Widget>[
            // Top Mushaf header bar (Surah name + Juz)
            Row(
              children: <Widget>[
                if (bundle.ayahs.isNotEmpty)
                  Text(
                    bundle.surahsById[bundle.ayahs.first.surahId]?.nameAr ?? '',
                    style: AppTypography.adhkarArabic(
                      fontSize: 18,
                      color: tokens.primary,
                    ),
                  ),
                const Spacer(),
                Text(
                  l10n.quranJuzLabel(bundle.juzNumber),
                  style: textTheme.labelMedium?.copyWith(color: tokens.accentGold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: bundle.lines.map((MushafLine line) {
                  if (line.lineType == 'surah_header') {
                    final surah = bundle.surahsById[line.surahId];
                    return Container(
                      margin: const EdgeInsetsDirectional.symmetric(vertical: 6),
                      padding: const EdgeInsetsDirectional.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: tokens.accentGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'سورة ${surah?.nameAr ?? ''}',
                        textAlign: TextAlign.center,
                        style: AppTypography.adhkarArabic(
                          fontSize: 21 * fontScale,
                          color: tokens.primary,
                        ),
                      ),
                    );
                  }

                  if (line.lineType == 'basmallah') {
                    return Padding(
                      padding:
                          const EdgeInsetsDirectional.symmetric(vertical: 4),
                      child: Text(
                        'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
                        textAlign: TextAlign.center,
                        style: AppTypography.mushafArabic(
                          fontSize: 22 * fontScale,
                          color: tokens.textPrimary,
                          height: 1.7,
                        ),
                      ),
                    );
                  }

                  final lineWords = bundle.wordsByLine[line.lineNumber] ??
                      const <QuranWord>[];
                  if (lineWords.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
                    child: RichText(
                      textAlign: TextAlign.justify,
                      text: TextSpan(
                        children: _buildLineSpans(
                          lineWords: lineWords,
                          ayahById: ayahById,
                          bundle: bundle,
                          tokens: tokens,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            const SizedBox(height: 14),
            // Quick ayah chips below page to inspect translation or bookmark
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: bundle.ayahs.map((Ayah ayah) {
                final key = '${ayah.surahId}:${ayah.ayahNumber}';
                final isBookmarked = bookmarkedKeys.contains(key);
                final isPlaying = activePlayingSurah == ayah.surahId &&
                    activePlayingAyah == ayah.ayahNumber;

                return ActionChip(
                  avatar: isBookmarked
                      ? Icon(Icons.bookmark_rounded,
                          size: 15, color: tokens.primary)
                      : null,
                  backgroundColor: isPlaying ? tokens.primarySoft : null,
                  label: Text(key),
                  onPressed: () => onInspectAyah(
                    ayah,
                    bundle.surahsById[ayah.surahId],
                    bundle.translationsByAyahId[ayah.id],
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, StackTrace _) => Center(child: Text(err.toString())),
    );
  }

  List<InlineSpan> _buildLineSpans({
    required List<QuranWord> lineWords,
    required Map<int, Ayah> ayahById,
    required MushafPageBundle bundle,
    required ZikrPaletteTokens tokens,
  }) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < lineWords.length; i++) {
      final word = lineWords[i];
      final ayah = ayahById[word.ayahId];
      final isHighlighted = ayah != null &&
          activePlayingSurah == ayah.surahId &&
          activePlayingAyah == ayah.ayahNumber;

      spans.add(
        TextSpan(
          text: '${word.textUthmani} ',
          style: AppTypography.mushafArabic(
            fontSize: 24 * fontScale,
            height: 1.95,
            color: tokens.textPrimary,
          ).copyWith(
            backgroundColor: isHighlighted
                ? tokens.primarySoft
                : Colors.transparent,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => onTapWord(
                  word,
                  bundle.meaningByWordId[word.id],
                ),
        ),
      );

      final nextWord = i + 1 < lineWords.length ? lineWords[i + 1] : null;
      final isEndOfAyahOnPage = ayah != null &&
          (nextWord == null || nextWord.ayahId != word.ayahId) &&
          (bundle.wordsByAyahId[ayah.id]?.last.id == word.id);

      if (isEndOfAyahOnPage) {
        spans.add(
          TextSpan(
            text: '﴿${ayah.ayahNumber}﴾ ',
            style: AppTypography.mushafArabic(
              fontSize: 18 * fontScale,
              color: tokens.accentGold,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => onInspectAyah(
                    ayah,
                    bundle.surahsById[ayah.surahId],
                    bundle.translationsByAyahId[ayah.id],
                  ),
          ),
        );
      }
    }
    return spans;
  }
}

class _VerseByVerseReader extends ConsumerWidget {
  const _VerseByVerseReader({
    required this.surahId,
    required this.editionId,
    required this.wordLang,
    required this.fontScale,
    required this.showWordByWord,
    required this.activePlayingSurah,
    required this.activePlayingAyah,
    required this.bookmarkedKeys,
    required this.onTapWord,
    required this.onToggleBookmark,
    required this.onPlayFromAyah,
  });

  final int surahId;
  final String editionId;
  final String wordLang;
  final double fontScale;
  final bool showWordByWord;
  final int? activePlayingSurah;
  final int? activePlayingAyah;
  final Set<String> bookmarkedKeys;
  final void Function(QuranWord word, String? meaning) onTapWord;
  final void Function(Ayah ayah, Surah surah) onToggleBookmark;
  final void Function(Ayah ayah) onPlayFromAyah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final bundleAsync = ref.watch(
      surahVersesProvider(
        (surahId: surahId, editionId: editionId, wordLang: wordLang),
      ),
    );

    return bundleAsync.when(
      data: (SurahVersesBundle? bundle) {
        if (bundle == null) return const SizedBox.shrink();

        return ListView.separated(
          padding: const EdgeInsetsDirectional.all(20),
          itemCount: bundle.ayahs.length,
          separatorBuilder: (BuildContext _, int _) =>
              const SizedBox(height: 12),
          itemBuilder: (BuildContext context, int index) {
            final ayah = bundle.ayahs[index];
            final words = bundle.wordsByAyahId[ayah.id] ?? const <QuranWord>[];
            final translation = bundle.translationsByAyahId[ayah.id] ?? '';
            final isPlaying = activePlayingSurah == ayah.surahId &&
                activePlayingAyah == ayah.ayahNumber;
            final isBookmarked =
                bookmarkedKeys.contains('${ayah.surahId}:${ayah.ayahNumber}');

            return CalmCard(
              borderColor: isPlaying ? tokens.primary : tokens.borderSubtle,
              backgroundColor:
                  isPlaying ? tokens.primarySoft.withValues(alpha: 0.35) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Chip(label: Text('${ayah.surahId}:${ayah.ayahNumber}')),
                      const Spacer(),
                      IconButton(
                        onPressed: () => onPlayFromAyah(ayah),
                        icon: Icon(
                          isPlaying
                              ? Icons.graphic_eq_rounded
                              : Icons.play_arrow_outlined,
                          color: tokens.primary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => onToggleBookmark(ayah, bundle.surah),
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_outline_rounded,
                          color: isBookmarked ? tokens.primary : tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (showWordByWord && words.isNotEmpty)
                    MushafDirection(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: words.map((QuranWord word) {
                          final meaning = bundle.meaningByWordId[word.id] ?? '';
                          return InkWell(
                            onTap: () => onTapWord(word, meaning),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    word.textUthmani,
                                    style: AppTypography.mushafArabic(
                                      fontSize: 22 * fontScale,
                                      height: 1.6,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  if (meaning.isNotEmpty)
                                    Text(
                                      meaning,
                                      style: textTheme.labelSmall,
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    )
                  else
                    MushafDirection(
                      child: Text(
                        ayah.textUthmani,
                        style: AppTypography.mushafArabic(
                          fontSize: 25 * fontScale,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  if (translation.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(translation, style: textTheme.bodyMedium),
                  ],
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, StackTrace _) => Center(child: Text(err.toString())),
    );
  }
}

class _QuranMiniPlayerBar extends ConsumerWidget {
  const _QuranMiniPlayerBar({required this.snapshot});

  final QuranPlaybackSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final audio = ref.read(quranAudioControllerProvider);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 12),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        border: Border(top: BorderSide(color: tokens.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (snapshot.errorMessage != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Text(
                  l10n.quranAudioError,
                  style: textTheme.labelSmall?.copyWith(color: tokens.error),
                ),
              ),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${snapshot.surahName ?? ''} · ${snapshot.activeAyahNumber ?? 1}',
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        snapshot.qariName ?? '',
                        style: textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.quranAudioRepeatAyah,
                  onPressed: audio.toggleRepeatAyah,
                  icon: Icon(
                    Icons.repeat_one_rounded,
                    color: snapshot.repeatAyah
                        ? tokens.primary
                        : tokens.textMuted,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final nextSpeed = switch (snapshot.speed) {
                      < 1.0 => 1.0,
                      < 1.25 => 1.25,
                      < 1.5 => 1.5,
                      _ => 0.75,
                    };
                    unawaited(audio.setSpeed(nextSpeed));
                  },
                  child: Text('${snapshot.speed}x'),
                ),
                IconButton(
                  onPressed: snapshot.isBuffering
                      ? null
                      : () => unawaited(audio.togglePlayPause()),
                  icon: snapshot.isBuffering
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          snapshot.isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_filled_rounded,
                          size: 32,
                          color: tokens.primary,
                        ),
                ),
                IconButton(
                  onPressed: () => unawaited(audio.stop()),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderSettingsSheet extends ConsumerWidget {
  const _ReaderSettingsSheet({required this.surahId});

  final int surahId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final qaris = ref.watch(qarisListProvider).asData?.value ?? const <Qari>[];
    final downloadedSet =
        ref.watch(downloadedSurahsForSelectedQariProvider).asData?.value ??
            const <int>{};
    final downloadProgress = ref.watch(surahDownloadProgressProvider);
    final controller = ref.read(quranControllerProvider.notifier);

    final activeEdition = prefs?.translationEditionId ?? 'en_sahih';
    final fontScale = prefs?.mushafFontScale ?? 1.0;
    final showWordByWord = prefs?.showWordByWord ?? false;
    final selectedQariId = prefs?.selectedQariId ?? 'alafasy';
    final downloadKey = QuranDownloadService.taskKey(selectedQariId, surahId);
    final activeProgress = downloadProgress[downloadKey];
    final isDownloaded = downloadedSet.contains(surahId);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.quranWordByWordToggle),
                value: showWordByWord,
                onChanged: (bool val) =>
                    unawaited(controller.toggleWordByWord(val)),
              ),
              const SizedBox(height: 8),
              Text(l10n.quranFontSizeLabel, style: textTheme.titleSmall),
              Slider(
                value: fontScale,
                min: 0.8,
                max: 1.5,
                divisions: 7,
                label: '${(fontScale * 100).round()}%',
                onChanged: (double v) => unawaited(controller.setFontScale(v)),
              ),
              const SizedBox(height: 8),
              Text(l10n.quranTranslationLabel, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: activeEdition,
                items: QuranTranslationEdition.supported
                    .map(
                      (QuranTranslationEdition e) => DropdownMenuItem<String>(
                        value: e.editionId,
                        child: Text(e.displayName),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? val) {
                  if (val != null) {
                    unawaited(controller.setTranslationEdition(val));
                  }
                },
              ),
              const SizedBox(height: 16),
              Text(l10n.quranAudioReciterLabel, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              if (qaris.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: qaris.any((Qari q) => q.id == selectedQariId)
                      ? selectedQariId
                      : qaris.first.id,
                  items: qaris
                      .map(
                        (Qari q) => DropdownMenuItem<String>(
                          value: q.id,
                          child: Text(q.name),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (String? val) {
                    if (val != null) {
                      unawaited(controller.setSelectedQari(val));
                    }
                  },
                ),
              const SizedBox(height: 16),
              if (qaris.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: activeProgress != null
                      ? OutlinedButton.icon(
                          onPressed: null,
                          icon: const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          label: Text(
                            l10n.quranAudioDownloading(
                              (activeProgress * 100).round(),
                            ),
                          ),
                        )
                      : isDownloaded
                          ? OutlinedButton.icon(
                              onPressed: () => unawaited(
                                ref
                                    .read(quranDownloadServiceProvider)
                                    .deleteOfflineSurah(
                                      qariId: selectedQariId,
                                      surahId: surahId,
                                    ),
                              ),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: tokens.error,
                              ),
                              label: Text(l10n.quranAudioDeleteOffline),
                            )
                          : FilledButton.tonalIcon(
                              onPressed: () {
                                final qari = qaris.firstWhere(
                                  (Qari q) => q.id == selectedQariId,
                                  orElse: () => qaris.first,
                                );
                                unawaited(
                                  _downloadCurrentSurah(ref, qari, surahId),
                                );
                              },
                              icon: const Icon(Icons.download_outlined),
                              label: Text(l10n.quranAudioDownload),
                            ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadCurrentSurah(
    WidgetRef ref,
    Qari qari,
    int surahId,
  ) async {
    final surah =
        await ref.read(contentDatabaseProvider).contentDao.getSurahById(surahId);
    if (surah == null) return;
    await ref
        .read(surahDownloadProgressProvider.notifier)
        .downloadSurah(qari: qari, surah: surah);
  }
}
