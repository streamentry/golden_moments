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
/// A Back button, the activity's name, the title, then every theme in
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
    super.key,
  });

  final MomentsThemeActivity activity;
  final VoidCallback onBack;
  final ValueChanged<MomentsScene> onChoose;
  final List<MomentsTheme> themes;

  /// The scenes of a theme; replaceable in tests.
  final List<MomentsScene> Function(MomentsTheme) scenesOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tablet = MomentsFormFactor.from(context).isTablet;

    Widget card(MomentsScene scene) {
      final name = scene.name(l10n);
      return MomentsThemeCard(
        key: ValueKey('scene-${scene.id}'),
        label: name,
        image: scene.ready ? scene.full : null,
        note: scene.ready ? null : l10n.momentsComingSoon,
        semanticsLabel: scene.ready ? null : l10n.momentsSceneComingSoon(name),
        onTap: scene.ready ? () => onChoose(scene) : null,
      );
    }

    Widget foilCard(MomentsScene scene) => MomentsFoilSceneCard(
      key: ValueKey('scene-${scene.id}'),
      label: scene.name(l10n),
      line: scene.motionLine(l10n) ?? '',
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
      int perRow = 2,
      Widget Function(MomentsScene)? build,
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
                      ? (build ?? card)(scenes[i])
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
    final children = <Widget>[
      MomentsCappedText(
        activityName,
        style: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        cap: gmMCapSmall,
      ),
      const SizedBox(height: gmMStackTight),
      Semantics(
        header: true,
        child: MomentsCappedText(
          l10n.momentsChooseScene,
          style: theme.textTheme.displaySmall?.copyWith(
            color: scheme.onSurface,
          ),
          cap: gmMCapDisplay,
        ),
      ),
      for (final group in themes) ...[
        const SizedBox(height: gmMSection),
        Semantics(
          header: true,
          child: MomentsCappedText(
            group.name(l10n),
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapLabel,
          ),
        ),
        const SizedBox(height: gmMBoxInset),
        ...() {
          final scenes = scenesOf(group);
          final plain = [
            for (final scene in scenes)
              if (!wide(scene)) scene,
          ]..sort((a, b) => a.tier.index.compareTo(b.tier.index));
          final foil = [
            for (final scene in scenes)
              if (wide(scene)) scene,
          ];
          return [
            ...grid(plain, perRow: tablet ? 3 : 2),
            if (plain.isNotEmpty && foil.isNotEmpty)
              const SizedBox(height: gmMTileGap),
            ...grid(foil, perRow: tablet ? 2 : 1, build: foilCard),
          ];
        }(),
      ],
    ];
    final back = Align(
      alignment: AlignmentDirectional.centerStart,
      child: MomentsSecondaryButton(
        label: l10n.commonBack,
        icon: GmMIcon.arrowLeft,
        onTap: onBack,
      ),
    );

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
          // and scrolls inside, as the theme picker's did.
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: tablet ? gmMSheetMaxWidth : double.infinity,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(gmMRadiusSheet),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(gmMRadiusSheet),
                    ),
                    child: Builder(
                      builder: (context) => SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          gmMSheetInset,
                          gmMSheetInset,
                          gmMSheetInset,
                          gmMSheetInset + MediaQuery.paddingOf(context).bottom,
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
