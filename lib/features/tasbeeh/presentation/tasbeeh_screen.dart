import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../../adhkar/presentation/adhkar_providers.dart';

/// Sacred tactile Tasbeeh Counter with haptics, presets, and history (zero ads).
class TasbeehScreen extends ConsumerStatefulWidget {
  const TasbeehScreen({super.key});

  @override
  ConsumerState<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends ConsumerState<TasbeehScreen> {
  String? _selectedPresetId;
  int _count = 0;
  int? _customTargetOverride;
  int _sessionStartedAtMs = DateTime.now().toUtc().millisecondsSinceEpoch;
  bool _hapticsEnabled = true;

  TasbeehPreset? _resolveActivePreset(List<TasbeehPreset> presets) {
    if (presets.isEmpty) return null;
    if (_selectedPresetId == null) return presets.first;
    return presets.firstWhere(
      (TasbeehPreset p) => p.id == _selectedPresetId,
      orElse: () => presets.first,
    );
  }

  Future<void> _handleTap(TasbeehPreset active, int target) async {
    if (_count == 0) {
      _sessionStartedAtMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    }
    final next = _count + 1;
    setState(() => _count = next);

    if (_hapticsEnabled) {
      if (next == target) {
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
    }
  }

  Future<void> _confirmReset(
    BuildContext context,
    TasbeehPreset active,
    int target,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (_count == 0) return;

    final saveAndReset = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.tasbeehResetTitle),
          content: Text(l10n.tasbeehResetConfirm),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('cancel'),
              child: Text(l10n.cancelAction),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('clear'),
              child: Text(l10n.tasbeehResetAction),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop('save'),
              child: Text(l10n.tasbeehSaveSession),
            ),
          ],
        );
      },
    );

    if (!mounted || saveAndReset == null || saveAndReset == 'cancel') return;

    if (saveAndReset == 'save') {
      await ref.read(userDatabaseProvider).userDao.recordTasbeehSession(
            presetId: active.id,
            countCompleted: _count,
            targetCount: target,
            startedAtMs: _sessionStartedAtMs,
          );
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(content: Text(l10n.tasbeehSessionSaved)),
        );
      }
    }

    if (mounted) {
      setState(() {
        _count = 0;
        _sessionStartedAtMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final presets =
        ref.watch(tasbeehPresetsProvider).asData?.value ?? <TasbeehPreset>[];
    final sessions =
        ref.watch(tasbeehSessionsProvider).asData?.value ?? <TasbeehSession>[];
    final active = _resolveActivePreset(presets);

    final target = _customTargetOverride ?? active?.targetCount ?? 33;
    final progress = target <= 0 ? 0.0 : (_count / target).clamp(0.0, 1.0);
    final presetMap = <String, TasbeehPreset>{
      for (final p in presets) p.id: p,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasbeehTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.tasbeehHapticsLabel,
            onPressed: () => setState(() => _hapticsEnabled = !_hapticsEnabled),
            icon: Icon(
              _hapticsEnabled ? Icons.vibration_rounded : Icons.do_not_disturb_on_outlined,
              color: _hapticsEnabled ? tokens.primary : tokens.textMuted,
            ),
          ),
          IconButton(
            tooltip: l10n.tasbeehAddCustom,
            onPressed: () => unawaited(_showAddCustomDialog(context)),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: active == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsetsDirectional.all(20),
              children: <Widget>[
                // Dhikr Phrase Presets
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: presets.map((TasbeehPreset p) {
                      final selected = p.id == active.id;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(p.transliteration),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedPresetId = p.id;
                              _customTargetOverride = null;
                              _count = 0;
                              _sessionStartedAtMs =
                                  DateTime.now().toUtc().millisecondsSinceEpoch;
                            });
                          },
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
                const SizedBox(height: 16),

                // Active Dhikr Card
                CalmCard(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: Column(
                    children: <Widget>[
                      MushafDirection(
                        child: Text(
                          active.phraseAr,
                          textAlign: TextAlign.center,
                          style: AppTypography.adhkarArabic(
                            fontSize: 28,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        active.transliteration,
                        style: textTheme.titleSmall,
                      ),
                      if (active.meaningLocalized.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          active.meaningLocalized,
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Target Chips (33 / 99 / 100 / Custom)
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    for (final presetTarget in const <int>[33, 99, 100])
                      ChoiceChip(
                        label: Text('$presetTarget'),
                        selected: target == presetTarget,
                        onSelected: (_) =>
                            setState(() => _customTargetOverride = presetTarget),
                      ),
                    ActionChip(
                      label: Text(l10n.tasbeehCustomTarget),
                      onPressed: () =>
                          unawaited(_showCustomTargetDialog(context, target)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Tactile Circular Tap Target
                Center(
                  child: GestureDetector(
                    onTap: () => unawaited(_handleTap(active, target)),
                    child: SizedBox(
                      width: 224,
                      height: 224,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          CustomPaint(
                            size: const Size(224, 224),
                            painter: _TasbeehRingPainter(
                              progress: progress,
                              trackColor: tokens.borderSubtle,
                              progressColor: _count >= target
                                  ? tokens.success
                                  : tokens.primary,
                              fillColor: tokens.surfaceElevated,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '$_count',
                                style: AppTypography.tabularMetric(
                                  base: textTheme.displayMedium ??
                                      const TextStyle(),
                                ).copyWith(
                                  color: _count >= target
                                      ? tokens.success
                                      : tokens.textPrimary,
                                ),
                              ),
                              Text(
                                '/ $target',
                                style: AppTypography.tabularMetric(
                                  base: textTheme.titleMedium ??
                                      const TextStyle(),
                                ).copyWith(color: tokens.textMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tasbeehTapInstruction,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: _count > 0
                        ? () => unawaited(_confirmReset(context, active, target))
                        : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.tasbeehSaveSession),
                  ),
                ),
                const SizedBox(height: 24),

                Text(l10n.tasbeehHistoryTitle, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                if (sessions.isEmpty)
                  Text(l10n.tasbeehNoHistory, style: textTheme.bodySmall)
                else
                  ...sessions.take(8).map((TasbeehSession s) {
                    final name =
                        presetMap[s.presetId]?.transliteration ?? s.presetId;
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
                              child: Text(name, style: textTheme.titleSmall),
                            ),
                            Text(
                              '${s.countCompleted} / ${s.targetCount}',
                              style: AppTypography.tabularMetric(
                                base: textTheme.labelLarge ?? const TextStyle(),
                              ).copyWith(color: tokens.primary),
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

  Future<void> _showCustomTargetDialog(
    BuildContext context,
    int currentTarget,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: '$currentTarget');
    final result = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.tasbeehCustomTarget),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text.trim());
                Navigator.of(dialogContext).pop(parsed);
              },
              child: Text(l10n.onboardingContinue),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (result != null && result > 0 && mounted) {
      setState(() => _customTargetOverride = result.clamp(1, 100000));
    }
  }

  Future<void> _showAddCustomDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final phraseCtrl = TextEditingController();
    final meaningCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '33');

    final created = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.tasbeehAddCustom),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: phraseCtrl,
                decoration: InputDecoration(labelText: l10n.tasbeehPhraseLabel),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: meaningCtrl,
                decoration: InputDecoration(labelText: l10n.tasbeehMeaningLabel),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tasbeehTargetLabel),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.onboardingContinue),
            ),
          ],
        );
      },
    );

    final phrase = phraseCtrl.text.trim();
    final meaning = meaningCtrl.text.trim();
    final target = int.tryParse(targetCtrl.text.trim()) ?? 33;
    phraseCtrl.dispose();
    meaningCtrl.dispose();
    targetCtrl.dispose();

    if (created == true && phrase.isNotEmpty) {
      final id = await ref
          .read(userDatabaseProvider)
          .userDao
          .addCustomTasbeehPreset(
            phraseAr: phrase,
            transliteration: phrase,
            meaningLocalized: meaning,
            targetCount: target,
          );
      if (mounted) {
        setState(() {
          _selectedPresetId = id;
          _customTargetOverride = null;
          _count = 0;
        });
      }
    }
  }
}

class _TasbeehRingPainter extends CustomPainter {
  const _TasbeehRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    canvas.drawCircle(center, radius, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = trackColor,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = progressColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbeehRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor;
  }
}
