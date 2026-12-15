import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/monetization/entitlement_service.dart';
import '../../core_imports.dart';
import 'widgets/language_option_list.dart';
import 'widgets/theme_palette_selector.dart';

/// Main application settings screen with instant theme & language switching.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final themeState = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    final isPlus = ref.watch(isPlusActiveProvider);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final langOption = AppLocales.optionForCode(locale.languageCode);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          CalmCard(
            onTap: () => unawaited(context.push('/more/settings/themes')),
            child: Row(
              children: <Widget>[
                Icon(Icons.palette_outlined, color: tokens.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.settingsAppearance, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        localizedPaletteName(l10n, themeState.paletteId),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                DirectionalChevron(color: tokens.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CalmCard(
            onTap: () => unawaited(_showLanguageSheet(context)),
            child: Row(
              children: <Widget>[
                Icon(Icons.translate_rounded, color: tokens.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.settingsLanguage, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${langOption.nativeName} · ${langOption.isRtl ? l10n.rtlActiveLabel : l10n.ltrActiveLabel}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                DirectionalChevron(color: tokens.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CalmCard(
            onTap: () => unawaited(context.push('/more/settings/privacy')),
            child: Row(
              children: <Widget>[
                Icon(Icons.verified_user_outlined, color: tokens.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.settingsPrivacy, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        l10n.privacyStatusOffline,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                DirectionalChevron(color: tokens.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CalmCard(
            onTap: () => unawaited(context.push('/more/settings/plus')),
            backgroundColor:
                isPlus ? tokens.primarySoft.withValues(alpha: 0.4) : null,
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.workspace_premium_outlined,
                  color: tokens.accentGold,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.settingsPlusTitle, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        isPlus ? l10n.plusActiveBadge : l10n.plusSubtitle,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                DirectionalChevron(color: tokens.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const GuardedAdBanner(zone: AdPlacementZone.settingsFooter),
        ],
      ),
    );
  }

  Future<void> _showLanguageSheet(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.settingsLanguage,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  LanguageOptionList(
                    onSelected: (String _) => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
