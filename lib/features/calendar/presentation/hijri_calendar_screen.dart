import 'dart:async';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/user_db/user_database.dart';
import '../../../core_imports.dart';
import '../../quran/presentation/quran_providers.dart';
import '../domain/hijri_calendar_service.dart';

/// Dual Gregorian/Hijri Calendar with ±2 day offset & Islamic event highlights.
class HijriCalendarScreen extends ConsumerStatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  ConsumerState<HijriCalendarScreen> createState() =>
      _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends ConsumerState<HijriCalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  String _localizedEventName(AppLocalizations l10n, IslamicEventType event) {
    return switch (event) {
      IslamicEventType.muharram1 => l10n.eventMuharram1,
      IslamicEventType.ashura => l10n.eventAshura,
      IslamicEventType.ramadan1 => l10n.eventRamadan1,
      IslamicEventType.laylatAlQadr => l10n.eventLaylatAlQadr,
      IslamicEventType.eidAlFitr => l10n.eventEidAlFitr,
      IslamicEventType.arafah => l10n.eventArafah,
      IslamicEventType.eidAlAdha => l10n.eventEidAlAdha,
      IslamicEventType.whiteDays => l10n.calendarWhiteDaysBadge,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = ref.watch(localeProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final offset = prefs?.hijriOffsetDays ?? 0;

    final selectedHijri =
        HijriCalendarService.adjustedHijri(_selectedDate, offsetDays: offset);
    final selectedEvent = HijriCalendarService.eventForHijri(
      selectedHijri.hMonth,
      selectedHijri.hDay,
    );
    final monthDays = HijriCalendarService.buildGregorianMonthDays(
      year: _focusedMonth.year,
      month: _focusedMonth.month,
      offsetDays: offset,
    );
    final leadingBlanks = (_focusedMonth.weekday % 7); // Sunday-start grid

    final helper = HijriCalendar();
    final keyEvents = <({String label, DateTime gregDate})>[
      (
        label: l10n.eventMuharram1,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 1, 1),
      ),
      (
        label: l10n.eventAshura,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 1, 10),
      ),
      (
        label: l10n.eventRamadan1,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 9, 1),
      ),
      (
        label: l10n.eventEidAlFitr,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 10, 1),
      ),
      (
        label: l10n.eventArafah,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 12, 9),
      ),
      (
        label: l10n.eventEidAlAdha,
        gregDate: helper.hijriToGregorian(selectedHijri.hYear, 12, 10),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          // Selected Dual Date Banner
          CalmCard(
            backgroundColor: tokens.primarySoft.withValues(alpha: 0.45),
            borderColor: tokens.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  HijriCalendarService.formatHijriDate(
                    selectedHijri,
                    locale.languageCode,
                  ),
                  style: textTheme.titleLarge?.copyWith(color: tokens.primary),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat.yMMMMEEEEd(locale.languageCode)
                      .format(_selectedDate),
                  style: textTheme.bodyMedium,
                ),
                if (selectedEvent != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Chip(
                    avatar: Icon(
                      Icons.star_outline_rounded,
                      size: 16,
                      color: tokens.accentGold,
                    ),
                    label: Text(_localizedEventName(l10n, selectedEvent)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Hijri ±2 Day Offset Adjuster
          CalmCard(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.calendarOffsetLabel,
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        l10n.calendarOffsetValue(
                          offset >= 0 ? '+$offset' : '$offset',
                        ),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  onPressed: offset > AppConstants.minHijriOffsetDays
                      ? () => unawaited(_setOffset(ref, offset - 1))
                      : null,
                  icon: const Icon(Icons.remove_rounded, size: 18),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  onPressed: offset < AppConstants.maxHijriOffsetDays
                      ? () => unawaited(_setOffset(ref, offset + 1))
                      : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Month Navigation & Dual Grid
          CalmCard(
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => setState(() {
                        _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month - 1,
                          1,
                        );
                      }),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat.yMMMM(locale.languageCode)
                            .format(_focusedMonth),
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month + 1,
                          1,
                        );
                      }),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: leadingBlanks + monthDays.length,
                  itemBuilder: (BuildContext context, int index) {
                    if (index < leadingBlanks) {
                      return const SizedBox.shrink();
                    }
                    final day = monthDays[index - leadingBlanks];
                    final isSelected =
                        day.gregorian.year == _selectedDate.year &&
                            day.gregorian.month == _selectedDate.month &&
                            day.gregorian.day == _selectedDate.day;
                    final hasEvent = day.eventType != null &&
                        day.eventType != IslamicEventType.whiteDays;
                    final isWhiteDay =
                        day.eventType == IslamicEventType.whiteDays;

                    return InkWell(
                      onTap: () => setState(() => _selectedDate = day.gregorian),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? tokens.primary
                              : hasEvent
                                  ? tokens.primarySoft
                                  : isWhiteDay
                                      ? tokens.surface
                                      : null,
                          borderRadius: BorderRadius.circular(10),
                          border: hasEvent && !isSelected
                              ? Border.all(color: tokens.accentGold)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              '${day.gregorian.day}',
                              style: AppTypography.tabularMetric(
                                base: textTheme.labelMedium ?? const TextStyle(),
                              ).copyWith(
                                color: isSelected
                                    ? tokens.onPrimary
                                    : tokens.textPrimary,
                              ),
                            ),
                            Text(
                              '${day.hijri.hDay}',
                              style: AppTypography.tabularMetric(
                                base: textTheme.labelSmall ?? const TextStyle(),
                              ).copyWith(
                                fontSize: 10,
                                color: isSelected
                                    ? tokens.onPrimary.withValues(alpha: 0.85)
                                    : hasEvent
                                        ? tokens.accentGold
                                        : tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(l10n.calendarUpcomingEvents, style: textTheme.titleMedium),
          const SizedBox(height: 10),
          ...keyEvents.map((({String label, DateTime gregDate}) ev) {
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: CalmCard(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.event_note_outlined,
                        size: 18, color: tokens.accentGold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(ev.label, style: textTheme.titleSmall),
                    ),
                    Text(
                      DateFormat.yMMMd(locale.languageCode).format(ev.gregDate),
                      style: textTheme.bodySmall,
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

  Future<void> _setOffset(WidgetRef ref, int nextOffset) {
    final clamped = nextOffset.clamp(
      AppConstants.minHijriOffsetDays,
      AppConstants.maxHijriOffsetDays,
    );
    return ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(hijriOffsetDays: Value<int>(clamped)),
        );
  }
}
