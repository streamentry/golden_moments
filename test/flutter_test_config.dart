import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/shared/moments/moments_foil.dart';

/// Decodes the Moments scenes and the starter pictures once, before a
/// file's tests run.
///
/// Inside a widget test the clock is fake, so a picture never finishes
/// decoding there, and the green paper with its pulsing dots (shown while a
/// scene is not decoded) would keep `pumpAndSettle` from ever settling. In
/// the app the picture decodes in moments, so this only makes the tests see
/// what a person sees.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // A foil card's light sweep repeats for ever, so `pumpAndSettle` would
  // never settle; its own test turns it back on.
  momentsFoilSweepEnabled = false;
  setUpAll(() async {
    // Room for every picture, so none is dropped before a test needs it.
    PaintingBinding.instance.imageCache.maximumSizeBytes = 1 << 30;
    final scenes = [
      for (final dir in ['moments', 'pictures', 'illustrations'])
        for (final f in Directory('assets/images/$dir').listSync())
          if (f is File &&
              (dir != 'moments' ||
                  f.uri.pathSegments.last.startsWith('scene_')))
            'assets/images/$dir/${f.uri.pathSegments.last}',
    ];
    for (final path in scenes) {
      final provider = AssetImage(path);
      final done = Completer<void>();
      final stream = provider.resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (_, _) {
          if (!done.isCompleted) done.complete();
          stream.removeListener(listener);
        },
        onError: (_, _) {
          if (!done.isCompleted) done.complete();
        },
      );
      stream.addListener(listener);
      await done.future;
    }
  });
  await testMain();
}
