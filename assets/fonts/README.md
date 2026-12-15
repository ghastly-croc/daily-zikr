# Offline Font Bundling Guide

`Daily Zikr` uses `google_fonts` in Phase 1 with `fontFamilyFallback` so the app
renders cleanly immediately and in offline widget tests without missing-asset
failures.

Before release (and for Phase 3 Mushaf rendering), place the verified SIL OFL
`.ttf` font files here (which `google_fonts` automatically loads offline when
present in `assets/fonts/`):

- `Amiri-Regular.ttf`, `Amiri-Bold.ttf` (Adhkar / Hadith Arabic)
- `ScheherazadeNew-Regular.ttf`, `ScheherazadeNew-Bold.ttf` (Classical Naskh)
- `NotoNastaliqUrdu-Regular.ttf` (Urdu localization)
- `PlusJakartaSans-Regular.ttf`, `PlusJakartaSans-Medium.ttf`, `PlusJakartaSans-SemiBold.ttf`, `PlusJakartaSans-Bold.ttf` (Latin UI)
- `UthmanicHafs.ttf` (KFGQPC Uthman Taha Naskh for Phase 3 Madani Mushaf reader)
