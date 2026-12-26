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
/// of 4 to 24 tiles and a conversation idea; once every pair is found, the end
/// button takes the idea's place. The tiles keep their size and place in every
/// state: only their colour changes. It only lays out the screen;
/// `GentleGamePage` keeps the board, saving and resuming, and passes the
/// actions in.
///
/// On an iPad on its side the board is on the left, and the heading and the
/// idea are in a [gmMIdeaColumn] wide column on the right.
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
    this.familyPhotos = false,
    this.onPictureError,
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

  /// The pictures are family photos: they fill their tiles, and no name is
  /// written at any size.
  final bool familyPhotos;

  /// The picture with this id cannot be shown.
  final ValueChanged<String>? onPictureError;

  /// Whether the conversation idea is open when a board of [tiles] opens: on
  /// an iPad always; on a phone where the open idea fits under the board
  /// (4 tiles, and 16, whose tiles are as wide as the phone allows anyway).
  static bool ideaStartsOpen(BuildContext context, int tiles) =>
      MomentsFormFactor.from(context).isTablet || tiles == 4 || tiles == 16;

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
            final side = form.isLandscape;
            final space = _Spacing.of(context);
            final reserved = _reserved(context, width, space);
            final sheetHeight = viewport.maxHeight - reserved.above;
            final metrics = _BoardMetrics.compute(
              context,
              count: board.cards.length,
              names: [
                for (final id in board.cards.toSet())
                  pictures[id]!.localizedLabel(l10n),
              ],
              width: side
                  ? innerWidth - gmMIdeaColumn - gmMSheetInset
                  : innerWidth,
              maxHeight: sheetHeight - reserved.around,
              maxTile: !tablet
                  ? double.infinity
                  : side
                  ? gmMTabletTileMaxLandscape
                  : gmMTabletTileMaxPortrait,
              form: form,
              space: space,
              showNames: !familyPhotos,
            );
            final boardWidget = _Board(view: this, metrics: metrics);
            final List<Widget> content;
            // At large text the board can be taller than its room. The end
            // buttons are then pinned under the scroll area, so they are on
            // screen when the last pair is found.
            var finishPinned = false;
            if (side) {
              // What is not on screen now still keeps its room, so neither
              // folding the idea nor finishing the board moves anything.
              Widget room(Widget child) => Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: child,
              );
              content = [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: max(0, sheetHeight - space.top - space.bottom),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: boardWidget),
                      const SizedBox(width: gmMSheetInset),
                      SizedBox(
                        width: gmMIdeaColumn,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            heading,
                            SizedBox(height: space.gap),
                            Stack(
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ];
            } else {
              finishPinned =
                  metrics.height + reserved.around > sheetHeight + 0.5;
              final under = finishPinned && finish != null
                  ? null
                  : finish ?? ideaBox;
              content = [
                heading,
                SizedBox(height: space.gap),
                boardWidget,
                if (under != null) ...[
                  SizedBox(height: space.gap - gmMLedge),
                  under,
                ],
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
                      // Just under the status bar, and as far above the
                      // sheet. On iPad 24 from the sides.
                      padding: EdgeInsets.fromLTRB(
                        _topInset(tablet),
                        gmMStackTight,
                        _topInset(tablet),
                        gmMStackTight,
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
                                child: SingleChildScrollView(
                                  padding: EdgeInsets.fromLTRB(
                                    gmMSheetInset,
                                    space.top,
                                    gmMSheetInset,
                                    space.bottom,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: content,
                                  ),
                                ),
                              ),
                              if (finish != null && finishPinned)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    gmMSheetInset,
                                    0,
                                    gmMSheetInset,
                                    momentsBottomInset(context),
                                  ),
                                  child: finish,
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

  /// The height everything but the board takes: `above` the sheet, and
  /// `around` the board inside it. Measured at the text size in use, for the
  /// idea as it starts on this board ([ideaStartsOpen], over a single line)
  /// or the end button, whichever is taller, so the tiles are the same size
  /// whatever the idea says and whether it is shown or folded (a longer idea
  /// scrolls the page). With the instruction and the idea beside the board
  /// they take no height.
  ({double above, double around}) _reserved(
    BuildContext context,
    double width,
    _Spacing space,
  ) {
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

    final form = MomentsFormFactor.from(context);
    final above =
        gmMStackTight * 2 +
        MomentsPlayBar.heightOf(
          context,
          breakLabel: l10n.momentsTakeABreak,
          round: _round(l10n),
          width: width - 2 * _topInset(form.isTablet),
        );
    if (form.isLandscape) {
      return (above: above, around: space.top + space.bottom);
    }
    final heading = [
      l10n.momentsPairsTitle,
      l10n.momentsPairsLookAgain,
      l10n.gentleGameAllPairsTogether,
      l10n.momentsPairsPreview,
    ].map((t) => measure(t, theme.textTheme.titleLarge, inner, gmMCapTitle));
    final top = space.top + heading.reduce(max) + space.gap;
    // A phone on its side is too low for anything but the board; the rest is
    // a scroll below.
    if (space.low) return (above: above, around: top + space.bottom);
    final ideaHeader = MomentsPromptBox.headerHeight(
      context,
      title: l10n.momentsConversationIdea,
      actions: [l10n.momentsShow, l10n.momentsHide],
      width: inner,
    );
    final ideaBody =
        gmMStack +
        measure('x', theme.textTheme.bodyLarge, inner, gmMCapBody) +
        gmMSection -
        gmMBoxInset;
    final ideaBox = !showIdeas
        ? 0.0
        : gmMBoxInset * 2 +
              ideaHeader +
              (ideaStartsOpen(context, board.cards.length) ? ideaBody : 0);
    final button =
        max(
          gmTargetHero,
          measure(
                l10n.momentsContinue,
                theme.textTheme.labelLarge,
                inner,
                gmMCapButton,
              ) +
              gmMStackTight * 2,
        ) +
        gmMLedge;
    return (
      above: above,
      around: top + space.gap - gmMLedge + max(ideaBox, button) + space.bottom,
    );
  }
}

/// The spacing of the sheet, by the room there is.
class _Spacing {
  const new({
    required this.top,
    required this.gap,
    required this.bottom,
    this.low = false,
    this.short = false,
  });

  factory of(BuildContext context) {
    final bottom = momentsBottomInset(context);
    if (MomentsFormFactor.from(context).isTablet) {
      return _Spacing(top: gmMSheetInset, gap: gmMSection, bottom: bottom);
    }
    final size = MediaQuery.sizeOf(context);
    final low = size.width > size.height;
    if (!low && size.height >= gmMBoardShortPhone) {
      return _Spacing(top: gmMBoxInset, gap: gmMBoxInset, bottom: bottom);
    }
    // An iPhone SE has no Home bar to keep clear of.
    final clear = MediaQuery.paddingOf(context).bottom > 0;
    return _Spacing(
      top: gmMBoxInset,
      gap: gmMStack,
      bottom: clear ? bottom : gmMBoxInset,
      low: low,
      short: !low,
    );
  }

  /// Above the heading, between the parts, and under the last one.
  final double top;
  final double gap;
  final double bottom;

  /// A phone on its side.
  final bool low;

  /// An iPhone SE.
  final bool short;
}

/// How the board's tiles are laid out (DESIGN.md › Picture pairs boards): the
/// columns, the tile's size and the room its name needs under the picture.
class _BoardMetrics {
  const new({
    required this.tile,
    required this.picture,
    required this.columns,
    required this.rows,
    required this.gap,
    this.nameRoom,
  });

  /// Tiles as large as the room allows, never below [gmMBoardTileMin] and
  /// never above [maxTile].
  factory compute(
    BuildContext context, {
    required int count,
    required List<String> names,
    required double width,
    required double maxHeight,
    required double maxTile,
    required MomentsFormFactor form,
    required _Spacing space,
    required bool showNames,
  }) {
    // Six tiles on a phone are large enough to carry their names.
    final named = showNames && count == 6 && !form.isTablet;
    double across(int columns, double gap) =>
        (width - gap * (columns - 1)) / columns;
    double nameWidth(int columns) =>
        across(columns, gmMTileGap) - 2 * gmMBoardTileInset;
    var columns = _columns(count, form, space);
    // Three across on an iPhone SE, unless a word of a name would break.
    if (named &&
        space.short &&
        !momentsWordsFit(
          context,
          names,
          Theme.of(context).textTheme.titleMedium,
          nameWidth(columns),
        )) {
      columns = 2;
    }
    final rows = (count / columns).ceil();
    final gap = !form.isTablet && columns >= 4 ? gmMBoardGapDense : gmMTileGap;
    final byWidth = min(across(columns, gap), maxTile);
    // The ledge of the last row is not part of a gap.
    final byHeight = (maxHeight - gmMLedge - gap * (rows - 1)) / rows;
    if (!named) {
      final tile = max(gmMBoardTileMin, min(byWidth, byHeight));
      return _BoardMetrics(
        tile: _floor(tile),
        picture: _floor(tile),
        columns: columns,
        rows: rows,
        gap: gap,
      );
    }
    // The name takes room from the picture, which stays square: a lower tile
    // is also narrower, and a narrower one may need two lines for a name.
    double room(double tile) =>
        momentsNamesHeight(context, names, tile - 2 * gmMBoardTileInset) +
        gmMStackTight;
    final least = columns == 2
        ? min(byWidth, gmMTileMin)
        : min(byWidth, across(columns, gap));
    // Each time the tile gets narrower its name may need another line.
    var tile = byWidth;
    while (tile > least && tile > byHeight - room(_floor(tile))) {
      tile = max(least, min(tile - 0.5, byHeight - room(_floor(tile))));
    }
    final nameRoom = room(_floor(tile)).ceilToDouble();
    return _BoardMetrics(
      tile: _floor(tile),
      picture: _floor(max(gmMBoardTileMin, min(tile, byHeight - nameRoom))),
      columns: columns,
      rows: rows,
      gap: gap,
      nameRoom: nameRoom,
    );
  }

  /// Columns by number of tiles; every row is full.
  static int _columns(int count, MomentsFormFactor form, _Spacing space) {
    // A phone on its side: two rows.
    if (space.low) return min(8, count ~/ 2);
    return switch (form) {
      MomentsFormFactor.tabletLandscape => switch (count) {
        <= 4 => 2,
        6 => 3,
        <= 16 => 4,
        _ => 6,
      },
      _ => switch (count) {
        6 when space.short => 3,
        <= 8 => 2,
        12 => 3,
        _ => 4,
      },
    };
  }

  /// To the half point, so tiles stay sharp.
  static double _floor(double size) => (size * 2).floorToDouble() / 2;

  /// The tile's width.
  final double tile;

  /// The height of a tile without its name; equal to [tile] when the picture
  /// is square.
  final double picture;
  final int columns;
  final int rows;
  final double gap;

  /// See [MomentsPictureTile.nameRoom].
  final double? nameRoom;

  /// The tile's face, without its ledge.
  double get face => picture + (nameRoom ?? 0);

  /// The width of a full row of tiles.
  double get width => columns * tile + gap * (columns - 1);

  /// The height of the board, down to the last row's ledge.
  double get height => rows * face + gap * (rows - 1) + gmMLedge;
}

class _Board extends StatelessWidget {
  const new({required this.view, required this.metrics});

  final MomentsPairsView view;
  final _BoardMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final board = view.board;
    final count = board.cards.length;
    final l10n = context.l10n;
    return Center(
      child: SizedBox(
        width: metrics.width,
        child: Wrap(
          spacing: metrics.gap,
          // A tile's box includes its ledge, which lies in the gap.
          runSpacing: metrics.gap - gmMLedge,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: metrics.tile,
                height: metrics.face + gmMLedge,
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
      nameRoom: metrics.nameRoom,
      small: metrics.tile < gmMBoardTileSmallBelow,
      fit: view.familyPhotos ? BoxFit.cover : BoxFit.contain,
      onImageError: view.onPictureError == null
          ? null
          : () => view.onPictureError!(picture.id),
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
