# Daily Zikr — Daily Worship Companion

Offline-first, privacy-first Islamic worship companion built with Flutter, Riverpod, and Drift (SQLite).

## Implemented Phases

### Phase 1 — Foundation, Design System & Data Layer
- Project scaffold, Riverpod 3 state layer, GoRouter `StatefulShellRoute` 5-tab navigation shell.
- **10 Theme Variants** (5 palettes × Light & Dark modes) with instant switching.
- **6-Language Localization & RTL** (`en`, `ar`, `ur`, `tr`, `id`, `fr`) via Flutter `gen-l10n` ARB files.
- **Dual SQLite Architecture (Drift)** separating read-only `daily_zikr_content.sqlite` from private `daily_zikr_user.sqlite`.
- Onboarding, Home shell, Sacred-Screen Ad Guardrail, and Settings (Theme, Language, Privacy & Local Reset).

### Phase 2 — Prayer Times, Azan Notifications, Qibla & Qada Tracker
- **Location Pipeline:** GPS auto-detection (`geolocator`) + nearest offline city resolver + offline FTS5 `world_cities` search fallback.
- **Astronomical Prayer Engine (`adhan_dart`):** MWL, ISNA, Umm al-Qura, Egyptian, Karachi, Diyanet (`turkiye`), JAKIM (`singapore`), Dubai, Tehran, Moonsighting; Standard vs Hanafi Asr; high-latitude rules; live `HH:MM:SS` next-prayer countdown with after-Isha rollover.
- **Azan & Pre-Prayer Alerts:** Per-prayer modes (`full_azan`, `short_alert`, `silent`, `off`), pre-prayer reminders, rolling multi-day scheduler, `workmanager` background refresh, and `just_audio` preview playback.
- **Qibla Compass:** Smoothed real-time compass dial (`flutter_device_compass`), ±2.5° alignment haptic/highlight, low-accuracy calibration banner, and sensorless fallback.
- **Prayer Tracker & Private Qada Log:** Log daily prayers as On Time, Late, or Missed with atomic Qada counter increment/reversal and manual Qada adjustments.

### Phase 3 — The Holy Qur'an, Audio Recitation & Dynamic Khatam Planner
- **Complete Offline Qur'an DB (`daily_zikr_content.sqlite` v2):** All `114` Surahs, `6,236` Ayahs across `604` Madani Mushaf pages and `30` Juz, `6` full translations (`en`, `ar`, `ur`, `tr`, `id`, `fr`), `77,429` word-by-word tokens, `24,944` 4-Qari ayah timings, and FTS5 full-text search.
- **Mushaf & Verse Readers:** RTL 604-page 15-line Madani Mushaf mode + scrollable Verse-by-Verse mode, tap/inline Word-by-Word meanings, font scaling, and translation selector.
- **Synchronized Background Audio (`just_audio` + `audio_service` + `dio`):** Qari selection (Alafasy, AbdulBaset, Al-Husary, Al-Minshawi), offline Surah MP3 download manager, lock-screen media controls, playback speed, repeat ayah, and synchronized ayah highlighting with auto-page-turn.
- **Bookmarks & Dynamic Khatam Planner (`hijri`):** Multi-bookmarks, live Home **"Continue where you left off"** card, and 30-day / Ramadan / custom-date Khatam pacing that dynamically adjusts daily targets when reading ahead or falling behind.

### Phase 4 — Duas, Adhkar, Tasbeeh Counter & Hadith Library
- **Adhkar Collections (`morning`, `evening`, `post_salah`):** Arabic, transliteration, localized translations across 6 languages, authentic source references, and persistent tap-to-count repetition badges.
- **Daily & Mood Duas:** Categorized daily supplications plus **"Duas for how you feel"** mood filtering (`anxious`, `grateful`, `sad`, `forgiveness`, `hopeful`).
- **Tactile Tasbeeh Counter:** Circular tap target with haptic feedback, `33`/`99`/`100`/custom targets, custom Dhikr phrases, and session history.
- **Hadith Library (`40 Nawawi` + `Hadith Qudsi`):** FTS5 searchable library with collection/saved filters, bookmarking, and native sharing (`share_plus`).

### Phase 5 — Additional Utilities & Native Home-Screen Widgets
- **Hijri Calendar (`hijri`):** Dual Gregorian/Hijri monthly calendar with `±2` day offset persisted locally, highlighting Ramadan, Laylat al-Qadr, Eid al-Fitr, Arafah, Eid al-Adha, 1 Muharram, Ashura, and White Days (13–15), plus live Home header Hijri date.
- **Zakat Calculator:** Guided calculator for cash, gold/silver (grams with editable Nisab rates and gold-vs-silver basis toggle), investments, business assets, and deductible liabilities, outputting 2.5% Zakat due and saving private local snapshots.
- **Learn Section:** Card-based bite-sized lessons (`Wudu`, `Salah`, `Five Pillars`, `Tajweed`) localized across all 6 languages with local progress tracking.
- **Home-Screen Widgets (`home_widget`):** `PrayerWidgetBridge` syncing next-prayer countdown and 5-prayer daily schedule into native Android `PrayerWidgetProvider` (`tools/android_widget_template/`, auto-installed by `tools/configure_android.py`) and iOS WidgetKit template (`tools/ios_widget_template/`).

### Phase 6 — Optional Cloud Sync, Monetization & Release Hardening
- **Opt-In Encrypted Cloud Sync (`firebase_core`, `firebase_auth`, `cloud_firestore`, `cryptography`, `flutter_secure_storage`):** Works 100% offline without an account; optional sign-in syncs under strict user-scoped [firestore.rules](firestore.rules) with client-side AES-256-GCM envelope encryption for sensitive worship logs (`prayer_logs`, `qada_counters`, `khatam_plans`, `zakat_snapshots`) and LWW conflict reconciliation.
- **Daily Zikr Plus & Guarded AdMob (`purchases_flutter`, `google_mobile_ads`):** `PlusEntitlementNotifier` handles cross-device purchase & restore; `GuardedAdBanner` permits banners strictly on approved non-sacred footer zones (`utilitiesHub`, `settingsFooter`, `hadithListFooter`, `learnHubFooter`) and collapses immediately when Plus is active.

## Building Online via GitHub Actions (No Local Flutter/Android SDK Needed)

This repository includes [`.github/workflows/build_apk.yml`](.github/workflows/build_apk.yml), which builds a downloadable Android `.apk` in the cloud on every push to `main` / `master` or manual workflow run (**Actions → Build Android APK → Run workflow**).
Download the compiled file from the workflow run's **Artifacts** section (`daily-zikr-android-apk`).

## Building Locally for Android (APK)

1. Ensure Flutter SDK, JDK 17, and Android SDK are installed (`flutter doctor`).
2. Generate the Android runner and apply permissions, `AudioService`, AppWidget provider, desugaring (`minSdk >= 24`, `compileSdk >= 36`), and AdMob manifest metadata:
   ```powershell
   cd e:\stickman\daily_zikr
   flutter create --platforms=android --project-name daily_zikr .
   Remove-Item test\widget_test.dart -ErrorAction SilentlyContinue
   py tools\configure_android.py
   ```
   *(For production releases, pass `--admob-app-id ca-app-pub-XXXX~YYYY`, add `android/app/google-services.json` if enabling Firebase, and supply `--dart-define=REVENUECAT_ANDROID_KEY=...` + `--dart-define=ADMOB_ANDROID_BANNER_ID=...`.)*
3. Install packages, generate Drift/localization files, test, and build the APK:
   ```powershell
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   flutter analyze
   flutter test
   flutter build apk --release
   ```
   Output APK: `build\app\outputs\flutter-apk\app-release.apk`
