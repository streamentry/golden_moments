import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/live_scene/live_scene_pilot.dart';
import 'package:golden_moments/features/live_scene/live_scene_spec.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _bundled(String id) =>
    jsonDecode(File('assets/live/$id/scene.json').readAsStringSync())
        as Map<String, dynamic>;

Map<String, dynamic> _minimal({List<Object?>? layers}) => {
  'version': 1,
  'id': 'garden-pond',
  'layers':
      layers ??
      [
        {'name': 'sky', 'depth': 0, 'motion': 'sky_drift'},
      ],
};

void main() {
  group('LiveSceneSpec.fromJson', () {
    test('reads the bundled Rocky bay scene as it plays today', () {
      final spec = LiveSceneSpec.fromJson(_bundled('seaside-bay'));

      expect(spec.id, 'seaside-bay');
      expect(spec.layers.map((l) => l.name), [
        'sky',
        'distance',
        'sea',
        'buoy',
        'dolphin',
        'beach',
        'foreground',
        'grass',
        'flowers',
        'branches',
      ]);
      expect(spec.layers.map((l) => l.motion), [
        LiveMotion.skyDrift,
        LiveMotion.rigid,
        LiveMotion.waterShader,
        LiveMotion.bob,
        LiveMotion.leap,
        LiveMotion.shoreShader,
        LiveMotion.rigid,
        LiveMotion.bend,
        LiveMotion.bend,
        LiveMotion.sway,
      ]);
      expect(spec.layers.map((l) => l.depth), [
        0,
        0.08,
        0.2,
        0.25,
        0.23,
        0.4,
        0.7,
        0.85,
        1,
        1,
      ]);
      final byName = {for (final l in spec.layers) l.name: l};
      expect(byName['grass']!.bendPx, 26);
      expect(byName['flowers']!.bendPx, 22);
      expect(byName['branches']!.pivot, const Offset(-80, -60));
      expect(byName['beach']!.water, 'water_beach.png');
      expect((spec.driftX, spec.driftY, spec.breath), (0.028, 0.0053, 0.0093));

      final leap = spec.leaper!.leap!;
      expect(leap.firstSeconds, 6);
      expect((leap.everyMin, leap.everyMax), (30, 50));
      expect(leap.waterline, 842);
      expect(
        (leap.soundOut, leap.soundIn),
        ('splash_out.m4a', 'splash_in.m4a'),
      );
      // Same arc as the hand-written pilot, 550 px further left so the
      // whole leap stays inside the picture: halfway up it is 170 px higher.
      const painted = Rect.fromLTWH(0, 0, 100, 100);
      expect(leap.pose(painted, 0).centre, const Offset(-270, 170));
      expect(leap.pose(painted, 0.5).centre, const Offset(-380, 0));
      expect(leap.pose(painted, 1).angle, closeTo(-0.95, 1e-9));

      expect(spec.bgm, 'bgm.m4a');
      expect(spec.ambience, 'amb.m4a');
      expect(spec.accents.map((a) => (a.file, a.weight)), [
        ('bird_gull_a.m4a', 3),
        ('bird_gull_b.m4a', 3),
        ('bird_gull_c.m4a', 2),
        ('bird_song_a.m4a', 1),
        ('bird_song_b.m4a', 1),
        ('bird_sparrow_a.m4a', 1),
      ]);
      expect((spec.accentEveryMin, spec.accentEveryMax), (9, 25));
      expect((spec.accentVolumeMin, spec.accentVolumeMax), (0.15, 0.7));
      expect(spec.accentBalance, 0.7);
    });

    final bundledIds = [
      for (final d in Directory(
        'assets/live',
      ).listSync().whereType<Directory>())
        d.uri.pathSegments.where((s) => s.isNotEmpty).last,
    ]..sort();

    test('bundles Rocky bay, Pier, Lawn and pond, River ferry, Village pond, '
        'Wildlife park, Washing day, Front porch, Mountain garden, '
        'Fifties kitchen, Seaside kitchen, Bandstand, Concert hall, '
        "Railway station, Carpenter's workshop and Harvest field", () {
      expect(
        bundledIds,
        containsAll([
          'animals-pond',
          'animals-safari',
          'garden-mountain',
          'garden-pond',
          'home-laundry',
          'home-porch',
          'kitchen-fifties',
          'kitchen-seaside',
          'music-bandstand',
          'music-hall',
          'travel-station',
          'work-carpenter',
          'work-farm',
          'seaside-bay',
          'seaside-pier',
          'travel-ferry',
        ]),
      );
    });

    for (final id in bundledIds) {
      test('$id: every file its scene.json names is bundled and listed', () {
        final spec = LiveSceneSpec.fromJson(_bundled(id));
        expect(spec.id, id);
        final dir = liveSceneDir(id);
        final files = [
          'layers.json',
          for (final l in spec.layers) 'layer_${l.name}.webp',
          for (final l in spec.layers)
            if (l.water != null) l.water!,
          ?spec.bgm,
          ?spec.ambience,
          for (final a in spec.accents) a.file,
          ?spec.leaper?.leap?.soundOut,
          ?spec.leaper?.leap?.soundIn,
        ];
        for (final f in files) {
          expect(File('$dir/$f').existsSync(), isTrue, reason: f);
        }
        expect(
          File('pubspec.yaml').readAsStringSync(),
          contains('- $dir/'),
          reason: 'pubspec.yaml must list $dir/',
        );
        expect(
          File('assets/images/scenes/${id}_full.webp').existsSync(),
          isTrue,
          reason: 'a living picture needs its still scene',
        );
      });
    }

    test('fills in defaults for a scene without sound or camera', () {
      final spec = LiveSceneSpec.fromJson(_minimal());
      expect(spec.bgm, isNull);
      expect(spec.accents, isEmpty);
      expect(spec.leaper, isNull);
      expect(spec.driftX, 0.028);
    });

    test('rejects files this app cannot play', () {
      void rejects(Map<String, dynamic> json) => expect(
        () => LiveSceneSpec.fromJson(json),
        throwsA(isA<FormatException>()),
      );

      rejects({..._minimal(), 'version': 2});
      rejects({..._minimal(), 'id': ''});
      rejects(_minimal(layers: []));
      rejects(
        _minimal(
          layers: [
            {'name': 'sky', 'depth': 0, 'motion': 'spin'},
          ],
        ),
      );
      rejects(
        _minimal(
          layers: [
            {'name': 'sky', 'depth': 'far', 'motion': 'rigid'},
          ],
        ),
      );
      rejects(
        _minimal(
          layers: [
            {'name': 'a', 'depth': 0, 'motion': 'rigid'},
            {'name': 'a', 'depth': 1, 'motion': 'rigid'},
          ],
        ),
      );
      rejects(
        _minimal(
          layers: [
            {'name': 'beach', 'depth': 0.4, 'motion': 'shore_shader'},
          ],
        ),
      );
      rejects(
        _minimal(
          layers: [
            {'name': 'fish', 'depth': 0.2, 'motion': 'leap'},
          ],
        ),
      );
      rejects(
        _minimal(
          layers: [
            {'name': 'tree', 'depth': 1, 'motion': 'sway'},
          ],
        ),
      );
    });
  });

  group('liveSceneIdsIn', () {
    test('finds scenes by their bundled scene.json only', () {
      expect(
        liveSceneIdsIn([
          'assets/live/seaside-bay/scene.json',
          'assets/live/seaside-bay/layer_sky.webp',
          'assets/live/garden-pond/layer_sky.webp',
          'assets/live/scene.json',
          'assets/live/a/b/scene.json',
          'assets/images/scenes/seaside-bay_full.webp',
        ]),
        {'seaside-bay'},
      );
    });
  });

  group('LiveLayer bob', () {
    test("keeps Rocky bay's buoy when a layer gives no bob", () {
      final buoy = LiveSceneSpec.fromJson(_bundled('seaside-bay')).layers
          .firstWhere((l) => l.motion == LiveMotion.bob);
      expect((buoy.bobPx, buoy.bobLean, buoy.bobPeriod), (4, 0.04, 3));
    });

    test('reads a gentler bob for a moored boat', () {
      final layer = LiveLayer.fromJson(const {
        'name': 'boat',
        'depth': 0.3,
        'motion': 'bob',
        'bob': {'px': 3, 'lean': 0.01, 'period_s': 5},
      });
      expect((layer.bobPx, layer.bobLean, layer.bobPeriod), (3, 0.01, 5));
    });

    test('rejects a bob that is not an object or has no period', () {
      for (final bob in [
        5,
        {'period_s': 0},
      ]) {
        expect(
          () => LiveLayer.fromJson({
            'name': 'boat',
            'depth': 0.3,
            'motion': 'bob',
            'bob': bob,
          }),
          throwsFormatException,
        );
      }
    });
  });

  group('neck', () {
    test('reads a neck and refuses a neck layer without one', () {
      final layer = LiveLayer.fromJson(const {
        'name': 'heron_neck',
        'depth': 0.4,
        'motion': 'neck',
        'neck': {'px': 8, 'period_s': 11, 'phase': 0.4, 'look': true},
      });
      expect(layer.motion, LiveMotion.neck);
      expect(layer.neck!.px, 8);
      expect(layer.neck!.look, isTrue);
      expect(layer.neck!.bobPx, 0);
      expect(
        () => LiveLayer.fromJson(const {
          'name': 'heron_neck',
          'depth': 0.4,
          'motion': 'neck',
        }),
        throwsFormatException,
      );
    });

    test('sways between -1 and 1 and a looking neck holds each side', () {
      const even = LiveNeck(periodSeconds: 8);
      const looking = LiveNeck(periodSeconds: 8, shape: LiveNeckShape.look);
      for (var t = 0.0; t < 16; t += 0.1) {
        expect(liveNeckSway(t, even).abs(), lessThanOrEqualTo(1));
        expect(liveNeckSway(t, looking).abs(), lessThanOrEqualTo(1.0001));
      }
      // A quarter of the way past a side, the looking neck is still nearly
      // there while the even one has come back noticeably.
      expect(liveNeckSway(2 + 0.8, looking), greaterThan(0.95));
      expect(liveNeckSway(2 + 0.8, even), lessThan(0.85));
    });

    test('a reach rests half the time and only goes one way', () {
      const reach = LiveNeck(periodSeconds: 8, shape: LiveNeckShape.reach);
      var resting = 0;
      for (var t = 0.0; t < 8; t += 0.1) {
        final f = liveNeckSway(t, reach);
        expect(f, inInclusiveRange(0, 1));
        if (f == 0) resting++;
      }
      expect(resting, greaterThanOrEqualTo(38));
    });

    test('the root of the neck never moves, the head moves fully', () {
      expect(liveNeckWeight(0, 0.4), 0);
      expect(liveNeckWeight(0.4, 0.4), 0);
      expect(liveNeckWeight(1, 0.4), 1);
      expect(liveNeckWeight(0.7, 0.4), inExclusiveRange(0, 1));
    });

    test('measures the root from the edge that joins the body', () {
      const box = Rect.fromLTWH(100, 200, 50, 100);
      expect(LiveNeckBase.bottom.reach(box, 120, 300), 0);
      expect(LiveNeckBase.top.reach(box, 120, 200), 0);
      expect(LiveNeckBase.top.reach(box, 120, 300), 1);
      expect(LiveNeckBase.right.reach(box, 150, 250), 0);
      expect(LiveNeckBase.left.reach(box, 125, 250), 0.5);
      expect(LiveNeck.fromJson(const {'base': 'top'}).base, LiveNeckBase.top);
      expect(
        () => LiveNeck.fromJson(const {'base': 'middle'}),
        throwsFormatException,
      );
    });

    test('reads a shape and a direction, and refuses an unknown shape', () {
      final n = LiveNeck.fromJson(const {
        'shape': 'reach',
        'dir': [1, 0.5],
        'root': 0.3,
      });
      expect(n.shape, LiveNeckShape.reach);
      expect(n.dir, const Offset(1, 0.5));
      expect(n.root, 0.3);
      expect(
        () => LiveNeck.fromJson(const {'shape': 'spin'}),
        throwsFormatException,
      );
    });

    test('Village pond has moving necks for its birds', () {
      final spec = LiveSceneSpec.fromJson(_bundled('animals-pond'));
      final necks = spec.layers.where((l) => l.motion == LiveMotion.neck);
      expect(necks.length, greaterThanOrEqualTo(3));
      expect(spec.layers.where((l) => l.rings != null), isNotEmpty);
    });
  });

  group('rings', () {
    test('each ring ages from 0 to 1 and they are spread apart', () {
      const r = LiveRings(at: Offset(10, 10));
      expect(liveRingAge(0, r, 0), 0);
      expect(liveRingAge(0, r, 1), 0.5);
      expect(liveRingAge(3.9, r, 0), closeTo(0.975, 1e-9));
      expect(liveRingAge(4, r, 0), 0);
    });

    test('refuses rings without a position', () {
      expect(
        () => LiveLayer.fromJson(const {
          'name': 'diver',
          'depth': 0.3,
          'motion': 'rigid',
          'rings': {'radius': 40},
        }),
        throwsFormatException,
      );
    });
  });

  group('liveHoverOffset', () {
    test('stays put when motion is off', () {
      for (final t in [0.0, 1.3, 7.9]) {
        expect(liveHoverOffset(t, 0), Offset.zero);
      }
    });

    test('drifts gently and comes back every 12 seconds', () {
      for (var t = 0.0; t < 24; t += 0.05) {
        final o = liveHoverOffset(t, 1);
        expect(o.dx.abs(), lessThanOrEqualTo(9.0001));
        expect(o.dy.abs(), lessThanOrEqualTo(4.5001));
      }
      final a = liveHoverOffset(2.5, 1);
      final b = liveHoverOffset(14.5, 1);
      expect((a - b).distance, lessThan(1e-6));
      expect(liveHoverOffset(3, 1).dx, closeTo(9, 1e-6));
    });

    test('is read from scene.json as "hover"', () {
      expect(LiveMotion.parse('hover'), LiveMotion.hover);
      expect(
        LiveSceneSpec.fromJson(_bundled('garden-pond')).layers
            .firstWhere((l) => l.name == 'dragonfly')
            .motion,
        LiveMotion.hover,
      );
    });
  });

  group('effects', () {
    Map<String, dynamic> withEffects(List<Object?> effects) => {
      ..._minimal(
        layers: [
          {'name': 'sky', 'depth': 0, 'motion': 'sky_drift'},
          {'name': 'train', 'depth': 0.35, 'motion': 'rigid'},
        ],
      ),
      'effects': effects,
    };

    test('a scene without effects has none', () {
      expect(LiveSceneSpec.fromJson(_minimal()).effects, isEmpty);
    });

    test('reads steam, dust and a flock with their defaults', () {
      final spec = LiveSceneSpec.fromJson(
        withEffects([
          {
            'type': 'smoke',
            'after': 'train',
            'at': [240, 1500],
            'travel': [180, -40],
            'color': '#f0f0f0',
          },
          {
            'type': 'dust',
            'after': 'train',
            'area': [
              [0, 0],
              [100, 0],
              [100, 100],
            ],
          },
          {
            'type': 'birds',
            'after': 'sky',
            'from': [-60, 400],
            'to': [1700, 300],
          },
        ]),
      );
      final [smoke, dust, birds] = spec.effects;
      expect(smoke, isA<LiveSmoke>());
      smoke as LiveSmoke;
      expect(smoke.after, 'train');
      expect(smoke.at, const Offset(240, 1500));
      expect(smoke.travel, const Offset(180, -40));
      expect(smoke.color, const Color(0xFFF0F0F0));
      expect(smoke.count, 8);
      expect(dust, isA<LiveDust>());
      expect((dust as LiveDust).count, 40);
      expect(birds, isA<LiveBirds>());
      expect((birds as LiveBirds).everyMin, 30);
    });

    test('refuses an effect after a layer the scene does not have', () {
      expect(
        () => LiveSceneSpec.fromJson(
          withEffects([
            {
              'type': 'smoke',
              'after': 'engine',
              'at': [0, 0],
            },
          ]),
        ),
        throwsFormatException,
      );
    });

    test('refuses unknown types, bad colours and short dust areas', () {
      for (final bad in [
        {'type': 'rain', 'after': 'sky'},
        {
          'type': 'smoke',
          'after': 'sky',
          'at': [0, 0],
          'color': 'white',
        },
        {
          'type': 'smoke',
          'after': 'sky',
          'at': [0, 0],
          'opacity': 2,
        },
        {
          'type': 'dust',
          'after': 'sky',
          'area': [
            [0, 0],
            [1, 1],
          ],
        },
        {
          'type': 'birds',
          'after': 'sky',
          'from': [0, 0],
          'to': [1, 0],
          'duration_s': 10,
          'every_s': [5, 20],
        },
      ]) {
        expect(
          () => LiveSceneSpec.fromJson(withEffects([bad])),
          throwsFormatException,
          reason: '$bad',
        );
      }
    });

    test('dust knows what is inside its beam', () {
      const d = LiveDust(
        'sky',
        area: [Offset.zero, Offset(100, 0), Offset(0, 100)],
      );
      expect(d.contains(const Offset(10, 10)), isTrue);
      expect(d.contains(const Offset(90, 90)), isFalse);
    });
  });

  group('liveSmokePuffs', () {
    const s = LiveSmoke(
      'train',
      at: Offset(100, 500),
      travel: Offset(0, -200),
      radiusFrom: 10,
      radiusTo: 50,
    );

    test('keeps count puffs, each fading in and away', () {
      for (final t in [0.0, 1.3, 7.9, 600.0]) {
        final puffs = liveSmokePuffs(s, t);
        expect(puffs, hasLength(8));
        for (final p in puffs) {
          expect(p.alpha, inInclusiveRange(0, s.opacity));
          expect(p.radius, inInclusiveRange(10, 50));
          expect((p.centre - s.at).distance, lessThan(200 + 10 + 12 + 1));
        }
      }
    });

    test('a puff rises as it ages and is the same on every frame', () {
      final early = liveSmokePuffs(s, 0.6).first;
      final later = liveSmokePuffs(s, 3).first;
      expect(later.centre.dy, lessThan(early.centre.dy));
      expect(later.radius, greaterThan(early.radius));
      expect(liveSmokePuffs(s, 3).first, later);
    });
  });

  group('liveDustMotes', () {
    const d = LiveDust(
      'sky',
      area: [Offset.zero, Offset(400, 0), Offset(400, 400), Offset(0, 400)],
      drift: Offset.zero,
      wander: 0,
      count: 30,
    );

    test('motes start in the beam and glow no brighter than asked', () {
      for (final t in [0.0, 4.2, 99.0]) {
        final motes = liveDustMotes(d, t);
        expect(motes, isNotEmpty);
        for (final m in motes) {
          expect(d.contains(m.centre), isTrue);
          expect(m.alpha, inInclusiveRange(0, d.opacity));
          expect(m.radius, inInclusiveRange(d.sizeFrom, d.sizeTo));
        }
      }
    });

    test('changes slowly: no flicker from one frame to the next', () {
      final a = liveDustMotes(d, 10);
      final b = liveDustMotes(d, 10 + 1 / 60);
      for (var i = 0; i < a.length; i++) {
        expect((a[i].alpha - b[i].alpha).abs(), lessThan(0.02));
      }
    });
  });

  group('liveBirdsFlight', () {
    const b = LiveBirds(
      'sky',
      from: Offset(-50, 300),
      to: Offset(1700, 300),
      firstSeconds: 8,
      everyMin: 30,
      everyMax: 50,
    );

    test('the first flock crosses at first_s for duration_s', () {
      expect(liveBirdsFlight(b, 7.9), isNull);
      expect(liveBirdsFlight(b, 8)!.u, 0);
      expect(liveBirdsFlight(b, 11)!.u, closeTo(0.5, 1e-9));
      expect(liveBirdsFlight(b, 14.5), isNull);
    });

    test('then crosses again every 30 to 50 seconds', () {
      final starts = <double>[];
      var flying = false;
      for (var t = 0.0; t < 600; t += 0.05) {
        final f = liveBirdsFlight(b, t);
        if (f != null && !flying) starts.add(t);
        flying = f != null;
      }
      expect(starts.length, greaterThan(10));
      for (var i = 1; i < starts.length; i++) {
        expect(starts[i] - starts[i - 1], inInclusiveRange(29.9, 50.1));
      }
    });

    test('the flock flies in a V behind its leader', () {
      final birds = liveBirdPositions(b, 0.5, 0);
      expect(birds, hasLength(5));
      for (final bird in birds.skip(1)) {
        expect(bird.dx, lessThan(birds.first.dx));
      }
      expect(birds[1].dx, birds[2].dx);
      expect(birds[1].dy, isNot(birds[2].dy));
    });
  });

  group('hasLiveScene', () {
    tearDown(() => LiveSceneCatalog.ids = const {});

    test('is true for a bundled scene when living pictures are on', () {
      LiveSceneCatalog.ids = {'seaside-bay'};
      expect(hasLiveScene('seaside-bay', enabled: true), isTrue);
    });

    test('is false for a scene without a scene.json', () {
      LiveSceneCatalog.ids = {'seaside-bay'};
      expect(hasLiveScene('garden-pond', enabled: true), isFalse);
    });

    test('is false when living pictures are off', () {
      LiveSceneCatalog.ids = {'seaside-bay'};
      // Tests run without GM_REDESIGN, so living pictures are off here.
      expect(gmLiveScene, isFalse);
      expect(hasLiveScene('seaside-bay'), isFalse);
    });

    test('the catalog reads the bundled asset manifest', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await LiveSceneCatalog.load();
      expect(LiveSceneCatalog.ids, contains('seaside-bay'));
      expect(hasLiveScene('seaside-bay', enabled: true), isTrue);
      expect(LiveSceneCatalog.ids, contains('garden-pond'));
      expect(LiveSceneCatalog.ids, contains('travel-ferry'));
      expect(LiveSceneCatalog.ids, contains('animals-pond'));
      expect(LiveSceneCatalog.ids, contains('animals-safari'));
      expect(LiveSceneCatalog.ids, contains('home-laundry'));
      expect(LiveSceneCatalog.ids, contains('home-porch'));
      expect(LiveSceneCatalog.ids, contains('garden-mountain'));
      expect(LiveSceneCatalog.ids, contains('kitchen-fifties'));
      expect(LiveSceneCatalog.ids, contains('kitchen-seaside'));
      expect(LiveSceneCatalog.ids, contains('music-bandstand'));
      expect(LiveSceneCatalog.ids, contains('music-hall'));
      expect(LiveSceneCatalog.ids, contains('travel-station'));
      expect(LiveSceneCatalog.ids, contains('work-carpenter'));
      expect(LiveSceneCatalog.ids, contains('work-farm'));
      expect(hasLiveScene('home-living', enabled: true), isFalse);
    });
  });
}
