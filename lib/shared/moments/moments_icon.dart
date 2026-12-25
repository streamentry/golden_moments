import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

part 'moments_icons.g.dart';

// ── Path segment data ──────────

/// A single drawing command for a Moments icon path.
/// Commands: 0=moveTo, 1=lineTo, 2=arcToPoint, 3=close, 4=cubicTo.
class _GmSeg {
  const new moveTo(this.x, this.y)
    : cmd = 0,
      x2 = 0,
      y2 = 0,
      rx = 0,
      ry = 0,
      rot = 0,
      la = false,
      cw = false;
  const new lineTo(this.x, this.y)
    : cmd = 1,
      x2 = 0,
      y2 = 0,
      rx = 0,
      ry = 0,
      rot = 0,
      la = false,
      cw = false;

  /// SVG arc: [rx ry x-rotation large-arc-flag sweep-flag x y].
  const new arc(
    this.rx,
    this.ry,
    this.rot, {
    required this.la,
    required this.cw,
    required this.x,
    required this.y,
  }) : cmd = 2,
       x2 = 0,
       y2 = 0;

  /// Cubic curve: two control points (kept in rx/ry and x2/y2), then the end.
  const new cubicTo(this.rx, this.ry, this.x2, this.y2, this.x, this.y)
    : cmd = 4,
      rot = 0,
      la = false,
      cw = false;
  const new close()
    : cmd = 3,
      x2 = 0,
      y2 = 0,
      x = 0,
      y = 0,
      rx = 0,
      ry = 0,
      rot = 0,
      la = false,
      cw = false;

  final int cmd;
  final double x;
  final double y;
  final double rx;
  final double ry;
  final double x2;
  final double y2;
  final double rot;
  final bool la; // largeArc
  final bool cw; // clockwise (= sweep-flag)
}

/// A single drawn path element for a Moments icon.
class _GmPath {
  const new({required this.stroke, required this.accent, required this.segs});
  final bool stroke; // true = stroke, false = fill
  final bool accent; // true = use accent color
  final List<_GmSeg> segs;
}

// ── Icon enum ──────────

/// The 41 Moments line icons (24×24 viewBox, paths only).
/// Drawn for this project; source SVGs in assets/icons/moments/.
enum GmMIcon {
  // Play group
  carer,
  pause,
  check,
  chat,
  soundOn,
  soundOff,
  home,
  restart,
  refresh,
  eye,
  // Move group
  arrowLeft,
  arrowRight,
  chevronLeft,
  chevronRight,
  close,
  plus,
  // Carers group
  sliders,
  photo,
  bell,
  clock,
  textSize,
  globe,
  lock,
  help,
  share,
  trash,
  pencil,
  library,
  calendar,
  idea,
  leaf,
  heart,
  heartFilled,
  eyeOff,
  search,
  alert,
  done,
  expand,
  // Buttons group
  play,
  themes,
  pictures,
}

// ── Painter ──────────

class _MomentsIconPainter extends CustomPainter {
  const new({
    required this.icon,
    required this.color,
    required this.accentColor,
    required this.size,
  });

  final GmMIcon icon;
  final Color color;
  final Color accentColor;
  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final scale = canvasSize.width / 24.0;
    final sw = gmMStrokeIcon * scale;
    final paths = _kIconPaths[icon]!;

    for (final gp in paths) {
      final paint = Paint()
        ..color = gp.accent ? accentColor : color
        ..isAntiAlias = true;
      if (gp.stroke) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
      } else {
        paint.style = PaintingStyle.fill;
      }
      final path = _buildPath(gp.segs, scale);
      canvas.drawPath(path, paint);
    }
  }

  static Path _buildPath(List<_GmSeg> segs, double scale) {
    final path = Path();
    for (final seg in segs) {
      switch (seg.cmd) {
        case 0: // moveTo
          path.moveTo(seg.x * scale, seg.y * scale);
        case 1: // lineTo
          path.lineTo(seg.x * scale, seg.y * scale);
        case 2: // arcToPoint
          path.arcToPoint(
            Offset(seg.x * scale, seg.y * scale),
            radius: Radius.elliptical(seg.rx * scale, seg.ry * scale),
            rotation: seg.rot * math.pi / 180,
            largeArc: seg.la,
            clockwise: seg.cw,
          );
        case 3: // close
          path.close();
        case 4: // cubicTo
          path.cubicTo(
            seg.rx * scale,
            seg.ry * scale,
            seg.x2 * scale,
            seg.y2 * scale,
            seg.x * scale,
            seg.y * scale,
          );
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_MomentsIconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.accentColor != accentColor ||
      old.size != size;
}

// ── Widget ──────────

/// A Moments line icon drawn with [CustomPainter].
///
/// The icon is decorative (excluded from semantics) unless [semanticLabel]
/// is given. Color defaults to [IconTheme.of(context).color]; accent defaults
/// to [color] (monochrome). Stroke width scales proportionally with [size].
class MomentsIcon extends StatelessWidget {
  const new(
    this.icon, {
    super.key,
    this.size = gmMIconSize,
    this.color,
    this.accentColor,
    this.semanticLabel,
  });

  final GmMIcon icon;
  final double size;
  final Color? color;
  final Color? accentColor;
  final String? semanticLabel;

  static const Set<GmMIcon> _directional = {
    GmMIcon.arrowLeft,
    GmMIcon.arrowRight,
    GmMIcon.chevronLeft,
    GmMIcon.chevronRight,
  };

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    final effectiveAccent = accentColor ?? effectiveColor;

    final painter = _MomentsIconPainter(
      icon: icon,
      color: effectiveColor,
      accentColor: effectiveAccent,
      size: size,
    );

    // Back and forward follow the reading direction; every other icon is the
    // same picture in every language.
    final mirrored =
        _directional.contains(icon) &&
        Directionality.of(context) == TextDirection.rtl;
    final widget = Transform.flip(
      flipX: mirrored,
      child: CustomPaint(size: Size(size, size), painter: painter),
    );

    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, child: widget);
    }
    return ExcludeSemantics(child: widget);
  }
}
