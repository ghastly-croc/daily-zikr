import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Single swipeable lesson card inside the Learn section.
@immutable
class LearnCardStep {
  const LearnCardStep({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;
}

/// Parses localized bite-sized lesson cards from SQLite JSON with `en` fallback.
List<LearnCardStep> parseLearnCards(String rawJson, String langCode) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return const <LearnCardStep>[];
    final listRaw = decoded[langCode] ?? decoded['en'];
    if (listRaw is! List<dynamic>) return const <LearnCardStep>[];

    return listRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> card) => LearnCardStep(
            title: (card['title'] as String?) ?? '',
            body: (card['body'] as String?) ?? '',
          ),
        )
        .toList(growable: false);
  } catch (_) {
    return const <LearnCardStep>[];
  }
}
