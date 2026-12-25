import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// One card of a chooser: a theme, the family photos or the painted scenes.
@immutable
class MomentsChooserItem {
  const new({
    required this.id,
    required this.label,
    required this.image,
    required this.onTap,
    this.wholePicture = false,
  });

  final String id;
  final String label;
  final ImageProvider image;
  final VoidCallback onTap;

  /// A drawing with its thing up to the edge: never cut.
  final bool wholePicture;
}

/// The words, picture and action of a chooser's gold tile.
@immutable
class MomentsChooserTile {
  const new({
    required this.name,
    required this.detail,
    required this.image,
    required this.onTap,
  });

  final String name;
  final String detail;
  final ImageProvider image;
  final VoidCallback onTap;
}

/// "Choose a theme" and "Choose pictures" (`GM_REDESIGN`): four cards at a
/// time and nothing to scroll at the usual text size. More themes swaps the
/// four in place; on the last ones it goes back to the first.
///
/// Every place on the page is fixed: the cards, More themes and the gold tile
/// are where they are whichever themes are shown and whether or not there is
/// a game to play again. The caller wraps it in the player theme and owns the
/// navigation.
class MomentsChooserView extends StatefulWidget {
  const new({
    required this.activity,
    required this.exit,
    required this.items,
    super.key,
    this.today,
    this.playAgain,
  });

  final MomentsThemeActivity activity;
  final MomentsExitButton exit;

  /// In the order they are offered; empty until they are known.
  final List<MomentsChooserItem> items;

  /// Today's pictures, above the cards (Look together).
  final MomentsChooserTile? today;

  /// The last game, under the cards (Picture pairs); null when there is none.
  /// Its place is kept free.
  final MomentsChooserTile? playAgain;

  /// How many cards are shown at a time.
  static const int perGroup = 4;

  @override
  State<MomentsChooserView> createState() => _MomentsChooserViewState();
}

class _MomentsChooserViewState extends State<MomentsChooserView> {
  /// Which four are shown.
  int _group = 0;

  int get _groups => (widget.items.length / MomentsChooserView.perGroup).ceil();

  @override
  void didUpdateWidget(MomentsChooserView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_group >= _groups) _group = 0;
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MomentsFormFactor.from(context) == MomentsFormFactor.tabletLandscape;
    return MomentsChooserPage.fitted(
      exit: widget.exit,
      name: widget.activity.label(context.l10n),
      columnWidth: landscape ? double.infinity : gmMSheetMaxWidth,
      builder: (context, room) => widget.items.isEmpty
          ? const SizedBox.shrink()
          : _body(context, room, landscape: landscape),
    );
  }

  Widget _body(BuildContext context, Size room, {required bool landscape}) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final pairs = widget.activity == MomentsThemeActivity.picturePairs;
    final title = pairs ? l10n.momentsChooseTheme : l10n.momentsChoosePictures;
    final perRow = landscape ? MomentsChooserView.perGroup : 2;
    final rows = MomentsChooserView.perGroup ~/ perRow;
    final cardWidth = ((room.width - (perRow - 1) * gmMBoxInset) / perRow)
        .floorToDouble();
    final square = cardWidth - 2 * gmMTileInset;

    // The room every part takes at this text size, whichever themes are
    // shown, so that the pictures of the cards get what is left.
    final namesNeed = momentsNamesHeight(context, [
      for (final item in widget.items) item.label,
    ], square);
    final more = _groups < 2
        ? 0.0
        : math.max(
            gmTargetPrimary,
            [l10n.momentsMoreThemes, l10n.momentsFirstThemes]
                    .map(
                      (label) => momentsTextHeight(
                        context,
                        label,
                        text.labelLarge,
                        gmMCapButton,
                        room.width -
                            2 * (gmMChipInsetX + gmMStrokeControl) -
                            gmMIconSize -
                            gmMStackTight,
                      ),
                    )
                    .reduce(math.max) +
                2 * (gmMStackTight + gmMStrokeControl),
          );
    final half = (room.width - gmMBoxInset) / 2;
    // Large while it is one line, as in English; smaller in a language with a
    // long name for it.
    final againWidth = landscape ? half : room.width;
    final largeAgain = MomentsTodayTile.fitsLargeName(
      context,
      width: againWidth,
      name: l10n.commonPlayAgain,
    );
    final again = !pairs
        ? 0.0
        : [
            for (final item in widget.items)
              MomentsTodayTile.heightOf(
                context,
                width: againWidth,
                name: l10n.commonPlayAgain,
                detail: item.label,
                largeName: largeAgain,
              ),
          ].reduce(math.max);
    final today = switch (widget.today) {
      null => 0.0,
      final tile => MomentsTodayTile.heightOf(
        context,
        width: room.width,
        name: tile.name,
        detail: tile.detail,
      ),
    };
    final rest =
        momentsTextHeight(
          context,
          title,
          text.displaySmall,
          gmMCapDisplay,
          room.width,
        ) +
        (today == 0 ? 0 : gmMStack + today) +
        (landscape
            ? gmMBoxInset + math.max(more, again)
            : (more == 0 ? 0 : gmMStack + more) +
                  (again == 0 ? 0 : gmMStack + again)) +
        rows * (gmMStack + MomentsThemeCard.heightOf(0, 0));
    // What is left for the picture and the name of one card. A small phone
    // takes it from the room around the name first, then from the picture;
    // when even that is not enough the page scrolls, with taller pictures.
    final left = ((room.height - rest) / rows).floorToDouble();
    final fits = left - namesNeed >= math.min(gmMThemePictureMin, square);
    final names = math.max(
      namesNeed,
      fits
          ? math.min(gmMThemeNameMin, left - gmMThemePictureTarget)
          : gmMThemeNameMin,
    );
    final picture = fits ? math.min(square, left - names) : square * 2 / 3;
    final total = rest + rows * (names + picture);

    final from = _group * MomentsChooserView.perGroup;
    Widget card(int index) {
      if (index >= widget.items.length) return const SizedBox.shrink();
      final item = widget.items[index];
      return MomentsThemeCard(
        key: ValueKey('theme-${item.id}'),
        label: item.label,
        image: item.image,
        width: cardWidth,
        pictureHeight: picture,
        labelHeight: names,
        // A sliver off the edge of a drawing's plain ground is no loss.
        wholePicture: item.wholePicture && picture < square * 0.85,
        onTap: item.onTap,
      );
    }

    final last = _group == _groups - 1;
    final moreButton = _groups < 2
        ? null
        : MomentsOutlineButton(
            key: const ValueKey('more-themes'),
            label: last ? l10n.momentsFirstThemes : l10n.momentsMoreThemes,
            icon: last ? GmMIcon.refresh : GmMIcon.arrowRight,
            onTap: () => setState(() => _group = last ? 0 : _group + 1),
          );
    final playAgain = !pairs
        ? null
        : SizedBox(
            height: again,
            child: switch (widget.playAgain) {
              null => null,
              final tile => MomentsTodayTile(
                key: const ValueKey('play-again'),
                name: tile.name,
                detail: tile.detail,
                image: tile.image,
                largeName: largeAgain,
                onTap: tile.onTap,
              ),
            },
          );

    return Padding(
      // On an iPad on its side there is height to spare: centred, as drawn.
      padding: EdgeInsets.only(
        top: landscape ? math.max<double>(0, (room.height - total) / 2) : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: MomentsCappedText(
              title,
              style: text.displaySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              cap: gmMCapDisplay,
            ),
          ),
          if (widget.today case final tile?) ...[
            const SizedBox(height: gmMStack),
            MomentsTodayTile(
              name: tile.name,
              detail: tile.detail,
              image: tile.image,
              onTap: tile.onTap,
            ),
          ],
          const SizedBox(height: gmMStack),
          MomentsFadeThrough(
            child: Column(
              key: ValueKey(_group),
              spacing: gmMStack,
              children: [
                for (var row = 0; row < rows; row++)
                  SizedBox(
                    // An empty row keeps its height.
                    height: MomentsThemeCard.heightOf(picture, names),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: gmMBoxInset,
                      children: [
                        for (var i = 0; i < perRow; i++)
                          Expanded(child: card(from + row * perRow + i)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (landscape) ...[
            const SizedBox(height: gmMBoxInset),
            Row(
              spacing: gmMBoxInset,
              children: [
                if (moreButton != null) Expanded(child: moreButton),
                if (playAgain != null) Expanded(child: playAgain),
              ],
            ),
          ] else ...[
            if (moreButton != null) ...[
              const SizedBox(height: gmMStack),
              moreButton,
            ],
            if (playAgain != null) ...[
              const SizedBox(height: gmMStack),
              playAgain,
            ],
          ],
        ],
      ),
    );
  }
}
