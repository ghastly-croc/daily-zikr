#!/usr/bin/env python3
"""Local validation script for Phase 1 artifacts (ARB parity, SQLite, imports)."""

from __future__ import annotations

import json
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
L10N_DIR = ROOT / "lib" / "core" / "l10n"
CONTENT_DB = ROOT / "assets" / "databases" / "daily_zikr_content.sqlite"
LOCALES = ["en", "ar", "ur", "tr", "id", "fr"]


def check_arbs() -> None:
    template_path = L10N_DIR / "app_en.arb"
    template_data = json.loads(template_path.read_text(encoding="utf-8"))
    template_keys = {k for k in template_data if not k.startswith("@")}

    placeholder_re = re.compile(r"\{([a-zA-Z0-9_]+)\}")
    template_placeholders = {
        k: set(placeholder_re.findall(str(template_data[k]))) for k in template_keys
    }

    for loc in LOCALES:
        arb_path = L10N_DIR / f"app_{loc}.arb"
        data = json.loads(arb_path.read_text(encoding="utf-8"))
        assert data.get("@@locale") == loc, f"{arb_path} @@locale mismatch"
        keys = {k for k in data if not k.startswith("@")}

        missing = template_keys - keys
        extra = keys - template_keys
        assert not missing, f"{arb_path} missing keys: {sorted(missing)}"
        assert not extra, f"{arb_path} extra keys: {sorted(extra)}"

        for k in template_keys:
            val = str(data[k]).strip()
            assert val, f"{arb_path} empty translation for {k}"
            found_ph = set(placeholder_re.findall(val))
            assert found_ph == template_placeholders[k], (
                f"{arb_path} placeholder mismatch on '{k}': "
                f"{found_ph} vs {template_placeholders[k]}"
            )

    print(f"ARB check OK: {len(LOCALES)} locales × {len(template_keys)} keys verified.")


def check_sqlite() -> None:
    assert CONTENT_DB.exists(), f"Missing {CONTENT_DB}"
    conn = sqlite3.connect(CONTENT_DB)
    try:
        integrity = conn.execute("PRAGMA integrity_check").fetchone()[0]
        assert integrity == "ok", f"SQLite integrity check failed: {integrity}"
        user_version = conn.execute("PRAGMA user_version").fetchone()[0]
        assert user_version == 1, (
            f"Expected PRAGMA user_version == 1 for Drift read-only opening, got {user_version}"
        )
        surahs = conn.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
        assert surahs == 114, f"Expected 114 surahs, got {surahs}"
        ayah_sum = conn.execute("SELECT SUM(ayah_count) FROM surahs").fetchone()[0]
        assert ayah_sum == 6236, f"Expected 6236 ayah_count sum, got {ayah_sum}"
        ayah_rows = conn.execute("SELECT COUNT(*) FROM ayahs").fetchone()[0]
        assert ayah_rows == 6236, f"Expected 6236 ayahs rows, got {ayah_rows}"
        pages = conn.execute("SELECT COUNT(DISTINCT page_number) FROM ayahs").fetchone()[0]
        assert pages == 604, f"Expected 604 pages, got {pages}"
        words = conn.execute("SELECT COUNT(*) FROM quran_words").fetchone()[0]
        assert words > 70000, f"Expected >70k words, got {words}"
        timings = conn.execute("SELECT COUNT(*) FROM ayah_timings").fetchone()[0]
        assert timings == 6236 * 4, f"Expected 24944 timings, got {timings}"
        dua_cats = conn.execute("SELECT COUNT(*) FROM dua_categories").fetchone()[0]
        duas = conn.execute("SELECT COUNT(*) FROM duas").fetchone()[0]
        hadiths = conn.execute("SELECT COUNT(*) FROM hadiths").fetchone()[0]
        lessons = conn.execute("SELECT COUNT(*) FROM learn_lessons").fetchone()[0]
        assert dua_cats == 12, f"Expected 12 dua categories, got {dua_cats}"
        assert duas == 19, f"Expected 19 duas, got {duas}"
        assert hadiths >= 80, f"Expected >=80 hadiths, got {hadiths}"
        assert lessons == 4, f"Expected 4 learn lessons, got {lessons}"
    finally:
        conn.close()
    print(
        f"Content SQLite check OK: {surahs} surahs, {ayah_rows} ayahs, "
        f"{pages} pages, {words} words, {timings} Qari timings, "
        f"{duas} duas, {hadiths} hadiths, {lessons} learn lessons, integrity ok."
    )


def check_dart_imports() -> None:
    import_re = re.compile(r"""^import\s+['"]([^'"]+)['"]""", re.MULTILINE)
    export_re = re.compile(r"""^export\s+['"]([^'"]+)['"]""", re.MULTILINE)

    generated_files = {
        "app_localizations.dart",
        "user_dao.g.dart",
        "user_database.g.dart",
        "content_dao.g.dart",
        "content_database.g.dart",
    }

    checked = 0
    for dart_file in list((ROOT / "lib").rglob("*.dart")) + list((ROOT / "test").rglob("*.dart")):
        checked += 1
        text = dart_file.read_text(encoding="utf-8")
        for match in list(import_re.finditer(text)) + list(export_re.finditer(text)):
            target = match.group(1)
            if target.startswith("dart:") or target.startswith("package:"):
                if target.startswith("package:daily_zikr/"):
                    rel = target.removeprefix("package:daily_zikr/")
                    resolved = ROOT / "lib" / rel
                    if resolved.name not in generated_files:
                        assert resolved.exists(), f"Missing package import {target} in {dart_file}"
                continue
            resolved = (dart_file.parent / target).resolve()
            if resolved.name not in generated_files:
                assert resolved.exists(), f"Missing relative import '{target}' in {dart_file}"

    print(f"Import graph check OK: {checked} Dart files verified.")


def check_assets() -> None:
    for rel in (
        "assets/databases/daily_zikr_content.sqlite",
        "assets/audio/azan_preview.wav",
        "assets/audio/short_alert.wav",
    ):
        asset_path = ROOT / rel
        assert asset_path.exists() and asset_path.stat().st_size > 0, (
            f"Missing or empty bundled asset: {asset_path}"
        )
    print("Bundled assets check OK: content SQLite + 2 WAV audio clips present.")


def check_sacred_screen_ad_guardrail() -> None:
    sacred_files = [
        ROOT / "lib" / "features" / "quran" / "presentation" / "mushaf_reader_screen.dart",
        ROOT / "lib" / "features" / "quran" / "presentation" / "quran_hub_screen.dart",
        ROOT / "lib" / "features" / "qibla" / "qibla_compass_screen.dart",
        ROOT / "lib" / "features" / "prayer" / "presentation" / "prayer_hub_screen.dart",
        ROOT / "lib" / "features" / "adhkar" / "presentation" / "adhkar_deck_screen.dart",
        ROOT / "lib" / "features" / "adhkar" / "presentation" / "adhkar_hub_screen.dart",
        ROOT / "lib" / "features" / "tasbeeh" / "presentation" / "tasbeeh_screen.dart",
    ]
    for f in sacred_files:
        text = f.read_text(encoding="utf-8")
        assert "GuardedAdBanner" not in text and "BannerAd" not in text, (
            f"Sacred screen {f} must never reference ad widgets!"
        )
    print(f"Sacred-screen ad guardrail OK: {len(sacred_files)} protected screens verified ad-free.")


def main() -> int:
    check_arbs()
    check_sqlite()
    check_assets()
    check_sacred_screen_ad_guardrail()
    check_dart_imports()
    return 0


if __name__ == "__main__":
    sys.exit(main())
