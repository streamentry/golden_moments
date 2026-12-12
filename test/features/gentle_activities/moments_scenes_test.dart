import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/l10n/gen/app_localizations_de.dart';
import 'package:golden_moments/l10n/gen/app_localizations_en.dart';
import 'package:golden_moments/l10n/gen/app_localizations_vi.dart';

void main() {
  test('six scenes for every theme, each with three things a round', () {
    expect(momentsScenes, hasLength(momentsThemes.length * 6));
    for (final theme in momentsThemes) {
      expect(momentsScenesOf(theme), hasLength(6), reason: theme.id);
    }
    final ids = {for (final s in momentsScenes) s.id};
    expect(ids, hasLength(momentsScenes.length));
    for (final scene in momentsScenes) {
      expect(scene.round1, hasLength(3), reason: scene.id);
      expect(scene.round2, hasLength(3), reason: scene.id);
      // No thing twice in one scene.
      expect({...scene.round1, ...scene.round2}, hasLength(6));
    }
  });

  test('every ready scene has all its pictures bundled', () {
    final ready = momentsScenes.where((s) => s.ready).toList();
    expect(ready, isNotEmpty);
    for (final scene in ready) {
      final assets = [
        scene.full.assetName,
        scene.corner1.assetName,
        scene.corner2.assetName,
        for (final p in [...scene.pictures(1), ...scene.pictures(2)]) p.asset!,
      ];
      for (final asset in assets) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    }
  });

  test('a scene that is not ready has none of its pictures half added', () {
    for (final scene in momentsScenes.where((s) => !s.ready)) {
      expect(File(scene.full.assetName).existsSync(), isFalse);
    }
  });

  test('every scene has its own name', () {
    final l10n = AppLocalizationsEn();
    final names = {for (final s in momentsScenes) s.name(l10n)};
    expect(names, hasLength(momentsScenes.length));
    final vi = AppLocalizationsVi();
    for (final s in momentsScenes) {
      expect(s.name(vi), isNot(s.name(l10n)), reason: s.id);
    }
  });

  test('three names read as a sentence', () {
    final cottage = momentsScenes.firstWhere((s) => s.id == 'garden-cottage');
    expect(
      momentsThingsList(AppLocalizationsEn(), cottage.pictures(1)),
      'Rose, wheelbarrow and butterfly',
    );
    // A new thing without a shared name falls back to its English one.
    expect(
      momentsThingsList(AppLocalizationsEn(), cottage.pictures(2)),
      'Birdhouse, garden bench and foxgloves',
    );
    expect(
      momentsThingsList(
        AppLocalizationsEn(),
        cottage.pictures(1).take(2).toList(),
      ),
      'Rose and wheelbarrow',
    );
    // German nouns keep their capital.
    final de = momentsThingsList(AppLocalizationsDe(), cottage.pictures(1));
    expect(de.split(', ')[1][0], de.split(', ')[1][0].toUpperCase());
  });
}
