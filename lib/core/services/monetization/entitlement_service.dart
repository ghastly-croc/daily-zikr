import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../constants/app_constants.dart';
import '../preferences_provider.dart';

const String _rcAndroidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
const String _rcIosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');

/// Daily Zikr Plus entitlement identifier configured in RevenueCat.
const String plusEntitlementId = 'daily_zikr_plus';

@immutable
class PlusEntitlementState {
  const PlusEntitlementState({
    required this.isPlus,
    this.sdkConfigured = false,
    this.isBusy = false,
    this.packages = const <Package>[],
    this.activeExpirationIso,
    this.errorMessage,
  });

  final bool isPlus;
  final bool sdkConfigured;
  final bool isBusy;
  final List<Package> packages;
  final String? activeExpirationIso;
  final String? errorMessage;

  PlusEntitlementState copyWith({
    bool? isPlus,
    bool? sdkConfigured,
    bool? isBusy,
    List<Package>? packages,
    String? activeExpirationIso,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlusEntitlementState(
      isPlus: isPlus ?? this.isPlus,
      sdkConfigured: sdkConfigured ?? this.sdkConfigured,
      isBusy: isBusy ?? this.isBusy,
      packages: packages ?? this.packages,
      activeExpirationIso: activeExpirationIso ?? this.activeExpirationIso,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages RevenueCat initialization, Daily Zikr Plus purchase, and restore.
class PlusEntitlementNotifier extends Notifier<PlusEntitlementState> {
  static const String _cachedPlusKey = 'dz_plus_cached';

  @override
  PlusEntitlementState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final cached = prefs.getBool(_cachedPlusKey) ?? false;
    return PlusEntitlementState(isPlus: cached);
  }

  Future<void> initialize() async {
    if (kIsWeb) return;
    final apiKey = Platform.isIOS ? _rcIosKey : _rcAndroidKey;
    if (apiKey.isEmpty) {
      return;
    }

    try {
      await Purchases.configure(PurchasesConfiguration(apiKey));
      Purchases.addCustomerInfoUpdateListener(_applyCustomerInfo);
      final info = await Purchases.getCustomerInfo();
      final offerings = await Purchases.getOfferings();
      if (!ref.mounted) return;
      _applyCustomerInfo(info);
      state = state.copyWith(
        sdkConfigured: true,
        packages: offerings.current?.availablePackages ?? const <Package>[],
      );
    } catch (err) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: err.toString());
    }
  }

  void _applyCustomerInfo(CustomerInfo info) {
    final entitlement = info.entitlements.all[plusEntitlementId];
    final isActive = entitlement?.isActive ?? false;
    state = state.copyWith(
      isPlus: isActive,
      activeExpirationIso: entitlement?.expirationDate,
      clearError: true,
    );
    unawaited(ref.read(sharedPreferencesProvider).setBool(_cachedPlusKey, isActive));
  }

  Future<bool> purchasePackage(Package pkg) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final result = await Purchases.purchase(PurchaseParams.package(pkg));
      if (!ref.mounted) return false;
      _applyCustomerInfo(result.customerInfo);
      state = state.copyWith(isBusy: false);
      return state.isPlus;
    } on PlatformException catch (e) {
      if (!ref.mounted) return false;
      final code = PurchasesErrorHelper.getErrorCode(e);
      state = state.copyWith(
        isBusy: false,
        errorMessage: code == PurchasesErrorCode.purchaseCancelledError
            ? null
            : e.message,
      );
      return false;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isBusy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> restorePurchases() async {
    if (!state.sdkConfigured) {
      return state.isPlus;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final info = await Purchases.restorePurchases();
      if (!ref.mounted) return false;
      _applyCustomerInfo(info);
      state = state.copyWith(isBusy: false);
      return state.isPlus;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isBusy: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Links optional Firebase UID so Plus purchases restore seamlessly across devices.
  Future<void> syncUserIdentity(String? uid) async {
    if (!state.sdkConfigured) return;
    try {
      if (uid != null && uid.isNotEmpty) {
        final result = await Purchases.logIn(uid);
        if (ref.mounted) _applyCustomerInfo(result.customerInfo);
      } else {
        final info = await Purchases.logOut();
        if (ref.mounted) _applyCustomerInfo(info);
      }
    } catch (_) {
      // Safe no-op on offline sign-in/out.
    }
  }
}

final plusEntitlementProvider =
    NotifierProvider<PlusEntitlementNotifier, PlusEntitlementState>(
  PlusEntitlementNotifier.new,
);

/// Pure boolean entitlement check used across UI and [GuardedAdBanner].
final isPlusActiveProvider = Provider<bool>((Ref ref) {
  return ref.watch(plusEntitlementProvider).isPlus;
});

/// Key helper keeping lint/test referencing [AppConstants] cleanly.
String get dailyZikrPlusProductGroup => AppConstants.appName;
