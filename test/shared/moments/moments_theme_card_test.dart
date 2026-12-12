import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

var _taps = 0;

Future<void> _pump(
  WidgetTester tester, {
  String label = 'At the seaside',
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              child: MomentsThemeCard(
                label: label,
                image: const AssetImage('assets/images/moments/scene_home.jpg'),
                onTap: () => _taps++,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(() => _taps = 0);

  testWidgets('shows its name and calls onTap', (tester) async {
    await _pump(tester);
    expect(find.text('At the seaside'), findsOneWidget);
    await tester.tap(find.text('At the seaside'));
    expect(_taps, 1);
  });

  testWidgets('is a button named by its label, the picture is silent', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final node = tester.getSemantics(find.bySemanticsLabel('At the seaside'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.label, 'At the seaside');
    handle.dispose();
  });

  testWidgets('is at least 120 square and wraps a long name at 200%', (
    tester,
  ) async {
    await _pump(
      tester,
      label: 'A rather long theme name that must wrap',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byType(MomentsThemeCard));
    expect(size.width, greaterThanOrEqualTo(gmMTileMin));
    expect(size.height, greaterThanOrEqualTo(gmMTileMin));
  });
}
