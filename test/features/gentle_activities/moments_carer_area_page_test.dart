import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_area_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_collection_page.dart';
import 'package:golden_moments/features/language/presentation/language_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_info_page.dart';
import 'package:golden_moments/features/reminders/presentation/reminder_page.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

final _calls = <String>[];

late Directory _photoDir;

/// A page that opens the carer area, so "Done" has a Home to return to.
class _Home extends StatelessWidget {
  const new({required this.area});

  final Widget area;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => area)),
      child: const Text('home'),
    ),
  );
}

Widget _area({bool showReminder = false, Future<int> Function()? count}) =>
    MomentsCarerAreaPage(
      showReminder: showReminder,
      onOtherActivities: () => _calls.add('other'),
      countPhotos: count ?? () async => 0,
      photoDirectory: () async => _photoDir,
      sharer: (_) async {
        _calls.add('share');
        return true;
      },
    );

Future<void> _pump(
  WidgetTester tester, {
  Widget? area,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  bool open = true,
}) async {
  await pumpCarer(
    tester,
    _Home(area: area ?? _area()),
    size: size,
    textScale: textScale,
    locale: locale,
    wrap: (app) => ChangeNotifierProvider(
      create: (_) => AppLanguage(initial: locale),
      child: app,
    ),
  );
  if (open) {
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }
}

/// Lets a page open or close, then stops: some pages show a spinner while
/// they load, which never settles.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    _calls.clear();
    SharedPreferences.setMockInitialValues({});
    _photoDir = Directory.systemTemp.createTempSync('gm_carer_photos');
    addTearDown(() => _photoDir.deleteSync(recursive: true));
  });

  testWidgets('Done sits at the top end and the page starts at the top', (
    tester,
  ) async {
    await _pump(tester, area: _area(count: () async => 3));
    final done = tester.getRect(find.text('Done'));
    final title = tester.getRect(find.text('Carer area'));
    // Done hugs the end edge (24 inset plus its own padding at most).
    expect(390 - done.right, lessThan(56), reason: '$done');
    // A short page is not centred down the screen: the title is near the top.
    expect(title.top, lessThan(200), reason: '$title');
  });

  testWidgets('shows three groups with a value on every row', (tester) async {
    await _pump(tester, area: _area(count: () async => 3));
    expect(find.text('Carer area'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('About them'), findsOneWidget);
    for (final row in [
      'Support level',
      'Conversation ideas',
      'Family photos',
      'Language · Display · Privacy',
      'Help and contact',
      'Share the app',
      'Other activities',
    ]) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
    // Values: the default level, ideas on, three photos saved.
    expect(find.text('1 · 4 face up'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Their interests'), findsOneWidget);
    // Not built yet.
    expect(find.text('Activity log'), findsNothing);
  });

  testWidgets('values follow the saved choices', (tester) async {
    await const GentlePreferencesStore().save(
      const GentlePreferences(pairs: 3, keepVisible: false),
    );
    await const ConversationIdeasStore().save(enabled: false);
    await _pump(tester);
    expect(find.text('4 · 6 face down'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    // No photos yet and no interests chosen: both rows say None.
    expect(find.text('None'), findsNWidgets(2));
  });

  testWidgets('a photo count that cannot be read leaves the value out', (
    tester,
  ) async {
    await _pump(tester, area: _area(count: () async => throw Exception('x')));
    expect(find.text('Family photos'), findsOneWidget);
    // Only the interests row says None; the unreadable count says nothing.
    expect(find.text('None'), findsOneWidget);
  });

  testWidgets('Reminders are left out where the platform has none', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Reminders'), findsNothing);
  });

  testWidgets('Reminders show Off until a carer turns them on', (tester) async {
    await _pump(tester, area: _area(showReminder: true));
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('Done returns to Home', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Carer area'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('each row opens its destination', (tester) async {
    final destinations = <String, Type>{
      'Support level': MomentsSupportLevelPage,
      'Conversation ideas': MomentsConversationIdeasPage,
      'Their interests': MomentsInterestsPage,
      'Family photos': PhotoCollectionPage,
      'Reminders': ReminderPage,
      'Language · Display · Privacy': MomentsSettingsGroupPage,
      'Help and contact': HelpPrivacyPage,
    };
    await _pump(
      tester,
      area: MomentsCarerAreaPage(
        showReminder: true,
        onOtherActivities: () {},
        countPhotos: () async => 0,
        photoDirectory: () async => _photoDir,
      ),
    );
    for (final MapEntry(key: row, value: type) in destinations.entries) {
      await tester.ensureVisible(find.text(row));
      await tester.tap(find.text(row));
      // Some destinations show a spinner while they load, which never
      // settles; a fixed time is enough to see the page.
      await _settle(tester);
      expect(find.byType(type), findsOneWidget, reason: row);
      await tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .maybePop();
      await _settle(tester);
    }
  });

  testWidgets('Share the app and Other activities call out', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Share the app'));
    await tester.pump();
    await tester.tap(find.text('Other activities'));
    await tester.pump();
    expect(_calls, ['share', 'other']);
  });

  testWidgets('Language, Display and Privacy open their pages', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Language · Display · Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    for (final (row, type) in [
      ('Language', LanguagePage),
      ('Display', MomentsDisplayPage),
      ('Privacy', LegalInfoPage),
    ]) {
      await tester.tap(find.text(row));
      // Some destinations show a spinner while they load, which never
      // settles; a fixed time is enough to see the page.
      await _settle(tester);
      expect(find.byType(type), findsOneWidget, reason: row);
      await tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .maybePop();
      await _settle(tester);
    }
  });

  testWidgets('back links return to the carer area', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Support level'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carer area'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a row shows what was just changed on return', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Support level'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 · 6 pictures, face up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carer area'));
    await tester.pumpAndSettle();
    expect(find.text('2 · 6 face up'), findsOneWidget);
  });

  testWidgets('no capitals anywhere', (tester) async {
    await _pump(tester, area: _area(showReminder: true));
    expectNoAllCapsText(tester);
  });

  testWidgets('rows are at least 56 high and are buttons', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final row = tester.getSemantics(
      find.bySemanticsLabel(RegExp('^Support level')),
    );
    expect(row.rect.height, greaterThanOrEqualTo(56));
    expect(row.flagsCollection.isButton, isTrue);
    // The spoken label carries the value.
    expect(row.label, contains('1 · 4 face up'));
    handle.dispose();
  });

  testWidgets('Vietnamese copy is used', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Khu người chăm sóc'), findsOneWidget);
    expect(find.text('Chơi'), findsOneWidget);
    expect(find.text('Về người chơi'), findsOneWidget);
    expect(find.text('Mức hỗ trợ'), findsOneWidget);
    expect(find.text('Gợi ý trò chuyện'), findsOneWidget);
    expect(find.text('Bật'), findsOneWidget);
    // No photos and no interests.
    expect(find.text('Chưa có'), findsNWidgets(2));
    expect(find.text('Sở thích của họ'), findsOneWidget);
    expect(find.text('Hoạt động khác'), findsOneWidget);
    expect(find.text('Xong'), findsOneWidget);
  });

  for (final size in carerSizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
        tester,
      ) async {
        await _pump(
          tester,
          area: _area(showReminder: true, count: () async => 12),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final group = find.text('Language · Display · Privacy');
        await tester.ensureVisible(group);
        await tester.tap(group);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
