#!/usr/bin/env python3
"""Builds the bundled read-only Daily Zikr SQLite content database (v2).

Populates:
- All 114 Surahs metadata (verified 6,236 ayahs across 604 Madani Mushaf pages)
- Full 6,236 Ayahs (Uthmani + clean searchable Arabic) from api.alquran.cloud
- Full 6-language translations (en, ar, ur, tr, id, fr) = 37,416 translation rows
- Full 604-page 15-line Madani Mushaf layout (`mushaf_lines`) & ~77k word tokens
  (`quran_words`, `word_meanings`) from api.quran.com
- 4 Qaris & full millisecond `ayah_timings` across all 114 surahs (24,944 rows)
- Adhkar & Mood Duas, Hadith entries, Learn lessons, World Cities, and FTS5 indexes
"""

from __future__ import annotations

import concurrent.futures
import json
import pathlib
import sqlite3
import sys
import time
import urllib.request

from adhkar_seed import DUA_CATEGORIES, DUAS_DATA
from learn_seed import LEARN_LESSONS

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE_DIR = pathlib.Path(__file__).resolve().parent / "cache"
OUT_DB = ROOT / "assets" / "databases" / "daily_zikr_content.sqlite"
CONTENT_VERSION = "5"

# (id, name_ar, name_translit, revelation_type, ayah_count, start_page)
SURAHS: list[tuple[int, str, str, str, int, int]] = [
    (1, "الفاتحة", "Al-Fatihah", "meccan", 7, 1),
    (2, "البقرة", "Al-Baqarah", "medinan", 286, 2),
    (3, "آل عمران", "Ali 'Imran", "medinan", 200, 50),
    (4, "النساء", "An-Nisa'", "medinan", 176, 77),
    (5, "المائدة", "Al-Ma'idah", "medinan", 120, 106),
    (6, "الأنعام", "Al-An'am", "meccan", 165, 128),
    (7, "الأعراف", "Al-A'raf", "meccan", 206, 151),
    (8, "الأنفال", "Al-Anfal", "medinan", 75, 177),
    (9, "التوبة", "At-Tawbah", "medinan", 129, 187),
    (10, "يونس", "Yunus", "meccan", 109, 208),
    (11, "هود", "Hud", "meccan", 123, 221),
    (12, "يوسف", "Yusuf", "meccan", 111, 235),
    (13, "الرعد", "Ar-Ra'd", "medinan", 43, 249),
    (14, "إبراهيم", "Ibrahim", "meccan", 52, 255),
    (15, "الحجر", "Al-Hijr", "meccan", 99, 262),
    (16, "النحل", "An-Nahl", "meccan", 128, 267),
    (17, "الإسراء", "Al-Isra", "meccan", 111, 282),
    (18, "الكهف", "Al-Kahf", "meccan", 110, 293),
    (19, "مريم", "Maryam", "meccan", 98, 305),
    (20, "طه", "Ta-Ha", "meccan", 135, 312),
    (21, "الأنبياء", "Al-Anbiya", "meccan", 112, 322),
    (22, "الحج", "Al-Hajj", "medinan", 78, 332),
    (23, "المؤمنون", "Al-Mu'minun", "meccan", 118, 342),
    (24, "النور", "An-Nur", "medinan", 64, 350),
    (25, "الفرقان", "Al-Furqan", "meccan", 77, 359),
    (26, "الشعراء", "Ash-Shu'ara", "meccan", 227, 367),
    (27, "النمل", "An-Naml", "meccan", 93, 377),
    (28, "القصص", "Al-Qasas", "meccan", 88, 385),
    (29, "العنكبوت", "Al-'Ankabut", "meccan", 69, 396),
    (30, "الروم", "Ar-Rum", "meccan", 60, 404),
    (31, "لقمان", "Luqman", "meccan", 34, 411),
    (32, "السجدة", "As-Sajdah", "meccan", 30, 415),
    (33, "الأحزاب", "Al-Ahzab", "medinan", 73, 418),
    (34, "سبأ", "Saba", "meccan", 54, 428),
    (35, "فاطر", "Fatir", "meccan", 45, 434),
    (36, "يس", "Ya-Sin", "meccan", 83, 440),
    (37, "الصافات", "As-Saffat", "meccan", 182, 446),
    (38, "ص", "Sad", "meccan", 88, 453),
    (39, "الزمر", "Az-Zumar", "meccan", 75, 458),
    (40, "غافر", "Ghafir", "meccan", 85, 467),
    (41, "فصلت", "Fussilat", "meccan", 54, 477),
    (42, "الشورى", "Ash-Shuraa", "meccan", 53, 483),
    (43, "الزخرف", "Az-Zukhruf", "meccan", 89, 489),
    (44, "الدخان", "Ad-Dukhan", "meccan", 59, 496),
    (45, "الجاثية", "Al-Jathiyah", "meccan", 37, 499),
    (46, "الأحقاف", "Al-Ahqaf", "meccan", 35, 502),
    (47, "محمد", "Muhammad", "medinan", 38, 507),
    (48, "الفتح", "Al-Fath", "medinan", 29, 511),
    (49, "الحجرات", "Al-Hujurat", "medinan", 18, 515),
    (50, "ق", "Qaf", "meccan", 45, 518),
    (51, "الذاريات", "Adh-Dhariyat", "meccan", 60, 520),
    (52, "الطور", "At-Tur", "meccan", 49, 523),
    (53, "النجم", "An-Najm", "meccan", 62, 526),
    (54, "القمر", "Al-Qamar", "meccan", 55, 528),
    (55, "الرحمن", "Ar-Rahman", "medinan", 78, 531),
    (56, "الواقعة", "Al-Waqi'ah", "meccan", 96, 534),
    (57, "الحديد", "Al-Hadid", "medinan", 29, 537),
    (58, "المجادلة", "Al-Mujadila", "medinan", 22, 542),
    (59, "الحشر", "Al-Hashr", "medinan", 24, 545),
    (60, "الممتحنة", "Al-Mumtahanah", "medinan", 13, 549),
    (61, "الصف", "As-Saff", "medinan", 14, 551),
    (62, "الجمعة", "Al-Jumu'ah", "medinan", 11, 553),
    (63, "المنافقون", "Al-Munafiqun", "medinan", 11, 554),
    (64, "التغابن", "At-Taghabun", "medinan", 18, 556),
    (65, "الطلاق", "At-Talaq", "medinan", 12, 558),
    (66, "التحريم", "At-Tahrim", "medinan", 12, 560),
    (67, "الملك", "Al-Mulk", "meccan", 30, 562),
    (68, "القلم", "Al-Qalam", "meccan", 52, 564),
    (69, "الحاقة", "Al-Haqqah", "meccan", 52, 566),
    (70, "المعارج", "Al-Ma'arij", "meccan", 44, 568),
    (71, "نوح", "Nuh", "meccan", 28, 570),
    (72, "الجن", "Al-Jinn", "meccan", 28, 572),
    (73, "المزمل", "Al-Muzzammil", "meccan", 20, 574),
    (74, "المدثر", "Al-Muddaththir", "meccan", 56, 575),
    (75, "القيامة", "Al-Qiyamah", "meccan", 40, 577),
    (76, "الإنسان", "Al-Insan", "medinan", 31, 578),
    (77, "المرسلات", "Al-Mursalat", "meccan", 50, 580),
    (78, "النبأ", "An-Naba", "meccan", 40, 582),
    (79, "النازعات", "An-Nazi'at", "meccan", 46, 583),
    (80, "عبس", "'Abasa", "meccan", 42, 585),
    (81, "التكوير", "At-Takwir", "meccan", 29, 586),
    (82, "الانفطار", "Al-Infitar", "meccan", 19, 587),
    (83, "المطففين", "Al-Mutaffifin", "meccan", 36, 587),
    (84, "الانشقاق", "Al-Inshiqaq", "meccan", 25, 589),
    (85, "البروج", "Al-Buruj", "meccan", 22, 590),
    (86, "الطارق", "At-Tariq", "meccan", 17, 591),
    (87, "الأعلى", "Al-A'la", "meccan", 19, 591),
    (88, "الغاشية", "Al-Ghashiyah", "meccan", 26, 592),
    (89, "الفجر", "Al-Fajr", "meccan", 30, 593),
    (90, "البلد", "Al-Balad", "meccan", 20, 594),
    (91, "الشمس", "Ash-Shams", "meccan", 15, 595),
    (92, "الليل", "Al-Lail", "meccan", 21, 595),
    (93, "الضحى", "Ad-Duha", "meccan", 11, 596),
    (94, "الشرح", "Ash-Sharh", "meccan", 8, 596),
    (95, "التين", "At-Tin", "meccan", 8, 597),
    (96, "العلق", "Al-'Alaq", "meccan", 19, 597),
    (97, "القدر", "Al-Qadr", "meccan", 5, 598),
    (98, "البينة", "Al-Bayyinah", "medinan", 8, 598),
    (99, "الزلزلة", "Az-Zalzalah", "medinan", 8, 599),
    (100, "العاديات", "Al-'Adiyat", "meccan", 11, 599),
    (101, "القارعة", "Al-Qari'ah", "meccan", 11, 600),
    (102, "التكاثر", "At-Takathur", "meccan", 8, 600),
    (103, "العصر", "Al-'Asr", "meccan", 3, 601),
    (104, "الهمزة", "Al-Humazah", "meccan", 9, 601),
    (105, "الفيل", "Al-Fil", "meccan", 5, 601),
    (106, "قريش", "Quraysh", "meccan", 4, 602),
    (107, "الماعون", "Al-Ma'un", "meccan", 7, 602),
    (108, "الكوثر", "Al-Kawthar", "meccan", 3, 602),
    (109, "الكافرون", "Al-Kafirun", "meccan", 6, 603),
    (110, "النصر", "An-Nasr", "medinan", 3, 603),
    (111, "المسد", "Al-Masad", "meccan", 5, 603),
    (112, "الإخلاص", "Al-Ikhlas", "meccan", 4, 604),
    (113, "الفلق", "Al-Falaq", "meccan", 5, 604),
    (114, "الناس", "An-Nas", "meccan", 6, 604),
]

TRANSLATION_EDITIONS = [
    ("en_sahih", "en", "en.sahih"),
    ("ar_muyassar", "ar", "ar.muyassar"),
    ("ur_jalandhry", "ur", "ur.jalandhry"),
    ("tr_diyanet", "tr", "tr.diyanet"),
    ("id_kemenag", "id", "id.indonesian"),
    ("fr_hamidullah", "fr", "fr.hamidullah"),
]

# (local_id, api_recitation_id, display_name, style, base_url, bitrate, is_bundled_sample)
QARIS = [
    ("alafasy", 7, "Mishary Rashid Alafasy", "Murattal", "https://download.quranicaudio.com/qdc/mishari_al_afasy/murattal/", 128, 1),
    ("abdulbasit", 2, "AbdulBaset AbdulSamad", "Murattal", "https://download.quranicaudio.com/qdc/abdul_baset/murattal/", 128, 0),
    ("husary", 6, "Mahmoud Khalil Al-Husary", "Murattal", "https://download.quranicaudio.com/qdc/khalil_al_husary/murattal/", 128, 0),
    ("minshawi", 9, "Mohamed Siddiq al-Minshawi", "Murattal", "https://download.quranicaudio.com/qdc/siddiq_minshawi/murattal/", 128, 0),
]

WORLD_CITIES = [
    (1, "Makkah", "مكة المكرمة", "SA", 21.4225, 39.8262, "Asia/Riyadh", 2042000),
    (2, "Madinah", "المدينة المنورة", "SA", 24.4672, 39.6112, "Asia/Riyadh", 1488000),
    (3, "Riyadh", "الرياض", "SA", 24.7136, 46.6753, "Asia/Riyadh", 7676000),
    (4, "Jerusalem", "القدس", "PS", 31.7767, 35.2345, "Asia/Jerusalem", 936000),
    (5, "Cairo", "القاهرة", "EG", 30.0444, 31.2357, "Africa/Cairo", 21750000),
    (6, "Istanbul", "İstanbul", "TR", 41.0082, 28.9784, "Europe/Istanbul", 15840000),
    (7, "Ankara", "Ankara", "TR", 39.9334, 32.8597, "Europe/Istanbul", 5747000),
    (8, "Karachi", "کراچی", "PK", 24.8607, 67.0011, "Asia/Karachi", 16840000),
    (9, "Lahore", "لاہور", "PK", 31.5204, 74.3587, "Asia/Karachi", 13540000),
    (10, "Islamabad", "اسلام آباد", "PK", 33.6844, 73.0479, "Asia/Karachi", 1200000),
    (11, "Jakarta", "Jakarta", "ID", -6.2088, 106.8456, "Asia/Jakarta", 11075000),
    (12, "Bandung", "Bandung", "ID", -6.9175, 107.6191, "Asia/Jakarta", 2527000),
    (13, "Surabaya", "Surabaya", "ID", -7.2575, 112.7521, "Asia/Jakarta", 2970000),
    (14, "Kuala Lumpur", "Kuala Lumpur", "MY", 3.1390, 101.6869, "Asia/Kuala_Lumpur", 8420000),
    (15, "Singapore", "Singapore", "SG", 1.3521, 103.8198, "Asia/Singapore", 5917000),
    (16, "Dhaka", "ঢাকা", "BD", 23.8103, 90.4125, "Asia/Dhaka", 22478000),
    (17, "Delhi", "दिल्ली", "IN", 28.7041, 77.1025, "Asia/Kolkata", 32941000),
    (18, "Dubai", "دبي", "AE", 25.2048, 55.2708, "Asia/Dubai", 3550000),
    (19, "Doha", "الدوحة", "QA", 25.2854, 51.5310, "Asia/Qatar", 2382000),
    (20, "Amman", "عمّان", "JO", 31.9454, 35.9284, "Asia/Amman", 4007000),
    (21, "Casablanca", "الدار البيضاء", "MA", 33.5731, -7.5898, "Africa/Casablanca", 3840000),
    (22, "Algiers", "الجزائر", "DZ", 36.7538, 3.0588, "Africa/Algiers", 2850000),
    (23, "Tunis", "تونس", "TN", 36.8065, 10.1815, "Africa/Tunis", 2430000),
    (24, "Lagos", "Lagos", "NG", 6.5244, 3.3792, "Africa/Lagos", 15946000),
    (25, "London", "London", "GB", 51.5072, -0.1276, "Europe/London", 9648000),
    (26, "Birmingham", "Birmingham", "GB", 52.4862, -1.8904, "Europe/London", 1145000),
    (27, "Paris", "Paris", "FR", 48.8566, 2.3522, "Europe/Paris", 11208000),
    (28, "Marseille", "Marseille", "FR", 43.2965, 5.3698, "Europe/Paris", 873000),
    (29, "Berlin", "Berlin", "DE", 52.5200, 13.4050, "Europe/Berlin", 3677000),
    (30, "Amsterdam", "Amsterdam", "NL", 52.3676, 4.9041, "Europe/Amsterdam", 1174000),
    (31, "New York", "New York", "US", 40.7128, -74.0060, "America/New_York", 18937000),
    (32, "Chicago", "Chicago", "US", 41.8781, -87.6298, "America/Chicago", 8937000),
    (33, "Los Angeles", "Los Angeles", "US", 34.0522, -118.2437, "America/Los_Angeles", 12534000),
    (34, "Toronto", "Toronto", "CA", 43.6532, -79.3832, "America/Toronto", 6372000),
    (35, "Sydney", "Sydney", "AU", -33.8688, 151.2093, "Australia/Sydney", 5312000),
    (36, "Melbourne", "Melbourne", "AU", -37.8136, 144.9631, "Australia/Melbourne", 5207000),
    (37, "Tokyo", "東京", "JP", 35.6762, 139.6503, "Asia/Tokyo", 37194000),
    (38, "Sarajevo", "Sarajevo", "BA", 43.8563, 18.4131, "Europe/Sarajevo", 275000),
    (39, "Tashkent", "Toshkent", "UZ", 41.2995, 69.2401, "Asia/Tashkent", 2956000),
    (40, "Almaty", "Алматы", "KZ", 43.2220, 76.8512, "Asia/Almaty", 2161000),
]


def fetch_json_cached(url: str, cache_path: pathlib.Path, retries: int = 3) -> dict:
    if cache_path.exists():
        return json.loads(cache_path.read_text(encoding="utf-8"))
    cache_path.parent.mkdir(parents=True, exist_ok=True)
    last_err: Exception | None = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(
                url,
                headers={"User-Agent": "DailyZikrContentBuilder/2.0"},
            )
            with urllib.request.urlopen(req, timeout=25) as resp:
                raw = resp.read().decode("utf-8")
            data = json.loads(raw)
            cache_path.write_text(raw, encoding="utf-8")
            return data
        except Exception as err:
            last_err = err
            time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(f"Failed fetching {url}: {last_err}")


def create_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        PRAGMA foreign_keys = ON;
        PRAGMA user_version = 1;

        CREATE TABLE schema_meta (
            key TEXT PRIMARY KEY NOT NULL,
            value TEXT NOT NULL
        );

        CREATE TABLE surahs (
            id INTEGER PRIMARY KEY NOT NULL,
            name_ar TEXT NOT NULL,
            name_translit TEXT NOT NULL,
            revelation_type TEXT NOT NULL,
            ayah_count INTEGER NOT NULL,
            start_page INTEGER NOT NULL
        );

        CREATE TABLE ayahs (
            id INTEGER PRIMARY KEY NOT NULL,
            surah_id INTEGER NOT NULL REFERENCES surahs(id),
            ayah_number INTEGER NOT NULL,
            page_number INTEGER NOT NULL,
            juz_number INTEGER NOT NULL,
            hizb_number INTEGER NOT NULL,
            rub_number INTEGER NOT NULL,
            text_uthmani TEXT NOT NULL,
            text_simple TEXT NOT NULL,
            sajdah_type TEXT
        );
        CREATE INDEX idx_ayahs_page ON ayahs(page_number);
        CREATE INDEX idx_ayahs_juz ON ayahs(juz_number);
        CREATE INDEX idx_ayahs_surah_ayah ON ayahs(surah_id, ayah_number);

        CREATE TABLE mushaf_lines (
            page_number INTEGER NOT NULL,
            line_number INTEGER NOT NULL,
            line_type TEXT NOT NULL,
            first_word_id INTEGER,
            last_word_id INTEGER,
            surah_id INTEGER,
            PRIMARY KEY (page_number, line_number)
        );

        CREATE TABLE quran_words (
            id INTEGER PRIMARY KEY NOT NULL,
            ayah_id INTEGER NOT NULL REFERENCES ayahs(id),
            word_position INTEGER NOT NULL,
            page_number INTEGER NOT NULL,
            line_number INTEGER NOT NULL,
            text_uthmani TEXT NOT NULL,
            transliteration TEXT NOT NULL,
            root_ar TEXT
        );
        CREATE INDEX idx_qwords_page_line ON quran_words(page_number, line_number, id);
        CREATE INDEX idx_qwords_ayah ON quran_words(ayah_id, word_position);

        CREATE TABLE word_meanings (
            word_id INTEGER NOT NULL REFERENCES quran_words(id),
            lang_code TEXT NOT NULL,
            meaning TEXT NOT NULL,
            PRIMARY KEY (word_id, lang_code)
        );

        CREATE TABLE quran_translations (
            ayah_id INTEGER NOT NULL REFERENCES ayahs(id),
            edition_id TEXT NOT NULL,
            lang_code TEXT NOT NULL,
            text TEXT NOT NULL,
            PRIMARY KEY (ayah_id, edition_id)
        );
        CREATE INDEX idx_qtrans_edition ON quran_translations(edition_id, ayah_id);

        CREATE TABLE qaris (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            style TEXT NOT NULL,
            base_url TEXT NOT NULL,
            bitrate INTEGER NOT NULL,
            is_bundled_sample INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE ayah_timings (
            qari_id TEXT NOT NULL REFERENCES qaris(id),
            surah_id INTEGER NOT NULL REFERENCES surahs(id),
            ayah_number INTEGER NOT NULL,
            start_ms INTEGER NOT NULL,
            end_ms INTEGER NOT NULL,
            PRIMARY KEY (qari_id, surah_id, ayah_number)
        );

        CREATE TABLE dua_categories (
            id INTEGER PRIMARY KEY NOT NULL,
            slug TEXT NOT NULL,
            type TEXT NOT NULL,
            mood_key TEXT,
            sort_order INTEGER NOT NULL
        );

        CREATE TABLE duas (
            id INTEGER PRIMARY KEY NOT NULL,
            category_id INTEGER NOT NULL REFERENCES dua_categories(id),
            text_ar TEXT NOT NULL,
            transliteration TEXT NOT NULL,
            repeat_target INTEGER NOT NULL DEFAULT 1,
            source_ref TEXT NOT NULL,
            audio_asset TEXT
        );

        CREATE TABLE dua_translations (
            dua_id INTEGER NOT NULL REFERENCES duas(id),
            lang_code TEXT NOT NULL,
            title TEXT NOT NULL,
            translation TEXT NOT NULL,
            virtue TEXT,
            PRIMARY KEY (dua_id, lang_code)
        );

        CREATE TABLE hadiths (
            id INTEGER PRIMARY KEY NOT NULL,
            collection_id TEXT NOT NULL,
            chapter_id INTEGER NOT NULL,
            hadith_number TEXT NOT NULL,
            narrator TEXT NOT NULL,
            grade TEXT NOT NULL,
            text_ar TEXT NOT NULL
        );

        CREATE TABLE hadith_translations (
            hadith_id INTEGER NOT NULL REFERENCES hadiths(id),
            lang_code TEXT NOT NULL,
            text TEXT NOT NULL,
            commentary TEXT,
            PRIMARY KEY (hadith_id, lang_code)
        );

        CREATE TABLE learn_lessons (
            id INTEGER PRIMARY KEY NOT NULL,
            topic_slug TEXT NOT NULL,
            order_index INTEGER NOT NULL,
            cards_json_localized TEXT NOT NULL
        );

        CREATE TABLE world_cities (
            id INTEGER PRIMARY KEY NOT NULL,
            name_ascii TEXT NOT NULL,
            name_local TEXT NOT NULL,
            country_code TEXT NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            timezone_id TEXT NOT NULL,
            population INTEGER NOT NULL
        );

        CREATE VIRTUAL TABLE quran_fts USING fts5(
            ayah_id UNINDEXED,
            lang_code UNINDEXED,
            content
        );

        CREATE VIRTUAL TABLE hadith_fts USING fts5(
            hadith_id UNINDEXED,
            lang_code UNINDEXED,
            content
        );

        CREATE VIRTUAL TABLE cities_fts USING fts5(
            name_ascii,
            name_local,
            country_code,
            content='world_cities',
            content_rowid='id'
        );
        """
    )


def load_full_quran_editions() -> tuple[dict, dict, dict[str, dict]]:
    print("Fetching/reading AlQuran.cloud editions...")
    uthmani = fetch_json_cached(
        "https://api.alquran.cloud/v1/quran/quran-uthmani",
        CACHE_DIR / "alquran" / "quran-uthmani.json",
    )
    simple = fetch_json_cached(
        "https://api.alquran.cloud/v1/quran/quran-simple-clean",
        CACHE_DIR / "alquran" / "quran-simple-clean.json",
    )
    translations: dict[str, dict] = {}
    for edition_id, _lang, api_id in TRANSLATION_EDITIONS:
        translations[edition_id] = fetch_json_cached(
            f"https://api.alquran.cloud/v1/quran/{api_id}",
            CACHE_DIR / "alquran" / f"{api_id}.json",
        )
    return uthmani, simple, translations


def load_all_mushaf_pages() -> list[dict]:
    print("Fetching/reading 604 Madani Mushaf pages (word-by-word)...")

    def fetch_page(page: int) -> tuple[int, dict]:
        data = fetch_json_cached(
            f"https://api.quran.com/api/v4/verses/by_page/{page}"
            "?words=true&language=en&per_page=50&word_fields=text_uthmani,line_number",
            CACHE_DIR / "pages_en" / f"page_{page:03d}.json",
        )
        return page, data

    pages: dict[int, dict] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as pool:
        futures = [pool.submit(fetch_page, p) for p in range(1, 605)]
        for fut in concurrent.futures.as_completed(futures):
            p, data = fut.result()
            pages[p] = data
    return [pages[p] for p in range(1, 605)]


def load_all_qari_timings() -> list[tuple[str, int, int, int, int]]:
    print("Fetching/reading 4-Qari ayah timings (4 × 114 surahs)...")
    jobs: list[tuple[str, int, int]] = [
        (qari_id, api_id, surah_num)
        for qari_id, api_id, *_ in QARIS
        for surah_num in range(1, 115)
    ]

    def fetch_timing(job: tuple[str, int, int]) -> list[tuple[str, int, int, int, int]]:
        qari_id, api_id, surah_num = job
        data = fetch_json_cached(
            f"https://api.quran.com/api/v4/chapter_recitations/{api_id}/{surah_num}?segments=true",
            CACHE_DIR / "timings" / qari_id / f"surah_{surah_num:03d}.json",
        )
        audio_file = data.get("audio_file") or {}
        rows: list[tuple[str, int, int, int, int]] = []
        for ts in audio_file.get("timestamps", []):
            verse_key = str(ts["verse_key"])
            s_num, a_num = verse_key.split(":")
            rows.append(
                (
                    qari_id,
                    int(s_num),
                    int(a_num),
                    int(ts["timestamp_from"]),
                    int(ts["timestamp_to"]),
                )
            )
        return rows

    all_rows: list[tuple[str, int, int, int, int]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        for batch in pool.map(fetch_timing, jobs):
            all_rows.extend(batch)
    return all_rows


def load_hadith_collections() -> tuple[list[tuple], list[tuple], list[tuple]]:
    print("Fetching/reading Nawawi 40 & Hadith Qudsi collections...")
    base = "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions"
    collections = [
        (
            "nawawi40",
            1,
            "Sahih / Authentic (An-Nawawi 40)",
            "Imam An-Nawawi",
            "ara-nawawi",
            {"en": "eng-nawawi", "tr": "tur-nawawi", "fr": "fra-nawawi"},
        ),
        (
            "qudsi40",
            2,
            "Hadith Qudsi (40)",
            "Authenticated Chains",
            "ara-qudsi",
            {"en": "eng-qudsi", "fr": "fra-qudsi"},
        ),
    ]

    hadith_rows: list[tuple] = []
    trans_rows: list[tuple] = []
    fts_rows: list[tuple] = []
    next_id = 1

    for col_id, chapter_id, grade, default_narrator, ar_ed, lang_ed_map in collections:
        ar_json = fetch_json_cached(
            f"{base}/{ar_ed}.min.json",
            CACHE_DIR / "hadith" / f"{ar_ed}.json",
        )
        lang_jsons = {
            lang: fetch_json_cached(
                f"{base}/{ed_name}.min.json",
                CACHE_DIR / "hadith" / f"{ed_name}.json",
            )
            for lang, ed_name in lang_ed_map.items()
        }

        ar_by_num = {
            str(h.get("hadithnumber")): str(h.get("text") or "").strip()
            for h in ar_json.get("hadiths", [])
        }
        trans_by_lang = {
            lang: {
                str(h.get("hadithnumber")): str(h.get("text") or "").strip()
                for h in data.get("hadiths", [])
            }
            for lang, data in lang_jsons.items()
        }

        for h in ar_json.get("hadiths", []):
            h_num = str(h.get("hadithnumber"))
            text_ar = ar_by_num.get(h_num, "")
            if not text_ar:
                continue

            hid = next_id
            next_id += 1
            hadith_rows.append(
                (hid, col_id, chapter_id, h_num, default_narrator, grade, text_ar)
            )
            fts_rows.append((hid, "ar", text_ar))

            for lang, by_num in trans_by_lang.items():
                t_text = by_num.get(h_num, "").strip()
                if t_text:
                    trans_rows.append((hid, lang, t_text, f"{grade} #{h_num}"))
                    fts_rows.append((hid, lang, t_text))

    return hadith_rows, trans_rows, fts_rows


def seed_content(conn: sqlite3.Connection) -> None:
    assert len(SURAHS) == 114
    assert sum(s[4] for s in SURAHS) == 6236

    conn.execute(
        "INSERT INTO schema_meta (key, value) VALUES (?, ?)",
        ("content_version", CONTENT_VERSION),
    )

    conn.executemany(
        "INSERT INTO surahs (id, name_ar, name_translit, revelation_type, ayah_count, start_page) "
        "VALUES (?, ?, ?, ?, ?, ?)",
        SURAHS,
    )

    uthmani, simple, translations = load_full_quran_editions()
    uth_surahs = uthmani["data"]["surahs"]
    simp_surahs = simple["data"]["surahs"]

    ayah_rows: list[tuple] = []
    fts_rows: list[tuple] = []
    ayah_id_by_key: dict[tuple[int, int], int] = {}

    for s_idx in range(114):
        surah_id = uth_surahs[s_idx]["number"]
        u_ayahs = uth_surahs[s_idx]["ayahs"]
        s_ayahs = simp_surahs[s_idx]["ayahs"]
        assert len(u_ayahs) == len(s_ayahs)
        for a_idx, u_a in enumerate(u_ayahs):
            s_a = s_ayahs[a_idx]
            ayah_id = int(u_a["number"])
            ayah_num = int(u_a["numberInSurah"])
            ayah_id_by_key[(surah_id, ayah_num)] = ayah_id

            hizb_q = int(u_a["hizbQuarter"])
            hizb_num = ((hizb_q - 1) // 4) + 1
            sajda = u_a.get("sajda")
            sajdah_type: str | None = None
            if isinstance(sajda, dict):
                sajdah_type = "obligatory" if sajda.get("obligatory") else "recommended"

            text_uth = str(u_a["text"]).lstrip("\ufeff").strip()
            text_simp = str(s_a["text"]).lstrip("\ufeff").strip()

            ayah_rows.append(
                (
                    ayah_id,
                    surah_id,
                    ayah_num,
                    int(u_a["page"]),
                    int(u_a["juz"]),
                    hizb_num,
                    hizb_q,
                    text_uth,
                    text_simp,
                    sajdah_type,
                )
            )
            fts_rows.append((ayah_id, "ar", text_simp))

    conn.executemany(
        "INSERT INTO ayahs (id, surah_id, ayah_number, page_number, juz_number, hizb_number, rub_number, text_uthmani, text_simple, sajdah_type) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        ayah_rows,
    )

    trans_rows: list[tuple] = []
    for edition_id, lang_code, _api_id in TRANSLATION_EDITIONS:
        t_surahs = translations[edition_id]["data"]["surahs"]
        for s_idx in range(114):
            for t_a in t_surahs[s_idx]["ayahs"]:
                ayah_id = int(t_a["number"])
                txt = str(t_a["text"]).lstrip("\ufeff").strip()
                trans_rows.append((ayah_id, edition_id, lang_code, txt))
                fts_rows.append((ayah_id, lang_code, txt))

    conn.executemany(
        "INSERT INTO quran_translations (ayah_id, edition_id, lang_code, text) VALUES (?, ?, ?, ?)",
        trans_rows,
    )
    conn.executemany(
        "INSERT INTO quran_fts (ayah_id, lang_code, content) VALUES (?, ?, ?)",
        fts_rows,
    )

    # Full 604-page Mushaf word tokens + 15-line layout
    pages_data = load_all_mushaf_pages()
    surah_start_pages: dict[int, list[int]] = {}
    for s_id, _ar, _tr, _rev, _cnt, st_page in SURAHS:
        surah_start_pages.setdefault(st_page, []).append(s_id)

    word_rows: list[tuple] = []
    meaning_rows: list[tuple] = []
    mushaf_line_rows: list[tuple] = []
    next_word_id = 1

    for page_idx, page_json in enumerate(pages_data, start=1):
        line_word_bounds: dict[int, list[int]] = {}
        first_line_for_surah: dict[int, int] = {}

        for verse in page_json.get("verses", []):
            v_key = str(verse["verse_key"])
            s_str, a_str = v_key.split(":")
            s_id = int(s_str)
            a_num = int(a_str)
            ayah_id = ayah_id_by_key[(s_id, a_num)]

            pos_counter = 1
            for w in verse.get("words", []):
                if w.get("char_type_name") != "word":
                    continue
                line_num = int(w.get("line_number") or 1)
                text_uth = str(w.get("text_uthmani") or w.get("text") or "").strip()
                translit = str(((w.get("transliteration") or {}).get("text")) or "").strip()
                meaning_en = str(((w.get("translation") or {}).get("text")) or "").strip()

                wid = next_word_id
                next_word_id += 1

                word_rows.append(
                    (wid, ayah_id, pos_counter, page_idx, line_num, text_uth, translit, None)
                )
                pos_counter += 1
                if meaning_en:
                    meaning_rows.append((wid, "en", meaning_en))

                bounds = line_word_bounds.setdefault(line_num, [wid, wid])
                bounds[1] = wid
                if a_num == 1 and s_id not in first_line_for_surah:
                    first_line_for_surah[s_id] = line_num

        # Record structural header/basmallah lines + ayah word-range lines for this page
        for s_id, first_ayah_line in first_line_for_surah.items():
            if s_id == 9 or s_id == 1:
                header_line = max(1, first_ayah_line - 1)
                if header_line not in line_word_bounds:
                    mushaf_line_rows.append((page_idx, header_line, "surah_header", None, None, s_id))
            else:
                basmallah_line = max(1, first_ayah_line - 1)
                header_line = max(1, first_ayah_line - 2)
                if header_line != basmallah_line and header_line not in line_word_bounds:
                    mushaf_line_rows.append((page_idx, header_line, "surah_header", None, None, s_id))
                if basmallah_line not in line_word_bounds:
                    mushaf_line_rows.append((page_idx, basmallah_line, "basmallah", None, None, s_id))

        for line_num, (first_wid, last_wid) in sorted(line_word_bounds.items()):
            mushaf_line_rows.append((page_idx, line_num, "ayah", first_wid, last_wid, None))

    conn.executemany(
        "INSERT INTO quran_words (id, ayah_id, word_position, page_number, line_number, text_uthmani, transliteration, root_ar) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        word_rows,
    )
    conn.executemany(
        "INSERT INTO word_meanings (word_id, lang_code, meaning) VALUES (?, ?, ?)",
        meaning_rows,
    )
    conn.executemany(
        "INSERT INTO mushaf_lines (page_number, line_number, line_type, first_word_id, last_word_id, surah_id) "
        "VALUES (?, ?, ?, ?, ?, ?)",
        mushaf_line_rows,
    )

    conn.executemany(
        "INSERT INTO qaris (id, name, style, base_url, bitrate, is_bundled_sample) VALUES (?, ?, ?, ?, ?, ?)",
        [(q[0], q[2], q[3], q[4], q[5], q[6]) for q in QARIS],
    )
    timing_rows = load_all_qari_timings()
    conn.executemany(
        "INSERT INTO ayah_timings (qari_id, surah_id, ayah_number, start_ms, end_ms) VALUES (?, ?, ?, ?, ?)",
        timing_rows,
    )

    # Adhkar, Daily Duas, Mood Duas (12 categories, 19 supplications × 6 langs)
    conn.executemany(
        "INSERT INTO dua_categories (id, slug, type, mood_key, sort_order) VALUES (?, ?, ?, ?, ?)",
        DUA_CATEGORIES,
    )
    conn.executemany(
        "INSERT INTO duas (id, category_id, text_ar, transliteration, repeat_target, source_ref, audio_asset) VALUES (?, ?, ?, ?, ?, ?, ?)",
        [
            (
                d["id"],
                d["category_id"],
                d["text_ar"],
                d["transliteration"],
                d["repeat_target"],
                d["source_ref"],
                None,
            )
            for d in DUAS_DATA
        ],
    )
    dua_trans_rows: list[tuple] = []
    for d in DUAS_DATA:
        for lang_code, (title, translation, virtue) in d["translations"].items():
            dua_trans_rows.append((d["id"], lang_code, title, translation, virtue))
    conn.executemany(
        "INSERT INTO dua_translations (dua_id, lang_code, title, translation, virtue) VALUES (?, ?, ?, ?, ?)",
        dua_trans_rows,
    )

    # Authentic Hadith Collections (Nawawi 40 + Hadith Qudsi 40) + FTS5
    hadith_rows, hadith_trans_rows, hadith_fts_rows = load_hadith_collections()
    conn.executemany(
        "INSERT INTO hadiths (id, collection_id, chapter_id, hadith_number, narrator, grade, text_ar) VALUES (?, ?, ?, ?, ?, ?, ?)",
        hadith_rows,
    )
    conn.executemany(
        "INSERT INTO hadith_translations (hadith_id, lang_code, text, commentary) VALUES (?, ?, ?, ?)",
        hadith_trans_rows,
    )
    conn.executemany(
        "INSERT INTO hadith_fts (hadith_id, lang_code, content) VALUES (?, ?, ?)",
        hadith_fts_rows,
    )
    conn.executemany(
        "INSERT INTO learn_lessons (id, topic_slug, order_index, cards_json_localized) VALUES (?, ?, ?, ?)",
        LEARN_LESSONS,
    )
    conn.executemany(
        "INSERT INTO world_cities (id, name_ascii, name_local, country_code, lat, lng, timezone_id, population) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        WORLD_CITIES,
    )
    conn.execute("INSERT INTO cities_fts(cities_fts) VALUES ('rebuild')")


def verify_database(conn: sqlite3.Connection) -> None:
    integrity = conn.execute("PRAGMA integrity_check").fetchone()[0]
    assert integrity == "ok", f"Integrity check failed: {integrity}"

    surah_count = conn.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
    ayah_count = conn.execute("SELECT COUNT(*) FROM ayahs").fetchone()[0]
    page_count = conn.execute("SELECT COUNT(DISTINCT page_number) FROM ayahs").fetchone()[0]
    juz_count = conn.execute("SELECT COUNT(DISTINCT juz_number) FROM ayahs").fetchone()[0]
    trans_count = conn.execute("SELECT COUNT(*) FROM quran_translations").fetchone()[0]
    word_count = conn.execute("SELECT COUNT(*) FROM quran_words").fetchone()[0]
    timing_count = conn.execute("SELECT COUNT(*) FROM ayah_timings").fetchone()[0]

    assert surah_count == 114, f"Expected 114 surahs, got {surah_count}"
    assert ayah_count == 6236, f"Expected 6236 ayahs, got {ayah_count}"
    assert page_count == 604, f"Expected 604 pages, got {page_count}"
    assert juz_count == 30, f"Expected 30 juz, got {juz_count}"
    assert trans_count == 6236 * len(TRANSLATION_EDITIONS), f"Translation mismatch: {trans_count}"
    assert word_count > 70000, f"Expected >70k words, got {word_count}"
    assert timing_count == 6236 * len(QARIS), f"Expected 24944 timings, got {timing_count}"

    quran_matches = conn.execute(
        "SELECT ayah_id FROM quran_fts WHERE quran_fts MATCH 'Merciful'"
    ).fetchall()
    assert len(quran_matches) >= 50, "FTS5 quran search failed"

    dua_cat_count = conn.execute("SELECT COUNT(*) FROM dua_categories").fetchone()[0]
    dua_count = conn.execute("SELECT COUNT(*) FROM duas").fetchone()[0]
    hadith_count = conn.execute("SELECT COUNT(*) FROM hadiths").fetchone()[0]
    assert dua_cat_count == len(DUA_CATEGORIES)
    assert dua_count == len(DUAS_DATA)
    assert hadith_count >= 80, f"Expected >=80 hadiths, got {hadith_count}"

    hadith_matches = conn.execute(
        "SELECT hadith_id FROM hadith_fts WHERE hadith_fts MATCH 'intentions'"
    ).fetchall()
    assert len(hadith_matches) >= 1, "FTS5 hadith search failed"


def main() -> int:
    OUT_DB.parent.mkdir(parents=True, exist_ok=True)
    if OUT_DB.exists():
        OUT_DB.unlink()

    conn = sqlite3.connect(OUT_DB)
    try:
        create_schema(conn)
        seed_content(conn)
        conn.commit()
        conn.execute("VACUUM")
        verify_database(conn)

        surah_count = conn.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
        ayah_count = conn.execute("SELECT COUNT(*) FROM ayahs").fetchone()[0]
        word_count = conn.execute("SELECT COUNT(*) FROM quran_words").fetchone()[0]
        timing_count = conn.execute("SELECT COUNT(*) FROM ayah_timings").fetchone()[0]
        print(
            f"Built {OUT_DB} ({OUT_DB.stat().st_size / (1024 * 1024):.2f} MB): "
            f"{surah_count} surahs, {ayah_count} ayahs, {word_count} words, "
            f"{timing_count} timings, FTS5 verified."
        )
    finally:
        conn.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
