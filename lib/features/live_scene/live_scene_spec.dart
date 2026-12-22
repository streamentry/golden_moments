// What a living picture does, read from assets/live/<id>/scene.json.
// The file is written by the designer's scene pipeline (export_scene.py);
// layer boxes stay in layers.json next to it.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How a layer moves. Each value has a drawing routine in the painter.
enum LiveMotion {
  /// Clouds drift sideways; the layer repeats mirrored.
  skyDrift('sky_drift'),

  /// Moves only with the camera.
  rigid('rigid'),

  /// Ripples and glints through the sea shader.
  waterShader('water_shader'),

  /// Waves wash up the sand through the shore shader and its water field.
  shoreShader('shore_shader'),

  /// Bobs and leans on the swell.
  bob('bob'),

  /// Hangs in the air on a slow figure of eight, level, with a faint buzz
  /// (a dragonfly over the pond).
  hover('hover'),

  /// A neck and head (cut from a body that stays put) that sway from the
  /// base of the neck, now and then turning to look the other way.
  neck('neck'),

  /// Hidden, then now and then leaps out of the water and dives back.
  leap('leap'),

  /// Bends from its roots (the bottom of the layer) in the wind.
  bend('bend'),

  /// Swings from a pivot outside the picture, leaves fluttering.
  sway('sway');

  new(this.key);

  /// The name used in scene.json.
  final String key;

  static LiveMotion parse(String key) => values.firstWhere(
    (m) => m.key == key,
    orElse: () => throw FormatException('Unknown motion "$key"'),
  );
}

/// The leap of an animal out of the water, in canvas pixels, relative to
/// the centre of where it is painted.
@immutable
class LiveLeap {
  const new({
    required this.firstSeconds,
    required this.everyMin,
    required this.everyMax,
    required this.duration,
    required this.waterline,
    required this.fromDx,
    required this.toDx,
    required this.baseDy,
    required this.rise,
    required this.angleFrom,
    required this.angleTo,
    required this.exitDx,
    required this.entryDx,
    this.soundOut,
    this.soundIn,
  });

  factory fromJson(Map<String, dynamic> j) {
    final every = _pair(j['every_s'], 'every_s');
    final angle = _pair(j['angle'], 'angle');
    return LiveLeap(
      firstSeconds: _num(j['first_s'], 'first_s'),
      everyMin: every.$1,
      everyMax: every.$2,
      duration: _num(j['duration_s'], 'duration_s'),
      waterline: _num(j['waterline_y'], 'waterline_y'),
      fromDx: _num(j['from_dx'], 'from_dx'),
      toDx: _num(j['to_dx'], 'to_dx'),
      baseDy: _num(j['base_dy'], 'base_dy'),
      rise: _num(j['rise'], 'rise'),
      angleFrom: angle.$1,
      angleTo: angle.$2,
      exitDx: _num(j['exit_dx'], 'exit_dx'),
      entryDx: _num(j['entry_dx'], 'entry_dx'),
      soundOut: j['sound_out'] as String?,
      soundIn: j['sound_in'] as String?,
    );
  }

  final double firstSeconds;
  final double everyMin;
  final double everyMax;
  final double duration;

  /// The sea surface; the animal is hidden below it.
  final double waterline;
  final double fromDx;
  final double toDx;
  final double baseDy;

  /// Height of the arc: dy = baseDy - rise * u * (1 - u).
  final double rise;
  final double angleFrom;
  final double angleTo;
  final double exitDx;
  final double entryDx;
  final String? soundOut;
  final String? soundIn;

  ({Offset centre, double angle}) pose(Rect painted, double u) => (
    centre:
        painted.center +
        Offset(fromDx + (toDx - fromDx) * u, baseDy - rise * u * (1 - u)),
    angle: angleFrom + (angleTo - angleFrom) * u,
  );

  Offset exitPoint(Rect painted) =>
      Offset(painted.center.dx + exitDx, waterline);
  Offset entryPoint(Rect painted) =>
      Offset(painted.center.dx + entryDx, waterline);
}

/// How a neck's head travels over one cycle.
enum LiveNeckShape {
  /// Evenly to one side and back to the other.
  sway('sway'),

  /// Holds one side, turns, holds the other (a heron looking about).
  look('look'),

  /// Rests, then reaches out along [LiveNeck.dir] and draws back (a swan
  /// stretching to the water, a duck dabbling).
  reach('reach');

  new(this.json);

  final String json;

  static LiveNeckShape parse(String s) => values.firstWhere(
    (v) => v.json == s,
    orElse: () => throw FormatException('Unknown neck shape "$s"'),
  );
}

/// The edge of a neck layer that joins the body and stays still: the
/// bottom for a bird's neck, the top for an elephant's trunk, a side for an
/// ear.
enum LiveNeckBase {
  bottom('bottom'),
  top('top'),
  left('left'),
  right('right');

  new(this.json);

  final String json;

  static LiveNeckBase parse(String s) => values.firstWhere(
    (v) => v.json == s,
    orElse: () => throw FormatException('Unknown neck base "$s"'),
  );

  /// How far a point is from this edge of [box], 0 at the edge, 1 at the
  /// opposite one.
  double reach(Rect box, double x, double y) {
    final f = switch (this) {
      bottom => (box.bottom - y) / box.height,
      top => (y - box.top) / box.height,
      left => (x - box.left) / box.width,
      right => (box.right - x) / box.width,
    };
    return f.clamp(0.0, 1.0);
  }
}

/// How a [LiveMotion.neck] layer moves; distances are canvas pixels.
@immutable
class LiveNeck {
  const new({
    this.px = 6,
    this.periodSeconds = 9,
    this.phase = 0,
    this.shape = LiveNeckShape.sway,
    this.dir = const Offset(1, 0),
    this.root = 0.4,
    this.base = LiveNeckBase.bottom,
    this.bobPx = 0,
    this.bobPeriodSeconds = 3,
  });

  factory fromJson(Map<String, dynamic> j) {
    final period = j['period_s'] == null
        ? 9.0
        : _num(j['period_s'], 'neck.period_s');
    final bobPeriod = j['bob_period_s'] == null
        ? 3.0
        : _num(j['bob_period_s'], 'neck.bob_period_s');
    if (period <= 0 || bobPeriod <= 0) {
      throw const FormatException('neck periods must be above 0');
    }
    final root = j['root'] == null ? 0.4 : _num(j['root'], 'neck.root');
    if (root < 0 || root >= 1) {
      throw const FormatException('neck.root must be from 0 to below 1');
    }
    final dir = j['dir'] == null ? (1.0, 0.0) : _pair(j['dir'], 'neck.dir');
    final shape = j['shape'] is String
        ? LiveNeckShape.parse(j['shape'] as String)
        : j['look'] == true
        ? LiveNeckShape.look
        : LiveNeckShape.sway;
    return LiveNeck(
      px: j['px'] == null ? 6 : _num(j['px'], 'neck.px'),
      periodSeconds: period,
      phase: j['phase'] == null ? 0 : _num(j['phase'], 'neck.phase'),
      shape: shape,
      dir: Offset(dir.$1, dir.$2),
      root: root,
      base: j['base'] is String
          ? LiveNeckBase.parse(j['base'] as String)
          : LiveNeckBase.bottom,
      bobPx: j['bob_px'] == null ? 0 : _num(j['bob_px'], 'neck.bob_px'),
      bobPeriodSeconds: bobPeriod,
    );
  }

  /// How far the head travels.
  final double px;
  final double periodSeconds;

  /// Where in its cycle the neck starts, 0–1, so animals do not move together.
  final double phase;
  final LiveNeckShape shape;

  /// Which way the head travels, in canvas pixels (x right, y down): along
  /// it for a reach, along it and back the other way for a sway or a look.
  final Offset dir;

  /// The lowest part of the layer, as a fraction of its height, that stays
  /// still, so the cut where the neck meets the body never opens.
  final double root;

  /// Which edge of the layer joins the body; [root] is measured from it.
  final LiveNeckBase base;

  /// The body's bob, so the neck rides with a swimming bird; 0 on land.
  final double bobPx;
  final double bobPeriodSeconds;

  bool get look => shape == LiveNeckShape.look;
}

/// Rings that spread out on the water from a point and fade, one after
/// another (where a bird dived); canvas pixels.
@immutable
class LiveRings {
  const new({
    required this.at,
    this.radius = 60,
    this.squash = 0.28,
    this.periodSeconds = 4,
    this.count = 2,
  });

  factory fromJson(Map<String, dynamic> j) {
    final at = _pair(j['at'], 'rings.at');
    final period = j['period_s'] == null
        ? 4.0
        : _num(j['period_s'], 'rings.period_s');
    final count = j['count'] == null
        ? 2
        : _num(j['count'], 'rings.count').round();
    if (period <= 0 || count < 1) {
      throw const FormatException('rings need a period above 0 and a count');
    }
    return LiveRings(
      at: Offset(at.$1, at.$2),
      radius: j['radius'] == null ? 60 : _num(j['radius'], 'rings.radius'),
      squash: j['squash'] == null ? 0.28 : _num(j['squash'], 'rings.squash'),
      periodSeconds: period,
      count: count,
    );
  }

  final Offset at;
  final double radius;

  /// Height over width: water seen from the side.
  final double squash;
  final double periodSeconds;
  final int count;
}

/// Something drawn over a layer that is not a layer of the painting: puffs
/// of steam, motes of dust in a sunbeam, a small flock crossing the sky.
/// Positions are canvas pixels; it moves with the layer it is drawn after.
@immutable
sealed class LiveEffect {
  const new(this.after);

  /// Parses one entry of scene.json's "effects".
  factory fromJson(Map<String, dynamic> j) {
    final after = j['after'];
    if (after is! String || after.isEmpty) {
      throw const FormatException('An effect has no "after" layer');
    }
    return switch (j['type']) {
      'smoke' => LiveSmoke.fromJson(after, j),
      'dust' => LiveDust.fromJson(after, j),
      'birds' => LiveBirds.fromJson(after, j),
      final t => throw FormatException('Unknown effect "$t"'),
    };
  }

  /// The layer it is drawn just after (so just in front of).
  final String after;
}

/// Steam or smoke: soft puffs born near [at] that travel along [travel],
/// grow from [radiusFrom] to [radiusTo] and fade, [count] at a time,
/// each living [periodSeconds].
final class LiveSmoke extends LiveEffect {
  const new(
    super.after, {
    required this.at,
    this.spread = const Offset(10, 4),
    this.travel = const Offset(0, -160),
    this.radiusFrom = 14,
    this.radiusTo = 60,
    this.periodSeconds = 6,
    this.count = 8,
    this.sway = 12,
    this.opacity = 0.35,
    this.color = const Color(0xFFFFFFFF),
  });

  factory fromJson(String after, Map<String, dynamic> j) {
    final at = _pair(j['at'], 'smoke.at');
    final spread = _pairOr(j['spread'], 'smoke.spread', (10, 4));
    final travel = _pairOr(j['travel'], 'smoke.travel', (0, -160));
    final radius = _pairOr(j['radius'], 'smoke.radius', (14, 60));
    final period = _numOr(j['period_s'], 'smoke.period_s', 6);
    final count = _numOr(j['count'], 'smoke.count', 8).round();
    if (period <= 0 || count < 1 || radius.$1 <= 0 || radius.$2 <= 0) {
      throw const FormatException(
        'smoke needs a period, a count and radii above 0',
      );
    }
    return LiveSmoke(
      after,
      at: Offset(at.$1, at.$2),
      spread: Offset(spread.$1, spread.$2),
      travel: Offset(travel.$1, travel.$2),
      radiusFrom: radius.$1,
      radiusTo: radius.$2,
      periodSeconds: period,
      count: count,
      sway: _numOr(j['sway'], 'smoke.sway', 12),
      opacity: _opacity(j['opacity'], 'smoke.opacity', 0.35),
      color: _color(j['color'], const Color(0xFFFFFFFF)),
    );
  }

  final Offset at;

  /// How far from [at] a puff may be born, each way.
  final Offset spread;

  /// Where a puff goes over its life.
  final Offset travel;
  final double radiusFrom;
  final double radiusTo;
  final double periodSeconds;
  final int count;

  /// How far a puff wanders sideways as it goes.
  final double sway;
  final double opacity;
  final Color color;
}

/// Motes of dust floating in a sunbeam: [count] specks inside the polygon
/// [area], each drifting along [drift] over its life and glowing in and out.
final class LiveDust extends LiveEffect {
  const new(
    super.after, {
    required this.area,
    this.count = 40,
    this.sizeFrom = 1.5,
    this.sizeTo = 3.5,
    this.drift = const Offset(8, -26),
    this.lifeSeconds = 10,
    this.wander = 6,
    this.opacity = 0.6,
    this.color = const Color(0xFFFFF4D6),
  });

  factory fromJson(String after, Map<String, dynamic> j) {
    final raw = j['area'];
    if (raw is! List || raw.length < 3) {
      throw const FormatException('dust.area needs three points or more');
    }
    final area = [
      for (final p in raw)
        () {
          final q = _pair(p, 'dust.area');
          return Offset(q.$1, q.$2);
        }(),
    ];
    final size = _pairOr(j['size'], 'dust.size', (1.5, 3.5));
    final drift = _pairOr(j['drift'], 'dust.drift', (8, -26));
    final life = _numOr(j['life_s'], 'dust.life_s', 10);
    final count = _numOr(j['count'], 'dust.count', 40).round();
    if (life <= 0 || count < 1 || size.$1 <= 0 || size.$2 < size.$1) {
      throw const FormatException('dust needs a life, a count and sizes');
    }
    return LiveDust(
      after,
      area: List.unmodifiable(area),
      count: count,
      sizeFrom: size.$1,
      sizeTo: size.$2,
      drift: Offset(drift.$1, drift.$2),
      lifeSeconds: life,
      wander: _numOr(j['wander'], 'dust.wander', 6),
      opacity: _opacity(j['opacity'], 'dust.opacity', 0.6),
      color: _color(j['color'], const Color(0xFFFFF4D6)),
    );
  }

  final List<Offset> area;
  final int count;
  final double sizeFrom;
  final double sizeTo;
  final Offset drift;
  final double lifeSeconds;
  final double wander;
  final double opacity;
  final Color color;

  /// Whether [p] is inside [area].
  bool contains(Offset p) {
    var inside = false;
    for (var i = 0, k = area.length - 1; i < area.length; k = i++) {
      final a = area[i];
      final b = area[k];
      if ((a.dy > p.dy) != (b.dy > p.dy) &&
          p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

/// A small flock in a V that now and then crosses from [from] to [to] in
/// [durationSeconds], first at [firstSeconds], then every [everyMin] to
/// [everyMax] seconds (start to start).
final class LiveBirds extends LiveEffect {
  const new(
    super.after, {
    required this.from,
    required this.to,
    this.arc = 0,
    this.firstSeconds = 8,
    this.everyMin = 30,
    this.everyMax = 50,
    this.durationSeconds = 6,
    this.count = 5,
    this.spacing = 34,
    this.size = 22,
    this.flapSeconds = 0.45,
    this.opacity = 0.85,
    this.color = const Color(0xFF3B2E2A),
  });

  factory fromJson(String after, Map<String, dynamic> j) {
    final from = _pair(j['from'], 'birds.from');
    final to = _pair(j['to'], 'birds.to');
    final every = _pairOr(j['every_s'], 'birds.every_s', (30, 50));
    final duration = _numOr(j['duration_s'], 'birds.duration_s', 6);
    final count = _numOr(j['count'], 'birds.count', 5).round();
    final flap = _numOr(j['flap_s'], 'birds.flap_s', 0.45);
    if (duration <= 0 || count < 1 || flap <= 0) {
      throw const FormatException(
        'birds need a duration, a count and a flap above 0',
      );
    }
    if (every.$1 < duration || every.$2 < every.$1) {
      throw const FormatException(
        'birds.every_s must be at least the flight, smallest first',
      );
    }
    return LiveBirds(
      after,
      from: Offset(from.$1, from.$2),
      to: Offset(to.$1, to.$2),
      arc: _numOr(j['arc'], 'birds.arc', 0),
      firstSeconds: _numOr(j['first_s'], 'birds.first_s', 8),
      everyMin: every.$1,
      everyMax: every.$2,
      durationSeconds: duration,
      count: count,
      spacing: _numOr(j['spacing'], 'birds.spacing', 34),
      size: _numOr(j['size'], 'birds.size', 22),
      flapSeconds: flap,
      opacity: _opacity(j['opacity'], 'birds.opacity', 0.85),
      color: _color(j['color'], const Color(0xFF3B2E2A)),
    );
  }

  final Offset from;
  final Offset to;

  /// How far the flight path rises at its middle.
  final double arc;
  final double firstSeconds;
  final double everyMin;
  final double everyMax;
  final double durationSeconds;
  final int count;

  /// Gap between birds in the V.
  final double spacing;

  /// Wingspan.
  final double size;

  /// One wingbeat.
  final double flapSeconds;
  final double opacity;
  final Color color;
}

/// One layer of a living picture, back to front.
@immutable
class LiveLayer {
  const new({
    required this.name,
    required this.depth,
    required this.motion,
    this.bendPx = 22,
    this.pivot = Offset.zero,
    this.bobPx = 4,
    this.bobLean = 0.04,
    this.bobPeriod = 3,
    this.neck,
    this.rings,
    this.water,
    this.leap,
  });

  factory fromJson(Map<String, dynamic> j) {
    final name = j['name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('A layer has no name');
    }
    final motion = LiveMotion.parse(j['motion'] as String? ?? '');
    final pivot = j['pivot'] == null ? null : _pair(j['pivot'], 'pivot');
    final water = j['water'] as String?;
    final leap = j['leap'];
    if (motion == LiveMotion.shoreShader && water == null) {
      throw FormatException('Layer "$name": shore_shader needs "water"');
    }
    if (motion == LiveMotion.leap && leap is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": leap needs "leap"');
    }
    final bob = j['bob'];
    if (bob != null && bob is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": "bob" must be an object');
    }
    final period = bob is Map<String, dynamic> && bob['period_s'] != null
        ? _num(bob['period_s'], 'bob.period_s')
        : 3.0;
    if (period <= 0) {
      throw FormatException('Layer "$name": bob.period_s must be above 0');
    }
    final neck = j['neck'];
    if (motion == LiveMotion.neck && neck is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": neck needs "neck"');
    }
    final rings = j['rings'];
    if (rings != null && rings is! Map<String, dynamic>) {
      throw FormatException('Layer "$name": "rings" must be an object');
    }
    if (motion == LiveMotion.sway && pivot == null) {
      throw FormatException('Layer "$name": sway needs "pivot"');
    }
    return LiveLayer(
      name: name,
      depth: _num(j['depth'], 'depth'),
      motion: motion,
      bendPx: j['bend_px'] == null ? 22 : _num(j['bend_px'], 'bend_px'),
      pivot: pivot == null ? Offset.zero : Offset(pivot.$1, pivot.$2),
      bobPx: bob is Map<String, dynamic> && bob['px'] != null
          ? _num(bob['px'], 'bob.px')
          : 4,
      bobLean: bob is Map<String, dynamic> && bob['lean'] != null
          ? _num(bob['lean'], 'bob.lean')
          : 0.04,
      bobPeriod: period,
      neck: neck is Map<String, dynamic> ? LiveNeck.fromJson(neck) : null,
      rings: rings is Map<String, dynamic> ? LiveRings.fromJson(rings) : null,
      water: water,
      leap: leap is Map<String, dynamic> ? LiveLeap.fromJson(leap) : null,
    );
  }

  final String name;

  /// How far the layer travels with the camera: 0 still, 1 nearest.
  final double depth;
  final LiveMotion motion;

  /// How far the tips of bending plants sway, in canvas pixels.
  final double bendPx;

  /// Where swaying branches hang from, in canvas pixels.
  final Offset pivot;

  /// For [LiveMotion.bob]: how far it rises and falls (canvas pixels), how
  /// far it leans (radians) and how long one swell takes (seconds). The
  /// defaults are Rocky bay's buoy; a moored boat moves less and slower.
  final double bobPx;
  final double bobLean;
  final double bobPeriod;

  /// For [LiveMotion.neck].
  final LiveNeck? neck;

  /// Rings on the water drawn under this layer, whatever its motion.
  final LiveRings? rings;

  /// The water field image for [LiveMotion.shoreShader].
  final String? water;
  final LiveLeap? leap;
}

/// A sound now and then (a bird call), picked by [weight].
@immutable
class LiveAccent {
  const new(this.file, this.weight);

  final String file;
  final int weight;
}

/// Everything a living picture does, from its scene.json.
@immutable
class LiveSceneSpec {
  const new({
    required this.id,
    required this.layers,
    this.driftX = 0.028,
    this.driftY = 0.0053,
    this.breath = 0.0093,
    this.bgm,
    this.ambience,
    this.accents = const [],
    this.accentEveryMin = 9,
    this.accentEveryMax = 25,
    this.accentVolumeMin = 0.15,
    this.accentVolumeMax = 0.7,
    this.accentBalance = 0.7,
    this.effects = const [],
  });

  /// Parses scene.json (schema version 1). Throws [FormatException] when
  /// the file is not one this app can play.
  factory fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) {
      throw FormatException('Unsupported scene.json version ${j['version']}');
    }
    final id = j['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('scene.json has no id');
    }
    final rawLayers = j['layers'];
    if (rawLayers is! List || rawLayers.isEmpty) {
      throw const FormatException('scene.json has no layers');
    }
    final layers = [
      for (final l in rawLayers) LiveLayer.fromJson(l as Map<String, dynamic>),
    ];
    if (layers.map((l) => l.name).toSet().length != layers.length) {
      throw const FormatException('scene.json repeats a layer name');
    }
    final rawEffects = j['effects'];
    if (rawEffects != null && rawEffects is! List) {
      throw const FormatException('"effects" must be a list');
    }
    final effects = [
      for (final e in (rawEffects as List?) ?? const [])
        LiveEffect.fromJson(e as Map<String, dynamic>),
    ];
    final names = {for (final l in layers) l.name};
    for (final e in effects) {
      if (!names.contains(e.after)) {
        throw FormatException('An effect is drawn after no layer "${e.after}"');
      }
    }
    final camera = (j['camera'] as Map<String, dynamic>?) ?? const {};
    final audio = (j['audio'] as Map<String, dynamic>?) ?? const {};
    final every = audio['accent_every_s'] == null
        ? (9.0, 25.0)
        : _pair(audio['accent_every_s'], 'accent_every_s');
    final volume = audio['accent_volume'] == null
        ? (0.15, 0.7)
        : _pair(audio['accent_volume'], 'accent_volume');
    return LiveSceneSpec(
      id: id,
      layers: List.unmodifiable(layers),
      driftX: _num(camera['drift_x'] ?? 0.028, 'drift_x'),
      driftY: _num(camera['drift_y'] ?? 0.0053, 'drift_y'),
      breath: _num(camera['breath'] ?? 0.0093, 'breath'),
      bgm: audio['bgm'] as String?,
      ambience: audio['ambience'] as String?,
      accents: List.unmodifiable([
        for (final a in (audio['accents'] as List?) ?? const [])
          LiveAccent(
            (a as Map<String, dynamic>)['file'] as String,
            (a['weight'] as num? ?? 1).toInt(),
          ),
      ]),
      accentEveryMin: every.$1,
      accentEveryMax: every.$2,
      accentVolumeMin: volume.$1,
      accentVolumeMax: volume.$2,
      accentBalance: _num(audio['accent_balance'] ?? 0.7, 'accent_balance'),
      effects: List.unmodifiable(effects),
    );
  }

  final String id;
  final List<LiveLayer> layers;

  /// Camera drift sideways and up, as a fraction of the screen.
  final double driftX;
  final double driftY;

  /// Extra zoom of the nearest layer at the top of each breath.
  final double breath;
  final String? bgm;
  final String? ambience;
  final List<LiveAccent> accents;
  final double accentEveryMin;
  final double accentEveryMax;
  final double accentVolumeMin;
  final double accentVolumeMax;
  final double accentBalance;

  /// Steam, dust and flocks, each drawn after its layer.
  final List<LiveEffect> effects;

  /// The leaping layer, if the picture has one.
  LiveLayer? get leaper {
    for (final l in layers) {
      if (l.motion == LiveMotion.leap) return l;
    }
    return null;
  }
}

/// The bundled folder of a living picture.
String liveSceneDir(String sceneId) => 'assets/live/$sceneId';

/// The scene ids that have a bundled scene.json among [assets].
Set<String> liveSceneIdsIn(Iterable<String> assets) {
  final pattern = RegExp(r'^assets/live/([a-z0-9-]+)/scene\.json$');
  return {
    for (final a in assets)
      if (pattern.firstMatch(a) case final m?) m.group(1)!,
  };
}

/// Living pictures bundled with the app, read once from the asset
/// manifest at start-up.
abstract final class LiveSceneCatalog {
  static Set<String> _ids = const {};

  /// Scene ids with a living picture.
  static Set<String> get ids => _ids;

  /// Reads the asset manifest. Leaves the catalog empty if it cannot.
  static Future<void> load([AssetBundle? bundle]) async {
    final manifest = await AssetManifest.loadFromAssetBundle(
      bundle ?? rootBundle,
    );
    _ids = liveSceneIdsIn(manifest.listAssets());
  }

  @visibleForTesting
  static set ids(Set<String> value) => _ids = value;
}

double _num(Object? v, String field) {
  if (v is num) return v.toDouble();
  throw FormatException('"$field" is not a number');
}

(double, double) _pair(Object? v, String field) {
  if (v is List && v.length == 2 && v.every((e) => e is num)) {
    return ((v[0] as num).toDouble(), (v[1] as num).toDouble());
  }
  throw FormatException('"$field" is not a pair of numbers');
}

double _numOr(Object? v, String field, double fallback) =>
    v == null ? fallback : _num(v, field);

(double, double) _pairOr(Object? v, String field, (double, double) fallback) =>
    v == null ? fallback : _pair(v, field);

double _opacity(Object? v, String field, double fallback) {
  final o = _numOr(v, field, fallback);
  if (o < 0 || o > 1) throw FormatException('"$field" must be from 0 to 1');
  return o;
}

/// A colour written "#rrggbb".
Color _color(Object? v, Color fallback) {
  if (v == null) return fallback;
  if (v is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) {
    return Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
  }
  throw FormatException('"$v" is not a colour like "#ffffff"');
}
