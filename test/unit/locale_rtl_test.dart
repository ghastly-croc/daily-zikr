import 'package:daily_zikr/core/constants/app_constants.dart';
import 'package:daily_zikr/core/l10n/locale_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLocales & RTL detection', () {
    test('exposes all 6 required languages with matching constants', () {
      expect(AppLocales.options.length, 6);
      expect(
        AppLocales.options.map((ZikrLanguageOption o) => o.code).toList(),
        AppConstants.supportedLanguageCodes,
      );
    });

    test('enforces RTL strictly for Arabic and Urdu only', () {
      expect(AppLocales.isRtlCode('ar'), isTrue);
      expect(AppLocales.isRtlCode('ur'), isTrue);
      expect(AppLocales.isRtlCode('en'), isFalse);
      expect(AppLocales.isRtlCode('tr'), isFalse);
      expect(AppLocales.isRtlCode('id'), isFalse);
      expect(AppLocales.isRtlCode('fr'), isFalse);
    });
  });
}
