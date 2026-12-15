import 'package:drift/drift.dart';

/// Metadata key-value table inside the read-only content SQLite asset.
@DataClassName('SchemaMetaEntry')
class SchemaMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DataClassName('Surah')
class Surahs extends Table {
  IntColumn get id => integer()();
  TextColumn get nameAr => text()();
  TextColumn get nameTranslit => text()();
  TextColumn get revelationType => text()(); // meccan | medinan
  IntColumn get ayahCount => integer()();
  IntColumn get startPage => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('Ayah')
class Ayahs extends Table {
  IntColumn get id => integer()();
  IntColumn get surahId => integer().references(Surahs, #id)();
  IntColumn get ayahNumber => integer()();
  IntColumn get pageNumber => integer()();
  IntColumn get juzNumber => integer()();
  IntColumn get hizbNumber => integer()();
  IntColumn get rubNumber => integer()();
  TextColumn get textUthmani => text()();
  TextColumn get textSimple => text()();
  TextColumn get sajdahType => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('MushafLine')
class MushafLines extends Table {
  IntColumn get pageNumber => integer()();
  IntColumn get lineNumber => integer()();
  TextColumn get lineType => text()(); // ayah | surah_header | basmallah
  IntColumn get firstWordId => integer().nullable()();
  IntColumn get lastWordId => integer().nullable()();
  IntColumn get surahId => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
        pageNumber,
        lineNumber,
      };
}

@DataClassName('QuranWord')
class QuranWords extends Table {
  IntColumn get id => integer()();
  IntColumn get ayahId => integer().references(Ayahs, #id)();
  IntColumn get wordPosition => integer()();
  IntColumn get pageNumber => integer()();
  IntColumn get lineNumber => integer()();
  TextColumn get textUthmani => text()();
  TextColumn get transliteration => text()();
  TextColumn get rootAr => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('WordMeaning')
class WordMeanings extends Table {
  IntColumn get wordId => integer().references(QuranWords, #id)();
  TextColumn get langCode => text()();
  TextColumn get meaning => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{wordId, langCode};
}

@DataClassName('QuranTranslation')
class QuranTranslations extends Table {
  IntColumn get ayahId => integer().references(Ayahs, #id)();
  TextColumn get editionId => text()();
  TextColumn get langCode => text()();
  TextColumn get translationText => text().named('text')();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{ayahId, editionId};
}

@DataClassName('Qari')
class Qaris extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get style => text()();
  TextColumn get baseUrl => text()();
  IntColumn get bitrate => integer()();
  BoolColumn get isBundledSample =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('AyahTiming')
class AyahTimings extends Table {
  TextColumn get qariId => text().references(Qaris, #id)();
  IntColumn get surahId => integer().references(Surahs, #id)();
  IntColumn get ayahNumber => integer()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
        qariId,
        surahId,
        ayahNumber,
      };
}

@DataClassName('DuaCategory')
class DuaCategories extends Table {
  IntColumn get id => integer()();
  TextColumn get slug => text()();
  TextColumn get categoryType => text().named('type')(); // adhkar | daily | mood
  TextColumn get moodKey => text().nullable()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('DuaEntry')
class Duas extends Table {
  IntColumn get id => integer()();
  IntColumn get categoryId => integer().references(DuaCategories, #id)();
  TextColumn get textAr => text()();
  TextColumn get transliteration => text()();
  IntColumn get repeatTarget => integer().withDefault(const Constant(1))();
  TextColumn get sourceRef => text()();
  TextColumn get audioAsset => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('DuaTranslation')
class DuaTranslations extends Table {
  IntColumn get duaId => integer().references(Duas, #id)();
  TextColumn get langCode => text()();
  TextColumn get title => text()();
  TextColumn get translation => text()();
  TextColumn get virtue => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{duaId, langCode};
}

@DataClassName('HadithEntry')
class Hadiths extends Table {
  IntColumn get id => integer()();
  TextColumn get collectionId => text()();
  IntColumn get chapterId => integer()();
  TextColumn get hadithNumber => text()();
  TextColumn get narrator => text()();
  TextColumn get grade => text()();
  TextColumn get textAr => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('HadithTranslation')
class HadithTranslations extends Table {
  IntColumn get hadithId => integer().references(Hadiths, #id)();
  TextColumn get langCode => text()();
  TextColumn get bodyText => text().named('text')();
  TextColumn get commentary => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{hadithId, langCode};
}

@DataClassName('LearnLesson')
class LearnLessons extends Table {
  IntColumn get id => integer()();
  TextColumn get topicSlug => text()();
  IntColumn get orderIndex => integer()();
  TextColumn get cardsJsonLocalized => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('WorldCity')
class WorldCities extends Table {
  IntColumn get id => integer()();
  TextColumn get nameAscii => text()();
  TextColumn get nameLocal => text()();
  TextColumn get countryCode => text()();
  RealColumn get latitude => real().named('lat')();
  RealColumn get longitude => real().named('lng')();
  TextColumn get timezoneId => text()();
  IntColumn get population => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
