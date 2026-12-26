// CI merges test files into one run, where another file's mock storage would
// replace the failing storage this file needs.
@Tags(['skip_very_good_optimization'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';

/// No mock values are set in this file, so the platform store is the real
/// one, which does not exist in a unit test: every call fails. None may throw.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = MomentsFirstRunStore();

  test('a store that cannot be read or written never throws', () async {
    // Cannot tell whether it was seen: do not show it again.
    expect(await store.isDone(), isTrue);
    expect(await store.markDone(), isFalse);
    expect(await store.loadWhoPlays(), isNull);
    expect(await store.saveWhoPlays(MomentsWhoPlays.partner), isFalse);
    expect(await store.saveWhoPlays(null), isFalse);
    expect(await store.loadInterests(), isEmpty);
    expect(await store.saveInterests(['music']), isFalse);
  });
}
