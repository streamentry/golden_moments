import 'dart:io';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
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
///
/// On an iPad held upright the heading, board and idea share one column as
/// wide as the board (tiles up to [gmMTabletTileMaxPortrait]). On its side
/// the idea sits in a [gmMIdeaColumn] wide column beside the board (tiles up
/// to [gmMTabletTileMaxLandscape]); hiding it folds the column away and the
/// board recentres.
/// Where a scene with its own sound and movement shows its foil.
enum MomentsPairsFoil {
  none,

  /// Face-down levels: on each card back.
  cards,

  /// Face-up levels: on the sheet.
  sheet,
}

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
    this.round,
    this.onCarryOn,
    this.showIdeas = true,
    this.previewing = false,
    this.foil = MomentsPairsFoil.none,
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

  /// In a session: which of its [todayRoundCount] rounds this is, shown at the
  /// top end as dots and "1 of 3".
  final int? round;

  /// Today session: when set, a finished board offers only "Continue".
  final VoidCallback? onCarryOn;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  /// A new face-down board is showing its pictures before it turns over:
  /// the title invites a look and the tiles cannot be picked yet.
  final bool previewing;

  /// The foil of a scene with its own sound and movement (DESIGN.md ›
  /// Pictures with sound and movement).
  final MomentsPairsFoil foil;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final form = MomentsFormFactor.from(context);
    final title = previewing
        ? l10n.momentsPairsPreview
        : board.complete
        ? l10n.gentleGameAllPairsTogether
        : board.waitingForNextTurn
        ? l10n.momentsPairsLookAgain
        : l10n.momentsPairsTitle;
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      color: scheme.onSurface,
    );
    final titles = [
      l10n.momentsPairsTitle,
      l10n.momentsPairsLookAgain,
      l10n.gentleGameAllPairsTogether,
      l10n.momentsPairsPreview,
    ];
    final titleScaler = MediaQuery.textScalerOf(context).clamp(
      maxScaleFactor: gmMCapTitle / (titleStyle?.fontSize ?? gmMCapTitle),
    );
    final heading = LayoutBuilder(
      builder: (context, box) {
        // The heading keeps the room of its longest title, so the board
        // never moves when the title changes (on a narrow phone or at a
        // large text size one of them may take two lines).
        var room = 0.0;
        for (final t in titles) {
          final painter = TextPainter(
            text: TextSpan(text: t, style: titleStyle),
            textDirection: Directionality.of(context),
            textScaler: titleScaler,
          )..layout(maxWidth: box.maxWidth);
          room = max(room, painter.height);
          painter.dispose();
        }
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: room),
          child: Semantics(
            header: true,
            liveRegion: true,
            // "Have another look." comes and goes with a soft cross-fade.
            child: MomentsCrossFade(
              child: SizedBox(
                key: ValueKey(title),
                width: double.infinity,
                child: MomentsCappedText(
                  title,
                  style: titleStyle,
                  cap: gmMCapTitle,
                ),
              ),
            ),
          ),
        );
      },
    );
    final ideaBox = showIdeas
        ? MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: ideaOpen ? idea : null,
            action: MomentsOutlineButton(
              compact: true,
              label: ideaOpen ? l10n.momentsHide : l10n.momentsShow,
              alternative: ideaOpen ? l10n.momentsShow : l10n.momentsHide,
              onTap: onToggleIdea,
            ),
          )
        : null;
    final finish = !board.complete ? null : _finish(l10n);

    final page = Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) {
            final tablet = form.isTablet;
            final width = tablet
                ? viewport.maxWidth
                : min(viewport.maxWidth, gmMSheetMaxWidth);
            final innerWidth = width - gmMSheetInset * 2;
            // iPad on its side: the idea sits in a column beside the board,
            // so the board gets the width the column leaves. The room is kept
            // while the idea is folded, so the tiles do not change size.
            final beside = form.isLandscape && showIdeas;
            final boardAvailable = beside
                ? innerWidth - gmMIdeaColumn - gmMSheetInset
                : innerWidth;
            final maxHeight =
                viewport.maxHeight -
                _reserved(context, width, ideaBelow: !form.isLandscape);
            final maxTile = !tablet
                ? double.infinity
                : form.isLandscape
                ? gmMTabletTileMaxLandscape
                : gmMTabletTileMaxPortrait;
            final metrics = _BoardMetrics.compute(
              context,
              count: board.cards.length,
              width: boardAvailable,
              maxHeight: maxHeight,
              maxTile: maxTile,
              tablet: tablet,
            );
            final boardWidget = _Board(view: this, metrics: metrics);
            final List<Widget> content;
            Widget? dockedIdea;
            // iPad upright: the end buttons sit in the bottom block.
            var finishDocked = false;
            if (!tablet) {
              content = [
                heading,
                const SizedBox(height: gmMSheetInset),
                boardWidget,
                // A finished board hands the room under it to the end
                // buttons; the idea comes back on the picture moment. Kept,
                // the pinned buttons cut it in half.
                if (ideaBox != null && finish == null) ...[
                  const SizedBox(height: gmMSheetInset),
                  ideaBox,
                ],
              ];
            } else if (!form.isLandscape) {
              content = [
                Center(
                  child: SizedBox(
                    width: metrics.width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        const SizedBox(height: gmMSheetInset),
                        boardWidget,
                      ],
                    ),
                  ),
                ),
              ];
              // As the hi-fi: the idea sits at the bottom of the sheet and
              // the board is centred in the room above it. The bottom block
              // always keeps the room of the open idea and of the end
              // buttons, whichever is taller, so folding the idea or
              // finishing the board never moves a tile (hi-fi: tiles never
              // move). The end buttons take the idea's place there.
              Widget room(Widget child) => Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: child,
              );
              finishDocked = true;
              dockedIdea = Center(
                child: SizedBox(
                  width: metrics.width,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      if (ideaBox != null)
                        room(
                          MomentsPromptBox(
                            title: l10n.momentsConversationIdea,
                            body: idea,
                            action: MomentsOutlineButton(
                              compact: true,
                              label: l10n.momentsHide,
                              alternative: l10n.momentsShow,
                              onTap: onToggleIdea,
                            ),
                          ),
                        ),
                      room(_finish(l10n, placeholder: true)),
                      ?finish ?? ideaBox,
                    ],
                  ),
                ),
              );
            } else {
              // The board and the idea column are one centred group while
              // ideas are on, open or folded: folded, the box keeps its
              // "Conversation idea" line with Show, as upright, so Show is
              // never alone, and the board never moves.
              final column = ideaBox != null;
              final groupWidth =
                  metrics.width + (column ? gmMSheetInset + gmMIdeaColumn : 0);
              final ideaSlot = ideaBox;
              content = [
                Center(
                  child: SizedBox(
                    width: groupWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        const SizedBox(height: gmMSheetInset),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: metrics.width, child: boardWidget),
                            if (ideaSlot != null) ...[
                              const SizedBox(width: gmMSheetInset),
                              SizedBox(width: gmMIdeaColumn, child: ideaSlot),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ];
            }
            // The top bar and the end buttons are pinned outside the scroll
            // area: when the board is finished nothing above it moves, and
            // at large text the way to stop stays on screen.
            return Column(
              children: [
                Center(
                  child: SizedBox(
                    width: width,
                    child: Padding(
                      // As the hi-fi: just under the status bar, the sheet
                      // a little further below.
                      // On iPad the hi-fi keeps 24 from the sides.
                      padding: EdgeInsets.fromLTRB(
                        _topInset(tablet),
                        gmMStackTight,
                        _topInset(tablet),
                        gmMSheetInset,
                      ),
                      child: _topRow(l10n, width - 2 * _topInset(tablet)),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: width,
                      child: MomentsFoil(
                        // A scene with its own sound and movement, face up:
                        // a foil frame inside the sheet's top and sides,
                        // fading out long before the screen corners.
                        show: foil == MomentsPairsFoil.sheet,
                        radius: const BorderRadius.vertical(
                          top: Radius.circular(gmMRadiusFoilFrame),
                        ),
                        inset: const EdgeInsets.fromLTRB(
                          gmMStackTight,
                          gmMStackTight,
                          gmMStackTight,
                          0,
                        ),
                        fade: MomentsFoilFade.fromTop,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(gmMRadiusSheet),
                            ),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, area) =>
                                      SingleChildScrollView(
                                        padding: EdgeInsets.fromLTRB(
                                          gmMSheetInset,
                                          gmMSheetInset,
                                          gmMSheetInset,
                                          dockedIdea == null
                                              ? gmMSheetInset
                                              : momentsBottomInset(context),
                                        ),
                                        child: dockedIdea == null
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: content,
                                              )
                                            : ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  minHeight: max(
                                                    0,
                                                    area.maxHeight -
                                                        gmMSheetInset -
                                                        momentsBottomInset(
                                                          context,
                                                        ),
                                                  ),
                                                ),
                                                // The board sits centred above
                                                // the bottom block, which keeps
                                                // to the bottom.
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    const SizedBox.shrink(),
                                                    ...content,
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            top: gmMSheetInset,
                                                          ),
                                                      child: dockedIdea,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                      ),
                                ),
                              ),
                              if (finish != null && !finishDocked)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    gmMSheetInset,
                                    0,
                                    gmMSheetInset,
                                    momentsBottomInset(context),
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: tablet ? metrics.width : null,
                                      child: finish,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    return MomentsStatusBar(
      background: scheme.surfaceContainerLowest,
      child: page,
    );
  }

  Widget _finish(AppLocalizations l10n, {bool placeholder = false}) {
    return Column(
      key: placeholder ? null : finishKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: onCarryOn != null
          ? [
              MomentsPrimaryButton(
                label: l10n.momentsContinue,
                icon: GmMIcon.play,
                onTap: onCarryOn,
              ),
            ]
          : [
              MomentsPrimaryButton(
                label: l10n.commonPlayAgain,
                icon: GmMIcon.restart,
                onTap: onPlayAgain,
              ),
              const SizedBox(height: gmMBoxInset),
              MomentsOutlineButton(
                label: l10n.commonDoneForNow,
                icon: GmMIcon.check,
                onTap: onDone,
              ),
            ],
    );
  }

  /// How far the top bar is from the sides.
  static double _topInset(bool tablet) => tablet ? gmMSheetInset : gmMBoxInset;

  MomentsRound? _round(AppLocalizations l10n) => switch (round) {
    null => null,
    final current => MomentsRound(
      current: current,
      total: todayRoundCount,
      label: l10n.momentsCountOf(current, todayRoundCount),
      spoken: l10n.momentsRoundOf(current, todayRoundCount),
    ),
  };

  /// "Take a break" at the start; in a session the round at the end.
  Widget _topRow(AppLocalizations l10n, double width) => MomentsPlayBar(
    breakLabel: l10n.momentsTakeABreak,
    onBreak: onTakeBreak,
    round: _round(l10n),
    width: width,
  );

  /// Height everything but the board takes while playing, so the board can
  /// fill the rest. Measured at the text size in use with the idea open
  /// over a single line, so the tiles are the same size whatever the idea
  /// says and whether it is shown or folded; at large text the board leaves
  /// room for the larger bars (a longer idea still scrolls the page). With
  /// the idea beside the board ([ideaBelow] false) it takes no height.
  double _reserved(
    BuildContext context,
    double width, {
    required bool ideaBelow,
  }) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final inner = width - gmMSheetInset * 2;
    final scaler = MediaQuery.textScalerOf(context);
    // At the text size in use, up to each text's cap, so at large text the
    // board leaves room for the bars and labels that grow with it.
    double measure(String text, TextStyle? style, double max, double cap) {
      final size = style?.fontSize ?? gmMCapSmall;
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler.clamp(maxScaleFactor: cap / size),
      )..layout(maxWidth: max);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final tablet = MomentsFormFactor.from(context).isTablet;
    final topRow =
        gmMBoxInset * 2 +
        MomentsPlayBar.heightOf(
          context,
          breakLabel: l10n.momentsTakeABreak,
          round: _round(l10n),
          width: width - 2 * _topInset(tablet),
        );
    final heading = [
      l10n.momentsPairsTitle,
      l10n.momentsPairsLookAgain,
      l10n.gentleGameAllPairsTogether,
      l10n.momentsPairsPreview,
    ].map((t) => measure(t, theme.textTheme.titleLarge, inner, gmMCapTitle));
    final ideaHeader = max(
      gmTargetPrimary,
      measure(
        l10n.momentsConversationIdea,
        theme.textTheme.labelSmall,
        inner,
        gmMCapSmall,
      ),
    );
    final ideaBody =
        gmMStack + measure('x', theme.textTheme.bodyLarge, inner, gmMCapBody);
    final below = showIdeas && ideaBelow;
    final ideaBox = below
        ? gmMBoxInset + ideaHeader + ideaBody + gmMSection + 16
        : 0.0;
    // With the idea beside the board (iPad on its side) nothing under the
    // board makes way for the end button, so its room is kept from the start
    // and the finished board does not slide under it.
    final endButton = ideaBelow
        ? 0.0
        : max(
                gmTargetHero,
                measure(
                      l10n.momentsContinue,
                      theme.textTheme.labelLarge,
                      inner,
                      gmMCapButton,
                    ) +
                    gmMStackTight * 2,
              ) +
              gmMLedge +
              momentsBottomInset(context);
    return topRow +
        gmMSheetInset * 2 +
        heading.reduce(max) +
        // The gap above the idea box goes with it.
        gmMSheetInset * (below ? 2 : 1) +
        ideaBox +
        endButton;
  }
}

/// How the board's tiles are laid out: the tile size, the columns and the
/// room each tile's label needs under its picture.
class _BoardMetrics {
  const new({
    required this.tile,
    required this.picture,
    required this.columns,
    required this.extra,
  });

  /// Square-ish tiles as large as the room allows, never below [gmMTileMin]
  /// wide and never above [maxTile]: two columns on a phone, three or four on
  /// a wide screen, and every row full.
  factory compute(
    BuildContext context, {
    required int count,
    required double width,
    required double maxHeight,
    required double maxTile,
    required bool tablet,
  }) {
    // Full rows only: 4 tiles 2 × 2, 6 in threes, 8 and 12 in fours.
    final columns = (!tablet && width < 520) || count <= 4
        ? 2
        : (count <= 6 ? 3 : 4);
    final rows = (count / columns).ceil();
    final labelStyle = Theme.of(context).textTheme.titleMedium;
    final labelSize = labelStyle?.fontSize ?? 19;
    double extraFor(double scale) =>
        // The label, its gap and the ledge sit under a square picture.
        gmMStackTight +
        scale * labelSize * (labelStyle?.height ?? 1.2) +
        gmMLedge;
    final extra = extraFor(
      MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: gmMCapLabel / labelSize)
              .scale(labelSize) /
          labelSize,
    );
    final byWidth = (width - gmMTileGap * (columns - 1)) / columns;
    // The tile is sized for its label at the text size in use, so at large
    // text the board makes room for it rather than running under the bar.
    final byHeight = (maxHeight - gmMTileGap * (rows - 1)) / rows - extra;
    // iPad keeps square pictures. On a phone the tiles fill the board's
    // width as in the hi-fi (six tiles: two wide columns), and the picture
    // is as tall as the room allows, up to square.
    final tile = max(
      gmMTileMin,
      tablet ? min(min(byWidth, byHeight), maxTile) : min(byWidth, maxTile),
    ).floorToDouble();
    final picture = tablet
        ? tile
        : max(gmMTileMin, min(tile, byHeight)).floorToDouble();
    return _BoardMetrics(
      tile: tile,
      picture: picture,
      columns: columns,
      extra: extra,
    );
  }

  /// The tile's width.
  final double tile;

  /// The height of the picture part of a tile (the tile is this plus
  /// [extra]); equal to [tile] when the picture is square.
  final double picture;
  final int columns;
  final double extra;

  /// The width of a full row of tiles.
  double get width => columns * tile + gmMTileGap * (columns - 1);
}

class _Board extends StatelessWidget {
  const new({required this.view, required this.metrics});

  final MomentsPairsView view;
  final _BoardMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final board = view.board;
    final count = board.cards.length;
    final tile = metrics.tile;
    final extra = metrics.extra;
    final l10n = context.l10n;
    return Center(
      child: SizedBox(
        width: metrics.width,
        child: Wrap(
          spacing: gmMTileGap,
          runSpacing: gmMTileGap,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: tile,
                height: metrics.picture + extra,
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
      onTap: matched || view.previewing ? null : () => view.onTile(index),
      foil: view.foil == MomentsPairsFoil.cards,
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
