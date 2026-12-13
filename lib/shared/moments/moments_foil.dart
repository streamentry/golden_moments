import 'dart:ui' as ui;

import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The foil colours in the order they run round an edge.
const List<Color> momentsFoilColors = [
  gmMFoilCream,
  gmMFoilPink,
  gmMFoilLilac,
  gmMFoilSky,
  gmMFoilMint,
  gmMFoilCream,
];

/// Whether foil scene cards run their light sweep. Widget tests turn it off
/// (`flutter_test_config.dart`) so `pumpAndSettle` can settle; the app
/// leaves it on. Reduce Motion always stops it.
bool momentsFoilSweepEnabled = true;

/// Where the light sweep of a foil card is, 0..1 across the card, or null
/// while it rests between passes. One pass takes [gmMDurationFoilSweep],
/// then the card rests for [gmMDurationFoilRest].
double? momentsFoilSweepAt(double cycle) {
  const pass =
      gmMDurationFoilSweep / (gmMDurationFoilSweep + gmMDurationFoilRest);
  if (cycle > pass) return null;
  return Curves.easeInOut.transform(cycle / pass);
}

/// The light of a holographic card passing across it: a soft white core
/// with rainbow edges, moving from the top start corner to the bottom end
/// one. With [rim] it lights only a [rimWidth] edge of a [radius] rounded
/// box (the card's foil rim); otherwise it washes over the whole box.
class MomentsFoilSweepPainter extends CustomPainter {
  new({
    required this.cycle,
    this.rim = false,
    this.holo,
    this.radius = 0,
    this.rimWidth = 0,
  }) : super(repaint: cycle);

  final Animation<double> cycle;
  final bool rim;

  /// On the picture, the picture itself: the light shows only on its
  /// bright parts (sky, water, light on leaves and petals), as if only
  /// those were printed in foil. Nothing shines until it is decoded.
  final ui.Image? holo;
  final double radius;
  final double rimWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final at = momentsFoilSweepAt(cycle.value);
    if (at == null) return;
    final box = Offset.zero & size;
    final diagonal = Offset(size.width, size.height);
    final unit = diagonal / diagonal.distance;
    final band = diagonal.distance * gmMFoilSweepWidth;
    // From fully before the top start corner to fully past the bottom end.
    final centre = Offset.lerp(-unit * band, diagonal + unit * band, at)!;
    // On the picture: a soft white core with rainbow edges, added as light.
    // On the rim: the full rainbow at strength, so the foil visibly turns
    // vivid where the light is.
    final strength = rim ? gmMFoilSweepRimOpacity : gmMFoilSweepOpacity;
    Color w(Color c, double a) => c.withValues(alpha: a * strength);
    final shader = ui.Gradient.linear(
      centre - unit * band / 2,
      centre + unit * band / 2,
      rim
          ? [
              w(gmMFoilWashBlue, 0),
              w(gmMFoilWashBlue, 0.9),
              w(gmMFoilWashGreen, 1),
              w(gmMFoilWashYellow, 1),
              w(gmMFoilRimWhite, 1),
              w(gmMFoilWashPink, 1),
              w(gmMFoilWashViolet, 0.9),
              w(gmMFoilWashViolet, 0),
            ]
          // On the foil print: a full rainbow with a thin bright core.
          : [
              w(gmMFoilWashBlue, 0),
              w(gmMFoilWashBlue, 0.8),
              w(gmMFoilWashGreen, 1),
              w(gmMFoilWashYellow, 1),
              w(gmMFoilRimWhite, 1),
              w(gmMFoilWashPink, 1),
              w(gmMFoilWashViolet, 0.8),
              w(gmMFoilWashViolet, 0),
            ],
      const [0, 0.15, 0.3, 0.42, 0.5, 0.6, 0.8, 1],
      TileMode.decal,
    );
    final paint = Paint()
      ..shader = shader
      ..blendMode = rim ? BlendMode.srcOver : BlendMode.plus;
    if (!rim) {
      final picture = holo;
      if (picture == null) return;
      // The foil print: the picture's light parts as an alpha mask, drawn
      // the way the card shows the picture (cover), then the light kept
      // only inside it and added onto the card.
      final source = Size(picture.width.toDouble(), picture.height.toDouble());
      final fitted = applyBoxFit(BoxFit.cover, source, size);
      final src = Alignment.center.inscribe(
        fitted.source,
        Offset.zero & source,
      );
      canvas
        ..saveLayer(box, Paint()..blendMode = BlendMode.plus)
        ..drawImageRect(
          picture,
          src,
          box,
          Paint()
            ..filterQuality = FilterQuality.low
            ..colorFilter = const ColorFilter.matrix(_holoMask),
        )
        ..drawRect(
          box,
          Paint()
            ..shader = shader
            ..blendMode = BlendMode.srcIn,
        )
        ..restore();
      return;
    }
    if (rim) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          box.deflate(rimWidth / 2),
          Radius.circular(radius - rimWidth / 2),
        ),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = rimWidth,
      );
    } else {
      canvas.drawRect(box, paint);
    }
  }

  @override
  bool shouldRepaint(MomentsFoilSweepPainter old) =>
      old.cycle != cycle || old.rim != rim || old.holo != holo;
}

/// Turns a picture into its foil print: white, opaque where it is
/// brighter than [gmMFoilHoloFrom] and clear below it, over a short ramp
/// ([gmMFoilHoloRamp]) so the edges of the print are soft.
const List<double> _holoMask = [
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  0.2126 / gmMFoilHoloRamp,
  0.7152 / gmMFoilHoloRamp,
  0.0722 / gmMFoilHoloRamp,
  0,
  -255 * gmMFoilHoloFrom / gmMFoilHoloRamp,
];

/// The foil rim of a foil scene card: the pastel rainbow running
/// diagonally round a [radius] rounded box. While the light passes it flows
/// along by one full turn of colours, so it rests looking as it started.
class MomentsFoilRimPainter extends CustomPainter {
  new({required this.cycle, required this.radius}) : super(repaint: cycle);

  final Animation<double> cycle;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    // One colour period runs from the top start corner to 40 % across and
    // 30 % down; mirrored, two periods bring the colours back round.
    final period = Offset(size.width * 0.4, size.height * 0.3);
    final shift = period * 2 * (momentsFoilSweepAt(cycle.value) ?? 0);
    final colors = [...momentsFoilColors, gmMFoilRimWhite];
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      Paint()
        ..shader = ui.Gradient.linear(shift, period + shift, colors, [
          for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
        ], TileMode.mirror),
    );
  }

  @override
  bool shouldRepaint(MomentsFoilRimPainter old) =>
      old.cycle != cycle || old.radius != radius;
}

/// How a foil edge fades along its height (DESIGN.md › Pictures with sound
/// and movement).
enum MomentsFoilFade {
  /// Full colour all round.
  none,

  /// Full to 30 % of the height, gone by 82 %: the pairs sheet frame.
  fromTop,

  /// Clear in the top 30 %, full by 78 %: the picture moment's picture.
  toBottom,

  /// Fading out at both ends: a line on a seam.
  ends,
}

/// Paints a 3 pt rainbow foil edge inside a rounded rectangle, the one mark
/// of a scene with its own sound and movement. It never moves.
///
/// [inset] moves the edge in from the painted box; [radius] rounds it;
/// with [line] it draws one vertical line instead (a seam).
class MomentsFoilPainter extends CustomPainter {
  const new({
    this.radius = BorderRadius.zero,
    this.inset = EdgeInsets.zero,
    this.fade = MomentsFoilFade.none,
    this.line = false,
  });

  final BorderRadius radius;
  final EdgeInsets inset;
  final MomentsFoilFade fade;

  /// Draw a single vertical line down the middle of the box instead of a
  /// rounded edge (iPad on its side, the seam between picture and text).
  final bool line;

  static const double _half = gmMStrokeFoil / 2;
  static const double _band = 180;
  static const List<double> _stops = [0, 0.2, 0.4, 0.6, 0.8, 1];

  @override
  void paint(Canvas canvas, Size size) {
    final box = inset.deflateRect(Offset.zero & size);
    if (box.isEmpty) return;
    final bounds = Offset.zero & size;
    final fades = fade != MomentsFoilFade.none;
    if (fades) canvas.saveLayer(bounds, Paint());
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = gmMStrokeFoil
      // The colours run diagonally and repeat every [_band] points, so a
      // small card and a whole sheet show the same rainbow.
      ..shader = ui.Gradient.linear(
        box.topLeft,
        box.topLeft + const Offset(_band, _band * 0.6),
        momentsFoilColors,
        _stops,
        TileMode.mirror,
      );
    if (line) {
      canvas.drawLine(
        Offset(box.center.dx, box.top),
        Offset(box.center.dx, box.bottom),
        paint
          ..shader = ui.Gradient.linear(
            box.topCenter,
            box.bottomCenter,
            momentsFoilColors,
            _stops,
          ),
      );
    } else {
      canvas.drawRRect(radius.toRRect(box).deflate(_half), paint);
    }
    if (fades) {
      final (stops, alphas) = switch (fade) {
        MomentsFoilFade.fromTop => (
          [0.0, 0.3, 0.45, 0.6, 0.72, 0.82],
          [1.0, 1.0, 0.6, 0.3, 0.1, 0.0],
        ),
        MomentsFoilFade.toBottom => (
          [0.0, 0.3, 0.55, 0.78, 1.0],
          [0.0, 0.0, 0.45, 1.0, 1.0],
        ),
        _ => ([0.0, 0.2, 0.8, 1.0], [0.0, 1.0, 1.0, 0.0]),
      };
      canvas
        ..drawRect(
          bounds,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.linear(
              bounds.topCenter,
              bounds.bottomCenter,
              [for (final a in alphas) Color.fromRGBO(0, 0, 0, a)],
              stops,
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(MomentsFoilPainter old) =>
      old.radius != radius ||
      old.inset != inset ||
      old.fade != fade ||
      old.line != line;
}

/// Lays a [MomentsFoilPainter] over [child] when [show] is true; otherwise
/// returns [child] as it is. The foil is decoration: it takes no taps and
/// says nothing to a screen reader.
class MomentsFoil extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.show = true,
    this.radius = BorderRadius.zero,
    this.inset = EdgeInsets.zero,
    this.fade = MomentsFoilFade.none,
  });

  final Widget child;
  final bool show;
  final BorderRadius radius;
  final EdgeInsets inset;
  final MomentsFoilFade fade;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;
    return CustomPaint(
      foregroundPainter: MomentsFoilPainter(
        radius: radius,
        inset: inset,
        fade: fade,
      ),
      child: child,
    );
  }
}
