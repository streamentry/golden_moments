import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The activity a scene is being chosen for.
enum MomentsThemeActivity { picturePairs, lookTogether }

/// The Moments "Choose a scene" screen (`GM_REDESIGN`).
///
/// The way out (Home) with the activity's name beside it, the title ("Choose
/// pictures" for Look together), Today's pictures, then every theme in
/// [themes] order with its name and its six scenes as cards, two to a row on
/// a phone and three on an iPad, in one scrolling list. A scene whose
/// pictures are not in the app yet says "Coming soon" and cannot be opened.
///
/// In each theme the free scenes come first, then those that would open
/// with an ad; the two full set scenes, with their sound and movement,
/// follow as wide foil cards (board 54, frame C7), one to a row on a phone
/// and two on an iPad. Every scene is open: no lock, price or "full set"
/// word is shown (Tuấn, 2026-12-13).
/// The caller wraps it in the player theme and owns the navigation.
class MomentsSceneListView extends StatelessWidget {
  const new({
    required this.activity,
    required this.onBack,
    required this.onChoose,
    this.themes = momentsThemes,
    this.scenesOf = momentsScenesOf,
    this.favorites = const [],
    this.todaysPictures,
    this.familyPhotos,
    this.onSimplePictures,
    this.onPhotoStyle,
    this.fromCarer = false,
    super.key,
  });

  final MomentsThemeActivity activity;
  final VoidCallback onBack;

  /// Opened from a carer page: the way out says so instead of Home.
  final bool fromCarer;
  final ValueChanged<MomentsScene> onChoose;
  final List<MomentsTheme> themes;

  /// The scenes of a theme; replaceable in tests.
  final List<MomentsScene> Function(MomentsTheme) scenesOf;

  /// The carer's favorites, in a group of their own above the themes. Each is
  /// also in its theme, where it always was.
  final List<MomentsScene> favorites;

  /// The way to the day's pictures, above everything (Look together).
  final Widget? todaysPictures;

  /// The way to the family photos, above the themes; null when there are none
  /// to look at.
  final Widget? familyPhotos;

  /// Opens a theme's simple drawings as a board of their own: one wide tile
  /// first in every theme. Null (Look together) shows no such tile.
  final ValueChanged<MomentsTheme>? onSimplePictures;

  /// Opens a theme's photo-style pictures the same way, from a tile under
  /// Simple pictures in the themes that have some.
  final ValueChanged<MomentsTheme>? onPhotoStyle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tablet = MomentsFormFactor.from(context).isTablet;

    final sheetWidth = tablet ? gmMSheetMaxWidth : double.infinity;
    final room =
        math.min(sheetWidth, MediaQuery.sizeOf(context).width) -
        2 * gmMSheetInset;
    double cardWidth(int perRow) =>
        ((room - (perRow - 1) * gmMTileGap) / perRow).floorToDouble();

    // Three cards a row on an iPad and two on a phone, one fewer where a
    // word of a name would break in the middle.
    int perRowOf(List<MomentsScene> scenes) {
      final most = tablet ? 3 : 2;
      return momentsWordsFit(
            context,
            [for (final scene in scenes) scene.name(l10n)],
            theme.textTheme.titleMedium,
            cardWidth(most) - 2 * gmMTileInset,
          )
          ? most
          : most - 1;
    }

    Widget card(MomentsScene scene, String group, double width) {
      final name = scene.name(l10n);
      return MomentsThemeCard(
        key: ValueKey('$group-${scene.id}'),
        label: name,
        width: width,
        image: scene.ready ? scene.full : null,
        note: scene.ready ? null : l10n.momentsComingSoon,
        semanticsLabel: scene.ready ? null : l10n.momentsSceneComingSoon(name),
        onTap: scene.ready ? () => onChoose(scene) : null,
      );
    }

    Widget foilCard(MomentsScene scene, String group) => MomentsFoilSceneCard(
      key: ValueKey('$group-${scene.id}'),
      label: scene.name(l10n),
      line: scene.motionLine(l10n) ?? '',
      width: cardWidth(tablet ? 2 : 1),
      image: scene.full,
      onTap: () => onChoose(scene),
    );

    bool wide(MomentsScene scene) =>
        scene.ready &&
        scene.tier == MomentsSceneTier.fullSet &&
        scene.motionLine(l10n) != null;

    // Rows of cards; each row as tall as its tallest card, so names that
    // wrap never push one picture out of line with its neighbour.
    List<Widget> grid(
      List<MomentsScene> scenes, {
      required int perRow,
      required Widget Function(MomentsScene) build,
    }) => [
      for (var first = 0; first < scenes.length; first += perRow) ...[
        if (first > 0) const SizedBox(height: gmMTileGap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = first; i < first + perRow; i++) ...[
                if (i > first) const SizedBox(width: gmMTileGap),
                Expanded(
                  child: i < scenes.length
                      ? build(scenes[i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    ];

    final activityName = switch (activity) {
      MomentsThemeActivity.picturePairs => l10n.momentsPicturePairs,
      MomentsThemeActivity.lookTogether => l10n.commonLookTogether,
    };
    final looking = activity == MomentsThemeActivity.lookTogether;
    final activityLine = MomentsCappedText(
      activityName,
      style: theme.textTheme.labelSmall?.copyWith(
        color: looking ? scheme.onSurface : scheme.onSurfaceVariant,
      ),
      cap: gmMCapSmall,
    );
    final children = <Widget>[
      // Look together has it beside the way out.
      if (!looking) ...[activityLine, const SizedBox(height: gmMStackTight)],
      Semantics(
        header: true,
        child: MomentsCappedText(
          looking ? l10n.momentsChoosePictures : l10n.momentsChooseScene,
          style: theme.textTheme.displaySmall?.copyWith(
            color: scheme.onSurface,
          ),
          cap: gmMCapDisplay,
        ),
      ),
      if (todaysPictures != null) ...[
        const SizedBox(height: gmMTileGap),
        todaysPictures!,
      ],
      if (familyPhotos != null) ...[
        SizedBox(height: todaysPictures == null ? gmMSection : gmMTileGap),
        familyPhotos!,
      ],
      for (final (name, scenes, key, simple) in [
        if (favorites.isNotEmpty)
          (l10n.momentsFavorites, favorites, 'favorite', null),
        for (final group in themes)
          (group.name(l10n), scenesOf(group), 'scene', group),
      ]) ...[
        const SizedBox(height: gmMSection),
        Semantics(
          header: true,
          child: MomentsCappedText(
            name,
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapLabel,
          ),
        ),
        const SizedBox(height: gmMBoxInset),
        if ((onSimplePictures, simple) case (final open?, final group?)) ...[
          MomentsPhotosTile(
            key: ValueKey('simple-${group.id}'),
            name: l10n.momentsSimplePictures,
            detail: l10n.momentsPictureCount(group.pictures.length),
            image: AssetImage(group.pictures.first.asset!),
            onTap: () => open(group),
          ),
          const SizedBox(height: gmMTileGap),
        ],
        if ((onPhotoStyle, simple) case (final open?, final group?)
            when group.photoStylePictures.isNotEmpty) ...[
          MomentsPhotosTile(
            key: ValueKey('photo-style-${group.id}'),
            name: l10n.momentsPhotoStyle,
            detail: l10n.momentsPictureCount(group.photoStylePictures.length),
            image: AssetImage(group.photoStylePictures.first.asset!),
            onTap: () => open(group),
          ),
          const SizedBox(height: gmMTileGap),
        ],
        ...() {
          final plain = [
            for (final scene in scenes)
              if (!wide(scene)) scene,
          ]..sort((a, b) => a.tier.index.compareTo(b.tier.index));
          final foil = [
            for (final scene in scenes)
              if (wide(scene)) scene,
          ];
          final perRow = perRowOf(plain);
          return [
            ...grid(
              plain,
              perRow: perRow,
              build: (scene) => card(scene, key, cardWidth(perRow)),
            ),
            if (plain.isNotEmpty && foil.isNotEmpty)
              const SizedBox(height: gmMTileGap),
            ...grid(
              foil,
              perRow: tablet ? 2 : 1,
              build: (scene) => foilCard(scene, key),
            ),
          ];
        }(),
      ],
    ];
    final exitLabel = fromCarer ? l10n.momentsCarerArea : l10n.momentsHome;
    final exit = MomentsExitButton(
      label: exitLabel,
      icon: fromCarer ? GmMIcon.carer : GmMIcon.home,
      onTap: onBack,
    );
    // Beside the way out while every word fits there; under it otherwise.
    final beside =
        math.min(sheetWidth, MediaQuery.sizeOf(context).width) -
        2 * gmMBoxInset -
        (2 * gmMSection + gmMIconSize + gmMButtonGap) -
        momentsLineWidth(
          context,
          exitLabel,
          theme.textTheme.titleMedium,
          gmMCapLabel,
        ) -
        gmMBoxInset;
    final fitsBeside = activityName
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
    final back = looking && !fitsBeside
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [exit, activityLine],
          )
        : looking
        ? Row(
            spacing: gmMBoxInset,
            children: [
              exit,
              // Level with the button's face, not with its ledge.
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: gmMLedge),
                  child: activityLine,
                ),
              ),
            ],
          )
        : Align(alignment: AlignmentDirectional.centerStart, child: exit);

    final page = Scaffold(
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
                gmMSheetInset,
              ),
              child: tablet
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: gmMSheetMaxWidth,
                        ),
                        child: back,
                      ),
                    )
                  : back,
            ),
          ),
          // A sheet from edge to edge that reaches the bottom of the screen
          // and scrolls inside, as the theme picker's did. On an iPad the
          // sheet is a centred column, but the whole width scrolls it, so a
          // drag in the margins moves the list too.
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipPath(
                  clipper: _SheetClip(sheetWidth),
                  child: ColoredBox(color: scheme.surface),
                ),
                Builder(
                  builder: (context) => SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: gmMSheetInset,
                      bottom:
                          gmMSheetInset + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: sheetWidth),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: gmMSheetInset,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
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
    );
    return MomentsStatusBar(
      background: scheme.surfaceContainerLowest,
      child: page,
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
