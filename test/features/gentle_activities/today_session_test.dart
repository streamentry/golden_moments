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
