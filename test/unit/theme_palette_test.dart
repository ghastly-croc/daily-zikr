import 'package:daily_zikr/core/theme/app_palettes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('AppPalettes (5 palettes × 2 modes = 10 theme variants)', () {
    test('builds all 10 theme variants with distinct light/dark polarity', () {
      var variantCount = 0;

      for (final palette in ZikrPaletteId.values) {
        final lightTheme = AppPalettes.themeFor(
          paletteId: palette,
          brightness: Brightness.light,
        );
        final darkTheme = AppPalettes.themeFor(
          paletteId: palette,
          brightness: Brightness.dark,
        );

        final lightTokens = lightTheme.extension<ZikrPaletteTokens>();
        final darkTokens = darkTheme.extension<ZikrPaletteTokens>();

        expect(lightTokens, isNotNull);
        expect(darkTokens, isNotNull);
        expect(lightTokens!.brightness, Brightness.light);
        expect(darkTokens!.brightness, Brightness.dark);

        expect(
          lightTokens.background.computeLuminance(),
          greaterThan(darkTokens.background.computeLuminance()),
        );
        expect(
          darkTokens.textPrimary.computeLuminance(),
          greaterThan(lightTokens.textPrimary.computeLuminance()),
        );
        variantCount += 2;
      }

      expect(variantCount, 10);
    });

    test('storage ID serialization falls back safely to Madinah Dawn', () {
      for (final palette in ZikrPaletteId.values) {
        expect(ZikrPaletteId.fromStorageId(palette.storageId), palette);
      }
      expect(
        ZikrPaletteId.fromStorageId('unknown_palette'),
        ZikrPaletteId.madinahDawn,
      );
      expect(ZikrPaletteId.fromStorageId(null), ZikrPaletteId.madinahDawn);
    });
  });
}
