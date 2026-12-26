import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_info_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_language_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_links.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:golden_moments/shared/utils/support_info.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../telemetry/telemetry_test_support.dart';
import 'moments_carer_harness.dart';

const _channel = MethodChannel('golden_moments/native');
const _ios = GmNative(supportedOverride: true);

/// Stands in for the iOS side of the channel.
class _FakeIos {
  String permission = 'notDetermined';
  String answer = 'granted';
  bool scheduleWorks = true;
  final calls = <MethodCall>[];

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    return switch (call.method) {
      'reminderPermission' => permission,
      'requestReminderPermission' => permission = answer,
      'scheduleDatedReminders' => scheduleWorks,
      _ => null,
    };
  }

  List<String> get methods => calls.map((c) => c.method).toList();
}

/// No text is written in capitals. Scripts without case (Arabic, Thai) and
/// the clock's "AM" and "PM" are not capitals in this sense.
void _expectSentenceCase(WidgetTester tester) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final data = text.data?.replaceAll(RegExp(r'\b[AP]M\b'), '');
    if (data == null || data.toLowerCase() == data.toUpperCase()) continue;
    expect(data, isNot(data.toUpperCase()), reason: '"$data" is all capitals');
  }
}

DateTime _now() => DateTime(2026, 11, 7, 9);

Widget Function(Widget) _withLanguage(AppLanguage language) =>
    (app) => ChangeNotifierProvider.value(value: language, child: app);

void main() {
  late _FakeIos ios;

  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ios = _FakeIos();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, ios.handle);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) => pumpCarer(
    tester,
    page,
    size: size,
    textScale: textScale,
    wrap: _withLanguage(AppLanguage()),
  );

  group('Language', () {
    testWidgets('shows the device choice ticked, then each language', (
      tester,
    ) async {
      await pumpPage(tester, const MomentsLanguagePage());
      expect(find.text('Language'), findsOneWidget);
      // Back names the real parent page, not "Settings".
      expect(find.text('Language · Display · Privacy'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
      expect(find.text("Use this device's language"), findsOneWidget);
      // Under the device's language, and in the list.
      expect(find.text('English'), findsNWidgets(2));
      expect(find.text('More languages later'), findsNothing);
      final device = tester.widget<MomentsCarerRow>(
        find.byType(MomentsCarerRow).first,
      );
      expect(device.selected, isTrue);
    });

    testWidgets('a tap chooses the language and moves the tick', (
      tester,
    ) async {
      final language = AppLanguage();
      await pumpCarer(
        tester,
        const MomentsLanguagePage(),
        wrap: _withLanguage(language),
      );
      final mongolian = find.text('Монгол хэл');
      await tester.ensureVisible(mongolian);
      await tester.tap(mongolian);
      await tester.pumpAndSettle();
      expect(language.locale, const Locale('mn'));
      final rows = tester
          .widgetList<MomentsCarerRow>(find.byType(MomentsCarerRow))
          .toList();
      expect(rows.first.selected, isFalse);
      // At the top and in its place in the list.
      expect(
        [
          for (final row in rows)
            if (row.selected ?? false) row.title,
        ],
        ['Монгол хэл', 'Монгол хэл'],
      );

      await tester.ensureVisible(find.text("Use this device's language"));
      await tester.tap(find.text("Use this device's language"));
      await tester.pumpAndSettle();
      expect(language.locale, isNull);
    });
  });

  group('Privacy', () {
    testWidgets('shows the promise, the links and the publisher', (
      tester,
    ) async {
      await pumpPage(tester, MomentsPrivacyPage(opener: (_) async => true));
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Language · Display · Privacy'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
      expect(find.textContaining('no Golden Moments account'), findsOneWidget);
      for (final row in [
        'Mobile app privacy policy',
        'Privacy choices and deletion',
        'Terms and app license',
        'Safety and intended use',
        'Contact support',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      expect(find.text(supportEmail), findsOneWidget);
      expect(find.textContaining('4-digit'), findsNothing);
    });

    testWidgets('has the usage statistics switch, on; turning it off sticks '
        'and sends nothing', (tester) async {
      final built = (await tester.runAsync(buildTelemetry))!;
      await pumpCarer(
        tester,
        MomentsPrivacyPage(opener: (_) async => true),
        wrap: (app) =>
            ChangeNotifierProvider.value(value: built.telemetry, child: app),
      );
      expect(find.text('Usage statistics'), findsOneWidget);
      expect(find.textContaining('This is on to start with'), findsOneWidget);
      MomentsCarerSwitchRow row() => tester.widget<MomentsCarerSwitchRow>(
        find.byType(MomentsCarerSwitchRow),
      );
      expect(row().value, isTrue);
      final height = tester.getSize(find.byType(MomentsCarerSwitchRow));
      await tester.tap(find.text('Share anonymous usage statistics'));
      await tester.runAsync(settle);
      await tester.pump();
      expect(row().value, isFalse);
      // Turning it off moves nothing.
      expect(tester.getSize(find.byType(MomentsCarerSwitchRow)), height);
      expect(built.telemetry.isEnabled, isFalse);
      expect(built.transport.batches, isEmpty);
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
      expect(prefs.getBool(TelemetryConsentStore.key), isFalse);
    });

    testWidgets('says nothing of statistics in a build that sends none', (
      tester,
    ) async {
      await pumpCarer(
        tester,
        MomentsPrivacyPage(opener: (_) async => true),
        wrap: (app) => ChangeNotifierProvider(
          create: (_) => AppTelemetry.unavailable(),
          child: app,
        ),
      );
      expect(find.text('Usage statistics'), findsNothing);
      expect(find.byType(MomentsCarerSwitchRow), findsNothing);
    });

    testWidgets('the statistics switch holds at 200% on a small phone', (
      tester,
    ) async {
      final built = (await tester.runAsync(buildTelemetry))!;
      await pumpCarer(
        tester,
        MomentsPrivacyPage(opener: (_) async => true),
        size: const Size(320, 568),
        textScale: 2,
        wrap: (app) =>
            ChangeNotifierProvider.value(value: built.telemetry, child: app),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a link opens only after a tap', (tester) async {
      final opened = <String>[];
      await pumpPage(
        tester,
        MomentsPrivacyPage(
          opener: (url) async {
            opened.add(url);
            return true;
          },
        ),
      );
      expect(opened, isEmpty);
      await tester.tap(find.text('Terms and app license'));
      await tester.pumpAndSettle();
      expect(opened, ['https://dementiaactivities.games/terms/']);
      expect(find.text('Copy link'), findsNothing);
    });

    testWidgets('a link that cannot open offers to copy it', (tester) async {
      await pumpPage(tester, MomentsPrivacyPage(opener: (_) async => false));
      await tester.tap(find.text('Mobile app privacy policy'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Could not open the page'), findsOneWidget);
      expect(find.text('Copy link'), findsOneWidget);
    });
  });

  group('Help and contact', () {
    Future<List<(String, String)>> pumpHelp(
      WidgetTester tester, {
      StoreOpener? storeOpener,
      LinkOpener? linkOpener,
      Size size = const Size(390, 844),
      double textScale = 1,
      ShareOutcome outcome = ShareOutcome.shared,
    }) async {
      final shared = <(String, String)>[];
      await pumpPage(
        tester,
        MomentsHelpPage(
          sharer: (text, subject) async {
            shared.add((text, subject));
            return outcome;
          },
          storeOpener: storeOpener ?? (_) async => true,
          linkOpener: linkOpener ?? (_) async => true,
        ),
        size: size,
        textScale: textScale,
      );
      return shared;
    }

    testWidgets('lists the help topics, the contact rows and the version', (
      tester,
    ) async {
      await pumpHelp(tester);
      expect(find.text('Help and contact'), findsOneWidget);
      expect(find.text('This page works without internet.'), findsOneWidget);
      for (final row in [
        'Enjoying it together',
        'Your photos and privacy',
        'If something goes wrong',
        'Write a note',
        'Report a problem',
        'Mobile app privacy policy',
        'Rate Golden Moments',
        'Version $appVersion',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      expect(find.text(supportEmail), findsOneWidget);
      expect(find.text('How a session works'), findsNothing);
    });

    testWidgets('a topic opens its existing paragraphs', (tester) async {
      await pumpHelp(tester);
      await tester.tap(find.text('If something goes wrong'));
      await tester.pumpAndSettle();
      expect(find.byType(MomentsHelpTopicPage), findsOneWidget);
      expect(find.textContaining('Photos would not add'), findsOneWidget);
      expect(find.textContaining('choose Start fresh'), findsOneWidget);
      expect(find.textContaining('change the text size'), findsOneWidget);
      expect(find.text('Help and contact'), findsOneWidget);
    });

    testWidgets('a note shares exactly the reviewed text', (tester) async {
      final shared = await pumpHelp(tester);
      await tester.tap(find.text('Write a note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Lovely photos');
      await tester.pump();
      await tester.tap(find.text('Choose where to send'));
      await tester.pumpAndSettle();
      expect(shared, hasLength(1));
      expect(shared.single.$1, contains('Lovely photos'));
      expect(shared.single.$2, 'Golden Moments note');
      expect(find.text('Thank you. Nothing else was sent.'), findsOneWidget);
    });

    testWidgets('a cancelled note sends nothing', (tester) async {
      final shared = await pumpHelp(tester);
      await tester.tap(find.text('Write a note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(shared, isEmpty);
    });

    testWidgets('a problem report shares one code and says so', (tester) async {
      final shared = await pumpHelp(tester, outcome: ShareOutcome.dismissed);
      await tester.tap(find.text('Report a problem'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose where to send'));
      await tester.pumpAndSettle();
      expect(shared.single.$1, contains('Golden Moments $appVersion'));
      expect(shared.single.$2, 'Golden Moments problem report');
      expect(find.text('Nothing was sent. You can try again.'), findsOneWidget);
    });

    testWidgets('rating opens the store only after a tap, or says it failed', (
      tester,
    ) async {
      final opened = <String>[];
      await pumpHelp(
        tester,
        storeOpener: (url) async {
          opened.add(url);
          return false;
        },
      );
      expect(opened, isEmpty);
      await tester.tap(find.text('Rate Golden Moments'));
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(find.textContaining('Could not open the store'), findsOneWidget);
    });

    testWidgets('the privacy policy row opens its link', (tester) async {
      final opened = <String>[];
      await pumpHelp(
        tester,
        linkOpener: (url) async {
          opened.add(url);
          return true;
        },
      );
      await tester.tap(find.text('Mobile app privacy policy'));
      await tester.pumpAndSettle();
      expect(opened, ['https://dementiaactivities.games/app-privacy/']);
    });
  });

  group('Reminders', () {
    Future<void> pumpReminders(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      double textScale = 1,
    }) => pumpPage(
      tester,
      const MomentsRemindersPage(native: _ios, clock: _now),
      size: size,
      textScale: textScale,
    );

    Switch reminderSwitch(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch));

    testWidgets('shows the switch off with the time and days', (tester) async {
      await pumpReminders(tester);
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('Gentle reminder'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('Days'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      expect(reminderSwitch(tester).value, isFalse);
      expect(ios.methods, isEmpty);
    });

    testWidgets('the switch asks permission, schedules and saves', (
      tester,
    ) async {
      await pumpReminders(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(ios.methods, [
        'reminderPermission',
        'requestReminderPermission',
        'scheduleDatedReminders',
      ]);
      expect(reminderSwitch(tester).value, isTrue);
      expect((await const ReminderSettingsStore().load()).enabled, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(ios.methods, contains('cancelReminders'));
      expect(reminderSwitch(tester).value, isFalse);
      expect((await const ReminderSettingsStore().load()).enabled, isFalse);
    });

    testWidgets('a refused permission stays off and says where to go', (
      tester,
    ) async {
      ios.answer = 'denied';
      await pumpReminders(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(reminderSwitch(tester).value, isFalse);
      expect(find.textContaining('Settings app'), findsOneWidget);
      expect(ios.methods, isNot(contains('scheduleDatedReminders')));
    });

    testWidgets('a reminder that cannot be set is not saved as on', (
      tester,
    ) async {
      ios
        ..permission = 'granted'
        ..scheduleWorks = false;
      await pumpReminders(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be set'), findsOneWidget);
      expect(reminderSwitch(tester).value, isFalse);
      expect((await const ReminderSettingsStore().load()).enabled, isFalse);
    });

    testWidgets('how it works is shown as a note', (tester) async {
      await pumpReminders(tester);
      expect(find.textContaining('Each reminder names'), findsOneWidget);
    });

    testWidgets('the time row opens the picker and reschedules', (
      tester,
    ) async {
      ios.permission = 'granted';
      await const ReminderSettingsStore().save(
        const ReminderSettings(enabled: true),
      );
      await pumpReminders(tester);
      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(ios.methods, contains('scheduleDatedReminders'));
      expect(find.text('10:00 AM'), findsOneWidget);
    });

    testWidgets('days: tick and untick, the last day stays', (tester) async {
      await const ReminderSettingsStore().save(
        const ReminderSettings(weekdays: {1, 3}),
      );
      await pumpReminders(tester);
      expect(find.text('Monday, Wednesday'), findsOneWidget);
      await tester.tap(find.text('Days'));
      await tester.pumpAndSettle();
      expect(find.byType(MomentsReminderDaysPage), findsOneWidget);
      expect(find.text('Sunday'), findsOneWidget);

      await tester.tap(find.text('Monday'));
      await tester.pumpAndSettle();
      expect((await const ReminderSettingsStore().load()).weekdays, {3});

      await tester.tap(find.text('Wednesday'));
      await tester.pumpAndSettle();
      expect((await const ReminderSettingsStore().load()).weekdays, {3});

      await tester.tap(find.text('Friday'));
      await tester.pumpAndSettle();
      expect((await const ReminderSettingsStore().load()).weekdays, {3, 5});

      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(find.text('Wednesday, Friday'), findsOneWidget);
    });
  });

  group('every page', () {
    final pages = <String, Widget Function()>{
      'language': () => const MomentsLanguagePage(),
      'privacy': () => MomentsPrivacyPage(opener: (_) async => true),
      'help': () => const MomentsHelpPage(),
      'help topic': () => const MomentsHelpTopicPage(
        title: 'If something goes wrong',
        paragraphs: ['One paragraph.', 'Another paragraph.'],
      ),
      'reminders': () => const MomentsRemindersPage(native: _ios),
    };

    for (final MapEntry(key: name, value: build) in pages.entries) {
      testWidgets('$name: sentence case and rows of at least 56', (
        tester,
      ) async {
        await pumpCarer(tester, build(), wrap: _withLanguage(AppLanguage()));
        _expectSentenceCase(tester);
        for (final row in tester.widgetList(find.byType(MomentsCarerRow))) {
          final size = tester.getSize(find.byWidget(row));
          expect(size.height, greaterThanOrEqualTo(56), reason: '$name $size');
        }
      });

      for (final size in const [Size(320, 568), Size(390, 844)]) {
        for (final scale in const [1.0, 2.0]) {
          testWidgets('$name: no overflow at ${size.width}x${size.height} '
              '×$scale', (tester) async {
            await pumpCarer(
              tester,
              build(),
              size: size,
              textScale: scale,
              wrap: _withLanguage(AppLanguage()),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('the days page has no overflow at 320x568 ×2', (tester) async {
      await pumpPage(
        tester,
        const MomentsRemindersPage(native: _ios),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.ensureVisible(find.text('Days'));
      await tester.tap(find.text('Days'));
      await tester.pumpAndSettle();
      expect(find.byType(MomentsReminderDaysPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
