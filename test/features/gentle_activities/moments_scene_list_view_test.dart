import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'coming_soon_scene.dart';

final _chosen = <String>[];

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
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

  testWidgets('two to a row on a phone, three on an iPad', (tester) async {
    await _pump(tester);
    expect(_left(tester, 'garden-mountain'), _left(tester, 'garden-rooftop'));
    await _pump(tester, size: const Size(834, 1194));
    expect(_left(tester, 'garden-allotment'), _left(tester, 'garden-rooftop'));
    expect(
      _left(tester, 'garden-mountain'),
      greaterThan(_left(tester, 'garden-cottage')),
    );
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
}
