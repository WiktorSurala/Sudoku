import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/services/localization_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('default state', () {
    test('default locale is en', () {
      final service = LocalizationService();
      expect(service.locale, 'en');
    });
  });

  group('supportedLocales', () {
    test('contains exactly de, en, es, fr, zh, pt', () {
      expect(
        LocalizationService.supportedLocales,
        equals(['de', 'en', 'es', 'fr', 'zh', 'pt']),
      );
    });
  });

  group('t()', () {
    late LocalizationService service;

    setUp(() {
      service = LocalizationService();
    });

    test('returns the key itself when string is not found', () {
      expect(service.t('nonexistent_key'), 'nonexistent_key');
    });

    test('returns key for empty key string', () {
      expect(service.t(''), '');
    });

    test('returns key unchanged when no params and key not found', () {
      expect(service.t('some.missing.key'), 'some.missing.key');
    });

    test('with params replaces placeholders in key fallback', () {
      final result = service.t('Hello {name}!', {'name': 'World'});
      expect(result, 'Hello World!');
    });

    test('with params replaces multiple placeholders', () {
      final result = service.t(
        '{greeting} {name}, welcome to {place}!',
        {'greeting': 'Hello', 'name': 'Alice', 'place': 'Sudoku'},
      );
      expect(result, 'Hello Alice, welcome to Sudoku!');
    });

    test('with params ignores unused params', () {
      final result = service.t(
        'Hello {name}!',
        {'name': 'World', 'unused': 'value'},
      );
      expect(result, 'Hello World!');
    });

    test('with params leaves unreplaced placeholders intact', () {
      final result = service.t(
        'Hello {name} from {place}!',
        {'name': 'World'},
      );
      expect(result, 'Hello World from {place}!');
    });

    test('with null params returns key as-is', () {
      expect(service.t('test_key', null), 'test_key');
    });

    test('with empty params map returns key as-is', () {
      expect(service.t('test_key', {}), 'test_key');
    });
  });

  group('setLocale()', () {
    test('rejects unsupported locale code (returns early)', () async {
      final service = LocalizationService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.setLocale('ja');
      expect(service.locale, 'en');
      expect(notifyCount, 0);
    });

    test('rejects same locale as no-op', () async {
      final service = LocalizationService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.setLocale('en');
      expect(service.locale, 'en');
      expect(notifyCount, 0);
    });

    test('rejects empty string as unsupported', () async {
      final service = LocalizationService();
      await service.setLocale('');
      expect(service.locale, 'en');
    });

    test('rejects random string as unsupported', () async {
      final service = LocalizationService();
      await service.setLocale('klingon');
      expect(service.locale, 'en');
    });
  });

  group('localeName()', () {
    test('returns native name for all supported locales', () {
      const expected = {
        'de': 'Deutsch',
        'en': 'English',
        'es': 'Espa\u00f1ol',
        'fr': 'Fran\u00e7ais',
        'zh': '\u4e2d\u6587',
        'pt': 'Portugu\u00eas',
      };
      for (final entry in expected.entries) {
        expect(LocalizationService.localeName(entry.key), entry.value,
            reason: 'localeName("${entry.key}")');
      }
    });

    test('returns code itself for unsupported codes', () {
      for (final code in ['ja', '', 'xyz']) {
        expect(LocalizationService.localeName(code), code,
            reason: 'localeName("$code")');
      }
    });
  });
}
