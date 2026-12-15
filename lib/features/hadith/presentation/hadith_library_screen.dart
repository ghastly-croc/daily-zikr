import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core_imports.dart';
import '../../adhkar/domain/adhkar_hadith_models.dart';
import '../../adhkar/presentation/adhkar_providers.dart';

/// Searchable (FTS5), categorized authentic Hadith Library with bookmarks & share.
class HadithLibraryScreen extends ConsumerStatefulWidget {
  const HadithLibraryScreen({super.key});

  @override
  ConsumerState<HadithLibraryScreen> createState() =>
      _HadithLibraryScreenState();
}

class _HadithLibraryScreenState extends ConsumerState<HadithLibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String? _collectionFilter; // null | 'nawawi40' | 'qudsi40'
  bool _savedOnly = false;
  List<LocalizedHadithItem> _items = const <LocalizedHadithItem>[];
  bool _loading = true;
  String? _lastLangCode;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHadiths(String langCode) async {
    setState(() => _loading = true);
    try {
      final results = await ref
          .read(contentDatabaseProvider)
          .contentDao
          .searchHadithsFts(
            _searchCtrl.text,
            langCode: langCode,
            collectionId: _collectionFilter,
          );
      if (!mounted) return;
      setState(() {
        _items = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final savedIds =
        ref.watch(hadithBookmarkIdsProvider).asData?.value ?? const <int>{};

    if (_lastLangCode != locale.languageCode) {
      _lastLangCode = locale.languageCode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadHadiths(locale.languageCode));
      });
    }

    final visibleItems = _savedOnly
        ? _items
            .where((LocalizedHadithItem h) => savedIds.contains(h.hadith.id))
            .toList(growable: false)
        : _items;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.hadithTitle)),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: _searchCtrl,
                  onChanged: (String _) =>
                      unawaited(_loadHadiths(locale.languageCode)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l10n.hadithSearchHint,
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
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      ChoiceChip(
                        label: Text(l10n.hadithAllCollections),
                        selected: _collectionFilter == null && !_savedOnly,
                        onSelected: (_) {
                          setState(() {
                            _collectionFilter = null;
                            _savedOnly = false;
                          });
                          unawaited(_loadHadiths(locale.languageCode));
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.hadithCollectionNawawi),
                        selected: _collectionFilter == 'nawawi40' && !_savedOnly,
                        onSelected: (_) {
                          setState(() {
                            _collectionFilter = 'nawawi40';
                            _savedOnly = false;
                          });
                          unawaited(_loadHadiths(locale.languageCode));
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.hadithCollectionQudsi),
                        selected: _collectionFilter == 'qudsi40' && !_savedOnly,
                        onSelected: (_) {
                          setState(() {
                            _collectionFilter = 'qudsi40';
                            _savedOnly = false;
                          });
                          unawaited(_loadHadiths(locale.languageCode));
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(l10n.hadithSavedOnly),
                        selected: _savedOnly,
                        onSelected: (bool v) => setState(() => _savedOnly = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : visibleItems.isEmpty
                    ? Center(
                        child: Text(
                          l10n.hadithNoResults,
                          style: textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          4,
                          20,
                          20,
                        ),
                        itemCount: visibleItems.length,
                        separatorBuilder: (BuildContext _, int _) =>
                            const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int index) {
                          final item = visibleItems[index];
                          final isSaved = savedIds.contains(item.hadith.id);
                          return CalmCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Chip(
                                      label: Text(
                                        '${item.hadith.grade} · #${item.hadith.hadithNumber}',
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: l10n.hadithShareAction,
                                      onPressed: () => unawaited(
                                        _shareHadith(context, item),
                                      ),
                                      icon: const Icon(
                                        Icons.share_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => unawaited(
                                        ref
                                            .read(userDatabaseProvider)
                                            .userDao
                                            .toggleHadithBookmark(
                                              item.hadith.id,
                                            ),
                                      ),
                                      icon: Icon(
                                        isSaved
                                            ? Icons.bookmark_rounded
                                            : Icons.bookmark_outline_rounded,
                                        color: isSaved
                                            ? tokens.primary
                                            : tokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                MushafDirection(
                                  child: Text(
                                    item.hadith.textAr,
                                    style: AppTypography.adhkarArabic(
                                      fontSize: 21,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  item.localizedText,
                                  style: textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.hadith.narrator,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          const GuardedAdBanner(zone: AdPlacementZone.hadithListFooter),
        ],
      ),
    );
  }

  Future<void> _shareHadith(
    BuildContext context,
    LocalizedHadithItem item,
  ) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    await SharePlus.instance.share(
      ShareParams(
        text:
            '${item.hadith.textAr}\n\n${item.localizedText}\n\n— ${item.hadith.grade} #${item.hadith.hadithNumber} (Daily Zikr)',
        sharePositionOrigin: origin,
      ),
    );
  }
}
