import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../domain/zakat_calculator_service.dart';

final zakatSnapshotsProvider = StreamProvider<List<ZakatSnapshot>>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchZakatSnapshots();
});

/// Guided private Zakat Calculator with editable Nisab rates & local snapshots.
class ZakatCalculatorScreen extends ConsumerStatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  ConsumerState<ZakatCalculatorScreen> createState() =>
      _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends ConsumerState<ZakatCalculatorScreen> {
  static const List<String> _currencies = <String>[
    'USD',
    'EUR',
    'GBP',
    'SAR',
    'AED',
    'PKR',
    'IDR',
    'TRY',
    'MYR',
  ];

  String _currency = 'USD';
  NisabBasis _nisabBasis = NisabBasis.silver;

  final TextEditingController _goldRateCtrl = TextEditingController(text: '85');
  final TextEditingController _silverRateCtrl =
      TextEditingController(text: '1.05');
  final TextEditingController _cashCtrl = TextEditingController(text: '0');
  final TextEditingController _goldGramsCtrl = TextEditingController(text: '0');
  final TextEditingController _silverGramsCtrl =
      TextEditingController(text: '0');
  final TextEditingController _investmentsCtrl =
      TextEditingController(text: '0');
  final TextEditingController _businessCtrl = TextEditingController(text: '0');
  final TextEditingController _liabilitiesCtrl =
      TextEditingController(text: '0');

  @override
  void dispose() {
    _goldRateCtrl.dispose();
    _silverRateCtrl.dispose();
    _cashCtrl.dispose();
    _goldGramsCtrl.dispose();
    _silverGramsCtrl.dispose();
    _investmentsCtrl.dispose();
    _businessCtrl.dispose();
    _liabilitiesCtrl.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '')) ?? 0.0;

  ZakatInput _currentInput() {
    return ZakatInput(
      currencyCode: _currency,
      nisabBasis: _nisabBasis,
      goldPricePerGram: _num(_goldRateCtrl),
      silverPricePerGram: _num(_silverRateCtrl),
      cashAmount: _num(_cashCtrl),
      goldGrams: _num(_goldGramsCtrl),
      silverGrams: _num(_silverGramsCtrl),
      investmentsAmount: _num(_investmentsCtrl),
      businessAssetsAmount: _num(_businessCtrl),
      liabilitiesAmount: _num(_liabilitiesCtrl),
    );
  }

  Future<void> _saveSnapshot(
    BuildContext context,
    ZakatInput input,
    ZakatCalculationResult result,
  ) async {
    final l10n = AppLocalizations.of(context);
    final nowLabel = DateFormat.yMMMd().format(DateTime.now());
    await ref.read(userDatabaseProvider).userDao.saveZakatSnapshot(
          label: 'Zakat $nowLabel',
          nisabBasis: input.nisabBasis.storageKey,
          goldPricePerGram: input.goldPricePerGram,
          silverPricePerGram: input.silverPricePerGram,
          currencyCode: input.currencyCode,
          assetsJson: jsonEncode(<String, double>{
            'cash': input.cashAmount,
            'goldGrams': input.goldGrams,
            'silverGrams': input.silverGrams,
            'investments': input.investmentsAmount,
            'business': input.businessAssetsAmount,
          }),
          liabilitiesTotal: input.liabilitiesAmount,
          netZakatable: result.netZakatableWealth,
          zakatDue: result.zakatDue,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.zakatSnapshotSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final snapshots =
        ref.watch(zakatSnapshotsProvider).asData?.value ?? <ZakatSnapshot>[];

    final input = _currentInput();
    final result = ZakatCalculatorService.calculate(input);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.zakatTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          // Live Zakat Summary Card
          CalmCard(
            backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
            borderColor: tokens.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.zakatDueLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: tokens.primary,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        result.isAboveNisab
                            ? l10n.zakatEligibleBadge
                            : l10n.zakatBelowNisabBadge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InvariantDirection(
                  child: Text(
                    '$_currency ${result.zakatDue.toStringAsFixed(2)}',
                    style: AppTypography.tabularMetric(
                      base: textTheme.headlineMedium ?? const TextStyle(),
                    ).copyWith(
                      color:
                          result.isAboveNisab ? tokens.primary : tokens.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${l10n.zakatNetWealthLabel}: $_currency ${result.netZakatableWealth.toStringAsFixed(2)}',
                  style: textTheme.bodySmall,
                ),
                Text(
                  '${l10n.zakatNisabThresholdLabel}: $_currency ${result.nisabThreshold.toStringAsFixed(2)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Currency & Editable Nisab Basis
          CalmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(labelText: l10n.zakatCurrencyLabel),
                  items: _currencies
                      .map(
                        (String c) =>
                            DropdownMenuItem<String>(value: c, child: Text(c)),
                      )
                      .toList(growable: false),
                  onChanged: (String? next) {
                    if (next != null) setState(() => _currency = next);
                  },
                ),
                const SizedBox(height: 14),
                Text(l10n.zakatNisabBasisLabel, style: textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<NisabBasis>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<NisabBasis>>[
                      ButtonSegment<NisabBasis>(
                        value: NisabBasis.gold,
                        label: Text(l10n.zakatNisabGold),
                      ),
                      ButtonSegment<NisabBasis>(
                        value: NisabBasis.silver,
                        label: Text(l10n.zakatNisabSilver),
                      ),
                    ],
                    selected: <NisabBasis>{_nisabBasis},
                    onSelectionChanged: (Set<NisabBasis> s) {
                      setState(() => _nisabBasis = s.first);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _numberField(
                        controller: _goldRateCtrl,
                        label: l10n.zakatGoldPricePerGram,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _silverRateCtrl,
                        label: l10n.zakatSilverPricePerGram,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Assets & Liabilities Fields
          CalmCard(
            child: Column(
              children: <Widget>[
                _numberField(controller: _cashCtrl, label: l10n.zakatCashLabel),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _numberField(
                        controller: _goldGramsCtrl,
                        label: l10n.zakatGoldGramsLabel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        controller: _silverGramsCtrl,
                        label: l10n.zakatSilverGramsLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _numberField(
                  controller: _investmentsCtrl,
                  label: l10n.zakatInvestmentsLabel,
                ),
                const SizedBox(height: 10),
                _numberField(
                  controller: _businessCtrl,
                  label: l10n.zakatBusinessAssetsLabel,
                ),
                const SizedBox(height: 10),
                _numberField(
                  controller: _liabilitiesCtrl,
                  label: l10n.zakatLiabilitiesLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => unawaited(_saveSnapshot(context, input, result)),
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: Text(l10n.zakatSaveSnapshot),
            ),
          ),
          const SizedBox(height: 20),

          Text(l10n.zakatHistoryTitle, style: textTheme.titleMedium),
          const SizedBox(height: 10),
          if (snapshots.isEmpty)
            Text(l10n.zakatNoHistory, style: textTheme.bodySmall)
          else
            ...snapshots.map((ZakatSnapshot snap) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: CalmCard(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(snap.label, style: textTheme.titleSmall),
                            Text(
                              '${snap.currencyCode} ${snap.zakatDue.toStringAsFixed(2)}',
                              style: AppTypography.tabularMetric(
                                base: textTheme.bodySmall ?? const TextStyle(),
                              ).copyWith(color: tokens.primary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => unawaited(
                          ref
                              .read(userDatabaseProvider)
                              .userDao
                              .deleteZakatSnapshot(snap.id),
                        ),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (String _) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
