import 'dart:io';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The Picture pairs screen of the Moments redesign (`GM_REDESIGN`).
///
/// "Take a break" at the top, then a green sheet with the heading, the board
/// and a conversation idea; once every pair is found, Play again and Done
/// for now. The tiles keep their size and place in every state: only their
/// colour changes. It only lays out the screen; `GentleGamePage` keeps the
/// board, saving and resuming, and passes the actions in.
class MomentsPairsView extends StatelessWidget {
  const new({
    required this.board,
    required this.pictures,
    required this.keepVisible,
    required this.idea,
    required this.ideaOpen,
    required this.onTile,
    required this.onTakeBreak,
    required this.onToggleIdea,
    required this.onPlayAgain,
    required this.onDone,
    super.key,
    this.finishKey,
    this.roundLabel,
    this.onCarryOn,
    this.showIdeas = true,
  });

  final GentleBoard board;

  /// The board's pictures by id.
  final Map<String, ActivityPicture> pictures;

  /// False when pictures start face down (comfort setting).
  final bool keepVisible;

  /// One open question to talk about together; never a recall question.
  final String idea;
  final bool ideaOpen;
  final ValueChanged<int> onTile;
  final VoidCallback onTakeBreak;
  final VoidCallback onToggleIdea;
  final VoidCallback onPlayAgain;
  final VoidCallback onDone;

  /// Placed on the end buttons, so the page can bring them into view.
  final Key? finishKey;

  /// Today session: the chip "Round 1 of 3" at the top end.
  final String? roundLabel;

  /// Today session: when set, a finished board offers only "Carry on".
  final VoidCallback? onCarryOn;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = board.complete
        ? l10n.gentleGameAllPairsTogether
        : board.waitingForNextTurn
        ? l10n.momentsPairsLookAgain
        : l10n.momentsPairsTitle;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        // Full screen, so the green below reaches the bottom edge even when
        // the page is shorter than the screen.
        fit: StackFit.expand,
        children: [
          // The sheet's green runs on below it on a tall screen.
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: gmMSheetMaxWidth),
                child: FractionallySizedBox(
                  heightFactor: 0.5,
                  widthFactor: 1,
                  child: ColoredBox(color: scheme.surface),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, viewport) {
                final width = min(viewport.maxWidth, gmMSheetMaxWidth);
                final innerWidth = width - gmMSheetInset * 2;
                final board = _Board(
                  view: this,
                  width: innerWidth,
                  maxHeight: viewport.maxHeight - _reserved(context, width),
                );
                return SingleChildScrollView(
                  child: Center(
                    child: SizedBox(
                      width: width,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(gmMBoxInset),
                            child: _topRow(l10n),
                          ),
                          MomentsSheet(
                            topOnly: true,
                            children: [
                              Semantics(
                                header: true,
                                liveRegion: true,
                                child: MomentsCappedText(
                                  title,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                  cap: gmMCapTitle,
                                ),
                              ),
                              const SizedBox(height: gmMSheetInset),
                              board,
                              if (showIdeas) ...[
                                const SizedBox(height: gmMSheetInset),
                                MomentsPromptBox(
                                  title: l10n.momentsConversationIdea,
                                  body: ideaOpen ? idea : null,
                                  action: MomentsOutlineButton(
                                    label: ideaOpen
                                        ? l10n.momentsHide
                                        : l10n.momentsShow,
                                    onTap: onToggleIdea,
                                  ),
                                ),
                              ],
                              if (this.board.complete) ...[
                                const SizedBox(height: gmMSheetInset),
                                Column(
                                  key: finishKey,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: onCarryOn != null
                                      ? [
                                          MomentsPrimaryButton(
                                            label: l10n.momentsCarryOn,
                                            onTap: onCarryOn,
                                          ),
                                        ]
                                      : [
                                          MomentsPrimaryButton(
                                            label: l10n.commonPlayAgain,
                                            onTap: onPlayAgain,
                                          ),
                                          const SizedBox(height: gmMBoxInset),
                                          MomentsOutlineButton(
                                            label: l10n.commonDoneForNow,
                                            onTap: onDone,
                                          ),
                                        ],
                                ),
                              ],
                              SizedBox(
                                height: MediaQuery.paddingOf(context).bottom,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// "Take a break" at the start; in a Today round the chip "Round 1 of 3"
  /// at the end, wrapping under it when the line is too narrow.
  Widget _topRow(AppLocalizations l10n) {
    final breakButton = MomentsSecondaryButton(
      label: l10n.momentsTakeABreak,
      icon: GmMIcon.pause,
      onTap: onTakeBreak,
    );
    final label = roundLabel;
    if (label == null) {
      return Row(children: [Flexible(child: breakButton)]);
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: gmMBoxInset,
      runSpacing: gmMBoxInset,
      children: [
        breakButton,
        MomentsChip(label: label),
      ],
    );
  }

  /// Height everything but the board takes while playing, so the board can
  /// fill the rest. Measured at the current text size; the folded or open
  /// idea it starts with is counted, so showing or hiding it later scrolls
  /// rather than resizing the tiles. The end buttons scroll into view.
  double _reserved(BuildContext context, double width) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final scaler = MediaQuery.textScalerOf(context);
    final inner = width - gmMSheetInset * 2;
    double measure(String text, TextStyle? style, double cap, double max) {
      final size = style?.fontSize ?? 17;
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler.clamp(maxScaleFactor: cap / size),
      )..layout(maxWidth: max);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final label = measure(
      l10n.momentsTakeABreak,
      theme.textTheme.titleMedium,
      gmMCapLabel,
      inner,
    );
    final topRow =
        gmMBoxInset * 2 + max(gmTargetPrimary, label + gmMStackTight * 2);
    final heading = [
      l10n.momentsPairsTitle,
      l10n.momentsPairsLookAgain,
      l10n.gentleGameAllPairsTogether,
    ].map((t) => measure(t, theme.textTheme.titleLarge, gmMCapTitle, inner));
    final ideaHeader = max(
      gmTargetPrimary,
      measure(
        l10n.momentsConversationIdea,
        theme.textTheme.labelSmall,
        gmMCapSmall,
        inner,
      ),
    );
    final ideaBody = ideaOpen
        ? gmMStack +
              measure(
                idea,
                theme.textTheme.bodyLarge,
                gmMCapBody,
                inner - gmMBoxInset * 2,
              )
        : 0.0;
    final ideaBox = showIdeas
        ? gmMBoxInset + ideaHeader + ideaBody + (ideaOpen ? gmMSection : 0) + 16
        : 0.0;
    return topRow +
        gmMSheetInset * 2 +
        heading.reduce(max) +
        // The gap above the idea box goes with it.
        gmMSheetInset * (showIdeas ? 2 : 1) +
        ideaBox +
        MediaQuery.paddingOf(context).bottom;
  }
}

/// Square-ish tiles as large as the room allows, never below [gmMTileMin]
/// wide: two columns on a phone, three or four on a wide screen, and every
/// row full.
class _Board extends StatelessWidget {
  const new({required this.view, required this.width, required this.maxHeight});

  final MomentsPairsView view;
  final double width;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final board = view.board;
    final count = board.cards.length;
    // Full rows only: 4 tiles 2 × 2, 6 in threes, 8 and 12 in fours.
    final columns = width < 520 || count <= 4 ? 2 : (count <= 6 ? 3 : 4);
    final rows = (count / columns).ceil();
    final labelStyle = Theme.of(context).textTheme.titleMedium;
    final labelLine =
        MediaQuery.textScalerOf(context)
            .clamp(maxScaleFactor: gmMCapLabel / (labelStyle?.fontSize ?? 19))
            .scale(labelStyle?.fontSize ?? 19) *
        (labelStyle?.height ?? 1.2);
    // The label, its gap and the ledge sit under a square picture.
    final extra = gmMStackTight + labelLine + gmMLedge;
    final byWidth = (width - gmMTileGap * (columns - 1)) / columns;
    final byHeight = (maxHeight - gmMTileGap * (rows - 1)) / rows - extra;
    final tile = max(gmMTileMin, min(byWidth, byHeight)).floorToDouble();
    final l10n = context.l10n;
    return Center(
      child: SizedBox(
        width: columns * tile + gmMTileGap * (columns - 1),
        child: Wrap(
          spacing: gmMTileGap,
          runSpacing: gmMTileGap,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: tile,
                height: tile + extra,
                child: _tile(i, view.pictures[board.cards[i]]!, l10n),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(int index, ActivityPicture picture, AppLocalizations l10n) {
    final board = view.board;
    final matched = board.isMatched(index);
    final selected = board.isSelected(index);
    final visible = board.isVisible(index, keepVisible: view.keepVisible);
    final state = matched
        ? MomentsTileState.matched
        : selected
        ? MomentsTileState.selected
        : visible
        ? MomentsTileState.idle
        : MomentsTileState.faceDown;
    // Hidden tiles stay generic: no picture name reaches a screen reader.
    final name = visible
        ? l10n.gentleGameTileLabel(
            picture.visibleSemanticLabel(l10n),
            index + 1,
          )
        : l10n.gentleGameHiddenTileLabel(index + 1);
    return MomentsPictureTile(
      label: picture.localizedLabel(l10n),
      image: _image(picture),
      state: state,
      semanticsLabel: matched ? '$name, ${l10n.commonMatched}' : name,
      onTap: matched ? null : () => view.onTile(index),
    );
  }

  static ImageProvider? _image(ActivityPicture picture) {
    final path = picture.path;
    if (path != null) {
      return ResizeImage(FileImage(File(path)), width: 768);
    }
    final asset = picture.asset;
    return asset == null ? null : AssetImage(asset);
  }
}
