import 'package:flutter/material.dart';
import '../../core_imports.dart';
import 'widgets/theme_palette_selector.dart';

/// Full screen for picking any of the 5 palettes × Light/Dark/System modes.
class ThemePickerScreen extends StatelessWidget {
  const ThemePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsAppearance)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: const <Widget>[
          ThemePaletteSelector(),
        ],
      ),
    );
  }
}
