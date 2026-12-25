import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The Home tile mark for Picture pairs: two small landscape prints side by
/// side, as in the hi-fi. Decoration only; the tile's label names it.
class MomentsPairsMark extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MomentsLandscapePrint(),
        SizedBox(width: gmMStackTight),
        MomentsLandscapePrint(),
      ],
    );
  }
}

/// The Home tile mark for Look together: one wide landscape print with two
/// people standing in front of it, as in the hi-fi.
class MomentsLookTogetherMark extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const MomentsLandscapePrint(wide: true, withPeople: true);
  }
}

/// A print with a pale mat around a landscape: sky, an orange sun and two
/// green hills. Drawn to the hi-fi's proportions; [wide] is the Look
/// together print, a little over twice as wide.
class MomentsLandscapePrint extends StatelessWidget {
  const new({super.key, this.wide = false, this.withPeople = false});

  final bool wide;
  final bool withPeople;

  @override
  Widget build(BuildContext context) {
    const height = gmMBadgeSize * 1.75;
    return CustomPaint(
      size: Size(height * (wide ? _wideRatio : _narrowRatio), height),
      painter: _LandscapePainter(withPeople: withPeople),
    );
  }

  // Width over height of the print in the hi-fi (50.3 × 62.8, 108.9 × 62.8).
  static const _narrowRatio = 0.8;
  static const _wideRatio = 1.733;
}

class _LandscapePainter extends CustomPainter {
  const new({required this.withPeople});

  final bool withPeople;

  @override
  void paint(Canvas canvas, Size size) {
    // Every length is a fraction of the print's height, as in the hi-fi,
    // where the print is 62.84 high.
    final u = size.height / 62.84;
    final paint = Paint()..isAntiAlias = true;

    final mat = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(9.43 * u),
    );
    canvas.drawRRect(mat, paint..color = gmMMarkMat);

    final inset = 5.24 * u;
    final picture = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    final window = RRect.fromRectAndRadius(picture, Radius.circular(4.19 * u));
    canvas
      ..save()
      ..clipRRect(window)
      ..translate(picture.left, picture.top);
    final w = picture.width;
    final h = picture.height;
    canvas
      ..drawRect(Offset.zero & picture.size, paint..color = gmMMarkSky)
      ..drawCircle(
        Offset(w * 0.52 + w * 0.16, 18.85 * u),
        w * 0.16,
        paint..color = gmMMarkSun,
      );

    // The back hill rises from the left, dips and lifts again at the right.
    final back = Path()
      ..moveTo(0, 37.70 * u)
      ..quadraticBezierTo(w * 0.35, 21.99 * u, w * 0.70, 35.61 * u)
      ..quadraticBezierTo(w * 1.05, 49.23 * u, w, 32.47 * u)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, paint..color = gmMMarkHillBack);

    // The front hill: one low, gentle swell.
    final front = Path()
      ..moveTo(0, 46.08 * u)
      ..quadraticBezierTo(w * 0.5, 36.66 * u, w, 45.04 * u)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas
      ..drawPath(front, paint..color = gmMMarkHillFront)
      ..restore();

    if (!withPeople) return;
    // Two people stand in front of the picture, left of centre, their feet
    // on the mat's lower edge.
    paint.color = gmMMarkMat;
    for (final left in [13.20, 25.76]) {
      canvas
        ..drawCircle(Offset((left + 3.56) * u, 37.27 * u), 3.92 * u, paint)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left * u, 41.89 * u, 7.12 * u, 17.80 * u),
            Radius.circular(3.56 * u),
          ),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_LandscapePainter oldDelegate) =>
      oldDelegate.withPeople != withPeople;
}
