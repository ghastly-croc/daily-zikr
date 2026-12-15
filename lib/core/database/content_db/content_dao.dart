import 'dart:math' as math;
import 'package:drift/drift.dart';
import '../../../features/adhkar/domain/adhkar_hadith_models.dart';
import '../../../features/quran/domain/quran_models.dart';
import 'content_database.dart';
import 'content_tables.dart';

part 'content_dao.g.dart';

/// Read-only Data Access Object for bundled Qur'an, Adhkar, Hadith, and Cities.
@DriftAccessor(
  tables: <Type>[
    SchemaMeta,
    Surahs,
    Ayahs,
    MushafLines,
    QuranWords,
    WordMeanings,
    QuranTranslations,
    Qaris,
    AyahTimings,
    DuaCategories,
    Duas,
    DuaTranslations,
    Hadiths,
    HadithTranslations,
    LearnLessons,
    WorldCities,
  ],
)
class ContentDao extends DatabaseAccessor<ContentDatabase>
    with _$ContentDaoMixin {
  ContentDao(super.attachedDatabase);

  Future<List<Surah>> getAllSurahs() {
    return (select(surahs)..orderBy(<OrderingTerm Function(Surahs)>[
          (Surahs t) => OrderingTerm.asc(t.id),
        ]))
        .get();
  }

  Future<int> getSurahCount() async {
    final rows = await select(surahs).get();
    return rows.length;
  }

  Future<Surah?> getSurahById(int id) {
    return (select(surahs)..where((Surahs t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<Ayah>> getAyahsForSurah(int surahId) {
    return (select(ayahs)
          ..where((Ayahs t) => t.surahId.equals(surahId))
          ..orderBy(<OrderingTerm Function(Ayahs)>[
            (Ayahs t) => OrderingTerm.asc(t.ayahNumber),
          ]))
        .get();
  }

  /// Loads complete Madani Mushaf lines, Ayahs, translations, and word meanings
  /// for [pageNumber] (`1..604`).
  Future<MushafPageBundle> getMushafPageBundle(
    int pageNumber, {
    required String editionId,
    String wordLangCode = 'en',
  }) async {
    final pageLines = await (select(mushafLines)
          ..where((MushafLines t) => t.pageNumber.equals(pageNumber))
          ..orderBy(<OrderingTerm Function(MushafLines)>[
            (MushafLines t) => OrderingTerm.asc(t.lineNumber),
          ]))
        .get();

    final pageAyahs = await (select(ayahs)
          ..where((Ayahs t) => t.pageNumber.equals(pageNumber))
          ..orderBy(<OrderingTerm Function(Ayahs)>[
            (Ayahs t) => OrderingTerm.asc(t.id),
          ]))
        .get();

    final pageWords = await (select(quranWords)
          ..where((QuranWords t) => t.pageNumber.equals(pageNumber))
          ..orderBy(<OrderingTerm Function(QuranWords)>[
            (QuranWords t) => OrderingTerm.asc(t.id),
          ]))
        .get();

    final surahIds = <int>{
      for (final a in pageAyahs) a.surahId,
      for (final l in pageLines)
        if (l.surahId != null) l.surahId!,
    }.toList(growable: false);

    final surahsList = surahIds.isEmpty
        ? const <Surah>[]
        : await (select(surahs)..where((Surahs t) => t.id.isIn(surahIds)))
            .get();

    final ayahIds = pageAyahs.map((Ayah a) => a.id).toList(growable: false);
    final translations = ayahIds.isEmpty
        ? const <QuranTranslation>[]
        : await (select(quranTranslations)
              ..where(
                (QuranTranslations t) =>
                    t.ayahId.isIn(ayahIds) & t.editionId.equals(editionId),
              ))
            .get();

    final wordIds =
        pageWords.map((QuranWord w) => w.id).toList(growable: false);
    final meanings = await _loadWordMeaningsWithFallback(
      wordIds: wordIds,
      preferredLang: wordLangCode,
    );

    final wordsByLine = <int, List<QuranWord>>{};
    final wordsByAyahId = <int, List<QuranWord>>{};
    for (final w in pageWords) {
      wordsByLine.putIfAbsent(w.lineNumber, () => <QuranWord>[]).add(w);
      wordsByAyahId.putIfAbsent(w.ayahId, () => <QuranWord>[]).add(w);
    }

    return MushafPageBundle(
      pageNumber: pageNumber,
      juzNumber: pageAyahs.isEmpty ? 1 : pageAyahs.first.juzNumber,
      surahsById: <int, Surah>{for (final s in surahsList) s.id: s},
      lines: pageLines,
      ayahs: pageAyahs,
      wordsByLine: wordsByLine,
      wordsByAyahId: wordsByAyahId,
      translationsByAyahId: <int, String>{
        for (final t in translations) t.ayahId: t.translationText,
      },
      meaningByWordId: meanings,
    );
  }

  /// Loads complete Surah verses, translations, and word-by-word meanings.
  Future<SurahVersesBundle?> getSurahVersesBundle(
    int surahId, {
    required String editionId,
    String wordLangCode = 'en',
  }) async {
    final surah = await getSurahById(surahId);
    if (surah == null) return null;

    final surahAyahs = await getAyahsForSurah(surahId);
    final ayahIds = surahAyahs.map((Ayah a) => a.id).toList(growable: false);

    final translations = ayahIds.isEmpty
        ? const <QuranTranslation>[]
        : await (select(quranTranslations)
              ..where(
                (QuranTranslations t) =>
                    t.ayahId.isIn(ayahIds) & t.editionId.equals(editionId),
              ))
            .get();

    final words = ayahIds.isEmpty
        ? const <QuranWord>[]
        : await (select(quranWords)
              ..where((QuranWords t) => t.ayahId.isIn(ayahIds))
              ..orderBy(<OrderingTerm Function(QuranWords)>[
                (QuranWords t) => OrderingTerm.asc(t.id),
              ]))
            .get();

    final wordIds = words.map((QuranWord w) => w.id).toList(growable: false);
    final meanings = await _loadWordMeaningsWithFallback(
      wordIds: wordIds,
      preferredLang: wordLangCode,
    );

    final wordsByAyahId = <int, List<QuranWord>>{};
    for (final w in words) {
      wordsByAyahId.putIfAbsent(w.ayahId, () => <QuranWord>[]).add(w);
    }

    return SurahVersesBundle(
      surah: surah,
      ayahs: surahAyahs,
      translationsByAyahId: <int, String>{
        for (final t in translations) t.ayahId: t.translationText,
      },
      wordsByAyahId: wordsByAyahId,
      meaningByWordId: meanings,
    );
  }

  Future<Map<int, String>> _loadWordMeaningsWithFallback({
    required List<int> wordIds,
    required String preferredLang,
  }) async {
    if (wordIds.isEmpty) return const <int, String>{};
    final rows = await (select(wordMeanings)
          ..where(
            (WordMeanings t) =>
                t.wordId.isIn(wordIds) &
                (t.langCode.equals(preferredLang) | t.langCode.equals('en')),
          ))
        .get();

    final map = <int, String>{};
    for (final row in rows) {
      if (row.langCode == preferredLang || !map.containsKey(row.wordId)) {
        map[row.wordId] = row.meaning;
      }
    }
    return map;
  }

  /// Returns all 30 Juz boundaries ordered 1..30.
  Future<List<JuzSummary>> getJuzIndex() async {
    final rows = await customSelect(
      'SELECT juz_number, MIN(page_number) AS start_page, '
      'MAX(page_number) AS end_page, MIN(surah_id) AS start_surah_id '
      'FROM ayahs GROUP BY juz_number ORDER BY juz_number ASC',
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{ayahs},
    ).get();

    return rows
        .map(
          (QueryRow r) => JuzSummary(
            juzNumber: r.read<int>('juz_number'),
            startPage: r.read<int>('start_page'),
            endPage: r.read<int>('end_page'),
            startSurahId: r.read<int>('start_surah_id'),
          ),
        )
        .toList(growable: false);
  }

  /// Full-text FTS5 search across clean Arabic text and 6 translations.
  Future<List<QuranSearchResult>> searchQuranFts(
    String query, {
    String? langCode,
    int limit = 40,
  }) async {
    final sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) return const <QuranSearchResult>[];

    final terms = sanitized
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .map((String t) => '$t*')
        .join(' ');

    final langFilter = langCode != null ? 'AND qf.lang_code = ? ' : '';
    final vars = <Variable<Object>>[
      Variable.withString(terms),
      if (langCode != null) Variable.withString(langCode),
      Variable.withInt(limit),
    ];

    final rows = await customSelect(
      'SELECT a.*, s.name_ar AS surah_name_ar, s.name_translit AS surah_name_translit, '
      's.revelation_type, s.ayah_count, s.start_page, '
      'qf.content AS matched_text, qf.lang_code AS matched_lang '
      'FROM quran_fts qf '
      'INNER JOIN ayahs a ON a.id = qf.ayah_id '
      'INNER JOIN surahs s ON s.id = a.surah_id '
      'WHERE quran_fts MATCH ? $langFilter'
      'GROUP BY a.id '
      'ORDER BY a.id ASC '
      'LIMIT ?',
      variables: vars,
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{ayahs, surahs},
    ).get();

    return rows.map((QueryRow r) {
      final ayah = Ayah(
        id: r.read<int>('id'),
        surahId: r.read<int>('surah_id'),
        ayahNumber: r.read<int>('ayah_number'),
        pageNumber: r.read<int>('page_number'),
        juzNumber: r.read<int>('juz_number'),
        hizbNumber: r.read<int>('hizb_number'),
        rubNumber: r.read<int>('rub_number'),
        textUthmani: r.read<String>('text_uthmani'),
        textSimple: r.read<String>('text_simple'),
        sajdahType: r.readNullable<String>('sajdah_type'),
      );
      final surah = Surah(
        id: r.read<int>('surah_id'),
        nameAr: r.read<String>('surah_name_ar'),
        nameTranslit: r.read<String>('surah_name_translit'),
        revelationType: r.read<String>('revelation_type'),
        ayahCount: r.read<int>('ayah_count'),
        startPage: r.read<int>('start_page'),
      );
      return QuranSearchResult(
        ayah: ayah,
        surah: surah,
        matchedText: r.read<String>('matched_text'),
        langCode: r.read<String>('matched_lang'),
      );
    }).toList(growable: false);
  }

  Future<List<Qari>> getAllQaris() {
    return select(qaris).get();
  }

  Future<List<AyahTiming>> getTimingsForSurah({
    required String qariId,
    required int surahId,
  }) {
    return (select(ayahTimings)
          ..where(
            (AyahTimings t) =>
                t.qariId.equals(qariId) & t.surahId.equals(surahId),
          )
          ..orderBy(<OrderingTerm Function(AyahTimings)>[
            (AyahTimings t) => OrderingTerm.asc(t.ayahNumber),
          ]))
        .get();
  }

  Future<List<DuaCategory>> getDuaCategoriesByType(String type) {
    return (select(duaCategories)
          ..where((DuaCategories t) => t.categoryType.equals(type))
          ..orderBy(<OrderingTerm Function(DuaCategories)>[
            (DuaCategories t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .get();
  }

  Future<List<DuaCategory>> getAllDuaCategories() {
    return (select(duaCategories)
          ..orderBy(<OrderingTerm Function(DuaCategories)>[
            (DuaCategories t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .get();
  }

  /// Fetches Duas/Adhkar for a category with localized text (falling back to EN).
  Future<List<LocalizedDuaItem>> getDuasForCategory(
    int categoryId, {
    required String langCode,
  }) async {
    final cat = await (select(duaCategories)
          ..where((DuaCategories t) => t.id.equals(categoryId)))
        .getSingleOrNull();
    if (cat == null) return const <LocalizedDuaItem>[];

    final entries = await (select(duas)
          ..where((Duas t) => t.categoryId.equals(categoryId))
          ..orderBy(<OrderingTerm Function(Duas)>[
            (Duas t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    if (entries.isEmpty) return const <LocalizedDuaItem>[];

    final ids = entries.map((DuaEntry d) => d.id).toList(growable: false);
    final transRows = await (select(duaTranslations)
          ..where(
            (DuaTranslations t) =>
                t.duaId.isIn(ids) &
                (t.langCode.equals(langCode) | t.langCode.equals('en')),
          ))
        .get();

    final bestTrans = <int, DuaTranslation>{};
    for (final row in transRows) {
      if (row.langCode == langCode || !bestTrans.containsKey(row.duaId)) {
        bestTrans[row.duaId] = row;
      }
    }

    return entries.map((DuaEntry entry) {
      final t = bestTrans[entry.id];
      return LocalizedDuaItem(
        dua: entry,
        category: cat,
        title: t?.title ?? entry.transliteration,
        translation: t?.translation ?? '',
        virtue: t?.virtue,
      );
    }).toList(growable: false);
  }

  /// Fetches all Duas across multiple categories (e.g., all Daily or Mood Duas).
  Future<List<LocalizedDuaItem>> getDuasByType(
    String type, {
    required String langCode,
    String? moodKey,
  }) async {
    final cats = await (select(duaCategories)
          ..where((DuaCategories t) {
            final base = t.categoryType.equals(type);
            return moodKey == null ? base : base & t.moodKey.equals(moodKey);
          })
          ..orderBy(<OrderingTerm Function(DuaCategories)>[
            (DuaCategories t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .get();
    final items = <LocalizedDuaItem>[];
    for (final cat in cats) {
      items.addAll(await getDuasForCategory(cat.id, langCode: langCode));
    }
    return items;
  }

  /// Lists Hadiths optionally filtered by collection, with localized fallback.
  Future<List<LocalizedHadithItem>> getHadiths({
    String? collectionId,
    required String langCode,
    int limit = 100,
  }) async {
    final query = select(hadiths)
      ..orderBy(<OrderingTerm Function(Hadiths)>[
        (Hadiths t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit);
    if (collectionId != null) {
      query.where((Hadiths t) => t.collectionId.equals(collectionId));
    }

    final rows = await query.get();
    return _hydrateHadithTranslations(rows, langCode: langCode);
  }

  /// Full-text FTS5 search across Hadith Arabic & translated corpora.
  Future<List<LocalizedHadithItem>> searchHadithsFts(
    String query, {
    required String langCode,
    String? collectionId,
    int limit = 40,
  }) async {
    final sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) {
      return getHadiths(
        collectionId: collectionId,
        langCode: langCode,
        limit: limit,
      );
    }

    final terms = sanitized
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .map((String t) => '$t*')
        .join(' ');

    final colFilter = collectionId != null ? 'AND h.collection_id = ? ' : '';
    final vars = <Variable<Object>>[
      Variable.withString(terms),
      if (collectionId != null) Variable.withString(collectionId),
      Variable.withInt(limit),
    ];

    final rows = await customSelect(
      'SELECT h.* FROM hadith_fts hf '
      'INNER JOIN hadiths h ON h.id = hf.hadith_id '
      'WHERE hadith_fts MATCH ? $colFilter'
      'GROUP BY h.id '
      'ORDER BY h.id ASC '
      'LIMIT ?',
      variables: vars,
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{hadiths},
    ).get();

    final entries = rows.map((QueryRow r) {
      return HadithEntry(
        id: r.read<int>('id'),
        collectionId: r.read<String>('collection_id'),
        chapterId: r.read<int>('chapter_id'),
        hadithNumber: r.read<String>('hadith_number'),
        narrator: r.read<String>('narrator'),
        grade: r.read<String>('grade'),
        textAr: r.read<String>('text_ar'),
      );
    }).toList(growable: false);

    return _hydrateHadithTranslations(entries, langCode: langCode);
  }

  Future<List<LocalizedHadithItem>> _hydrateHadithTranslations(
    List<HadithEntry> entries, {
    required String langCode,
  }) async {
    if (entries.isEmpty) return const <LocalizedHadithItem>[];
    final ids = entries.map((HadithEntry h) => h.id).toList(growable: false);

    final transRows = await (select(hadithTranslations)
          ..where(
            (HadithTranslations t) =>
                t.hadithId.isIn(ids) &
                (t.langCode.equals(langCode) | t.langCode.equals('en')),
          ))
        .get();

    final best = <int, HadithTranslation>{};
    for (final row in transRows) {
      if (row.langCode == langCode || !best.containsKey(row.hadithId)) {
        best[row.hadithId] = row;
      }
    }

    return entries.map((HadithEntry h) {
      final t = best[h.id];
      return LocalizedHadithItem(
        hadith: h,
        localizedText: t?.bodyText ?? h.textAr,
        commentary: t?.commentary,
      );
    }).toList(growable: false);
  }

  Future<List<LearnLesson>> getAllLearnLessons() {
    return (select(learnLessons)
          ..orderBy(<OrderingTerm Function(LearnLessons)>[
            (LearnLessons t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Offline FTS5 search across bundled [WorldCities].
  Future<List<WorldCity>> searchCitiesFts(String query, {int limit = 20}) async {
    final sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) {
      return (select(worldCities)
            ..orderBy(<OrderingTerm Function(WorldCities)>[
              (WorldCities t) => OrderingTerm.desc(t.population),
            ])
            ..limit(limit))
          .get();
    }

    final terms = sanitized
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .map((String t) => '$t*')
        .join(' ');

    final rows = await customSelect(
      'SELECT wc.* FROM world_cities wc '
      'INNER JOIN cities_fts cf ON cf.rowid = wc.id '
      'WHERE cities_fts MATCH ? '
      'ORDER BY wc.population DESC '
      'LIMIT ?',
      variables: <Variable<Object>>[
        Variable.withString(terms),
        Variable.withInt(limit),
      ],
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{worldCities},
    ).get();

    if (rows.isNotEmpty) {
      return rows.map(_mapWorldCity).toList(growable: false);
    }

    final likePattern = '%$sanitized%';
    final fallbackRows = await customSelect(
      'SELECT * FROM world_cities '
      'WHERE LOWER(name_ascii) LIKE LOWER(?) '
      'OR LOWER(name_local) LIKE LOWER(?) '
      'OR LOWER(country_code) LIKE LOWER(?) '
      'ORDER BY population DESC '
      'LIMIT ?',
      variables: <Variable<Object>>[
        Variable.withString(likePattern),
        Variable.withString(likePattern),
        Variable.withString(likePattern),
        Variable.withInt(limit),
      ],
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{worldCities},
    ).get();

    return fallbackRows.map(_mapWorldCity).toList(growable: false);
  }

  /// Finds the nearest offline city to [lat], [lng] using cosine-weighted degree distance.
  Future<WorldCity?> findNearestCity(double lat, double lng) async {
    final cosLat = math.cos(lat * math.pi / 180.0);
    final cosSquared = cosLat * cosLat;
    final rows = await customSelect(
      'SELECT * FROM world_cities '
      'ORDER BY ((lat - ?) * (lat - ?)) + ((lng - ?) * (lng - ?) * ?) ASC '
      'LIMIT 1',
      variables: <Variable<Object>>[
        Variable.withReal(lat),
        Variable.withReal(lat),
        Variable.withReal(lng),
        Variable.withReal(lng),
        Variable.withReal(cosSquared),
      ],
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{worldCities},
    ).get();

    if (rows.isEmpty) return null;
    return _mapWorldCity(rows.first);
  }

  static WorldCity _mapWorldCity(QueryRow row) {
    return WorldCity(
      id: row.read<int>('id'),
      nameAscii: row.read<String>('name_ascii'),
      nameLocal: row.read<String>('name_local'),
      countryCode: row.read<String>('country_code'),
      latitude: row.read<double>('lat'),
      longitude: row.read<double>('lng'),
      timezoneId: row.read<String>('timezone_id'),
      population: row.read<int>('population'),
    );
  }

  static String _sanitizeFtsQuery(String input) {
    return input
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]+', unicode: true), ' ')
        .trim();
  }
}
