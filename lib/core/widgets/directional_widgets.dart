import 'package:flutter/material.dart';

/// Chevron/arrow that mirrors automatically in RTL locales (`ar`, `ur`).
class DirectionalChevron extends StatelessWidget {
  const DirectionalChevron({
    super.key,
    this.color,
    this.size = 20,
  });

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(
      isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
      color: color,
      size: size,
    );
  }
}

/// Keeps digital countdowns, compass dials, and numeric ratios LTR even in RTL UI.
class InvariantDirection extends StatelessWidget {
  const InvariantDirection({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: child,
    );
  }
}

/// Enforces authentic Right-to-Left flow for Mushaf pages & Arabic script blocks
/// regardless of the surrounding UI locale.
class MushafDirection extends StatelessWidget {
  const MushafDirection({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: child,
    );
  }
}
