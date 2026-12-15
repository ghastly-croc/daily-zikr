import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_palettes.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/calm_card.dart';

/// Maps a [ZikrPaletteId] to its localized display label.
String localizedPaletteName(AppLocalizations l10n, ZikrPaletteId id) {
  switch (id) {
    case ZikrPaletteId.madinahDawn:
      return l10n.paletteMadinahDawn;
    case ZikrPaletteId.andalusianSlate:
      return l10n.paletteAndalusianSlate;
    case ZikrPaletteId.qudsOlive:
      return l10n.paletteQudsOlive;
    case ZikrPaletteId.fajrMist:
      return l10n.paletteFajrMist;
    case ZikrPaletteId.kiswahNoir:
      return l10n.paletteKiswahNoir;
  }
}

/// Reusable instant-switching selector for all 5 palettes × Light/Dark/System.
class ThemePaletteSelector extends ConsumerWidget {
  const ThemePaletteSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final themeState = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);
    final activeBrightness = Theme.of(context).brightness;
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.settingsThemeModeTitle, style: textTheme.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(
                value: ThemeMode.system,
                label: Text(l10n.themeModeSystem),
                icon: const Icon(Icons.brightness_auto_outlined, size: 18),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                label: Text(l10n.themeModeLight),
                icon: const Icon(Icons.light_mode_outlined, size: 18),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                label: Text(l10n.themeModeDark),
                icon: const Icon(Icons.dark_mode_outlined, size: 18),
              ),
            ],
            selected: <ThemeMode>{themeState.themeMode},
            onSelectionChanged: (Set<ThemeMode> selected) {
              unawaited(themeNotifier.setThemeMode(selected.first));
            },
          ),
        ),
        const SizedBox(height: 22),
        Text(l10n.settingsPaletteTitle, style: textTheme.titleMedium),
        const SizedBox(height: 10),
        ...ZikrPaletteId.values.map((ZikrPaletteId id) {
          final isSelected = themeState.paletteId == id;
          final previewLight = AppPalettes.tokensFor(id, Brightness.light);
          final previewDark = AppPalettes.tokensFor(id, Brightness.dark);
          final activePreview =
              activeBrightness == Brightness.light ? previewLight : previewDark;

          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: CalmCard(
              onTap: () => unawaited(themeNotifier.setPalette(id)),
              borderColor: isSelected ? tokens.primary : tokens.borderSubtle,
              backgroundColor:
                  isSelected ? tokens.primarySoft.withValues(alpha: 0.4) : null,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              child: Row(
                children: <Widget>[
                  _PaletteSwatch(
                    background: activePreview.background,
                    primary: activePreview.primary,
                    accent: activePreview.accentGold,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      localizedPaletteName(l10n, id),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: tokens.primary,
                    )
                  else
                    Icon(
                      Icons.circle_outlined,
                      color: tokens.borderSubtle,
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.background,
    required this.primary,
    required this.accent,
  });

  final Color background;
  final Color primary;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 36,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.zikrTokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Container(
            width: 10,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}
