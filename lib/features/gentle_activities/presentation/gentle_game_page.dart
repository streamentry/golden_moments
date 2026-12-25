import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_comfort_sheet.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_end_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/picture_view.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/rating/review_request.dart';
import 'package:golden_moments/shared/sharing/share_invitation.dart';
import 'package:golden_moments/shared/widgets/gm_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The matching activity: the board comes first, "Done for now" is always
/// visible, and comfort settings open only on request (GM-001/002/003/005).
class GentleGamePage extends StatefulWidget {
  const new({
    required this.pictures,
    this.preferencesStore = const GentlePreferencesStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.sessionStore = const GentleSessionStore(),
    this.sessionKey = 'starter',
    this.onRoundFinished,
    this.onBoardComplete,
    this.keepUntouchedBoard = false,
    this.keepPictureOrder = false,
    this.theme,
    this.ideas,
    this.breakRound,
    this.breakScene,
    this.soundAndMovement = false,
    this.familyPhotos = false,
    this.earlierPictures = const [],
    this.onThemes,
    this.onPictures,
    this.onDone,
    this.refreshPictures,
    this.mismatchPause = gmRedesign
        ? const Duration(milliseconds: gmMDurationMismatchPause)
        : null,
    this.preview = gmRedesign
        ? const Duration(milliseconds: gmMDurationPreview)
        : null,
    super.key,
  });
  final List<ActivityPicture> pictures;
  final GentlePreferencesStore preferencesStore;

  /// Moments only: whether the conversation idea box is shown.
  final ConversationIdeasStore ideasStore;
  final GentleSessionStore sessionStore;

  /// Separates saved boards by picture source (starter vs family photos).
  final String sessionKey;

  /// Today session (Moments only): when set, a finished board offers one
  /// "Carry on" that clears the round's saved board and calls this, instead
  /// of Play again and Done for now. Never called by itself.
  final VoidCallback? onRoundFinished;

  /// Today session (Moments only): called once when the last pair is found,
  /// before "Carry on" is tapped, so a break taken on the finished board
  /// does not bring the round back.
  final VoidCallback? onBoardComplete;

  /// Today session (Moments only): the board is kept from the moment it is
  /// laid out, not only once a picture is turned, so Continue on Home
  /// brings back the very same layout. Only the picture ids and positions
  /// are kept, in the existing saved-board format.
  final bool keepUntouchedBoard;

  /// Takes the first pictures in the order given instead of choosing among
  /// them at random.
  final bool keepPictureOrder;

  /// Picture pairs of a theme (Moments only): its ideas, its cover for the
  /// break and its name in "The flower pictures are together again."
  final MomentsTheme? theme;

  /// Moments only: the conversation ideas to show; otherwise the theme's,
  /// otherwise two generic ones.
  final List<String Function(AppLocalizations)>? ideas;

  /// Today session (Moments only): the 1-based round, said on the break
  /// screen, which then also offers "Start this round again".
  final int? breakRound;

  /// Moments only: the picture behind the break screen; otherwise the
  /// theme's cover, otherwise the Home bench.
  final ImageProvider? breakScene;

  /// Moments only: the scene has its own sound and movement, so the board
  /// shows the foil: on the card backs at face-down levels, on the sheet
  /// otherwise.
  final bool soundAndMovement;

  /// Moments only: [pictures] are family photos. No name is on the board, one
  /// that cannot be opened is set aside so the rest stays playable, and the end
  /// shows one of them large.
  final bool familyPhotos;

  /// Moments only: pictures that are no longer among [pictures] but may be on
  /// an unfinished board saved by an earlier version. They only bring that
  /// board back; a new one never uses them.
  final List<ActivityPicture> earlierPictures;

  /// Moments only: Themes at the end; the page underneath when null.
  final VoidCallback? onThemes;

  /// Moments only: Pictures at the end, to play the theme with other ones.
  /// Null when it has no others.
  final VoidCallback? onPictures;

  /// Moments only: opened from the carer area, the end has Done, which
  /// returns there, in place of Home.
  final VoidCallback? onDone;

  /// Moments only: read again before Play again, so a photo hidden or removed
  /// since is not in the next board. With fewer than two left the page closes.
  final Future<List<ActivityPicture>> Function()? refreshPictures;

  /// How long a mismatched pair stays in view before it turns back on its
  /// own. Moments: one second, so the player sees how the game works; the
  /// classic board (null) waits for the next tap.
  final Duration? mismatchPause;

  /// Face-down levels: a new board first shows every picture for this long,
  /// then turns over on its own, so the player sees how the game goes
  /// without having to do anything. Null (classic): the board starts face
  /// down.
  final Duration? preview;

  @override
  State<GentleGamePage> createState() => _GentleGamePageState();
}

class _GentleGamePageState extends State<GentleGamePage> {
  GentleBoard? _board;

  /// What the boards are made of; see [GentleGamePage.refreshPictures].
  late List<ActivityPicture> _pictures = widget.pictures;

  /// Family photos that could not be shown.
  final Set<String> _unreadable = {};
  Timer? _turnBack;

  /// A new face-down board is showing its pictures before it turns over.
  bool _previewing = false;
  Timer? _preview;
  GentlePreferences _prefs = const GentlePreferences();
  bool _invite = false;
  bool _shared = false;
  final GmMoreBelow _moreBelow = GmMoreBelow();

  /// The line under the board that names the finish; at large text the
  /// page scrolls to it when the last pair is found.
  final GlobalKey _finishKey = GlobalKey();

  /// "All pairs together.", above the board unless the text is very large.
  final GlobalKey _headingKey = GlobalKey();

  /// Moments redesign: whether the conversation idea is open (null: the
  /// default, see [MomentsPairsView.ideaStartsOpen]) and which is shown.
  bool? _ideaOpen;

  /// Read once when the screen opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;
  int _idea = 0;

  /// Picture pairs of a theme: the finished board has been carried on to the
  /// scene that ends it.
  bool _showEnd = false;

  /// Placed on the Moments end buttons.
  final GlobalKey _playAgainKey = GlobalKey();

  /// False until a saved board has been offered (or ruled out). Until then
  /// taps are not saved, so an earlier unfinished board is never overwritten
  /// before the person has been asked about it.
  bool _resumeSettled = false;

  List<ActivityPicture> get _usable => [
    for (final picture in _pictures)
      if (!_unreadable.contains(picture.id)) picture,
  ];

  /// Largest comfortable size no bigger than the pictures available.
  int get _pairs {
    if (gmRedesign) {
      return momentsPairsFor(
        _prefs.pairs,
        tablet: MomentsFormFactor.read(context).isTablet,
        available: _usable.length,
      );
    }
    final fits = GentlePreferences.pairChoices.where(
      (p) => p <= widget.pictures.length,
    );
    if (fits.isEmpty) return 0;
    return fits.contains(_prefs.pairs) ? _prefs.pairs : fits.last;
  }

  @override
  void initState() {
    super.initState();
    _start();
    unawaited(_loadSaved());
    if (gmRedesign) unawaited(_loadIdeasSetting());
  }

  Future<void> _loadIdeasSetting() async {
    final show = await widget.ideasStore.load();
    if (mounted && show != _showIdeas) setState(() => _showIdeas = show);
  }

  @override
  void dispose() {
    _turnBack?.cancel();
    _preview?.cancel();
    _settleInvitation();
    _moreBelow.dispose();
    super.dispose();
  }

  /// The board is playable immediately with defaults; saved comfort choices
  /// apply only while the board is still untouched.
  Future<void> _loadSaved() async {
    final saved = await widget.preferencesStore.load();
    if (!mounted) return;
    if (saved != _prefs && _untouched) {
      setState(() {
        _prefs = saved;
        _start();
      });
    }
    try {
      await _offerResume();
    } finally {
      _resumeSettled = true;
    }
    // The layout on screen now is the one Continue should bring back.
    if (widget.keepUntouchedBoard && mounted) _persist();
  }

  bool get _untouched {
    final board = _board;
    return board == null || !(board.hasProgress || board.complete);
  }

  /// Resuming is always a visible choice: a saved board is offered once, on
  /// opening, and never replaces a board the person has already started.
  /// In a Today round the choice was Home's Continue, so it is not asked.
  Future<void> _offerResume() async {
    final session = await widget.sessionStore.load(widget.sessionKey);
    if (session == null || !mounted || !_untouched) return;
    final restored = session.toBoard(
      availablePictureIds: {
        for (final p in _usable) p.id,
        for (final p in widget.earlierPictures) p.id,
      },
      renamed: ActivityPicture.legacyIds,
    );
    if (restored == null) {
      // Deleted photos or an unusable record: start fresh, change nothing else.
      await widget.sessionStore.clear(widget.sessionKey);
      return;
    }
    // A Today round was opened by Continue (or the session it belongs to):
    // that was the choice, and "Start today again" on Home is the other
    // one, so the round comes back exactly as it was, without asking again.
    final resume = widget.onRoundFinished != null
        ? true
        : await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) {
              final l10n = context.l10n;
              return AlertDialog(
                scrollable: true,
                title: GmTitle(l10n.gentleGameResumeTitle),
                content: Text(l10n.gentleGameResumeBody),
                actions: gmDialogActions(
                  other: TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      l10n.gentleGameResumeStartFresh,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  primary: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(
                      l10n.gentleGameResumeCarryOn,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  labels: (
                    l10n.gentleGameResumeStartFresh,
                    l10n.gentleGameResumeCarryOn,
                  ),
                ),
              );
            },
          );
    if (!mounted) return;
    if (resume ?? false) {
      if (_untouched) {
        _settleInvitation();
        setState(() {
          _board = restored;
          // A board taken up again goes straight on, face down; one that was
          // only laid out still gets its first look.
          if (restored.hasProgress) {
            _endPreview();
          } else {
            _beginPreview();
          }
        });
        _scheduleTurnBack();
      }
    } else if (resume == false) {
      await widget.sessionStore.clear(widget.sessionKey);
    }
    // Dismissed with system back (null): nothing was chosen, so the saved
    // board stays until a deliberate choice or the next move replaces it.
  }

  /// Saves the unfinished board; a finished or empty board leaves nothing to
  /// resume. Never awaited by play, and failures are harmless.
  void _persist() {
    if (!_resumeSettled) return;
    final board = _board;
    if (board == null ||
        board.complete ||
        !(board.hasProgress || widget.keepUntouchedBoard)) {
      unawaited(widget.sessionStore.clear(widget.sessionKey));
    } else {
      unawaited(
        widget.sessionStore.save(
          widget.sessionKey,
          GentleSession.fromBoard(board),
        ),
      );
    }
  }

  /// A deliberate new board forgets the saved one.
  void _restart() {
    if (!widget.keepUntouchedBoard) {
      unawaited(widget.sessionStore.clear(widget.sessionKey));
    }
    setState(() {
      _showEnd = false;
      _start();
    });
    // A Today round keeps the new layout in place of the old board.
    if (widget.keepUntouchedBoard) _persist();
  }

  Future<void> _playAgain() async {
    final refresh = widget.refreshPictures;
    if (refresh != null) {
      final fresh = await refresh();
      if (!mounted) return;
      _pictures = fresh;
      if (_usable.length < 2) {
        await Navigator.of(context).maybePop();
        return;
      }
    }
    _restart();
  }

  /// A family photo cannot be opened. A board nobody has touched is laid out
  /// again without it; otherwise its two tiles join the found ones and the
  /// rest stays where it is.
  void _photoFailed(String id) {
    final board = _board;
    if (!mounted || board == null || !_unreadable.add(id)) return;
    if (_untouched && !board.complete && _usable.length >= 2) {
      setState(_start);
      return;
    }
    if (!board.cards.contains(id) || board.complete) return;
    final found = board.matchedIndices.isNotEmpty;
    setState(() => board.setAside(id));
    _persist();
    if (board.complete && found) {
      unawaited(_recordCompletion());
      widget.onBoardComplete?.call();
    }
  }

  void _tap(int index) {
    final board = _board;
    if (board == null || _previewing) return;
    final wasComplete = board.complete;
    final matchedBefore = board.matchedIndices.length;
    var changed = false;
    _turnBack?.cancel();
    setState(() => changed = board.tap(index));
    _persist();
    _scheduleTurnBack();
    // Moments haptics (hi-fi): a tick on a pick, a soft knock on a match,
    // nothing on a wrong pair.
    if (gmRedesign && changed) {
      unawaited(
        board.matchedIndices.length > matchedBefore
            ? MomentsHaptics.match()
            : MomentsHaptics.choose(),
      );
    }
    if (!wasComplete && board.complete) {
      unawaited(_recordCompletion());
      widget.onBoardComplete?.call();
      // Moments pins its end buttons, so there is nothing to scroll to.
      if (!gmRedesign) _revealFinish();
    }
  }

  /// A mismatched pair turns back on its own after [GentleGamePage.
  /// mismatchPause]; a tap before then turns it back at once, as before.
  void _scheduleTurnBack() {
    _turnBack?.cancel();
    final pause = widget.mismatchPause;
    final board = _board;
    if (pause == null || board == null || !board.waitingForNextTurn) return;
    _turnBack = Timer(pause, () {
      if (!mounted || !identical(_board, board)) return;
      var changed = false;
      setState(() => changed = board.turnBack());
      if (changed) _persist();
    });
  }

  /// Brings the finish into view when the page scrolls: "All pairs
  /// together." and the closing words below the board. When both fit, the
  /// page goes as far down as it can with the heading still in sight (to the
  /// end where possible, so nothing is left under the bar). When they do
  /// not, the heading is what stays in view, with as little movement as
  /// possible. Without a page scroll view this does nothing.
  void _revealFinish() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final statusContext = _finishKey.currentContext;
      final heading = _headingKey.currentContext?.findRenderObject();
      final status = statusContext?.findRenderObject();
      if (!mounted || statusContext == null || heading == null) return;
      final scrollable = Scrollable.maybeOf(statusContext);
      final viewport = RenderAbstractViewport.maybeOf(heading);
      if (scrollable == null || viewport == null || status == null) return;
      final position = scrollable.position;
      final headingTop = viewport.getOffsetToReveal(heading, 0).offset;
      final headingEnd = viewport.getOffsetToReveal(heading, 1).offset;
      final statusEnd = viewport.getOffsetToReveal(status, 1).offset;
      // A heading taller than the viewport (large text in a short window)
      // has headingEnd above headingTop; its top is then what stays in view.
      final target =
          (statusEnd <= headingTop
                  ? position.maxScrollExtent.clamp(statusEnd, headingTop)
                  : headingEnd <= headingTop
                  ? position.pixels.clamp(headingEnd, headingTop)
                  : headingTop)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((target - position.pixels).abs() < 0.5) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        position.jumpTo(target);
      } else {
        unawaited(
          position.animateTo(
            target,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<void> _recordCompletion() async {
    bool invite;
    try {
      invite = await (await ShareInvitationStore.load()).recordCompletedGame();
    } on Object {
      invite = false;
    }
    unawaited(recordFinishedGameForReview(suggestedSharing: invite));
    if (mounted && invite) {
      setState(() => _invite = true);
      // The suggestion makes the bar taller; keep the closing words in view.
      _revealFinish();
    }
  }

  Future<void> _share() async {
    if (await shareAndRemember(context.l10n) && mounted) {
      setState(() => _shared = true);
      _revealFinish();
    }
  }

  /// Carrying on without sharing is a complete answer, never a nag.
  void _settleInvitation() {
    if (_invite && !_shared) {
      unawaited(
        ShareInvitationStore.load()
            .then((store) => store.markDeclined())
            .catchError((Object _) {}),
      );
    }
    _invite = false;
    _shared = false;
  }

  void _start() {
    _turnBack?.cancel();
    _settleInvitation();
    final pairs = _pairs;
    if (pairs < 2) {
      _board = null;
      return;
    }
    final random = Random();
    _idea = random.nextInt(3);
    final choices = _usable;
    if (!widget.keepPictureOrder) choices.shuffle(random);
    final onBoard = gmRedesign
        ? momentsDifferentPictures(choices, pairs)
        : choices.take(pairs);
    _board = GentleBoard([for (final p in onBoard) p.id]);
    _beginPreview();
  }

  /// Shows a new face-down board face up for a while, then turns it over.
  /// Called from inside setState or initState. No countdown is shown and
  /// nothing can be missed: the pictures are simply there to look at.
  void _beginPreview() {
    _preview?.cancel();
    _previewing = false;
    final look = widget.preview;
    final board = _board;
    if (look == null || _prefs.keepVisible || board == null) return;
    _previewing = true;
    _preview = Timer(look, () {
      if (mounted && identical(_board, board)) {
        setState(() => _previewing = false);
      }
    });
  }

  void _endPreview() {
    _preview?.cancel();
    _previewing = false;
  }

  /// Discarding meaningful progress needs a yes; "Keep this board" leaves the
  /// exact board as it was.
  Future<bool> _confirmDiscard(String question, String action) async {
    final board = _board;
    if (board == null || !board.hasProgress) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        final keep = context.l10n.commonKeepThisBoard;
        return AlertDialog(
          scrollable: true,
          title: Text(question),
          content: Text(context.l10n.gentleGameDiscardBody),
          // Keeping the board is the safe choice, so it is the primary one.
          actions: gmDialogActions(
            other: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action, textAlign: TextAlign.center),
            ),
            primary: FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(keep, textAlign: TextAlign.center),
            ),
            labels: (action, keep),
          ),
        );
      },
    );
    return ok ?? false;
  }

  Future<void> _startAgain() async {
    final l10n = context.l10n;
    if (!await _confirmDiscard(
      l10n.gentleGameStartAgainQuestion,
      l10n.commonStartAgain,
    )) {
      return;
    }
    if (mounted) _restart();
  }

  /// Returns the preferences in effect afterwards and whether they were saved.
  Future<({GentlePreferences prefs, bool saved})> _applyPreferences(
    GentlePreferences next,
  ) async {
    final l10n = context.l10n;
    if (next.pairs != _prefs.pairs &&
        !await _confirmDiscard(
          l10n.gentleGameChangeTilesQuestion,
          l10n.gentleGameChangeTilesAction,
        )) {
      return (prefs: _prefs, saved: true);
    }
    if (!mounted) return (prefs: _prefs, saved: true);
    final pairsChanged = next.pairs != _prefs.pairs;
    if (pairsChanged) {
      unawaited(widget.sessionStore.clear(widget.sessionKey));
    }
    setState(() {
      _prefs = next;
      if (pairsChanged) _start();
    });
    final saved = await widget.preferencesStore.save(next);
    return (prefs: next, saved: saved);
  }

  Future<GentlePreferences> _resetPreferences() async {
    const defaults = GentlePreferences();
    final pairsChanged = _prefs.pairs != defaults.pairs;
    final l10n = context.l10n;
    if (pairsChanged &&
        !await _confirmDiscard(
          l10n.gentleGameResetComfortQuestion,
          l10n.commonReset,
        )) {
      return _prefs;
    }
    await widget.preferencesStore.reset();
    if (!mounted) return _prefs;
    if (pairsChanged) {
      unawaited(widget.sessionStore.clear(widget.sessionKey));
    }
    setState(() {
      _prefs = defaults;
      if (pairsChanged) _start();
    });
    return defaults;
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            gmSpaceLg,
            0,
            gmSpaceLg,
            gmSpaceLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.gentleGameHowThisWorks,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: gmSpaceMd),
              Text(context.l10n.gentleGameHelpHowToPlay),
              const SizedBox(height: gmSpaceMd),
              Text(context.l10n.gentleGameHelpNoWrongAnswer),
              const SizedBox(height: gmSpaceLg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.gentleGameBackToPictures),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => GentleComfortSheet(
        initial: _prefs,
        maxPairs: widget.pictures.length,
        onChanged: _applyPreferences,
        onReset: _resetPreferences,
      ),
    );
  }

  /// Moments redesign: same board, saving and resuming, new player screen.
  /// Help and comfort settings move to the carer area in a later change.
  Widget _buildMoments(BuildContext context, GentleBoard board) {
    final l10n = context.l10n;
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    final today = widget.onRoundFinished != null;
    final theme = widget.theme;
    // Open questions about what is on screen; never a recall question.
    final sources =
        widget.ideas ??
        theme?.ideas ??
        <String Function(AppLocalizations)>[
          (l10n) => l10n.momentsIdeaCatchesEye,
          (l10n) => l10n.momentsIdeaLike,
        ];
    final ideas = [for (final source in sources) source(l10n)];
    final idea = ideas[_idea % ideas.length];
    final ideaOpen =
        _ideaOpen ??
        MomentsPairsView.ideaStartsOpen(context, board.cards.length);
    final Widget screen;
    final onBoard = {
      for (final p in widget.earlierPictures) p.id: p,
      for (final p in _pictures) p.id: p,
    };
    if (_showEnd &&
        board.complete &&
        !today &&
        (widget.familyPhotos || theme != null)) {
      // One of the pictures just put together.
      final shown = [
        for (final id in board.cards)
          if (onBoard[id] case final picture? when !_unreadable.contains(id))
            picture,
      ].firstOrNull;
      screen = MomentsPairsEndView(
        picture: switch (shown) {
          ActivityPicture(:final path?) => FileImage(File(path)),
          ActivityPicture(:final asset?) => AssetImage(asset),
          _ => null,
        },
        spoken: shown?.localizedLabel(l10n) ?? '',
        themeName: widget.familyPhotos ? null : theme?.shortName(l10n),
        idea: idea,
        showIdeas: _showIdeas,
        onPlayAgain: () => unawaited(_playAgain()),
        onThemes: widget.onThemes ?? () => Navigator.of(context).maybePop(),
        onPictures: widget.onPictures,
        onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
        onDone: widget.onDone,
      );
    } else {
      screen = MomentsPairsView(
        board: board,
        pictures: onBoard,
        familyPhotos: widget.familyPhotos,
        onPictureError: widget.familyPhotos ? _photoFailed : null,
        keepVisible: _prefs.keepVisible || _previewing,
        previewing: _previewing,
        idea: idea,
        ideaOpen: ideaOpen,
        finishKey: _playAgainKey,
        onTile: _tap,
        onTakeBreak: () => unawaited(_takeBreak()),
        onToggleIdea: () => setState(() => _ideaOpen = !ideaOpen),
        onPlayAgain: _restart,
        onDone: () => Navigator.of(context).maybePop(),
        round: widget.breakRound,
        // A finished board in a Today round carries on to its moment; in a
        // theme it carries on to the scene that ends it.
        onCarryOn: today
            ? _finishRound
            : theme == null && !widget.familyPhotos
            ? null
            : () => setState(() => _showEnd = true),
        showIdeas: _showIdeas,
        foil: !widget.soundAndMovement
            ? MomentsPairsFoil.none
            : _prefs.keepVisible
            ? MomentsPairsFoil.sheet
            : MomentsPairsFoil.cards,
      );
    }
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: screen,
    );
  }

  /// Today session: the round's board is done, so nothing stays saved.
  Future<void> _finishRound() async {
    await widget.sessionStore.clear(widget.sessionKey);
    if (!mounted) return;
    widget.onRoundFinished?.call();
  }

  /// Moments redesign: saves the board, then shows the break screen over
  /// it. Carry on returns to this very board; Go home leaves the game; in a
  /// Today round "Start this round again" returns to a fresh board.
  Future<void> _takeBreak() async {
    final board = _board;
    // A board with nothing to keep is simply left as it is.
    if (_resumeSettled &&
        board != null &&
        (board.hasProgress || widget.keepUntouchedBoard) &&
        !board.complete) {
      await widget.sessionStore.save(
        widget.sessionKey,
        GentleSession.fromBoard(board),
      );
      if (!mounted) return;
    }
    final round = widget.breakRound;
    // A finished board is no longer waiting: the next round is, if there is
    // one.
    final waiting = round == null || !(board?.complete ?? false)
        ? round
        : round < todayRoundCount
        ? round + 1
        : null;
    final scene = widget.breakScene ?? widget.theme?.scene ?? momentsHomeScene;
    final again = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        transitionDuration: const Duration(milliseconds: gmMDurationTransition),
        reverseTransitionDuration: const Duration(
          milliseconds: gmMDurationTransition,
        ),
        pageBuilder: (context, _, _) => _MomentsBreakPage(
          scene: scene,
          foil: widget.soundAndMovement,
          round: waiting,
          onStartRoundAgain: round == null
              ? null
              : () => Navigator.of(context).pop(true),
        ),
        transitionsBuilder: (context, animation, _, child) =>
            MediaQuery.disableAnimationsOf(context)
            ? child
            : FadeTransition(opacity: animation, child: child),
      ),
    );
    if ((again ?? false) && mounted) _restart();
  }

  @override
  Widget build(BuildContext context) {
    final board = _board;
    if (gmRedesign && board != null) return _buildMoments(context, board);
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final l10n = context.l10n;
    // Help and comfort, named in words (DESIGN.md: every icon has a word).
    // The row sits under the board and scrolls with it when the screen is
    // short or text is large; it never takes room from the board's first
    // place on screen. Tooltips stay for pointer users.
    // Start-aligned like the text above it and the picture-pack game's
    // tools. (Centred, a Wrap is only as wide as its widest button, so a
    // narrower one sat off-centre under it.)
    final toolRow = Wrap(
      spacing: gmSpaceSm,
      runSpacing: gmSpaceSm,
      children: [
        Tooltip(
          message: l10n.gentleGameHowThisWorks,
          child: OutlinedButton.icon(
            onPressed: _showHelp,
            icon: const Icon(Icons.help_outline),
            label: Text(l10n.gentleGameHowThisWorks),
          ),
        ),
        Tooltip(
          message: l10n.commonComfortSettings,
          child: OutlinedButton.icon(
            onPressed: _showSettings,
            icon: const Icon(Icons.tune),
            label: Text(l10n.commonComfortSettings),
          ),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: gmToolbarHeight(context),
        title: GmTitle(l10n.gentleGameTitle),
      ),
      body: board == null
          ? Center(child: Text(l10n.gentleGameNeedTwoPhotos))
          : _moreBelow.watch(
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: gmContentMaxWidth,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // At very large text the board comes first and the
                        // instruction moves into the status line below it.
                        final instructionBelow = scale > 1.5;
                        // A finished board says so calmly where the
                        // instruction was: a check and a plain sentence, no
                        // confetti, score or praise (DESIGN.md › Celebration).
                        final finishedRow = Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: theme.colorScheme.primary,
                              size: 32,
                            ),
                            const SizedBox(width: gmSpaceSm),
                            Expanded(
                              child: Text(
                                l10n.gentleGameAllPairsTogether,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                          ],
                        );
                        final plainInstruction = Text(
                          l10n.gentleGameInstruction,
                          style: theme.textTheme.bodyLarge,
                        );
                        // Both are laid out, one shown, so the board does
                        // not move when the heading changes at the end.
                        // Room for the longer of the two headings, so the
                        // board does not move when the heading changes at
                        // the end. Measured, not duplicated: no hidden copy
                        // of the words sits in the tree.
                        final instruction = _SteadyHeight(
                          reserve: [
                            (
                              text: l10n.gentleGameAllPairsTogether,
                              style: theme.textTheme.headlineSmall,
                              leading: 32 + gmSpaceSm,
                              minHeight: 32,
                            ),
                            (
                              text: l10n.gentleGameInstruction,
                              style: theme.textTheme.bodyLarge,
                              leading: 0,
                              minHeight: 0,
                            ),
                          ],
                          child: board.complete
                              ? Semantics(
                                  key: _headingKey,
                                  liveRegion: true,
                                  header: true,
                                  child: finishedRow,
                                )
                              : plainInstruction,
                        );
                        final statusStyle = theme.textTheme.bodyLarge;
                        final idleStatus = instructionBelow
                            ? l10n.gentleGameInstructionNoTimeLimit
                            : l10n.commonNoTimeLimit;
                        // The line keeps the height of the longest message it
                        // can show, so a change of message never pushes the
                        // board. No text is clamped.
                        final status = _SteadyHeight(
                          reserve: [
                            for (final text in [
                              idleStatus,
                              l10n.gentleGameWaitingStatus,
                              l10n.gentleGameFinishedStatus,
                            ])
                              (
                                text: text,
                                style: statusStyle,
                                leading: 0,
                                minHeight: 0,
                              ),
                          ],
                          child: Semantics(
                            key: _finishKey,
                            liveRegion: true,
                            child: Text(
                              board.complete
                                  ? l10n.gentleGameFinishedStatus
                                  : board.waitingForNextTurn
                                  ? l10n.gentleGameWaitingStatus
                                  : idleStatus,
                              style: statusStyle,
                            ),
                          ),
                        );
                        const padding = EdgeInsets.symmetric(
                          horizontal: gmSpaceLg,
                          vertical: gmSpaceMd,
                        );
                        final width = constraints.maxWidth - padding.horizontal;
                        // Large text or a short landscape screen: scroll the
                        // page instead of squeezing the board below tile size.
                        final tight = constraints.maxHeight < 360 + 240 * scale;
                        if (tight) {
                          return SingleChildScrollView(
                            padding: padding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!instructionBelow) ...[
                                  instruction,
                                  const SizedBox(height: gmSpaceMd),
                                ],
                                // Centred, like a board that fits.
                                Center(
                                  child: _grid(
                                    board,
                                    width,
                                    constraints.maxHeight * 0.8,
                                  ),
                                ),
                                const SizedBox(height: gmSpaceMd),
                                // At large text the finish is named below the
                                // board, where the instruction went.
                                if (instructionBelow && board.complete) ...[
                                  instruction,
                                  const SizedBox(height: gmSpaceSm),
                                ],
                                status,
                                const SizedBox(height: gmSpaceMd),
                                toolRow,
                              ],
                            ),
                          );
                        }
                        // Nothing scrolls in this layout, so nothing is below.
                        if (_moreBelow.value) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _moreBelow.value = false;
                          });
                        }
                        return Padding(
                          padding: padding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!instructionBelow) ...[
                                instruction,
                                const SizedBox(height: gmSpaceMd),
                              ],
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, box) => Center(
                                    child: _grid(
                                      board,
                                      box.maxWidth,
                                      box.maxHeight,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: gmSpaceMd),
                              if (instructionBelow && board.complete) ...[
                                instruction,
                                const SizedBox(height: gmSpaceSm),
                              ],
                              status,
                              const SizedBox(height: gmSpaceMd),
                              toolRow,
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
      bottomNavigationBar: board == null
          ? null
          : GmBottomBar(
              moreBelow: _moreBelow,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (board.complete && _invite && !_shared) ...[
                    ShareInvitation(onShare: _share),
                    const SizedBox(height: gmSpaceSm),
                  ],
                  if (board.complete && _shared) ...[
                    Text(
                      l10n.commonThankYouForSharing,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: gmSpaceSm),
                  ],
                  _exitButtons(board),
                ],
              ),
            ),
    );
  }

  /// Side by side normally; stacked full width at large text so labels never
  /// squeeze into a few letters per line or push the board off screen.
  Widget _exitButtons(GentleBoard board) {
    final l10n = context.l10n;
    final done = OutlinedButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(l10n.commonDoneForNow, textAlign: TextAlign.center),
    );
    if (board.complete) {
      // Play again is the one primary action, so it comes first when the
      // two buttons have to stack.
      return GmButtonPair(
        first: done,
        second: FilledButton(
          onPressed: _restart,
          child: Text(l10n.commonPlayAgain, textAlign: TextAlign.center),
        ),
        labels: (l10n.commonDoneForNow, l10n.commonPlayAgain),
        secondOnTop: true,
      );
    }
    return GmButtonPair(
      first: done,
      second: OutlinedButton(
        onPressed: _startAgain,
        child: Text(l10n.commonStartAgain, textAlign: TextAlign.center),
      ),
      labels: (l10n.commonDoneForNow, l10n.commonStartAgain),
    );
  }

  /// Square tiles as large as the space allows, never below [gmTileMin].
  Widget _grid(GentleBoard board, double maxWidth, double maxHeight) {
    final count = board.cards.length;
    final columns = gmBoardColumns(
      tileCount: count,
      maxColumns: min(4, count),
      size: Size(maxWidth, maxHeight),
    );
    final rows = (count / columns).ceil();
    var tile = min(
      (maxWidth - gmTileGap * (columns - 1)) / columns,
      (maxHeight - gmTileGap * (rows - 1)) / rows,
    );
    tile = max(gmTileMin, tile);
    final byId = {for (final p in widget.pictures) p.id: p};
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: columns * tile + gmTileGap * (columns - 1),
      child: Wrap(
        spacing: gmTileGap,
        runSpacing: gmTileGap,
        children: [
          for (var index = 0; index < count; index++)
            SizedBox.square(
              dimension: tile,
              child: _tile(index, board, byId[board.cards[index]]!, scheme),
            ),
        ],
      ),
    );
  }

  Widget _tile(
    int index,
    GentleBoard board,
    ActivityPicture picture,
    ColorScheme scheme,
  ) {
    final visible = board.isVisible(
      index,
      keepVisible: _prefs.keepVisible || _previewing,
    );
    final matched = board.isMatched(index);
    final emphasized = matched || board.isSelected(index);
    final l10n = context.l10n;
    return Semantics(
      button: true,
      enabled: !matched,
      onTap: matched ? null : () => _tap(index),
      label: visible
          ? l10n.gentleGameTileLabel(
              picture.visibleSemanticLabel(l10n),
              index + 1,
            )
          : l10n.gentleGameHiddenTileLabel(index + 1),
      value: matched
          ? l10n.commonMatched
          : board.isSelected(index)
          ? l10n.commonSelected
          : '',
      child: ExcludeSemantics(
        child: Material(
          color: visible ? scheme.surface : gmSurf200,
          shape: gmTileShape(scheme, emphasized: emphasized),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: matched ? null : () => _tap(index),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (visible)
                  // The picture fills the tile to its border, cropped to the
                  // tile's rounded shape and never letterboxed. The selected
                  // outline is drawn over its edge, so it never shifts.
                  PictureView(picture: picture, fit: BoxFit.cover)
                else
                  const GmTileBack(),
                if (matched)
                  const PositionedDirectional(
                    top: gmSpaceSm,
                    end: gmSpaceSm,
                    child: GmMatchBadge(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One message [_SteadyHeight] keeps room for: its `text` in `style`, set
/// beside a `leading` width (an icon and gap), at least `minHeight` tall.
typedef _Reserved = ({
  String text,
  TextStyle? style,
  double leading,
  double minHeight,
});

/// Shows [child] in a box as tall as the tallest of [reserve] would be at
/// this width and text size, so swapping between those messages never moves
/// what sits above or below. The heights are measured; nothing extra is
/// built, so screen readers and finders see only [child].
class _SteadyHeight extends StatelessWidget {
  const new({required this.reserve, required this.child});

  final List<_Reserved> reserve;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final base = DefaultTextStyle.of(context).style;
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      var tallest = 0.0;
      for (final r in reserve) {
        final painter = TextPainter(
          text: TextSpan(text: r.text, style: base.merge(r.style)),
          textDirection: direction,
          textScaler: scaler,
        )..layout(maxWidth: max(0, constraints.maxWidth - r.leading));
        tallest = max(tallest, max(painter.height, r.minHeight));
        painter.dispose();
      }
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: tallest),
        child: Align(alignment: AlignmentDirectional.topStart, child: child),
      );
    },
  );
}

/// The break screen route in the player theme, following high contrast.
class _MomentsBreakPage extends StatelessWidget {
  const new({
    required this.scene,
    this.round,
    this.onStartRoundAgain,
    this.foil = false,
  });

  final ImageProvider scene;
  final bool foil;
  final int? round;
  final VoidCallback? onStartRoundAgain;

  @override
  Widget build(BuildContext context) {
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: MomentsBreakView(
        scene: scene,
        foil: foil,
        round: round,
        onStartRoundAgain: onStartRoundAgain,
        // The board underneath was never touched: the same pictures, in the
        // same places, with the same pairs found.
        onCarryOn: () => Navigator.of(context).pop(),
        onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
      ),
    );
  }
}
