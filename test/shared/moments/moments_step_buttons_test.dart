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
                onPrevious: () {},
                onNext: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('side by side with arrows while the words fit', (tester) async {
    await pump(tester);
    expect(
      tester.getCenter(find.text('Previous')).dy,
      closeTo(tester.getCenter(find.text('Next')).dy, 0.5),
    );
    expect(find.byType(MomentsIcon), findsNWidgets(2));
  });

  testWidgets('a longer word drops both arrows first', (tester) async {
    await pump(tester, previous: 'Vorherige11');
    expect(find.byType(MomentsIcon), findsNothing);
    expect(
      tester.getCenter(find.text('Vorherige11')).dy,
      closeTo(tester.getCenter(find.text('Next')).dy, 0.5),
    );
  });

  testWidgets('longer still: one above the other, the main one first', (
    tester,
  ) async {
    await pump(tester, previous: 'Vorheriges Bild ansehen');
    expect(
      tester.getCenter(find.text('Next')).dy,
      lessThan(tester.getCenter(find.text('Vorheriges Bild ansehen')).dy),
    );
    expect(find.byType(MomentsIcon), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
