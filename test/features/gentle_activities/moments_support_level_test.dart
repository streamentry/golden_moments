import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = GentlePreferencesStore();

const _rows = [
  '1 · 4 pictures, face up',
  '2 · 6 pictures, face up',
  '3 · 4 pictures, face down',
  '4 · 6 pictures, face down',
  '5 · 8 pictures',
  '6 · 12 pictures',
];

Future<void> _pump(
  WidgetTester tester, {
  bool? tablet,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => pumpCarer(
  tester,
  MomentsSupportLevelPage(tabletOverride: tablet),
  size: size,
  textScale: textScale,
  locale: locale,
);

SemanticsNode _node(WidgetTester tester, String label) => tester.getSemantics(
  find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}')),
);

bool _selected(WidgetTester tester, String label) =>
    _node(tester, label).flagsCollection.isSelected == Tristate.isTrue;

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the six levels map to the existing comfort choices', () {
    final mapped = [
      for (final l in SupportLevel.all) (l.number, l.pairs, l.keepVisible),
    ];
    expect(mapped, [
      (1, 2, true),
      (2, 3, true),
      (3, 2, false),
      (4, 3, false),
      (5, 4, null),
      (6, 6, null),
    ]);
    // Every pair count is one the game already offers.
    for (final level in SupportLevel.all) {
      expect(GentlePreferences.pairChoices, contains(level.pairs));
    }
  });

  test('saved choices select the matching level', () {
    int levelOf(int pairs, {required bool up}) =>
        SupportLevel.of(GentlePreferences(pairs: pairs, keepVisible: up))
            .number;
    expect(levelOf(2, up: true), 1);
    expect(levelOf(3, up: true), 2);
    expect(levelOf(2, up: false), 3);
    expect(levelOf(3, up: false), 4);
    expect(levelOf(4, up: true), 5);
    expect(levelOf(4, up: false), 5);
    expect(levelOf(6, up: false), 6);
  });

  test('levels 5 and 6 keep the saved face-up choice', () {
    const down = GentlePreferences(keepVisible: false);
    final next = SupportLevel.all[5].applyTo(down);
    expect(next.pairs, 6);
    expect(next.keepVisible, isFalse);
  });

  testWidgets('shows the title, the line and all six rows', (tester) async {
    await _pump(tester, tablet: false);
    expect(find.text('Support level'), findsOneWidget);
    expect(
      find.text('Start easy. You can change it any time; nothing is lost.'),
      findsOneWidget,
    );
    expect(find.text('Carer area'), findsOneWidget);
    for (final row in _rows) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
  });

  testWidgets('picking a row saves it and moves the tick', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, tablet: false);
    expect(_selected(tester, _rows[0]), isTrue);

    await tester.tap(find.text(_rows[3]));
    await tester.pumpAndSettle();
    expect(_selected(tester, _rows[3]), isTrue);
    expect(_selected(tester, _rows[0]), isFalse);
    final saved = await _store.load();
    expect((saved.pairs, saved.keepVisible), (3, false));
    handle.dispose();
  });

  testWidgets('picking a level changes nothing else', (tester) async {
    await _store.save(const GentlePreferences(highContrast: true));
    await _pump(tester, tablet: false);
    await tester.tap(find.text(_rows[1]));
    await tester.pumpAndSettle();
    final saved = await _store.load();
    expect(saved.highContrast, isTrue);
    expect(saved.pairs, 3);
  });

  testWidgets('on a phone levels 5 and 6 are greyed with Only on iPad', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(find.text('Only on iPad'), findsNWidgets(2));
    expect(_node(tester, _rows[4]).flagsCollection.isEnabled, Tristate.isFalse);
    // Tapping one does not save it.
    await tester.tap(find.text(_rows[4]));
    await tester.pumpAndSettle();
    expect((await _store.load()).pairs, 2);
    handle.dispose();
  });

  testWidgets('on an iPad levels 5 and 6 can be chosen', (tester) async {
    await _pump(tester, size: const Size(820, 1180));
    expect(find.text('Only on iPad'), findsNothing);
    await tester.tap(find.text(_rows[5]));
    await tester.pumpAndSettle();
    expect((await _store.load()).pairs, 6);
  });

  testWidgets('a phone with 6 pairs saved shows level 6 and keeps it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _store.save(const GentlePreferences(pairs: 6, keepVisible: false));
    await _pump(tester);
    expect(_selected(tester, _rows[5]), isTrue);
    // Level 5 stays greyed; the chosen level is not.
    expect(find.text('Only on iPad'), findsOneWidget);
    await tester.tap(find.text(_rows[5]));
    await tester.pumpAndSettle();
    final saved = await _store.load();
    expect((saved.pairs, saved.keepVisible), (6, false));
    handle.dispose();
  });

  testWidgets('Vietnamese copy is used', (tester) async {
    await _pump(tester, tablet: false, locale: const Locale('vi'));
    expect(find.text('Mức hỗ trợ'), findsOneWidget);
    expect(find.text('1 · 4 hình, để ngửa'), findsOneWidget);
    expect(find.text('3 · 4 hình, úp xuống'), findsOneWidget);
    expect(find.text('Chỉ có trên iPad'), findsNWidgets(2));
  });

  testWidgets('no capitals anywhere', (tester) async {
    await _pump(tester, tablet: false);
    expectNoAllCapsText(tester);
  });

  for (final size in carerSizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
        tester,
      ) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text(_rows[5]), findsOneWidget);
      });
    }
  }
}
