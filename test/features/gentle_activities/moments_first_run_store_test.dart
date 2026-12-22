import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _store = MomentsFirstRunStore();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  test('defaults: not done, nobody chosen, no interests', () async {
    expect(await _store.isDone(), isFalse);
    expect(await _store.loadWhoPlays(), isNull);
    expect(await _store.loadInterests(), isEmpty);
  });

  test('done round-trips', () async {
    expect(await _store.markDone(), isTrue);
    expect(await _store.isDone(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('moments_first_run_done_v1'), isTrue);
  });

  test('every who-plays choice round-trips and can be removed', () async {
    for (final who in MomentsWhoPlays.values) {
      expect(await _store.saveWhoPlays(who), isTrue);
      expect(await _store.loadWhoPlays(), who);
    }
    expect(MomentsWhoPlays.values.map((w) => w.value), [
      'mum_dad',
      'grandparent',
      'partner',
      'someone_else',
    ]);
    expect(await _store.saveWhoPlays(null), isTrue);
    expect(await _store.loadWhoPlays(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('moments_who_plays_v1'), isFalse);
  });

  test('interests round-trip and are remembered for this run', () async {
    expect(await _store.saveInterests(['music', 'animals']), isTrue);
    expect(MomentsFirstRunStore.lastKnownInterests, ['music', 'animals']);
    MomentsFirstRunStore.lastKnownInterests = const [];
    expect(await _store.loadInterests(), ['music', 'animals']);
    expect(MomentsFirstRunStore.lastKnownInterests, ['music', 'animals']);
  });

  test('bad data counts as nothing chosen', () async {
    SharedPreferences.setMockInitialValues({
      'moments_first_run_done_v1': 'yes',
      'moments_who_plays_v1': 'the cat',
      'moments_interests_v1': 'music',
    });
    expect(await _store.loadWhoPlays(), isNull);
    expect(await _store.loadInterests(), isEmpty);
    // A wrongly typed flag is not a finished first run.
    expect(await _store.isDone(), isFalse);

    SharedPreferences.setMockInitialValues({'moments_who_plays_v1': 3});
    expect(await _store.loadWhoPlays(), isNull);
  });

  test('empty and repeated interest entries are dropped', () async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['music', '', 'music', 'garden'],
    });
    expect(await _store.loadInterests(), ['music', 'garden']);
  });

  test('its keys are separate from every existing key', () {
    const mine = {
      MomentsFirstRunStore.doneKey,
      MomentsFirstRunStore.whoPlaysKey,
      MomentsFirstRunStore.interestsKey,
    };
    expect(mine, hasLength(3));
    final existing = {
      ConversationIdeasStore.storageKey,
      TodayProgressStore.storageKey,
      GentlePreferences.storageKey,
    };
    expect(mine.intersection(existing), isEmpty);
  });

  test('interests put their themes first and keep the usual order', () {
    List<String> ids(List<String> interests) => [
      for (final t in momentsThemesInterestsFirst(momentsThemes, interests))
        t.id,
    ];
    final usual = [for (final t in momentsThemes) t.id];
    expect(ids(const []), usual);
    expect(ids(['music', 'animals']).take(2), ['music', 'animals']);
    expect(ids(['travel', 'garden']), [
      'garden',
      'travel',
      ...usual.where((id) => id != 'garden' && id != 'travel'),
    ]);
    expect(ids(['nonsense']), usual);
  });
}
