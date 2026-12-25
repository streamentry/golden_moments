import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _key = 'wellbeing.momentDays.v1';
const MomentHistoryStore _store = MomentHistoryStore();
final DateTime _friday = DateTime(2026, 11, 6, 9);

Future<Object?> _saved() async {
  final raw = (await SharedPreferences.getInstance()).getString(_key);
  return raw == null ? null : jsonDecode(raw);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test("today's pictures join the days saved as Daily moment, which keep "
      'their name', () async {
    SharedPreferences.setMockInitialValues({
      'wellbeing.momentDays.v1': '{"v":1,"days":["2026-11-02"]}',
    });
    expect(
      await _store.markDone(_friday, activity: MomentActivity.todaysPictures),
      isTrue,
    );
    final entries = (await _store.load()).entries;
    expect(
      [for (final entry in entries) entry.activities],
      [
        [MomentActivity.todaysPictures],
        [MomentActivity.dailyMoment],
      ],
    );
  });

  test('days saved by the version in the store read as Daily moment, and '
      'reading changes nothing', () async {
    const old = '{"v":1,"days":["2026-11-02","2026-11-06"]}';
    SharedPreferences.setMockInitialValues({_key: old});
    final history = await _store.load();
    expect(history.readable, isTrue);
    expect(history.entries, hasLength(2));
    expect(history.entries.first.day, DateTime(2026, 11, 6));
    expect(history.entries.first.activities, [MomentActivity.dailyMoment]);
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    expect(raw, old);
  });

  test('another activity keeps every old day and adds its name', () async {
    SharedPreferences.setMockInitialValues({
      _key: '{"v":1,"days":["2026-11-02","2026-11-06"]}',
    });
    expect(
      await _store.markDone(_friday, activity: MomentActivity.todaysSession),
      isTrue,
    );
    expect(await _saved(), {
      'v': 2,
      'days': {
        '2026-11-02': ['daily_moment'],
        '2026-11-06': ['daily_moment', 'todays_session'],
      },
    });
    final history = await _store.load();
    expect(history.entries, hasLength(2));
    // Today's session is always named first.
    expect(history.entries.first.activities, [
      MomentActivity.todaysSession,
      MomentActivity.dailyMoment,
    ]);
  });

  test('two activities that end together are both kept', () async {
    await Future.wait([
      for (final activity in MomentActivity.values)
        _store.markDone(_friday, activity: activity),
    ]);
    final history = await _store.load();
    expect(history.entries.single.activities, MomentActivity.values);
  });

  test('an activity from a newer version is kept, not shown', () async {
    SharedPreferences.setMockInitialValues({
      _key: '{"v":2,"days":{"2026-11-06":["sing_along"]}}',
    });
    expect((await _store.load()).entries.single.activities, isEmpty);
    await _store.markDone(_friday, activity: MomentActivity.lookTogether);
    expect(await _saved(), {
      'v': 2,
      'days': {
        '2026-11-06': ['look_together', 'sing_along'],
      },
    });
  });

  test('a day that is not a real date is kept but not listed', () async {
    SharedPreferences.setMockInitialValues({
      _key: '{"v":1,"days":["2026-02-30","2026-11-06"]}',
    });
    final history = await _store.load();
    expect(history.entries, hasLength(1));
    expect(history.days, contains('2026-02-30'));
  });

  for (final (name, raw) in <(String, Object)>[
    ('a newer version', '{"v":3,"days":{}}'),
    ('days that are a list', '{"v":2,"days":["2026-11-06"]}'),
    ('a wrong activity', '{"v":2,"days":{"2026-11-06":[4]}}'),
    ('a wrong day', '{"v":2,"days":{"06/11/2026":["daily_moment"]}}'),
    ('another type', 12),
  ]) {
    test('an unreadable record is left alone until it is cleared: '
        '$name', () async {
      SharedPreferences.setMockInitialValues({_key: raw});
      expect((await _store.load()).readable, isFalse);
      expect(
        await _store.markDone(_friday, activity: MomentActivity.picturePairs),
        isFalse,
      );
      expect((await SharedPreferences.getInstance()).get(_key), raw);
      expect(await _store.clear(), isTrue);
      expect(await _store.markDone(_friday), isTrue);
    });
  }
}
