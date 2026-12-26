// CI merges test files into one run, where another file's mock storage would
// replace the failing storage this file needs.
@Tags(['skip_very_good_optimization'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';

/// No mock values are set in this file, so every storage call fails.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = ScenePreferencesStore();

  test('storage that fails is reported and never throws', () async {
    final load = await store.load();
    expect(load.readable, isFalse);
    // Play goes on with every painted scene.
    expect(momentsUsableScenes(load.preferences), momentsScenes);
    expect(
      await store.setHidden(momentsScenes.first, hide: true),
      ScenePreferencesChange.failed,
    );
    expect(await store.clear(), isFalse);
  });
}
