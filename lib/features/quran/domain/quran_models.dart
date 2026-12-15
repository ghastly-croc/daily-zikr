import 'package:flutter/foundation.dart';
import '../../../core/database/content_db/content_database.dart';

/// Reader display mode stored in `UserPreferences.quranViewMode`.
enum QuranViewMode {
  mushaf('mushaf'),
  verse('verse');

  const QuranViewMode(this.storageKey);
  final String storageKey;

  static QuranViewMode fromStorageKey(String? raw) {
    return values.firstWhere(
      (QuranViewMode m) => m.storageKey == raw,
      orElse: () => QuranViewMode.mushaf,
    );
  }
}

/// Built-in offline Qur'an translation/tafsir editions matching app locales.
@immutable
class QuranTranslationEdition {
  const QuranTranslationEdition({
    required this.editionId,
    required this.langCode,
    required this.displayName,
  });

  final String editionId;
  final String langCode;
  final String displayName;

  static const List<QuranTranslationEdition> supported =
      <QuranTranslationEdition>[
    QuranTranslationEdition(
      editionId: 'en_sahih',
      langCode: 'en',
      displayName: 'English · Sahih International',
    ),
    QuranTranslationEdition(
      editionId: 'ar_muyassar',
      langCode: 'ar',
      displayName: 'العربية · التفسير الميسر',
    ),
    QuranTranslationEdition(
      editionId: 'ur_jalandhry',
      langCode: 'ur',
      displayName: 'اردو · فتح محمد جالندھری',
    ),
    QuranTranslationEdition(
      editionId: 'tr_diyanet',
      langCode: 'tr',
      displayName: 'Türkçe · Diyanet İşleri',
    ),
    QuranTranslationEdition(
      editionId: 'id_kemenag',
      langCode: 'id',
      displayName: 'Indonesia · Kemenag RI',
    ),
    QuranTranslationEdition(
      editionId: 'fr_hamidullah',
      langCode: 'fr',
      displayName: 'Français · Hamidullah',
    ),
  ];

  static QuranTranslationEdition byId(String editionId) {
    return supported.firstWhere(
      (QuranTranslationEdition e) => e.editionId == editionId,
      orElse: () => supported.first,
    );
  }

  static QuranTranslationEdition defaultForLocale(String langCode) {
    return supported.firstWhere(
      (QuranTranslationEdition e) => e.langCode == langCode,
      orElse: () => supported.first,
    );
  }
}

/// Complete rendered data bundle for one Madani Mushaf page (1..604).
@immutable
class MushafPageBundle {
  const MushafPageBundle({
    required this.pageNumber,
    required this.juzNumber,
    required this.surahsById,
    required this.lines,
    required this.ayahs,
    required this.wordsByLine,
    required this.wordsByAyahId,
    required this.translationsByAyahId,
    required this.meaningByWordId,
  });

  final int pageNumber;
  final int juzNumber;
  final Map<int, Surah> surahsById;
  final List<MushafLine> lines;
  final List<Ayah> ayahs;
  final Map<int, List<QuranWord>> wordsByLine;
  final Map<int, List<QuranWord>> wordsByAyahId;
  final Map<int, String> translationsByAyahId;
  final Map<int, String> meaningByWordId;
}

/// Complete data bundle for one Surah in Verse-by-Verse mode.
@immutable
class SurahVersesBundle {
  const SurahVersesBundle({
    required this.surah,
    required this.ayahs,
    required this.translationsByAyahId,
    required this.wordsByAyahId,
    required this.meaningByWordId,
  });

  final Surah surah;
  final List<Ayah> ayahs;
  final Map<int, String> translationsByAyahId;
  final Map<int, List<QuranWord>> wordsByAyahId;
  final Map<int, String> meaningByWordId;
}

/// Summary row for jumping by Juz (1..30) and mapping Khatam page targets.
@immutable
class JuzSummary {
  const JuzSummary({
    required this.juzNumber,
    required this.startPage,
    required this.endPage,
    required this.startSurahId,
  });

  final int juzNumber;
  final int startPage;
  final int endPage;
  final int startSurahId;
}

/// FTS5 search hit inside Arabic text or localized translations.
@immutable
class QuranSearchResult {
  const QuranSearchResult({
    required this.ayah,
    required this.surah,
    required this.matchedText,
    required this.langCode,
  });

  final Ayah ayah;
  final Surah surah;
  final String matchedText;
  final String langCode;
}
