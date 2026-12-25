import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import 'coming_soon_scene.dart';
import 'moments_carer_harness.dart';

final _chosen = <String>[];

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale? locale,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: MomentsSceneListView(
        activity: MomentsThemeActivity.picturePairs,
        onBack: () {},
        onChoose: (scene) => _chosen.add(scene.id),
        scenesOf: scenesWithComingSoon('kitchen-cabin'),
      ),
    ),
  );
  await tester.pump();
}

double _left(WidgetTester tester, String id) =>
    tester.getTopLeft(find.byKey(ValueKey('scene-$id'))).dx;

void main() {
  setUpAll(loadMomentsFonts);
  setUp(_chosen.clear);

  testWidgets('every scene of every theme is in the list', (tester) async {
    await _pump(tester);
    for (final scene in momentsScenes) {
      expect(
        find.byKey(ValueKey('scene-${scene.id}'), skipOffstage: false),
        findsOneWidget,
        reason: scene.id,
      );
    }
    // All 48 are painted, so only the stand-in says so.
    expect(momentsScenes.where((s) => !s.ready), isEmpty);
    expect(find.text('Coming soon', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a ready scene is chosen by a tap', (tester) async {
    await _pump(tester);
    await tester.ensureVisible(find.text('Rooftop garden'));
    await tester.tap(find.text('Rooftop garden'));
    expect(_chosen, ['garden-rooftop']);
  });

  testWidgets('a coming-soon card says so to a screen reader and is not '
      'enabled', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final card = find.byKey(
      const ValueKey('scene-kitchen-cabin'),
      skipOffstage: false,
    );
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: card,
        matching: find.bySemanticsLabel('Cabin kitchen, coming soon'),
      ),
      findsOneWidget,
    );
    final node = tester.getSemantics(
      find.descendant(
        of: card,
        matching: find.bySemanticsLabel('Cabin kitchen, coming soon'),
      ),
    );
    expect(node.flagsCollection.isEnabled, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('two to a row on a phone, three on an iPad; free scenes '
      'first, then the ad ones', (tester) async {
    await _pump(tester);
    expect(_left(tester, 'garden-allotment'), _left(tester, 'garden-rooftop'));
    await _pump(tester, size: const Size(834, 1194));
    expect(_left(tester, 'garden-orchard'), _left(tester, 'garden-rooftop'));
    expect(
      _left(tester, 'garden-allotment'),
      greaterThan(_left(tester, 'garden-cottage')),
    );
  });

  testWidgets('scenes with sound and movement follow as wide foil cards, '
      'with no lock, price or full set word', (tester) async {
    await _pump(tester);
    final pond = find.byKey(const ValueKey('scene-garden-pond'));
    expect(
      find.descendant(of: pond, matching: find.byType(MomentsThemeCard)),
      findsNothing,
    );
    expect(tester.widget(pond), isA<MomentsFoilSceneCard>());
    // Full width on a phone, under the four plain cards.
    final pondRect = tester.getRect(pond);
    final orchard = tester.getRect(
      find.byKey(const ValueKey('scene-garden-orchard')),
    );
    expect(pondRect.top, greaterThan(orchard.bottom));
    expect(pondRect.width, greaterThan(orchard.width * 2));
    expect(find.text('Ripples and a dragonfly'), findsWidgets);
    expect(find.textContaining('full set', findRichText: true), findsNothing);
    expect(find.textContaining('Preview'), findsNothing);
    expect(
      find.bySemanticsLabel('Lawn and pond, Ripples and a dragonfly'),
      findsOneWidget,
    );
    // Two to a row on an iPad.
    await _pump(tester, size: const Size(834, 1194));
    expect(
      tester.getRect(find.byKey(const ValueKey('scene-garden-mountain'))).top,
      tester.getRect(find.byKey(const ValueKey('scene-garden-pond'))).top,
    );
  });

  testWidgets('a foil card opens its scene', (tester) async {
    await _pump(tester);
    final pond = find.byKey(const ValueKey('scene-garden-pond'));
    await tester.ensureVisible(pond);
    await tester.pumpAndSettle();
    await tester.tap(pond);
    await tester.pump();
    expect(_chosen, contains('garden-pond'));
  });

  testWidgets('at large text the shade stands behind every word of a foil '
      'card', (tester) async {
    final shade = find.byKey(const ValueKey('foil-words-shade'));
    await _pump(tester);
    expect(shade, findsNothing);
    await _pump(tester, textScale: 2);
    final behind = find.descendant(
      of: find.byKey(const ValueKey('scene-garden-pond')),
      matching: shade,
    );
    final title = find.descendant(
      of: behind,
      matching: find.text('Lawn and pond'),
    );
    expect(tester.getRect(behind).top, lessThan(tester.getRect(title).top));
  });

  testWidgets('cards keep tap targets and lay out at 200% text', (
    tester,
  ) async {
    await _pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    final size = tester.getSize(
      find.byKey(const ValueKey('scene-garden-rooftop')),
    );
    expect(size.width, greaterThanOrEqualTo(gmMTileMin));
    expect(size.height, greaterThanOrEqualTo(gmMTileMin));
  });

  testWidgets('on an iPad on its side a drag in the margins scrolls too', (
    tester,
  ) async {
    await _pump(tester, size: const Size(1180, 820));
    final list = find.byType(Scrollable).first;
    final position = tester.state<ScrollableState>(list).position;
    final column = tester.getRect(find.text('Painted scenes'));
    // Well outside the centred column, in the green margin.
    final margin = Offset(column.left / 2, 500);
    expect(margin.dx, lessThan(column.left - gmMSheetInset));
    await tester.dragFrom(margin, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(100));
    // The column keeps its width.
    final card = tester.getRect(find.byType(MomentsThemeCard).first);
    expect(card.left, greaterThanOrEqualTo((1180 - gmMSheetMaxWidth) / 2));
  });

  for (final (language, size, scale) in [
    ('af', const Size(375, 667), 1.0),
    ('de', const Size(402, 874), 2.0),
    ('fi', const Size(834, 1210), 1.0),
    ('zu', const Size(375, 667), 1.0),
  ]) {
    testWidgets('no picture name breaks inside a word: $language at $size, '
        '${scale}x', (tester) async {
      await _pump(
        tester,
        size: size,
        textScale: scale,
        locale: Locale(language),
      );
      final l10n = lookupAppLocalizations(Locale(language));
      for (final scene in momentsThemes.expand(
        scenesWithComingSoon('kitchen-cabin'),
      )) {
        final names = find.text(scene.name(l10n), skipOffstage: false);
        expect(names, findsWidgets, reason: scene.id);
        for (final element in names.evaluate()) {
          final text = find.descendant(
            of: find.byElementPredicate((e) => e == element),
            matching: find.byType(RichText, skipOffstage: false),
            skipOffstage: false,
          );
          final paragraph = tester.renderObject<RenderParagraph>(text);
          expect(
            paragraph.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.size.width + 0.5),
            reason: scene.name(l10n),
          );
          expect(
            paragraph.textScaler.scale(paragraph.text.style!.fontSize!),
            greaterThanOrEqualTo(gmMTextFloor - 0.01),
          );
        }
      }
    });
  }

  testWidgets('Japanese names keep two cards in a row and their size', (
    tester,
  ) async {
    await _pump(tester, locale: const Locale('ja'));
    final l10n = lookupAppLocalizations(const Locale('ja'));
    expect(
      tester.getSize(find.byKey(const ValueKey('scene-garden-cottage'))).width,
      lessThan(390 / 2),
    );
    final name = tester.widget<Text>(
      find.text(l10n.momentsSceneGardenCottage, skipOffstage: false).first,
    );
    expect(name.textScaler!.scale(1), 1);
  });
}
