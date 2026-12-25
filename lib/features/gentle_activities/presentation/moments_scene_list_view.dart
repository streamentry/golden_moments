import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// Every painted scene in one scrolling list (`GM_REDESIGN`), opened from the
/// last card of a chooser: the carer's favorites, then every theme in [themes]
/// order with its scenes as cards, two to a row on a phone and three on an
/// iPad. A scene whose pictures are not in the app yet says "Coming soon" and
/// cannot be opened.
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
    super.key,
  });

  final MomentsThemeActivity activity;
  final VoidCallback onBack;

  final ValueChanged<MomentsScene> onChoose;
  final List<MomentsTheme> themes;

  /// The scenes of a theme; replaceable in tests.
  final List<MomentsScene> Function(MomentsTheme) scenesOf;

  /// The carer's favorites, in a group of their own above the themes. Each is
  /// also in its theme, where it always was.
  final List<MomentsScene> favorites;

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

    final children = <Widget>[
      Semantics(
        header: true,
        child: MomentsCappedText(
          l10n.momentsPaintedScenes,
          style: theme.textTheme.displaySmall?.copyWith(
            color: scheme.onSurface,
          ),
          cap: gmMCapDisplay,
        ),
      ),
      for (final (name, scenes, key) in [
        if (favorites.isNotEmpty)
          (l10n.momentsFavorites, favorites, 'favorite'),
        for (final group in themes)
          (group.name(l10n), scenesOf(group), 'scene'),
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
    return MomentsChooserPage(
      exit: MomentsExitButton(
        label: l10n.momentsLibraryThemes,
        icon: GmMIcon.themes,
        onTap: onBack,
      ),
      name: activity.label(l10n),
      sheetWidth: sheetWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
