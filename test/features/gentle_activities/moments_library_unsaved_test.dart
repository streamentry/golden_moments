// CI merges test files into one run, where another file's mock storage would
// replace the failing storage this file needs.
@Tags(['skip_very_good_optimization'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_library_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

// In a file of its own: `setMockInitialValues` anywhere before these would
// replace the channel they answer on.
const _channel = MethodChannel('plugins.flutter.io/shared_preferences');
const String _key = ScenePreferences.storageKey;

/// A device that has [record] and refuses every write and removal.
void _fullDisk(String record) {
  SharedPreferences.resetStatic();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        _channel,
        (call) async => call.method.startsWith('getAll')
            ? <String, Object>{'flutter.$_key': record}
            : false,
      );
}

void main() {
  setUpAll(loadMomentsFonts);
  tearDown(SharedPreferences.resetStatic);

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<ScenePreferences> saved() async =>
      (await const ScenePreferencesStore().load()).preferences;

  testWidgets('a choice holds until the app closes, and it is said', (
    tester,
  ) async {
    _fullDisk('{"v":1,"favorites":["garden-cottage"],"hidden":[]}');
    await pumpCarer(tester, const MomentsLibraryPage());
    await tap(tester, find.text('Places'));
    await tap(tester, find.bySemanticsLabel('Favorite, Sandy beach'));
    expect(find.textContaining('could not be saved.'), findsOneWidget);
    expect((await saved()).favorites, {'garden-cottage', 'seaside-beach'});
    // The app opened again shows what the device has.
    SharedPreferences.resetStatic();
    expect((await saved()).favorites, {'garden-cottage'});
  });

  testWidgets('clearing that does not work says nothing was changed', (
    tester,
  ) async {
    _fullDisk('not json');
    var shown = 0;
    await pumpCarer(tester, MomentsLibraryPage(onShownChanged: () => shown++));
    await tap(tester, find.text('Clear these choices'));
    await tap(tester, find.text('Clear these choices').last);
    expect(find.textContaining('could not be cleared.'), findsOneWidget);
    expect(find.text('Clear these choices'), findsOneWidget);
    expect(shown, 0);
  });
}
