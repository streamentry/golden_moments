import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import 'moments_carer_harness.dart';

void main() {
  setUpAll(loadMomentsFonts);

  Widget page({String? backLabel}) => MomentsCarerScaffold(
    title: 'Reminders',
    back: true,
    backLabel: backLabel,
    intro: 'A gentle notification on this phone.',
    children: const [
      MomentsCarerGroup(
        label: 'When',
        rows: [MomentsCarerRow(title: 'Time')],
      ),
      MomentsCarerNote('A footnote.'),
    ],
  );

  testWidgets('the back link names the carer area by default, with a '
      'chevron', (tester) async {
    await pumpCarer(tester, page());
    expect(find.text('Carer area'), findsOneWidget);
    final icon = tester.widget<MomentsIcon>(
      find.descendant(
        of: find.byType(MomentsCarerTextButton),
        matching: find.byType(MomentsIcon),
      ),
    );
    expect(icon.icon, GmMIcon.chevronLeft);
  });

  testWidgets('the back link names the page it returns to', (tester) async {
    await pumpCarer(tester, page(backLabel: 'Settings'));
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Carer area'), findsNothing);
  });

  testWidgets('Display returns to the page titled with it', (tester) async {
    await pumpCarer(tester, const MomentsDisplayPage());
    // The parent page's own title, not "Settings" (QA 2026-12-14).
    expect(find.text('Language · Display · Privacy'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('the top link is 19 bold, not the 22 of a main button', (
    tester,
  ) async {
    await pumpCarer(tester, page());
    final style = tester.widget<Text>(find.text('Carer area')).style!;
    expect(style.fontSize, 19);
    expect(style.fontWeight, FontWeight.w700);
  });

  testWidgets('a carer page is 16 from the screen sides and its top row '
      'sits in a 60 bar', (tester) async {
    await pumpCarer(tester, page());
    final card = tester.getRect(find.byType(MomentsCarerRow));
    expect(card.left, gmMBoxInset);
    expect(card.right, 390 - gmMBoxInset);
    // The group heading is flush with the card, as in the hi-fi.
    expect(tester.getRect(find.text('When')).left, gmMBoxInset);
    // A 60 bar right under the status bar with the link centred in it, the
    // title 8 below, as in the hi-fi.
    final back = tester.getRect(find.byType(MomentsCarerTextButton));
    expect(back.center.dy, gmMCarerNavHeight / 2);
    expect(
      tester.getRect(find.text('Reminders')).top,
      gmMCarerNavHeight + gmMStackTight,
    );
  });

  testWidgets('the intro and the footnote are 17 regular grey', (tester) async {
    await pumpCarer(tester, page());
    final scheme = Theme.of(tester.element(find.byType(MomentsCarerGroup)))
        .colorScheme;
    for (final text in [
      'A gentle notification on this phone.',
      'A footnote.',
    ]) {
      final style = tester.widget<Text>(find.text(text)).style!;
      expect(style.fontSize, 17, reason: text);
      expect(style.fontWeight, FontWeight.w400, reason: text);
      expect(style.fontVariations, const [FontVariation.weight(400)]);
      expect(style.color, scheme.onSurfaceVariant, reason: text);
    }
  });

  testWidgets('a group note sits 8 under its card', (tester) async {
    await pumpCarer(
      tester,
      const MomentsCarerScaffold(
        title: 'Reminders',
        children: [
          MomentsCarerGroup(
            rows: [MomentsCarerRow(title: 'Time')],
            notes: [MomentsCarerNote('Under the card.')],
          ),
        ],
      ),
    );
    final card = tester.getRect(find.byType(MomentsCarerCard));
    final note = tester.getRect(find.text('Under the card.'));
    expect(note.top - card.bottom, moreOrLessEquals(gmMStackTight, epsilon: 6));
  });

  test('carer switches: green on, border grey off, white knob', () {
    final theme = gmBuildMomentsTheme(
      highContrast: false,
      area: GmMomentsArea.carer,
    ).switchTheme;
    expect(theme.trackColor!.resolve({WidgetState.selected}), gmMCarerAction);
    expect(theme.trackColor!.resolve({}), gmMCarerBorder);
    expect(theme.thumbColor!.resolve({}), gmMCarerSurface);
    expect(theme.thumbColor!.resolve({WidgetState.selected}), gmMCarerSurface);
  });

  testWidgets('in the iPad pane the page keeps the 60 bar, Back hidden, so '
      'its title lines up with the list', (tester) async {
    await pumpCarer(tester, MomentsCarerPaneScope(child: page()));
    expect(find.byType(MomentsCarerTextButton), findsNothing);
    expect(
      tester.getRect(find.text('Reminders')).top,
      gmMCarerNavHeight + gmMStackTight,
    );
  });
}
