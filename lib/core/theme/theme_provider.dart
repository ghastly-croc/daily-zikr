import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../services/preferences_provider.dart';
import 'app_palettes.dart';

/// Immutable active appearance selection across all 10 theme variants.
@immutable
class ZikrThemeState {
  const ZikrThemeState({
    required this.paletteId,
    required this.themeMode,
  });

  final ZikrPaletteId paletteId;
  final ThemeMode themeMode;

  ZikrThemeState copyWith({
    ZikrPaletteId? paletteId,
    ThemeMode? themeMode,
  }) {
    return ZikrThemeState(
      paletteId: paletteId ?? this.paletteId,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ZikrThemeState &&
        other.paletteId == paletteId &&
        other.themeMode == themeMode;
  }

  @override
  int get hashCode => Object.hash(paletteId, themeMode);
}

/// Manages instant switching between the 5 palettes × Light/Dark/System modes.
class ThemeNotifier extends Notifier<ZikrThemeState> {
  @override
  ZikrThemeState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final paletteId = ZikrPaletteId.fromStorageId(
      prefs.getString(AppConstants.prefPaletteId),
    );
    final themeMode = _parseThemeMode(
      prefs.getString(AppConstants.prefThemeMode),
    );
    return ZikrThemeState(paletteId: paletteId, themeMode: themeMode);
  }

  Future<void> setPalette(ZikrPaletteId paletteId) async {
    state = state.copyWith(paletteId: paletteId);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.prefPaletteId, paletteId.storageId);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.prefThemeMode, mode.name);
  }

  static ThemeMode _parseThemeMode(String? raw) {
    return ThemeMode.values.firstWhere(
      (ThemeMode mode) => mode.name == raw,
      orElse: () => ThemeMode.system,
    );
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ZikrThemeState>(
  ThemeNotifier.new,
);
