import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

final DateTime _day = DateTime(2026, 12, 22, 9);
const DailyMomentStore _store = DailyMomentStore();

List<String> _ids(List<MomentsScene> scenes) => [for (final s in scenes) s.id];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the order number never changes (planned reminders rely on it)', () {
    expect(momentsDailyOrder(DateTime(2026, 12, 22), 'garden-cottage'), _fixed);
    expect(
      momentsDailyOrder(DateTime(2026, 12, 22, 23, 59), 'garden-cottage'),
      _fixed,
    );
  });

  test('three different scenes a day, others the next day', () {
    final seen = <String>{};
    for (var d = 0; d < 60; d++) {
      final day = DateTime(2026, 12, 1 + d);
      final ids = _ids(momentsDailyScenes(day, momentsScenes));
      expect(ids.toSet(), hasLength(3));
      expect(
        ids,
        isNot(
          _ids(momentsDailyScenes(DateTime(2026, 12, 2 + d), momentsScenes)),
        ),
      );
      seen.addAll(ids);
    }
    // No part of the library is left out over two months.
    expect(seen.length, greaterThan(40));
  });

  test('hiding one of the three changes only that one', () {
    final before = momentsDailyScenes(_day, momentsScenes);
    final after = momentsDailyScenes(_day, [
      for (final scene in momentsScenes)
        if (scene.id != before[1].id) scene,
    ]);
    expect(after.first, before.first);
    expect(after[1], before[2]);
    expect(before, isNot(contains(after[2])));
  });

  test('the scene of an unfinished session is left to it', () async {
    final plain = momentsDailyScenes(_day, momentsScenes);
    await const TodayProgressStore().save(
      TodayProgress(TodayStep.moment1, sceneId: plain.first.id, seed: 1),
    );
    expect(_ids(await _store.peek(_day)), isNot(contains(plain.first.id)));
  });

  test('once opened, the day keeps its three', () async {
    final opened = await _store.open(_day);
    await const TodayProgressStore().save(
      TodayProgress(TodayStep.moment1, sceneId: opened.first.id, seed: 1),
    );
    expect(await _store.open(_day), opened);
    expect(await _store.peek(DateTime(2026, 12, 23)), isNot(opened));
  });

  test('once opened, a hidden scene is replaced in its place', () async {
    final opened = await _store.open(_day);
    await const ScenePreferencesStore().setHidden(opened[1], hide: true);
    final after = await _store.open(_day);
    expect(after.first, opened.first);
    expect(after[2], opened[2]);
    expect(opened, isNot(contains(after[1])));
    expect(await _store.open(_day), after);
  });

  test('peeking saves nothing', () async {
    await _store.peek(_day);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.get(DailyMomentStore.storageKey), isNull);
  });

  for (final raw in <Object>['x', '{"v":2}', 7]) {
    test('a saved day that cannot be read is worked out again: $raw', () async {
      SharedPreferences.setMockInitialValues({
        DailyMomentStore.storageKey: raw,
      });
      expect(await _store.open(_day), momentsDailyScenes(_day, momentsScenes));
    });
  }

  test('with four scenes left there are three, and one for Start', () {
    final four = momentsScenes.take(4).toList();
    final daily = momentsDailyScenes(_day, four);
    expect(daily, hasLength(3));
    final start = pickMomentsScene(
      interests: const [],
      scenes: four,
      avoid: _ids(daily).toSet(),
    );
    expect(daily, isNot(contains(start)));
  });
}

const int _fixed = 1869431493;
