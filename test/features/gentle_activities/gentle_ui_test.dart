import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/home_menu.dart';

Widget _app({double textScale = 1, Widget? home}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: gmBuildTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home ?? const GentleGamePage(pictures: ActivityPicture.samples),
);

final Finder _tiles = find.bySemanticsLabel(RegExp(r', tile \d+$'));

Future<void> _size(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home to board: starter works with no plugin or network', (
    tester,
  ) async {
    await tester.pumpWidget(_app(home: const GentleHomePage()));
    await tester.tap(find.text('Start a gentle game'));
    await tester.pumpAndSettle();
    expect(find.text('Gentle photo match'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in {
    'small phone': (const Size(320, 568), 1.0),
    'phone at 200% text': (const Size(390, 844), 2.0),
    'small phone at 200% text': (const Size(320, 568), 2.0),
    'landscape phone': (const Size(844, 390), 1.0),
  }.entries) {
    testWidgets('fresh install on ${scenario.key}: one Start, one tap to play '
        '(GM-001)', (tester) async {
      final (size, textScale) = scenario.value;
      await _size(tester, size);
      await tester.pumpWidget(
        _app(home: const GentleHomePage(), textScale: textScale),
      );
      await tester.pumpAndSettle();

      // One dominant action, visible without scrolling or setup questions.
      expect(find.byType(FilledButton), findsOneWidget);
      final start = find.widgetWithText(FilledButton, 'Start a gentle game');
      expect(start.hitTestable(), findsOneWidget);
      expect(tester.getRect(start).bottom, lessThanOrEqualTo(size.height));
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);

      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(_tiles, findsNWidgets(4));
      expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Done for now'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an existing comfort choice is kept, never reset (GM-001)', (
    tester,
  ) async {
    final saved = jsonEncode(
      const GentlePreferences(pairs: 3, keepVisible: false).toJson(),
    );
    SharedPreferences.setMockInitialValues({
      GentlePreferences.storageKey: saved,
    });
    await _size(tester, const Size(480, 1400));
    await tester.pumpWidget(_app(home: const GentleHomePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a gentle game'));
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(6));
    expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsNWidgets(6));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(GentlePreferences.storageKey), saved);
  });

  testWidgets('comfort settings set from Home carry into the game (GM-037)', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(home: const GentleHomePage()));
    await tester.pumpAndSettle();
    // The helper prepares the experience before anyone plays.
    await tapHomeMenuItem(tester, 'Comfort settings');
    await tester.pumpAndSettle();
    await tester.tap(find.text('8 tiles'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start a gentle game'));
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(8));
    expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsWidgets);
    // The participant sees only the board and the exit.
    expect(find.text('8 tiles'), findsNothing);
    expect(find.text('Done for now'), findsOneWidget);

    // Reset from Home returns to the starting choices without confusion.
    await tester.tap(find.text('Done for now'));
    await tester.pumpAndSettle();
    await tapHomeMenuItem(tester, 'Comfort settings');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset comfort settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a gentle game'));
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(4));
  });

  testWidgets('rotating mid-turn keeps the board and the choice (GM-016)', (
    tester,
  ) async {
    await _size(tester, const Size(390, 844));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    List<String> labels() => [
      for (final e in _tiles.evaluate())
        tester.getSemantics(find.byWidget(e.widget)).label,
    ];
    final before = labels();
    await tester.tap(_tiles.first);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(_tiles.first).value, 'Selected');

    // Landscape, then back: same pictures in the same places, still chosen.
    await tester.binding.setSurfaceSize(const Size(844, 390));
    await tester.pumpAndSettle();
    expect(labels(), before);
    expect(tester.getSemantics(_tiles.first).value, 'Selected');
    expect(find.text('Done for now').hitTestable(), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(labels(), before);
    expect(tester.getSemantics(_tiles.first).value, 'Selected');
    expect(tester.takeException(), isNull);
  });

  group('a face-down board first shows its pictures (Moments)', () {
    Future<void> faceDown(WidgetTester tester, {int pairs = 2}) async {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(
          GentlePreferences(pairs: pairs, keepVisible: false).toJson(),
        ),
      });
      await _size(tester, const Size(480, 1400));
      await tester.pumpWidget(
        _app(
          home: const GentleGamePage(
            pictures: ActivityPicture.samples,
            preview: Duration(milliseconds: 2000),
          ),
        ),
      );
      // Saved preferences load, then the board opens face up.
      await tester.pump();
      await tester.pump();
    }

    Finder hidden() => find.bySemanticsLabel(RegExp('Hidden picture'));

    testWidgets('face up for 2 s, then face down on its own', (tester) async {
      await faceDown(tester);
      expect(hidden(), findsNothing);
      final before = tester.getRect(_tiles.first);
      await tester.pump(const Duration(milliseconds: 1900));
      expect(hidden(), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(hidden(), findsNWidgets(4));
      // The title changes; the board does not move.
      expect(tester.getRect(_tiles.first), before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('six tiles look for the same 2 s', (tester) async {
      await faceDown(tester, pairs: 3);
      await tester.pump(const Duration(milliseconds: 1900));
      expect(hidden(), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(hidden(), findsNWidgets(6));
    });

    testWidgets('a tap during the look picks nothing', (tester) async {
      await faceDown(tester);
      await tester.tap(_tiles.first, warnIfMissed: false);
      await tester.pump();
      expect(tester.getSemantics(_tiles.first).value, isNot('Selected'));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await tester.tap(_tiles.first);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(_tiles.first).value, 'Selected');
    });

    testWidgets('leaving during the look is safe', (tester) async {
      await faceDown(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the classic board starts face down', (tester) async {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(
          const GentlePreferences(keepVisible: false).toJson(),
        ),
      });
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(hidden(), findsNWidgets(4));
    });
  });

  group('a mismatched pair', () {
    String? value(WidgetTester tester, int i) =>
        tester.getSemantics(_tiles.at(i)).value;

    // The board is shuffled, so find a tile that does not match the first
    // ("Rose, tile 1" and "Tea, tile 2" differ) and one that is neither.
    String name(WidgetTester tester, int i) =>
        tester.getSemantics(_tiles.at(i)).label.split(',').first;
    int other(WidgetTester tester) => List.generate(
      4,
      (i) => i,
    ).firstWhere((i) => i > 0 && name(tester, i) != name(tester, 0));
    int third(WidgetTester tester) {
      final j = other(tester);
      return List.generate(4, (i) => i).firstWhere((i) => i != 0 && i != j);
    }

    testWidgets('turns back on its own after the pause (Moments)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          home: const GentleGamePage(
            pictures: ActivityPicture.samples,
            mismatchPause: Duration(seconds: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final j = other(tester);
      await tester.tap(_tiles.at(0));
      await tester.pump();
      await tester.tap(_tiles.at(j));
      await tester.pump();
      expect(value(tester, 0), 'Selected');
      expect(value(tester, j), 'Selected');
      await tester.pump(const Duration(milliseconds: 900));
      expect(value(tester, j), 'Selected');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(value(tester, 0), isNot('Selected'));
      expect(value(tester, j), isNot('Selected'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap during the pause starts the next turn at once and '
        'the old pause does nothing', (tester) async {
      await tester.pumpWidget(
        _app(
          home: const GentleGamePage(
            pictures: ActivityPicture.samples,
            mismatchPause: Duration(seconds: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final j = other(tester);
      final k = third(tester);
      await tester.tap(_tiles.at(0));
      await tester.pump();
      await tester.tap(_tiles.at(j));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(_tiles.at(k));
      await tester.pump();
      expect(value(tester, k), 'Selected');
      expect(value(tester, 0), isNot('Selected'));
      await tester.pump(const Duration(seconds: 2));
      // The one picked tile is not a mismatch, so it stays chosen.
      expect(value(tester, k), 'Selected');
    });

    testWidgets('leaving during the pause is safe', (tester) async {
      await tester.pumpWidget(
        _app(
          home: const GentleGamePage(
            pictures: ActivityPicture.samples,
            mismatchPause: Duration(seconds: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final j = other(tester);
      await tester.tap(_tiles.at(0));
      await tester.pump();
      await tester.tap(_tiles.at(j));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the classic board waits for the next tap', (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      final j = other(tester);
      await tester.tap(_tiles.at(0));
      await tester.pump();
      await tester.tap(_tiles.at(j));
      await tester.pump(const Duration(seconds: 5));
      expect(value(tester, 0), 'Selected');
      expect(value(tester, j), 'Selected');
    });
  });

  testWidgets('board first: four large tiles and a visible exit, no settings', (
    tester,
  ) async {
    await _size(tester, const Size(360, 640));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(4));
    for (final tile in _tiles.evaluate()) {
      final size = tester.getSize(find.byWidget(tile.widget));
      expect(size.shortestSide, greaterThanOrEqualTo(gmTileMin));
    }
    expect(find.text('Done for now'), findsOneWidget);
    expect(find.text('Start again'), findsOneWidget);
    // Settings are on request, not part of the first view.
    expect(find.text('4 tiles'), findsNothing);
    expect(find.text('Keep pictures visible'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Done for now leaves without any confirmation', (tester) async {
    await tester.pumpWidget(_app(home: const GentleHomePage()));
    await tester.tap(find.text('Start a gentle game'));
    await tester.pumpAndSettle();
    await tester.tap(_tiles.first);
    await tester.pump();
    await tester.tap(find.text('Done for now'));
    await tester.pumpAndSettle();
    expect(find.text('Gentle photo match'), findsNothing);
    expect(find.text('Start a gentle game'), findsOneWidget);
  });

  testWidgets(
    'Start again asks first once there is progress; cancel keeps it',
    (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      // Without progress, starting again needs no question.
      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      expect(find.text('Start again?'), findsNothing);

      await tester.tap(_tiles.first);
      await tester.pump();
      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      expect(find.text('Start again?'), findsOneWidget);
      await tester.tap(find.text('Keep this board'));
      await tester.pumpAndSettle();
      expect(find.text('Start again?'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Selected')), findsNothing);
      final selected = tester.getSemantics(_tiles.first);
      expect(selected.value, 'Selected');

      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Start again'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(_tiles.first).value, isNot('Selected'));
    },
  );

  testWidgets('help opens on request and play carries on afterwards', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(_tiles.first);
    await tester.pump();
    await tester.tap(find.byTooltip('How this works'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no wrong answer'), findsOneWidget);
    await tester.tap(find.text('Back to the pictures'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(_tiles.first).value, 'Selected');
  });

  testWidgets(
    'settings: choose 8 tiles and hidden pictures, restart keeps them',
    (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Comfort settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('8 tiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to the pictures'));
      await tester.pumpAndSettle();
      expect(_tiles, findsNWidgets(8));
      expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsWidgets);

      // A fresh page, as after relaunching the app, remembers the choices.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(_tiles, findsNWidgets(8));
      expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsWidgets);

      // Reset needs a yes and touches comfort choices only. The row sits under
      // the board on a short screen, so bring it into view first.
      await tester.ensureVisible(find.byTooltip('Comfort settings'));
      await tester.tap(find.byTooltip('Comfort settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset comfort settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep my settings'));
      await tester.pumpAndSettle();
      expect(_tiles, findsNWidgets(8));
      await tester.tap(find.text('Reset comfort settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to the pictures'));
      await tester.pumpAndSettle();
      expect(_tiles, findsNWidgets(4));
      expect(find.bySemanticsLabel(RegExp('Hidden picture')), findsNothing);
    },
  );

  testWidgets('two quick choices in the comfort sheet both count', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Comfort settings'));
    await tester.pumpAndSettle();
    // No frame between the two taps: the second must build on the first.
    await tester.tap(find.text('6 tiles'));
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    final saved = await const GentlePreferencesStore().load();
    expect(saved.pairs, 3);
    expect(saved.keepVisible, isFalse);
    await tester.tap(find.text('Back to the pictures'));
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(6));
  });

  testWidgets('changing tile count mid-board asks first and can be declined', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(_tiles.first);
    await tester.pump();
    await tester.tap(find.byTooltip('Comfort settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6 tiles'));
    await tester.pumpAndSettle();
    expect(find.text('Change the number of tiles?'), findsOneWidget);
    await tester.tap(find.text('Keep this board'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to the pictures'));
    await tester.pumpAndSettle();
    expect(_tiles, findsNWidgets(4));
    expect(tester.getSemantics(_tiles.first).value, 'Selected');
  });

  for (final scenario in {
    'phone with 200% text': (const Size(390, 844), 2.0),
    'small phone with 200% text': (const Size(320, 568), 2.0),
    'landscape phone': (const Size(844, 390), 1.0),
    'iPad portrait': (const Size(820, 1180), 1.0),
  }.entries) {
    testWidgets('layout holds on ${scenario.key}', (tester) async {
      await _size(tester, scenario.value.$1);
      await tester.pumpWidget(_app(textScale: scenario.value.$2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_tiles, findsNWidgets(4));
      for (final tile in _tiles.evaluate()) {
        expect(
          tester.getSize(find.byWidget(tile.widget)).shortestSide,
          greaterThanOrEqualTo(gmTileMin),
        );
      }
      // The exit is always on screen, even when the board scrolls.
      final done = tester.getRect(find.text('Done for now'));
      expect(done.bottom, lessThanOrEqualTo(scenario.value.$1.height));
      expect(done.top, greaterThanOrEqualTo(0));
    });
  }

  testWidgets('finishing offers Play again and Done together', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    // Match by trying tiles pairwise until the board is complete.
    for (var a = 0; a < 4 && find.text('Play again').evaluate().isEmpty; a++) {
      for (
        var b = a + 1;
        b < 4 && find.text('Play again').evaluate().isEmpty;
        b++
      ) {
        await tester.tap(_tiles.at(a));
        await tester.pump();
        await tester.tap(_tiles.at(b));
        await tester.pump();
      }
    }
    expect(find.text('Play again'), findsOneWidget);
    expect(find.text('Done for now'), findsOneWidget);
    expect(find.text('Start again'), findsNothing);
  });
}
