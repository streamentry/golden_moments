import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The status bar style the screen asks for.
SystemUiOverlayStyle _style(WidgetTester tester) => tester
    .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    )
    .value;

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  GmMomentsArea area = GmMomentsArea.player,
  bool highContrast = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: gmBuildMomentsTheme(highContrast: highContrast, area: area),
      home: home,
    ),
  );
}

void main() {
  for (final highContrast in [false, true]) {
    final label = highContrast ? ' (higher contrast)' : '';

    test('light text on the player green, dark on the carer cream$label', () {
      final player = gmBuildMomentsTheme(
        highContrast: highContrast,
        area: GmMomentsArea.player,
      );
      final carer = gmBuildMomentsTheme(
        highContrast: highContrast,
        area: GmMomentsArea.carer,
      );
      for (final green in [
        player.colorScheme.surface,
        player.colorScheme.surfaceContainerLowest,
      ]) {
        expect(MomentsStatusBar.styleOver(green), SystemUiOverlayStyle.light);
      }
      expect(
        MomentsStatusBar.styleOver(carer.scaffoldBackgroundColor),
        SystemUiOverlayStyle.dark,
      );
    });

    testWidgets('a carer page and the first run ask for dark text$label', (
      tester,
    ) async {
      await _pump(
        tester,
        const MomentsCarerScaffold(
          title: 'Who will play with you?',
          children: [],
        ),
        area: GmMomentsArea.carer,
        highContrast: highContrast,
      );
      expect(_style(tester), SystemUiOverlayStyle.dark);
    });

    testWidgets('a scene picture asks for light text$label', (tester) async {
      await _pump(
        tester,
        const MomentsSceneLayout(scene: momentsHomeScene, children: []),
        highContrast: highContrast,
      );
      expect(_style(tester), SystemUiOverlayStyle.light);
    });
  }
}
