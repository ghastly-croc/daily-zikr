import 'package:flutter/material.dart';
import '../theme/app_palettes.dart';

/// Soft, minimal surface card respecting the active palette's hairline border.
class CalmCard extends StatelessWidget {
  const CalmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(18),
    this.onTap,
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.zikrTokens;
    final radius = BorderRadius.circular(18);

    final content = Padding(padding: padding, child: child);

    return Material(
      color: backgroundColor ?? tokens.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? tokens.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: content,
            ),
    );
  }
}

/// Clean roadmap placeholder card for feature modules built in Phases 2–5.
class PhasePlaceholderCard extends StatelessWidget {
  const PhasePlaceholderCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.phaseBadge,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String phaseBadge;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: tokens.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Text(
                  phaseBadge,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.accentGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            subtitle,
            style: textTheme.bodyMedium,
          ),
          if (footer != null) ...<Widget>[
            const SizedBox(height: 14),
            footer!,
          ],
        ],
      ),
    );
  }
}
