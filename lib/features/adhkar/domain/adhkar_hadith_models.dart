import 'package:flutter/foundation.dart';
import '../../../core/database/content_db/content_database.dart';

/// Dua / Adhkar record paired with its localized title, translation, and virtue.
@immutable
class LocalizedDuaItem {
  const LocalizedDuaItem({
    required this.dua,
    required this.category,
    required this.title,
    required this.translation,
    this.virtue,
  });

  final DuaEntry dua;
  final DuaCategory category;
  final String title;
  final String translation;
  final String? virtue;
}

/// Hadith record paired with localized translation & commentary.
@immutable
class LocalizedHadithItem {
  const LocalizedHadithItem({
    required this.hadith,
    required this.localizedText,
    this.commentary,
  });

  final HadithEntry hadith;
  final String localizedText;
  final String? commentary;
}
