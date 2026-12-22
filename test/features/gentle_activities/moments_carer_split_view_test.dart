import 'dart:async';
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_area_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_info_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _portrait = Size(820, 1180);
const _landscape = Size(1180, 820);

final _calls = <String>[];
late Directory _photoDir;

/// A page that opens the carer area, so "Done" has a Home to return to.
class _Home extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MomentsCarerAreaPage(
            showReminder: true,
            countPhotos: () async => 3,
            photoDirectory: () async => _photoDir,
            sharer: (_) async {
              _calls.add('share');
              return true;
            },
          ),
        ),
      ),
      child: const Text('home'),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  Size size = _portrait,
  double textScale = 1,
}) async {
  await pumpCarer(
    tester,
    const _Home(),
    size: size,
    textScale: textScale,
    wrap: (app) => ChangeNotifierProvider(
      create: (_) => AppLanguage(initial: const Locale('en')),
      child: app,
    ),
  );
  await tester.tap(find.text('home'));
  await tester.pumpAndSettle();
}

/// Lets a page open or close, then stops: some pages show a spinner while
/// they load, which never settles.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Finder get _currentRow =>
    find.byWidgetPredicate((w) => w is MomentsCarerRow && w.current);

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    _calls.clear();
    SharedPreferences.setMockInitialValues({});
    _photoDir = Directory.systemTemp.createTempSync('gm_split_photos');
    addTearDown(() => _photoDir.deleteSync(recursive: true));
  });

  for (final size in [_portrait, _landscape]) {
    group('at $size', () {
      testWidgets('the list is 360 to 400 wide and the page opens on '
          'Support level', (tester) async {
        await _pump(tester, size: size);
        expect(gmMCarerListWidth, inInclusiveRange(360, 400));
        final list = tester.getRect(find.byType(MomentsCarerCard).first);
        expect(list.right, lessThanOrEqualTo(gmMCarerListWidth));
        // The right pane shows the Support level page.
        expect(find.byType(MomentsSupportLevelPage), findsOneWidget);
        final page = tester.getRect(find.byType(MomentsSupportLevelPage));
        expect(page.left, greaterThanOrEqualTo(gmMCarerListWidth));
        expect(find.text('Support level'), findsNWidgets(2));
        // Done stays at the top end of the list pane.
        final done = tester.getRect(find.text('Done'));
        expect(done.right, lessThanOrEqualTo(gmMCarerListWidth));
        expect(done.top, lessThan(80));
        expect(tester.takeException(), isNull);
      });

      testWidgets('tapping a row shows its page in the pane, no new route', (
        tester,
      ) async {
        await _pump(tester, size: size);
        await tester.tap(find.text('Conversation ideas').first);
        await tester.pumpAndSettle();
        expect(find.byType(MomentsConversationIdeasPage), findsOneWidget);
        expect(find.byType(MomentsSupportLevelPage), findsNothing);
        // The list stays; the pane has no "‹ Carer area" link.
        expect(find.text('Carer area'), findsOneWidget);
        await tester.tap(find.text('Their interests').first);
        await tester.pumpAndSettle();
        expect(find.byType(MomentsInterestsPage), findsOneWidget);
        // Still the same route: one Done goes straight back Home.
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('the open row is shown selected, not by colour alone', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, size: size);
        expect(_currentRow, findsOneWidget);
        expect(
          tester.widget<MomentsCarerRow>(_currentRow).title,
          'Support level',
        );
        // Announced as selected, so colour is not the only signal.
        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('^Support level')).first,
        );
        expect(node.flagsCollection.isSelected, Tristate.isTrue);
        await tester.tap(find.text('Conversation ideas').first);
        await tester.pumpAndSettle();
        expect(
          tester.widget<MomentsCarerRow>(_currentRow).title,
          'Conversation ideas',
        );
        handle.dispose();
      });

      testWidgets('a change in the pane updates the list value', (
        tester,
      ) async {
        await _pump(tester, size: size);
        await tester.tap(find.text('2 · 6 pictures, face up'));
        await tester.pumpAndSettle();
        expect(find.text('2 · 6 face up'), findsOneWidget);
      });

      testWidgets('every page opens beside the list, and deeper pages go '
          'back one at a time', (tester) async {
        await _pump(tester, size: size);
        for (final (row, page) in [
          ('Reminders', MomentsRemindersPage),
          ('Help and contact', MomentsHelpPage),
          ('Language · Display · Privacy', MomentsSettingsGroupPage),
        ]) {
          await tester.ensureVisible(find.text(row).first);
          await tester.tap(find.text(row).first);
          await _settle(tester);
          expect(find.byType(page), findsOneWidget, reason: row);
          expect(tester.widget<MomentsCarerRow>(_currentRow).title, row);
          expect(
            tester.getRect(find.byType(page)).left,
            greaterThanOrEqualTo(gmMCarerListWidth),
          );
          // The list keeps its place; the first page has no back link.
          expect(find.text('Carer area'), findsOneWidget);
        }
        await tester.tap(find.text('Privacy'));
        await tester.pumpAndSettle();
        expect(find.byType(MomentsPrivacyPage), findsOneWidget);
        // The link names the page it goes back to (also the row's name).
        await tester.tap(find.text('Language · Display · Privacy').last);
        await tester.pumpAndSettle();
        expect(find.byType(MomentsPrivacyPage), findsNothing);
        expect(find.byType(MomentsSettingsGroupPage), findsOneWidget);

        // Android's Back closes the deeper page, then the carer area.
        await tester.tap(find.text('Privacy'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(MomentsSettingsGroupPage), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('Done goes Home from a deeper page', (tester) async {
        await _pump(tester, size: size);
        await tester.ensureVisible(find.text('Help and contact').first);
        await tester.tap(find.text('Help and contact').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enjoying it together'));
        await tester.pumpAndSettle();
        expect(find.byType(MomentsHelpTopicPage), findsOneWidget);
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('an activity covers the screen and Done returns to the '
          'page it was opened from', (tester) async {
        await _pump(tester, size: size);
        await tester.tap(find.text('Conversation ideas').first);
        await tester.pumpAndSettle();
        unawaited(
          openActivityFromCarer(
            tester.element(find.byType(MomentsConversationIdeasPage)),
            (context, done) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TextButton(
                          onPressed: done,
                          child: const Text('deep done'),
                        ),
                      ),
                    ),
                    child: const Text('deeper'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Carer area'), findsNothing);
        await tester.tap(find.text('deeper'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('deep done'));
        await tester.pumpAndSettle();
        expect(find.byType(MomentsConversationIdeasPage), findsOneWidget);
        expect(find.text('Carer area'), findsOneWidget);
      });

      testWidgets('Share calls out and leaves the page open', (tester) async {
        await _pump(tester, size: size);
        await tester.ensureVisible(find.text('Share the app'));
        await tester.tap(find.text('Share the app'));
        await tester.pump();
        expect(_calls, ['share']);
        expect(find.byType(MomentsSupportLevelPage), findsOneWidget);
      });
    });
  }

  for (final size in const [
    Size(1024, 1366),
    Size(1366, 1024),
    Size(820, 1180),
    Size(1180, 820),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('no overflow at $size and ${scale * 100}% text', (
        tester,
      ) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expectNoAllCapsText(tester);
        for (final row in ['Conversation ideas', 'Their interests']) {
          await tester.ensureVisible(find.text(row).first);
          await tester.tap(find.text(row).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('a Split View window 507 wide keeps the pushed flow', (
    tester,
  ) async {
    await _pump(tester, size: const Size(507, 1180));
    expect(find.byType(MomentsSupportLevelPage), findsNothing);
    await tester.tap(find.text('Support level'));
    await tester.pumpAndSettle();
    expect(find.byType(MomentsSupportLevelPage), findsOneWidget);
    // The back link to the carer area is there.
    expect(find.text('Carer area'), findsOneWidget);
  });

  testWidgets('a phone in landscape keeps the pushed flow', (tester) async {
    await _pump(tester, size: const Size(844, 390));
    expect(find.byType(MomentsSupportLevelPage), findsNothing);
  });

  testWidgets('the list scrolls to the open row when the iPad turns', (
    tester,
  ) async {
    // The harness fixes the size it reports; here it follows the window.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = _portrait;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: _Home(),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Help and contact').first);
    await tester.tap(find.text('Help and contact').first);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1180, 600);
    await tester.pumpAndSettle();
    final row = tester.getRect(_currentRow);
    expect(row.top, greaterThanOrEqualTo(0));
    expect(row.bottom, lessThanOrEqualTo(600));
  });

  testWidgets('rotating keeps the chosen page', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Their interests').first);
    await tester.pumpAndSettle();
    expect(find.byType(MomentsInterestsPage), findsOneWidget);
    tester.view.physicalSize = _landscape;
    await tester.pumpAndSettle();
    expect(find.byType(MomentsInterestsPage), findsOneWidget);
  });
}
