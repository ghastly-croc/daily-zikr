import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'entitlement_service.dart';

const String _prodAndroidBannerId =
    String.fromEnvironment('ADMOB_ANDROID_BANNER_ID');
const String _prodIosBannerId = String.fromEnvironment('ADMOB_IOS_BANNER_ID');

/// Explicit allowlist of non-sacred UI zones permitted to render banner ads
/// for free-tier users.
///
/// Sacred screens (Mushaf reader, Azan/Salah alerts, Qibla compass, Adhkar
/// recitation, and Tasbeeh counter) have no enum variant here and are
/// structurally prevented from mounting advertisements.
enum AdPlacementZone {
  utilitiesHub,
  settingsFooter,
  hadithListFooter,
  learnHubFooter,
}

/// Sacred screens explicitly protected from advertisements.
enum WorshipScreenType {
  mushafReader,
  salahAzanAlert,
  qiblaCompass,
  adhkarReader,
  tasbeehCounter,
}

/// Entitlement state for Daily Zikr Plus wired to RevenueCat.
final isPlusUserProvider = Provider<bool>(
  (Ref ref) => ref.watch(isPlusActiveProvider),
);

/// Safely initializes Google Mobile Ads SDK once on mobile platforms.
Future<void> initializeMobileAdsSafely() async {
  if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
  try {
    await MobileAds.instance.initialize();
  } catch (_) {
    // Never fail app boot if Ads SDK cannot initialize in headless/test runs.
  }
}

/// Structural guardrail widget for non-intrusive free-tier banners.
///
/// Immediately returns [SizedBox.shrink] when Daily Zikr Plus is active.
class GuardedAdBanner extends ConsumerStatefulWidget {
  const GuardedAdBanner({
    super.key,
    required this.zone,
    this.enableSdkInTests = false,
  });

  final AdPlacementZone zone;
  final bool enableSdkInTests;

  @override
  ConsumerState<GuardedAdBanner> createState() => _GuardedAdBannerState();
}

class _GuardedAdBannerState extends ConsumerState<GuardedAdBanner> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  String get _resolvedAdUnitId {
    if (kDebugMode) {
      return Platform.isIOS
          ? 'ca-app-pub-3940256099942544/2934735716'
          : 'ca-app-pub-3940256099942544/6300978111';
    }
    return Platform.isIOS ? _prodIosBannerId : _prodAndroidBannerId;
  }

  void _maybeLoadBanner(bool isPlus) {
    if (isPlus || _bannerAd != null || kIsWeb) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final unitId = _resolvedAdUnitId;
    if (unitId.isEmpty) return;

    try {
      final ad = BannerAd(
        size: AdSize.banner,
        adUnitId: unitId,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad loadedAd) {
            if (!mounted) {
              unawaited(loadedAd.dispose());
              return;
            }
            setState(() {
              _bannerAd = loadedAd as BannerAd;
              _loaded = true;
            });
          },
          onAdFailedToLoad: (Ad failedAd, LoadAdError _) {
            unawaited(failedAd.dispose());
          },
        ),
      );
      _bannerAd = ad;
      unawaited(ad.load());
    } catch (_) {
      _bannerAd = null;
    }
  }

  @override
  void dispose() {
    unawaited(_bannerAd?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlus = ref.watch(isPlusUserProvider);
    if (isPlus) {
      if (_bannerAd != null) {
        unawaited(_bannerAd!.dispose());
        _bannerAd = null;
        _loaded = false;
      }
      return const SizedBox.shrink();
    }

    if (!_loaded && _bannerAd == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeLoadBanner(isPlus);
      });
    }

    if (!_loaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Center(
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
