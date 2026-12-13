import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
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

  group('the scene Start picks', () {
    String themeOf(String id) =>
        momentsScenes.firstWhere((s) => s.id == id).themeId;

    test('comes from the themes the person enjoys', () {
      final random = Random(1);
      for (var i = 0; i < 60; i++) {
        final scene = pickMomentsScene(
          interests: ['music', 'animals'],
          random: random,
        );
        expect(['music', 'animals'], contains(scene.themeId));
        expect(scene.ready, isTrue);
      }
    });

    test('comes from every scene when nothing is saved', () {
      final random = Random(2);
      final themes = {
        for (var i = 0; i < 300; i++)
          pickMomentsScene(interests: [], random: random).themeId,
      };
      expect(themes, {for (final t in momentsThemes) t.id});
    });

    test('comes from every scene when no saved interest has a scene', () {
      final random = Random(3);
      final themes = {
        for (var i = 0; i < 300; i++)
          pickMomentsScene(interests: ['unknown'], random: random).themeId,
      };
      expect(themes.length, greaterThan(1));
    });

    test('is the same for the same Random, and a different scene from the '
        'last one when there is a choice', () {
      expect(
        pickMomentsScene(interests: ['garden'], random: Random(7)).id,
        pickMomentsScene(interests: ['garden'], random: Random(7)).id,
      );
      for (var seed = 0; seed < 60; seed++) {
        final scene = pickMomentsScene(
          interests: ['garden'],
          lastSceneId: 'garden-cottage',
          random: Random(seed),
        );
        expect(scene.id, isNot('garden-cottage'));
        expect(themeOf(scene.id), 'garden');
      }
    });

    test('skips a scene that is not ready and keeps a lone one', () {
      MomentsScene scene(String id, {required bool ready}) => MomentsScene(
        id: id,
        themeId: 'garden',
        name: (_) => id,
        time: MomentsSceneTime.morning,
        endTitle: (_) => id,
        round1: const ['a', 'b', 'c'],
        round2: const ['d', 'e', 'f'],
        ready: ready,
      );
      final pool = [scene('soon', ready: false), scene('only', ready: true)];
      // The only ready scene is picked even though it was the last one.
      expect(
        pickMomentsScene(
          interests: [],
          lastSceneId: 'only',
          scenes: pool,
          random: Random(1),
        ).id,
        'only',
      );
    });
  });

  group('the end title', () {
    const times = {
      MomentsSceneTime.morning: 'morning',
      MomentsSceneTime.noon: 'midday',
      MomentsSceneTime.afternoon: 'afternoon',
      MomentsSceneTime.evening: 'evening',
    };
    const places = {
      'garden': 'in the garden',
      'kitchen': 'in the kitchen',
      'seaside': 'by the sea',
      'music': 'with some music',
      'animals': 'with the animals',
      'travel': 'out and about',
      'homelife': 'at home',
      'work': 'at work',
    };

    test('is one sentence for a scene’s time and theme, in English', () {
      final en = AppLocalizationsEn();
      for (final scene in momentsScenes) {
        expect(
          scene.endTitle(en),
          'A lovely ${times[scene.time]} ${places[scene.themeId]}.',
          reason: scene.id,
        );
      }
    });

    test('exists for every time and theme, and each is its own sentence', () {
      final en = AppLocalizationsEn();
      final vi = AppLocalizationsVi();
      final combos = {for (final s in momentsScenes) (s.time, s.themeId)};
      // Every theme is painted at several times of day.
      expect(combos.length, greaterThan(momentsThemes.length));
      expect({
        for (final s in momentsScenes) s.endTitle(en),
      }, hasLength(combos.length));
      for (final s in momentsScenes) {
        expect(s.endTitle(vi), isNot(s.endTitle(en)), reason: s.id);
        expect(s.endTitle(vi), endsWith('.'));
      }
    });

    test('has no score or praise words', () {
      final en = AppLocalizationsEn();
      for (final s in momentsScenes) {
        expect(s.endTitle(en), isNot(contains('!')));
        expect(s.endTitle(en).toLowerCase(), isNot(contains('well done')));
      }
    });
  });

  group('names of the things in scenes', () {
    test('every thing has a proper English and Vietnamese name', () {
      final en = AppLocalizationsEn();
      final vi = AppLocalizationsVi();
      final shared = {for (final p in ActivityPicture.samples) p.id};
      for (final scene in momentsScenes) {
        for (final p in [...scene.pictures(1), ...scene.pictures(2)]) {
          final enName = p.localizedLabel(en);
          final viName = p.localizedLabel(vi);
          expect(enName, isNotEmpty, reason: p.id);
          expect(enName[0], enName[0].toUpperCase(), reason: p.id);
          expect(viName, isNotEmpty, reason: p.id);
          if (!shared.contains(p.id)) {
            // Not in the shared library: its own translated name.
            expect(momentsThingName(vi, p.id), isNotNull, reason: p.id);
            expect(viName, isNot(enName), reason: p.id);
          }
        }
      }
    });

    test('names read as labels', () {
      final en = AppLocalizationsEn();
      expect(momentsThingName(en, 'garden-bench'), 'Garden bench');
      expect(momentsThingName(en, 'bakers-hat'), 'Baker’s hat');
      expect(momentsThingName(en, 'rose'), isNull);
    });
  });

  group('tiers', () {
    test('every theme has two free, two ad and two full set scenes', () {
      for (final theme in {for (final s in momentsScenes) s.themeId}) {
        final tiers = [
          for (final s in momentsScenes)
            if (s.themeId == theme) s.tier,
        ];
        for (final tier in MomentsSceneTier.values) {
          expect(
            tiers.where((t) => t == tier),
            hasLength(2),
            reason: '$theme $tier',
          );
        }
      }
      expect(momentsScenes, hasLength(48));
    });

    test('only full set scenes have sound and movement, and only those '
        'that are in the app', () {
      final ids = {for (final s in momentsScenes) s.id};
      for (final id in momentsScenesWithSoundAndMovement) {
        expect(ids, contains(id));
        final scene = momentsScenes.firstWhere((s) => s.id == id);
        expect(scene.tier, MomentsSceneTier.fullSet, reason: id);
      }
      for (final scene in momentsScenes) {
        expect(
          scene.soundAndMovement,
          momentsScenesWithSoundAndMovement.contains(scene.id),
        );
      }
    });
  });
}
