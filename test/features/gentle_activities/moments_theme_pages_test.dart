import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_picker_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MomentsThemePickerPage(
                    activity: MomentsThemeActivity.lookTogether,
                  ),
                ),
              ),
              child: const Text('Home'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Home'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('picker opens Look together for the chosen theme, in the '
      'player theme', (tester) async {
    await _pump(tester);
    expect(find.text('Choose a theme'), findsOneWidget);
    await tester.tap(find.text('Kitchen'));
    await tester.pumpAndSettle();
    expect(find.text('Kitchen · 1 of 12'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Kitchen · 1 of 12')));
    expect(
      theme.colorScheme.surface,
      gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ).colorScheme.surface,
    );
  });

  testWidgets('Back goes to the picker and Back again to Home', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MomentsRoundIconButton));
    await tester.pumpAndSettle();
    expect(find.text('Choose a theme'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Choose another theme returns to the picker; Go to home '
      'returns to the first screen', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 9; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('That’s all the music pictures.'), findsOneWidget);
    await tester.tap(find.text('Choose another theme'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a theme'), findsOneWidget);

    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 9; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    await tester.tap(find.text('Go home'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Choose a theme'), findsNothing);
  });
}
