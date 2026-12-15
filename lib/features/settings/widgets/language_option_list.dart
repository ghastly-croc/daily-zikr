import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_palettes.dart';
import '../../../core/widgets/calm_card.dart';

/// Reusable 6-language selector with native endonyms and RTL/LTR badge.
class LanguageOptionList extends ConsumerWidget {
  const LanguageOptionList({
    super.key,
    this.onSelected,
  });

  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final activeLocale = ref.watch(localeProvider);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: AppLocales.options.map((ZikrLanguageOption option) {
        final isSelected = activeLocale.languageCode == option.code;
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 10),
          child: CalmCard(
            onTap: () async {
              await ref.read(localeProvider.notifier).setLocale(option.code);
              await ref.read(userDatabaseProvider).userDao.updatePreferences(
                    UserPreferencesCompanion(
                      localeCode: Value<String>(option.code),
                    ),
                  );
              onSelected?.call(option.code);
            },
            borderColor: isSelected ? tokens.primary : tokens.borderSubtle,
            backgroundColor:
                isSelected ? tokens.primarySoft.withValues(alpha: 0.4) : null,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        option.nativeName,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${option.englishName} · ${option.isRtl ? l10n.rtlActiveLabel : l10n.ltrActiveLabel}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, color: tokens.primary)
                else
                  Icon(Icons.circle_outlined, color: tokens.borderSubtle),
              ],
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}
