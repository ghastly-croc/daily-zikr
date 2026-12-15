import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Synchronous boot-time provider for [SharedPreferences].
///
/// Must be overridden inside `ProviderScope` in `main.dart` (and in tests).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden before use.',
  ),
);
