import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/l10n/gen/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = GentlePreferencesStore();
const _phone = Size(390, 844);
const _tablet = Size(820, 1180);

Future<void> _pump(
  WidgetTester tester, {
  Size size = _phone,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => pumpCarer(
  tester,
  const MomentsSupportLevelPage(),
  size: size,
  textScale: textScale,
  locale: locale,
);

SemanticsNode _node(WidgetTester tester, String label) => tester.getSemantics(
  find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}(\$|,)')),
);

bool _selected(WidgetTester tester, String label) =>
    _node(tester, label).flagsCollection.isSelected == Tristate.isTrue;

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('how many pairs a board has', () {
    test('a phone offers up to 16 pictures, an iPad up to 24', () {
      expect(momentsPairChoices(tablet: false), [2, 3, 4, 6, 8]);
      expect(momentsPairChoices(tablet: true), [2, 3, 4, 6, 8, 12]);
      for (final pairs in momentsPairChoices(tablet: true)) {
        expect(GentlePreferences.savedPairCounts, contains(pairs));
      }
    });

    test('every offered count is played as chosen', () {
      for (final tablet in [true, false]) {
        for (final pairs in momentsPairChoices(tablet: tablet)) {
          expect(momentsPairsFor(pairs, tablet: tablet), pairs);
        }
      }
    });

    test('24 pictures from an iPad play as 16 on a phone', () {
      expect(momentsPairsFor(12, tablet: false), 8);
    });

    test('a small set gives only the counts it can fill', () {
      expect(momentsPairsFor(12, tablet: true, available: 9), 8);
      expect(momentsPairsFor(8, tablet: false, available: 6), 6);
      expect(momentsPairsFor(8, tablet: false, available: 5), 4);
      expect(momentsPairsFor(2, tablet: false, available: 1), 0);
    });
  });

  group('settings saved by an earlier version', () {
    Future<GentlePreferences> load(Map<String, Object> json) {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(json),
      });
      return _store.load();
    }

    test('every count either design saved is kept, both ways', () async {
      for (final pairs in [2, 3, 4, 6]) {
        for (final up in [true, false]) {
          final prefs = await load({'v': 1, 'pairs': pairs, 'keepVisible': up});
          expect((prefs.pairs, prefs.keepVisible), (pairs, up));
        }
      }
    });

    test('nothing saved, or a count that never was, is 4 face up', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await _store.load(), const GentlePreferences());
      final odd = await load({'v': 1, 'pairs': 5, 'keepVisible': false});
      expect((odd.pairs, odd.keepVisible), (2, false));
    });

    test('the new counts are saved and read back', () async {
      for (final pairs in [8, 12]) {
        await _store.save(GentlePreferences(pairs: pairs));
        expect((await _store.load()).pairs, pairs);
      }
    });
  });

  test('the value on the carer list names both choices', () {
    final l10n = AppLocalizationsEn();
    expect(
      momentsSupportValue(l10n, const GentlePreferences(), tablet: false),
      '4 · Face up',
    );
    expect(
      momentsSupportValue(
        l10n,
        const GentlePreferences(pairs: 12, keepVisible: false),
        tablet: false,
      ),
      '16 · Face down',
    );
  });

  testWidgets('two choices, 4 face up to begin with', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(find.text('Support level'), findsOneWidget);
    expect(find.text('How the pictures start'), findsOneWidget);
    expect(find.text('How many pictures'), findsOneWidget);
    for (final count in [4, 6, 8, 12, 16]) {
      expect(find.text('$count'), findsOneWidget);
    }
    expect(find.text('24'), findsNothing);
    expect(find.text('Coming soon'), findsNothing);
    expect(_selected(tester, 'Face up'), isTrue);
    expect(_selected(tester, 'Face down'), isFalse);
    expect(_selected(tester, '4'), isTrue);
    expect(find.text('The smallest pictures'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('each choice saves at once and leaves the other alone', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _store.save(const GentlePreferences(highContrast: true));
    await _pump(tester, size: _tablet);
    for (final count in [4, 6, 8, 12, 16, 24]) {
      for (final up in [false, true]) {
        await _tap(tester, '$count');
        await _tap(tester, up ? 'Face up' : 'Face down');
        final saved = await _store.load();
        expect((saved.pairs * 2, saved.keepVisible), (count, up));
        expect(saved.highContrast, isTrue);
        expect(_selected(tester, '$count'), isTrue);
        expect(_selected(tester, up ? 'Face up' : 'Face down'), isTrue);
      }
    }
    handle.dispose();
  });

  testWidgets('24 saved on an iPad ticks 16 on a phone and is kept', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _store.save(const GentlePreferences(pairs: 12));
    await _pump(tester);
    expect(_selected(tester, '16'), isTrue);
    await _tap(tester, 'Face down');
    final saved = await _store.load();
    expect((saved.pairs, saved.keepVisible), (12, false));
    handle.dispose();
  });

  testWidgets('Vietnamese copy is used', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Mức hỗ trợ'), findsOneWidget);
    expect(find.text('Để ngửa'), findsOneWidget);
    expect(find.text('Úp xuống'), findsOneWidget);
    expect(find.text('Số hình'), findsOneWidget);
  });

  testWidgets('no capitals anywhere', (tester) async {
    await _pump(tester);
    expectNoAllCapsText(tester);
  });

  for (final size in carerSizes) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final language in ['en', 'de', 'vi']) {
        testWidgets('no overflow at ${size.width}x${size.height} ×$scale '
            '$language', (tester) async {
          await _pump(
            tester,
            size: size,
            textScale: scale,
            locale: Locale(language),
          );
          expect(tester.takeException(), isNull);
          expect(find.text('16'), findsOneWidget);
        });
      }
    }
  }
}
