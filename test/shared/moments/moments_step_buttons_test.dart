import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/gentle_activities/moments_carer_harness.dart';

void main() {
  setUpAll(loadMomentsFonts);

  Future<void> pump(
    WidgetTester tester, {
    String previous = 'Previous',
    String next = 'Next',
    String? otherNext,
    double width = 390,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: Padding(
          padding: const EdgeInsets.all(gmMSheetInset),
          child: Column(
            children: [
              MomentsStepButtons(
                previousLabel: previous,
                nextLabel: next,
                otherNextLabel: otherNext,
                onPrevious: () {},
                onNext: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Finder round() => find.byType(MomentsRoundIconButton);
  Finder main() => find.byType(MomentsPrimaryButton);

  testWidgets('Previous is round with only its arrow, Next has the rest', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.text('Previous'), findsNothing);
    expect(find.bySemanticsLabel('Previous'), findsOneWidget);
    expect(tester.getSize(round()), const Size.square(gmTargetHero));
    expect(
      tester.getSize(main()).width,
      390 - 2 * gmMSheetInset - gmTargetHero - gmMBoxInset,
    );
    handle.dispose();
  });

  testWidgets('a long word stays beside it, never under it', (tester) async {
    await pump(tester, next: 'Nächstes Bild ansehen', width: 320);
    final next = tester.getRect(main());
    expect(next.left, greaterThan(tester.getRect(round()).right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the row keeps the height of the longer of its two words', (
    tester,
  ) async {
    const long = 'Weiter zum nächsten Bild ansehen';
    await pump(tester, next: long, otherNext: 'Next');
    final height = tester.getSize(main()).height;
    expect(height, greaterThan(gmTargetHero + gmMLedge));
    await pump(tester, otherNext: long);
    expect(tester.getSize(main()).height, height);
  });
}
