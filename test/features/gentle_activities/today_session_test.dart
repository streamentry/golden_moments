import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('every step survives a JSON round trip', () {
    for (final step in TodayStep.values) {
      final back = TodayProgress.fromJson(TodayProgress(step).toJson());
      expect(back, TodayProgress(step));
    }
  });

  test('rounds and next steps follow the session', () {
    expect(TodayStep.round1.round, 1);
    expect(TodayStep.moment1.round, 1);
    expect(TodayStep.round2.round, 2);
    expect(TodayStep.moment2.round, 2);
    expect(TodayStep.look3.round, 3);
    expect(TodayStep.round1.next, TodayStep.moment1);
    expect(TodayStep.look3.next, TodayStep.end);
    expect(TodayStep.end.next, TodayStep.end);
    expect(const TodayProgress(TodayStep.look3).unfinished, isTrue);
    expect(const TodayProgress(TodayStep.end).unfinished, isFalse);
  });

  test('the scene and the seed survive a JSON round trip', () {
    const progress = TodayProgress(
      TodayStep.moment2,
      sceneId: 'garden-cottage',
      seed: 12345,
    );
    expect(TodayProgress.fromJson(progress.toJson()), progress);
    expect(progress.atStep(TodayStep.look3).sceneId, 'garden-cottage');
    expect(progress.atStep(TodayStep.look3).seed, 12345);
  });

  test('a record from before scenes reads with no scene', () {
    final old = TodayProgress.fromJson(<String, Object>{
      'v': 1,
      'step': 'moment2',
    });
    expect(old, isNotNull);
    expect(old!.step, TodayStep.moment2);
    expect(old.sceneId, isNull);
    // Odd extras are ignored, not trusted.
    final odd = TodayProgress.fromJson(<String, Object>{
      'v': 1,
      'step': 'round1',
      'scene': 7,
      'seed': 'x',
    });
    expect(odd, const TodayProgress(TodayStep.round1));
  });

  test('the last scene is kept for the next Start', () async {
    const store = TodayProgressStore();
    expect(await store.loadLastScene(), isNull);
    await store.saveLastScene('garden-cottage');
    expect(await store.loadLastScene(), 'garden-cottage');
  });

  test('malformed records read as nothing', () {
    expect(TodayProgress.fromJson(null), isNull);
    expect(TodayProgress.fromJson('round1'), isNull);
    expect(
      TodayProgress.fromJson(<String, Object>{'v': 2, 'step': 'round1'}),
      isNull,
    );
    expect(
      TodayProgress.fromJson(<String, Object>{'v': 1, 'step': 'nope'}),
      isNull,
    );
    expect(TodayProgress.fromJson(<String, Object>{'v': 1, 'step': 3}), isNull);
  });

  test('saves, loads and clears under its own key', () async {
    const store = TodayProgressStore();
    expect(await store.load(), isNull);
    expect(await store.save(const TodayProgress(TodayStep.round2)), isTrue);
    expect(await store.load(), const TodayProgress(TodayStep.round2));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('moments_today_progress_v1'), isNotNull);
    await store.clear();
    expect(await store.load(), isNull);
  });

  test('corrupt data is null and left alone, never a crash', () async {
    SharedPreferences.setMockInitialValues({
      'moments_today_progress_v1': '{not json',
    });
    const store = TodayProgressStore();
    expect(await store.load(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('moments_today_progress_v1'), '{not json');

    SharedPreferences.setMockInitialValues({'moments_today_progress_v1': 12});
    expect(await store.load(), isNull);
  });
}
