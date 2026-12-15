import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../core/services/monetization/entitlement_service.dart';
import '../../core_imports.dart';

/// Daily Zikr Plus upgrade & cross-device purchase restoration screen.
class DailyZikrPlusScreen extends ConsumerWidget {
  const DailyZikrPlusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final plusState = ref.watch(plusEntitlementProvider);
    final notifier = ref.read(plusEntitlementProvider.notifier);

    final features = <({IconData icon, String text})>[
      (icon: Icons.block_rounded, text: l10n.plusFeatureNoAds),
      (icon: Icons.devices_rounded, text: l10n.plusFeatureCrossDevice),
      (icon: Icons.favorite_outline_rounded, text: l10n.plusFeatureSupport),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsPlusTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          CalmCard(
            backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
            borderColor: tokens.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.workspace_premium_rounded,
                      size: 32,
                      color: tokens.accentGold,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.plusHeadline,
                        style: textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(l10n.plusSubtitle, style: textTheme.bodyMedium),
                if (plusState.isPlus) ...<Widget>[
                  const SizedBox(height: 12),
                  Chip(
                    backgroundColor: tokens.success.withValues(alpha: 0.16),
                    avatar: Icon(Icons.check_circle_rounded,
                        size: 18, color: tokens.success),
                    label: Text(l10n.plusActiveBadge),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...features.map((({IconData icon, String text}) f) {
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: CalmCard(
                padding: const EdgeInsetsDirectional.all(14),
                child: Row(
                  children: <Widget>[
                    Icon(f.icon, color: tokens.primary),
                    const SizedBox(width: 14),
                    Expanded(child: Text(f.text, style: textTheme.titleSmall)),
                  ],
                ),
              ),
            );
          }),
          if (plusState.errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              plusState.errorMessage!,
              style: textTheme.bodySmall?.copyWith(color: tokens.error),
            ),
          ],
          const SizedBox(height: 16),
          if (plusState.packages.isNotEmpty && !plusState.isPlus)
            ...plusState.packages.map((Package pkg) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: plusState.isBusy
                        ? null
                        : () => unawaited(notifier.purchasePackage(pkg)),
                    child: Text(
                      '${pkg.storeProduct.title} · ${pkg.storeProduct.priceString}',
                    ),
                  ),
                ),
              );
            })
          else if (!plusState.sdkConfigured && !plusState.isPlus)
            CalmCard(
              child: Text(
                l10n.plusNotConfiguredNote,
                style: textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: plusState.isBusy
                ? null
                : () async {
                    final restored = await notifier.restorePurchases();
                    if (!context.mounted) return;
                    if (restored) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.plusRestoredSuccess)),
                      );
                    }
                  },
            child: Text(l10n.plusRestoreAction),
          ),
        ],
      ),
    );
  }
}
