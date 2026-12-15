import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/content_db/content_database.dart' show WorldCity;
import '../../../core/services/location/location_service.dart';
import '../../../core_imports.dart';
import 'prayer_providers.dart';

/// Opens a modal bottom sheet for GPS auto-detection or offline FTS5 city search.
Future<void> showCitySearchSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => const _CitySearchSheet(),
  );
}

class _CitySearchSheet extends ConsumerStatefulWidget {
  const _CitySearchSheet();

  @override
  ConsumerState<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends ConsumerState<_CitySearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<WorldCity> _results = const <WorldCity>[];
  bool _loadingCities = true;
  bool _detectingGps = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_runSearch(''));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    setState(() {
      _loadingCities = true;
      _errorMessage = null;
    });
    try {
      final matches =
          await ref.read(locationServiceProvider).searchCities(query);
      if (!mounted) return;
      setState(() {
        _results = matches;
        _loadingCities = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loadingCities = false;
        _errorMessage = err.toString();
      });
    }
  }

  Future<void> _detectGps() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _detectingGps = true;
      _errorMessage = null;
    });

    final outcome =
        await ref.read(prayerControllerProvider.notifier).detectGpsAndUpdate(l10n);
    if (!mounted) return;

    setState(() => _detectingGps = false);
    if (outcome == GpsDetectOutcome.success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _errorMessage = l10n.locationPermissionError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          20,
          0,
          20,
          20 + viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.locationSelectTitle, style: textTheme.titleLarge),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _detectingGps ? null : _detectGps,
                  icon: _detectingGps
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(
                    _detectingGps
                        ? l10n.locationDetecting
                        : l10n.locationDetectGps,
                  ),
                ),
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: tokens.warning),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (String value) => unawaited(_runSearch(value)),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: l10n.locationSearchCityHint,
                  filled: true,
                  fillColor: tokens.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: tokens.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: tokens.borderSubtle),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loadingCities
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (BuildContext itemContext, int index) {
                          final city = _results[index];
                          return CalmCard(
                            onTap: () async {
                              await ref
                                  .read(prayerControllerProvider.notifier)
                                  .selectManualCity(city, l10n);
                              if (!context.mounted) return;
                              Navigator.of(context).pop();
                            },
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '${city.nameAscii}, ${city.countryCode}',
                                        style: textTheme.titleSmall,
                                      ),
                                      if (city.nameLocal != city.nameAscii)
                                        Text(
                                          city.nameLocal,
                                          style: textTheme.bodySmall,
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  city.timezoneId,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
