import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/l10n/language_names.dart';
import 'package:golden_moments/l10n/language_search.dart';

void main() {
  test('every language has an English name', () {
    expect(englishLanguageNames.keys, nativeLanguageNames.keys);
    expect(englishLanguageNames.values, everyElement(isNotEmpty));
  });

  test('accents and capitals do not matter', () {
    expect(languageMatches('cestina', ['Čeština']), isTrue);
    expect(languageMatches('TIENG', ['Tiếng Việt']), isTrue);
    expect(languageMatches('ingilizce', ['İngilizce']), isTrue);
    expect(languageMatches('azerb', ['Azərbaycan dili']), isTrue);
    expect(languageMatches('norsk bokmal', ['Norsk bokmål']), isTrue);
  });

  test('Latin letters match only from the start of a word', () {
    expect(languageMatches('ger', ['Deutsch', 'German']), isTrue);
    expect(languageMatches('man', ['Deutsch', 'German']), isFalse);
    expect(languageMatches('braz', ['Portuguese (Brazil)']), isTrue);
  });

  test('scripts without spaces match anywhere, signs are only text', () {
    expect(languageMatches('中文', ['简体中文']), isTrue);
    expect(languageMatches('(', ['Deutsch']), isFalse);
    expect(languageMatches('.*', ['Deutsch']), isFalse);
    expect(languageMatches('  ', ['Deutsch']), isTrue);
  });
}
