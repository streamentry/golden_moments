import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The activity something is being chosen for.
enum MomentsThemeActivity {
  picturePairs,
  lookTogether;

  String label(AppLocalizations l10n) => switch (this) {
    picturePairs => l10n.momentsPicturePairs,
    lookTogether => l10n.commonLookTogether,
  };
}

/// The player theme for a pushed Moments screen, following high contrast.
Widget momentsInPlayerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.player,
    ),
    child: child,
  );
}

/// The page every chooser of the player area stands on (`GM_REDESIGN`): the way
/// out with a short name beside it, then a sheet from edge to edge that reaches
/// the bottom of the screen and scrolls inside when it must.
class MomentsChooserPage extends StatelessWidget {
  const new({
    required this.exit,
    required this.name,
    required this.child,
    super.key,
    this.sheetWidth = double.infinity,
    this.columnWidth = double.infinity,
  }) : builder = null;

  /// [builder] is told how large the sheet's content may be without scrolling.
  const new fitted({
    required this.exit,
    required this.name,
    required Widget Function(BuildContext context, Size room) this.builder,
    super.key,
    this.columnWidth = double.infinity,
  }) : child = null,
       sheetWidth = double.infinity;

  /// The way out (`MomentsExitButton`).
  final MomentsExitButton exit;

  /// The activity or the theme, beside the way out.
  final String name;
  final Widget? child;
  final Widget Function(BuildContext context, Size room)? builder;

  /// How wide the sheet is at most.
  final double sheetWidth;

  /// How wide the content on it is at most.
  final double columnWidth;

  static const double _top = gmMBoxInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(sheetWidth, screen.width);
    final nameLine = MomentsCappedText(
      name,
      style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurface),
      cap: gmMCapSmall,
    );
    // Beside the way out while every word fits there; under it otherwise.
    final beside =
        width -
        2 * gmMBoxInset -
        (2 * gmMSection + gmMIconSize + gmMButtonGap) -
        momentsLineWidth(
          context,
          exit.label,
          theme.textTheme.titleMedium,
          gmMCapLabel,
        ) -
        gmMBoxInset;
    final fits = name
        .split(' ')
        .every(
          (word) =>
              momentsLineWidth(
                context,
                word,
                theme.textTheme.labelSmall,
                gmMCapSmall,
              ) <=
              beside,
        );
    final top = fits
        ? Row(
            spacing: gmMBoxInset,
            children: [
              exit,
              // Level with the button's face, not with its ledge.
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: gmMLedge),
                  child: nameLine,
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [exit, nameLine],
          );
    return MomentsStatusBar(
      background: scheme.surfaceContainerLowest,
      child: Scaffold(
        backgroundColor: scheme.surfaceContainerLowest,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  gmMBoxInset,
                  gmMSheetMargin,
                  gmMBoxInset,
                  gmMSheetMargin,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: sheetWidth),
                    child: top,
                  ),
                ),
              ),
            ),
            // On an iPad the sheet may be a centred column, but the whole
            // width scrolls it, so a drag in the margins moves the list too.
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipPath(
                    clipper: _SheetClip(sheetWidth),
                    child: ColoredBox(color: scheme.surface),
                  ),
                  LayoutBuilder(builder: _content),
                  // The list passes under the sheet's rounded top corners;
                  // the page colour is laid over what falls outside them.
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _SheetCorners(
                        width: sheetWidth,
                        color: scheme.surfaceContainerLowest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, BoxConstraints box) {
    final bottom = momentsBottomInset(context);
    final column = math.min(math.min(sheetWidth, box.maxWidth), columnWidth);
    final room = Size(
      math.min(column, box.maxWidth - 2 * gmMSheetInset),
      box.maxHeight - _top - bottom,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.only(top: _top, bottom: bottom),
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          width: room.width,
          child: builder?.call(context, room) ?? child,
        ),
      ),
    );
  }
}

/// The list's sheet: a column [width] wide (at most), centred, with rounded
/// top corners.
Rect _sheetRect(Size size, double width) {
  final w = width < size.width ? width : size.width;
  return Rect.fromLTWH((size.width - w) / 2, 0, w, size.height);
}

/// The sheet's rounded top corners.
RRect _sheetShape(Size size, double width) => RRect.fromRectAndCorners(
  _sheetRect(size, width),
  topLeft: const Radius.circular(gmMRadiusSheet),
  topRight: const Radius.circular(gmMRadiusSheet),
);

/// Clips the sheet's colour to its shape.
class _SheetClip extends CustomClipper<Path> {
  const new(this.width);

  final double width;

  @override
  Path getClip(Size size) => Path()..addRRect(_sheetShape(size, width));

  @override
  bool shouldReclip(_SheetClip oldClipper) => oldClipper.width != width;
}

/// Paints [color] in the two top corners of the sheet outside its rounded
/// edge, so the scrolling list never shows past the curve. Paint only: the
/// whole width still takes drags.
class _SheetCorners extends CustomPainter {
  const new({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = _sheetRect(size, width);
    final corners = Path.combine(
      PathOperation.difference,
      Path()..addRect(Rect.fromLTWH(rect.left, 0, rect.width, gmMRadiusSheet)),
      Path()..addRRect(_sheetShape(size, width)),
    );
    canvas.drawPath(corners, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SheetCorners oldDelegate) =>
      oldDelegate.width != width || oldDelegate.color != color;
}
