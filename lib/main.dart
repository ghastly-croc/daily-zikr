import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/services/monetization/ad_guardrail.dart';
import 'core/services/monetization/entitlement_service.dart';
import 'core/services/notifications/prayer_notification_service.dart';
import 'core/services/preferences_provider.dart';
import 'features/prayer/data/prayer_calculation_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PrayerCalculationService.ensureTimezonesInitialized();

  // Optional Firebase initialization (gracefully skipped when offline or unconfigured).
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  final prefs = await SharedPreferences.getInstance();
  unawaited(PrayerNotificationService.registerBackgroundRefresh());
  unawaited(initializeMobileAdsSafely());

  final container = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  unawaited(container.read(plusEntitlementProvider.notifier).initialize());

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DailyZikrApp(),
    ),
  );
}
