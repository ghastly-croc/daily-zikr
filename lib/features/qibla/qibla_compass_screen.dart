import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_device_compass/flutter_device_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core_imports.dart';
import '../prayer/data/prayer_calculation_service.dart';
import '../prayer/presentation/city_search_sheet.dart';
import '../prayer/presentation/prayer_providers.dart';
import 'qibla_dial_painter.dart';

/// Decoupled compass sensor reading mapped from [FlutterCompass].
@immutable
class CompassReading {
  const CompassReading({
    required this.heading,
    this.accuracy,
  });

  final double? heading;
  final double? accuracy;
}

/// Sacred Qibla Compass screen pointing toward the Kaaba (zero ads).
class QiblaCompassScreen extends ConsumerStatefulWidget {
  const QiblaCompassScreen({
    super.key,
    this.compassStream,
  });

  /// Optional override stream for deterministic widget testing.
  final Stream<CompassReading>? compassStream;

  @override
  ConsumerState<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends ConsumerState<QiblaCompassScreen> {
  StreamSubscription<CompassReading>? _subscription;
  double? _smoothedHeading;
  double? _accuracy;
  bool _sensorMissing = false;
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    _attachCompassStream();
  }

  void _attachCompassStream() {
    final stream = widget.compassStream ??
        FlutterCompass.events?.map(
          (CompassEvent event) => CompassReading(
            heading: event.heading,
            accuracy: event.accuracy,
          ),
        );
    if (stream == null) {
      _sensorMissing = true;
      return;
    }
    _subscription = stream.listen(
      (CompassReading event) {
        final raw = event.heading;
        if (raw == null || raw.isNaN) {
          if (mounted && _smoothedHeading == null) {
            setState(() => _sensorMissing = true);
          }
          return;
        }
        final normalized = ((raw % 360) + 360) % 360;
        setState(() {
          _sensorMissing = false;
          _smoothedHeading = _smoothedHeading == null
              ? normalized
              : _smoothShortestArc(_smoothedHeading!, normalized, 0.25);
          _accuracy = event.accuracy;
        });
      },
      onError: (Object _) {
        if (mounted) {
          setState(() => _sensorMissing = true);
        }
      },
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  /// Exponential smoothing across the 0° / 360° discontinuity.
  static double _smoothShortestArc(double prev, double target, double alpha) {
    final delta = ((target - prev + 540.0) % 360.0) - 180.0;
    return ((prev + alpha * delta) % 360.0 + 360.0) % 360.0;
  }

  static double _angularDifference(double bearing, double heading) {
    return ((bearing - heading + 540.0) % 360.0) - 180.0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(prayerSettingsProvider).asData?.value;

    final hasLocation =
        settings?.latitude != null && settings?.longitude != null;

    if (!hasLocation) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.qiblaTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(24),
            child: CalmCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.location_searching_rounded,
                      size: 40, color: tokens.primary),
                  const SizedBox(height: 14),
                  Text(
                    l10n.locationNotSetPrompt,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () => unawaited(showCitySearchSheet(context)),
                    icon: const Icon(Icons.my_location_rounded),
                    label: Text(l10n.locationSelectTitle),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final qiblaBearing = PrayerCalculationService.calculateQiblaBearing(
      latitude: settings!.latitude!,
      longitude: settings.longitude!,
    );

    final heading = _smoothedHeading ?? 0.0;
    final hasHeading = _smoothedHeading != null && !_sensorMissing;
    final delta = _angularDifference(qiblaBearing, heading);
    final isAligned = hasHeading && delta.abs() <= 2.5;

    if (isAligned && !_wasAligned) {
      _wasAligned = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (!isAligned) {
      _wasAligned = false;
    }

    final needsCalibration =
        _accuracy != null && (_accuracy! < 0 || _accuracy! > 25);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.qiblaTitle),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => unawaited(showCitySearchSheet(context)),
            icon: const Icon(Icons.location_on_outlined, size: 18),
            label: Text(settings.cityDisplayName ?? l10n.locationSelectTitle),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          if (needsCalibration) ...<Widget>[
            CalmCard(
              backgroundColor: tokens.warning.withValues(alpha: 0.12),
              borderColor: tokens.warning.withValues(alpha: 0.45),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.compass_calibration_outlined,
                      color: tokens.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.qiblaCalibrationNeeded,
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.warning,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.qiblaCalibrationInstructions,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (!hasHeading) ...<Widget>[
            CalmCard(
              child: Row(
                children: <Widget>[
                  Icon(Icons.sensors_off_outlined, color: tokens.textMuted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.qiblaSensorUnavailable,
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          CalmCard(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 20,
              vertical: 28,
            ),
            child: Column(
              children: <Widget>[
                InvariantDirection(
                  child: SizedBox(
                    width: 260,
                    height: 260,
                    child: CustomPaint(
                      painter: QiblaDialPainter(
                        headingDegrees: heading,
                        qiblaBearingDegrees: qiblaBearing,
                        isAligned: isAligned,
                        ringColor: tokens.borderSubtle,
                        tickColor: tokens.textMuted,
                        primaryColor: tokens.primary,
                        accentGold: tokens.accentGold,
                        alignedColor: tokens.success,
                        northColor: tokens.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  isAligned ? l10n.qiblaAlignedLabel : l10n.qiblaBearingLabel,
                  style: textTheme.titleLarge?.copyWith(
                    color: isAligned ? tokens.success : tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                InvariantDirection(
                  child: Text(
                    l10n.qiblaDegreesValue(qiblaBearing.toStringAsFixed(1)),
                    style: AppTypography.tabularMetric(
                      base: textTheme.headlineMedium ?? const TextStyle(),
                    ).copyWith(
                      color: isAligned ? tokens.success : tokens.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.qiblaRotateHint,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
