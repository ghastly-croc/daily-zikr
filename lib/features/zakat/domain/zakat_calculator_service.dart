import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';

/// Standard Nisab benchmark basis.
enum NisabBasis {
  gold('gold'),
  silver('silver');

  const NisabBasis(this.storageKey);
  final String storageKey;
}

/// Complete asset & liability breakdown for Zakat calculation.
@immutable
class ZakatInput {
  const ZakatInput({
    required this.currencyCode,
    required this.nisabBasis,
    required this.goldPricePerGram,
    required this.silverPricePerGram,
    this.cashAmount = 0,
    this.goldGrams = 0,
    this.silverGrams = 0,
    this.investmentsAmount = 0,
    this.businessAssetsAmount = 0,
    this.liabilitiesAmount = 0,
  });

  final String currencyCode;
  final NisabBasis nisabBasis;
  final double goldPricePerGram;
  final double silverPricePerGram;
  final double cashAmount;
  final double goldGrams;
  final double silverGrams;
  final double investmentsAmount;
  final double businessAssetsAmount;
  final double liabilitiesAmount;
}

/// Output summary including Nisab threshold comparison and 2.5% Zakat due.
@immutable
class ZakatCalculationResult {
  const ZakatCalculationResult({
    required this.totalAssets,
    required this.netZakatableWealth,
    required this.nisabThreshold,
    required this.isAboveNisab,
    required this.zakatDue,
  });

  final double totalAssets;
  final double netZakatableWealth;
  final double nisabThreshold;
  final bool isAboveNisab;
  final double zakatDue;
}

/// Pure Zakat calculation engine supporting editable gold/silver Nisab rates.
class ZakatCalculatorService {
  static ZakatCalculationResult calculate(ZakatInput input) {
    final safeGoldPrice = math.max(0.0, input.goldPricePerGram);
    final safeSilverPrice = math.max(0.0, input.silverPricePerGram);

    final goldValue = math.max(0.0, input.goldGrams) * safeGoldPrice;
    final silverValue = math.max(0.0, input.silverGrams) * safeSilverPrice;

    final totalAssets = math.max(0.0, input.cashAmount) +
        goldValue +
        silverValue +
        math.max(0.0, input.investmentsAmount) +
        math.max(0.0, input.businessAssetsAmount);

    final netWealth =
        math.max(0.0, totalAssets - math.max(0.0, input.liabilitiesAmount));

    final threshold = input.nisabBasis == NisabBasis.gold
        ? AppConstants.defaultGoldNisabGrams * safeGoldPrice
        : AppConstants.defaultSilverNisabGrams * safeSilverPrice;

    final eligible = threshold > 0 && netWealth >= threshold;
    final due = eligible ? netWealth * AppConstants.zakatRate : 0.0;

    return ZakatCalculationResult(
      totalAssets: totalAssets,
      netZakatableWealth: netWealth,
      nisabThreshold: threshold,
      isAboveNisab: eligible,
      zakatDue: due,
    );
  }
}
