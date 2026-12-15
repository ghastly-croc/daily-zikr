import 'package:flutter/material.dart';
import 'app_typography.dart';

/// The 5 distinct color palettes supported by Daily Zikr.
///
/// Each palette pairs with both Light and Dark mode for 10 total variants.
enum ZikrPaletteId {
  madinahDawn('madinah_dawn'),
  andalusianSlate('andalusian_slate'),
  qudsOlive('quds_olive'),
  fajrMist('fajr_mist'),
  kiswahNoir('kiswah_noir');

  const ZikrPaletteId(this.storageId);

  final String storageId;

  static ZikrPaletteId fromStorageId(String? value) {
    return ZikrPaletteId.values.firstWhere(
      (ZikrPaletteId id) => id.storageId == value,
      orElse: () => ZikrPaletteId.madinahDawn,
    );
  }
}

/// Semantic color tokens exposed via `Theme.of(context).extension<ZikrPaletteTokens>()`.
@immutable
class ZikrPaletteTokens extends ThemeExtension<ZikrPaletteTokens> {
  const ZikrPaletteTokens({
    required this.paletteId,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.mushafPaper,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.accentGold,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.borderSubtle,
    required this.prayerHighlight,
    required this.success,
    required this.warning,
    required this.error,
  });

  final ZikrPaletteId paletteId;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color mushafPaper;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color accentGold;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color borderSubtle;
  final Color prayerHighlight;
  final Color success;
  final Color warning;
  final Color error;

  @override
  ZikrPaletteTokens copyWith({
    ZikrPaletteId? paletteId,
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? mushafPaper,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? accentGold,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? borderSubtle,
    Color? prayerHighlight,
    Color? success,
    Color? warning,
    Color? error,
  }) {
    return ZikrPaletteTokens(
      paletteId: paletteId ?? this.paletteId,
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      mushafPaper: mushafPaper ?? this.mushafPaper,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      accentGold: accentGold ?? this.accentGold,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      prayerHighlight: prayerHighlight ?? this.prayerHighlight,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
    );
  }

  @override
  ZikrPaletteTokens lerp(ThemeExtension<ZikrPaletteTokens>? other, double t) {
    if (other is! ZikrPaletteTokens) return this;
    return ZikrPaletteTokens(
      paletteId: t < 0.5 ? paletteId : other.paletteId,
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      mushafPaper: Color.lerp(mushafPaper, other.mushafPaper, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accentGold: Color.lerp(accentGold, other.accentGold, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      prayerHighlight: Color.lerp(prayerHighlight, other.prayerHighlight, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

class _PalettePair {
  const _PalettePair({required this.light, required this.dark});

  final ZikrPaletteTokens light;
  final ZikrPaletteTokens dark;
}

/// Registry of all 5 palettes × 2 brightness modes (10 variants total).
abstract final class AppPalettes {
  static const Map<ZikrPaletteId, _PalettePair> _registry =
      <ZikrPaletteId, _PalettePair>{
    ZikrPaletteId.madinahDawn: _PalettePair(
      light: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.madinahDawn,
        brightness: Brightness.light,
        background: Color(0xFFFAF7F0),
        surface: Color(0xFFF3EDE1),
        surfaceElevated: Color(0xFFFFFFFF),
        mushafPaper: Color(0xFFFDFBF5),
        primary: Color(0xFF1B5E43),
        onPrimary: Color(0xFFFFFFFF),
        primarySoft: Color(0xFFE3EFE9),
        accentGold: Color(0xFFB68D40),
        textPrimary: Color(0xFF1C2420),
        textSecondary: Color(0xFF4F5D55),
        textMuted: Color(0xFF7B8780),
        borderSubtle: Color(0xFFE4DDD0),
        prayerHighlight: Color(0xFF1B5E43),
        success: Color(0xFF2E7D5B),
        warning: Color(0xFFC28228),
        error: Color(0xFFB84747),
      ),
      dark: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.madinahDawn,
        brightness: Brightness.dark,
        background: Color(0xFF0F1714),
        surface: Color(0xFF16221D),
        surfaceElevated: Color(0xFF1E2D27),
        mushafPaper: Color(0xFF131D19),
        primary: Color(0xFF52B788),
        onPrimary: Color(0xFF0A1912),
        primarySoft: Color(0xFF1C382B),
        accentGold: Color(0xFFD4AF6A),
        textPrimary: Color(0xFFF1F4F1),
        textSecondary: Color(0xFFB5C2BB),
        textMuted: Color(0xFF819189),
        borderSubtle: Color(0xFF283A32),
        prayerHighlight: Color(0xFF66C79A),
        success: Color(0xFF52B788),
        warning: Color(0xFFE2A84B),
        error: Color(0xFFE07070),
      ),
    ),
    ZikrPaletteId.andalusianSlate: _PalettePair(
      light: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.andalusianSlate,
        brightness: Brightness.light,
        background: Color(0xFFF6F7F9),
        surface: Color(0xFFECEFF4),
        surfaceElevated: Color(0xFFFFFFFF),
        mushafPaper: Color(0xFFFAFBFD),
        primary: Color(0xFF1E3A5F),
        onPrimary: Color(0xFFFFFFFF),
        primarySoft: Color(0xFFE2E9F2),
        accentGold: Color(0xFFB85D3B),
        textPrimary: Color(0xFF161F2C),
        textSecondary: Color(0xFF4A5769),
        textMuted: Color(0xFF798696),
        borderSubtle: Color(0xFFDCE2EB),
        prayerHighlight: Color(0xFF264C7D),
        success: Color(0xFF2C7A63),
        warning: Color(0xFFC67E36),
        error: Color(0xFFB9484E),
      ),
      dark: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.andalusianSlate,
        brightness: Brightness.dark,
        background: Color(0xFF0E141F),
        surface: Color(0xFF151E2E),
        surfaceElevated: Color(0xFF1D293E),
        mushafPaper: Color(0xFF121A28),
        primary: Color(0xFF6BA4E8),
        onPrimary: Color(0xFF0A1626),
        primarySoft: Color(0xFF1F324E),
        accentGold: Color(0xFFE08663),
        textPrimary: Color(0xFFEEF2F7),
        textSecondary: Color(0xFFB2BECE),
        textMuted: Color(0xFF7D8C9F),
        borderSubtle: Color(0xFF26354C),
        prayerHighlight: Color(0xFF7FB3F0),
        success: Color(0xFF56B898),
        warning: Color(0xFFE5A45C),
        error: Color(0xFFE27278),
      ),
    ),
    ZikrPaletteId.qudsOlive: _PalettePair(
      light: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.qudsOlive,
        brightness: Brightness.light,
        background: Color(0xFFFBFBF7),
        surface: Color(0xFFF1F0E6),
        surfaceElevated: Color(0xFFFFFFFF),
        mushafPaper: Color(0xFFFDFCF6),
        primary: Color(0xFF4F6238),
        onPrimary: Color(0xFFFFFFFF),
        primarySoft: Color(0xFFE8EDE0),
        accentGold: Color(0xFF9B7E46),
        textPrimary: Color(0xFF21241B),
        textSecondary: Color(0xFF565B4B),
        textMuted: Color(0xFF838878),
        borderSubtle: Color(0xFFE3E2D4),
        prayerHighlight: Color(0xFF4F6238),
        success: Color(0xFF4A7847),
        warning: Color(0xFFBA8430),
        error: Color(0xFFB44C47),
      ),
      dark: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.qudsOlive,
        brightness: Brightness.dark,
        background: Color(0xFF121410),
        surface: Color(0xFF1A1D17),
        surfaceElevated: Color(0xFF23281F),
        mushafPaper: Color(0xFF161914),
        primary: Color(0xFF97B176),
        onPrimary: Color(0xFF151C0E),
        primarySoft: Color(0xFF29331E),
        accentGold: Color(0xFFCDB885),
        textPrimary: Color(0xFFF2F3ED),
        textSecondary: Color(0xFFBCC0B3),
        textMuted: Color(0xFF898E80),
        borderSubtle: Color(0xFF2F342A),
        prayerHighlight: Color(0xFFA9C28A),
        success: Color(0xFF74B36F),
        warning: Color(0xFFDDA853),
        error: Color(0xFFDE7470),
      ),
    ),
    ZikrPaletteId.fajrMist: _PalettePair(
      light: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.fajrMist,
        brightness: Brightness.light,
        background: Color(0xFFF5F8FA),
        surface: Color(0xFFE9F0F4),
        surfaceElevated: Color(0xFFFFFFFF),
        mushafPaper: Color(0xFFFAFCFD),
        primary: Color(0xFF145369),
        onPrimary: Color(0xFFFFFFFF),
        primarySoft: Color(0xFFDFEDF2),
        accentGold: Color(0xFF3B8EA5),
        textPrimary: Color(0xFF13222A),
        textSecondary: Color(0xFF475D68),
        textMuted: Color(0xFF768B96),
        borderSubtle: Color(0xFFD8E3E9),
        prayerHighlight: Color(0xFF145369),
        success: Color(0xFF287D6A),
        warning: Color(0xFFC48633),
        error: Color(0xFFB74B53),
      ),
      dark: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.fajrMist,
        brightness: Brightness.dark,
        background: Color(0xFF0C161A),
        surface: Color(0xFF122026),
        surfaceElevated: Color(0xFF1A2D35),
        mushafPaper: Color(0xFF0F1B20),
        primary: Color(0xFF5BC0BE),
        onPrimary: Color(0xFF071A1C),
        primarySoft: Color(0xFF17363B),
        accentGold: Color(0xFF8AD4E6),
        textPrimary: Color(0xFFEDF4F7),
        textSecondary: Color(0xFFAFC3CC),
        textMuted: Color(0xFF7B919C),
        borderSubtle: Color(0xFF233A43),
        prayerHighlight: Color(0xFF72CECC),
        success: Color(0xFF55BA9E),
        warning: Color(0xFFE3AA59),
        error: Color(0xFFE1747C),
      ),
    ),
    ZikrPaletteId.kiswahNoir: _PalettePair(
      light: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.kiswahNoir,
        brightness: Brightness.light,
        background: Color(0xFFF8F6F2),
        surface: Color(0xFFEDE9E0),
        surfaceElevated: Color(0xFFFFFFFF),
        mushafPaper: Color(0xFFFCFBF8),
        primary: Color(0xFF1E1E1E),
        onPrimary: Color(0xFFFAF7F0),
        primarySoft: Color(0xFFE7E2D8),
        accentGold: Color(0xFF9E7B2F),
        textPrimary: Color(0xFF161616),
        textSecondary: Color(0xFF524F49),
        textMuted: Color(0xFF817D75),
        borderSubtle: Color(0xFFE0DBD0),
        prayerHighlight: Color(0xFF9E7B2F),
        success: Color(0xFF2D7653),
        warning: Color(0xFFBB8029),
        error: Color(0xFFB24545),
      ),
      dark: ZikrPaletteTokens(
        paletteId: ZikrPaletteId.kiswahNoir,
        brightness: Brightness.dark,
        background: Color(0xFF09090B),
        surface: Color(0xFF131317),
        surfaceElevated: Color(0xFF1C1C22),
        mushafPaper: Color(0xFF0E0E12),
        primary: Color(0xFFD4AF37),
        onPrimary: Color(0xFF161205),
        primarySoft: Color(0xFF2A2413),
        accentGold: Color(0xFFF2EDE4),
        textPrimary: Color(0xFFF5F3EE),
        textSecondary: Color(0xFFBDB8AE),
        textMuted: Color(0xFF878279),
        borderSubtle: Color(0xFF292930),
        prayerHighlight: Color(0xFFE1C158),
        success: Color(0xFF56B283),
        warning: Color(0xFFE2A84B),
        error: Color(0xFFDF6F6F),
      ),
    ),
  };

  /// Returns semantic color tokens for the requested [paletteId] and [brightness].
  static ZikrPaletteTokens tokensFor(
    ZikrPaletteId paletteId,
    Brightness brightness,
  ) {
    final pair = _registry[paletteId]!;
    return brightness == Brightness.light ? pair.light : pair.dark;
  }

  /// Builds a complete Material 3 [ThemeData] for any of the 10 variants.
  static ThemeData themeFor({
    required ZikrPaletteId paletteId,
    required Brightness brightness,
    String localeCode = 'en',
  }) {
    final tokens = tokensFor(paletteId, brightness);
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
    );

    final textTheme = AppTypography.buildTextTheme(
      base: baseTheme.textTheme,
      localeCode: localeCode,
      textPrimary: tokens.textPrimary,
      textSecondary: tokens.textSecondary,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      primaryContainer: tokens.primarySoft,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.accentGold,
      onSecondary: tokens.onPrimary,
      secondaryContainer: tokens.surface,
      onSecondaryContainer: tokens.textPrimary,
      surface: tokens.surfaceElevated,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.background,
      surfaceContainerLow: tokens.surface,
      surfaceContainer: tokens.surfaceElevated,
      surfaceContainerHigh: tokens.surfaceElevated,
      onSurfaceVariant: tokens.textSecondary,
      outline: tokens.borderSubtle,
      outlineVariant: tokens.borderSubtle,
      error: tokens.error,
      onError: Colors.white,
    );

    return baseTheme.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.primarySoft,
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? tokens.primary : tokens.textMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) {
            final selected = states.contains(WidgetState.selected);
            return textTheme.labelSmall?.copyWith(
              color: selected ? tokens.primary : tokens.textMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            );
          },
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surface,
        selectedColor: tokens.primarySoft,
        side: BorderSide(color: tokens.borderSubtle),
        labelStyle: textTheme.labelMedium?.copyWith(color: tokens.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}

/// Convenience helper for reading [ZikrPaletteTokens] from [BuildContext].
extension ZikrThemeContext on BuildContext {
  ZikrPaletteTokens get zikrTokens =>
      Theme.of(this).extension<ZikrPaletteTokens>()!;
}
