import 'dart:async';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_rounds.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_end_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Picture pairs with single pictures (`GM_REDESIGN`): photo-style, simple,
/// The old days or family photos, in the three rounds a painted scene has
/// ([MomentsScenePlayPage]): a board and one of its pictures, a board of other
/// pictures and one of those, then one picture to look at and the end.
///
/// Every step forward is a tap. A board left unfinished is kept for its round;
/// opened again, a game begins at round 1, as with a painted scene.
class MomentsPictureRoundsPage extends StatefulWidget {
  const new({
    required this.pictures,
    required this.sessionKey,
    required this.ideas,
    super.key,
    this.theme,
    this.earlierPictures = const [],
    this.nextPictures,
    this.onRoundPlayed,
    this.onThemes,
    this.onPictures,
    this.onDone,
    this.ideasStore = const ConversationIdeasStore(),
    this.preferencesStore = const GentlePreferencesStore(),
    this.sessionStore = const GentleSessionStore(),
    this.historyStore = const MomentHistoryStore(),
    this.clock = DateTime.now,
    this.random,
  });

  /// What the game may show; the rounds share them out.
  final List<ActivityPicture> pictures;

  /// Null for family photos: they get no name anywhere.
  final MomentsTheme? theme;

  /// Where the first board is kept; see [momentsSecondRoundKey].
  final String sessionKey;

  /// Conversation ideas, one a round.
  final List<String Function(AppLocalizations)> ideas;

  /// See [GentleGamePage.earlierPictures].
  final List<ActivityPicture> earlierPictures;

  /// Read again for Play again: the other region of The old days, or the
  /// photos without one hidden since. With fewer than two the page closes.
  final Future<List<ActivityPicture>> Function()? nextPictures;

  /// Called when a board of pairs is finished.
  final VoidCallback? onRoundPlayed;

  /// Themes at the end; the page underneath when null.
  final VoidCallback? onThemes;

  /// Pictures at the end; null when there are no others.
  final VoidCallback? onPictures;

  /// Opened from the carer area: Done at the end returns there.
  final VoidCallback? onDone;
  final ConversationIdeasStore ideasStore;
  final GentlePreferencesStore preferencesStore;
  final GentleSessionStore sessionStore;

  /// Where the day is recorded once the three rounds are done.
  final MomentHistoryStore historyStore;
  final DateTime Function() clock;

  /// Replaceable in tests, so the pictures are predictable.
  final Random? random;

  @override
  State<MomentsPictureRoundsPage> createState() =>
      _MomentsPictureRoundsPageState();
}

class _MomentsPictureRoundsPageState extends State<MomentsPictureRoundsPage> {
  MomentsSceneStep _step = MomentsSceneStep.round1;
  late MomentsPictureRounds _rounds;

  /// The pictures of the board now; null until the settings are read, so a
  /// board never opens in one size and changes to another.
  List<ActivityPicture>? _board;

  /// The picture of this round: on the break and, after a board, on its own.
  /// Null until one is asked for.
  ActivityPicture? _large;
  int _pairs = 2;

  /// Each new game has new boards, not the old ones reused.
  int _game = 0;

  /// Read once when the game opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  bool get _family => widget.theme == null;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  String _keyOf(int round) =>
      round == 1 ? widget.sessionKey : momentsSecondRoundKey(widget.sessionKey);

  Future<void> _open() async {
    final show = await widget.ideasStore.load();
    // A second board left unfinished comes back in round 2, so the first one
    // is made of other pictures.
    final waiting = await widget.sessionStore.load(_keyOf(2));
    if (!mounted) return;
    _showIdeas = show;
    await _begin(widget.pictures, before: {...?waiting?.cards});
  }

  Future<void> _begin(
    List<ActivityPicture> pictures, {
    required Set<String> before,
  }) async {
    final wanted = (await widget.preferencesStore.load()).pairs;
    if (!mounted) return;
    setState(() {
      _rounds = MomentsPictureRounds(
        pictures,
        before: before,
        random: widget.random,
      );
      _pairs = momentsPairsFor(
        wanted,
        tablet: MomentsFormFactor.read(context).isTablet,
        available: pictures.length,
      );
      _board = _rounds.first(_pairs);
      _large = null;
      _step = MomentsSceneStep.round1;
    });
  }

  Future<void> _playAgain() async {
    final pictures = await widget.nextPictures?.call() ?? _rounds.pool;
    if (!mounted) return;
    if (pictures.length < 2) {
      await Navigator.of(context).maybePop();
      return;
    }
    _game++;
    await _begin(pictures, before: _rounds.shown);
  }

  int get _round => switch (_step) {
    MomentsSceneStep.round1 || MomentsSceneStep.moment1 => 1,
    MomentsSceneStep.round2 || MomentsSceneStep.moment2 => 2,
    _ => 3,
  };

  /// One picture of the board for this whole round, so the break shows the
  /// same one each time and the picture after the board is that one too.
  ActivityPicture? _ofBoard(List<String> onBoard, Set<String> unreadable) {
    final now = _large;
    if (now != null &&
        onBoard.contains(now.id) &&
        !unreadable.contains(now.id)) {
      return now;
    }
    return _large = _rounds.largeOf(onBoard, [
      ..._rounds.pool,
      ...widget.earlierPictures,
    ], unreadable: unreadable);
  }

  void _boardFinished(List<String> onBoard, Set<String> unreadable) =>
      setState(() {
        _rounds.played(onBoard, unreadable: unreadable);
        _large = _ofBoard(onBoard, unreadable);
        _step = MomentsSceneStep.values[_step.index + 1];
      });

  void _next() {
    if (_step == MomentsSceneStep.look3) {
      setState(() => _step = MomentsSceneStep.end);
      unawaited(
        widget.historyStore.markDone(
          widget.clock(),
          activity: MomentActivity.picturePairs,
        ),
      );
      return;
    }
    setState(() {
      // With photos that cannot be opened there may be no second board left.
      if (_step == MomentsSceneStep.moment1 && _rounds.usable.length >= 2) {
        _board = _rounds.second(
          momentsPairsFor(
            _pairs,
            tablet: MomentsFormFactor.read(context).isTablet,
            available: _rounds.usable.length,
          ),
        );
        _large = null;
        _step = MomentsSceneStep.round2;
      } else {
        _large = _rounds.last() ?? _large;
        _step = MomentsSceneStep.look3;
      }
    });
  }

  String _idea(int index) =>
      widget.ideas[index % widget.ideas.length](context.l10n);

  /// Behind the break only when no picture of the game can be opened.
  ImageProvider get _breakScene => widget.theme?.scene ?? momentsHomeScene;

  static ImageProvider? _image(ActivityPicture? picture) =>
      picture == null ? null : momentsImageOf(picture);

  bool _openingBreak = false;

  Future<void> _takeBreak() async {
    if (_openingBreak) return;
    _openingBreak = true;
    final large = _large;
    final opens = large != null && await momentsPictureOpens(context, large);
    _openingBreak = false;
    if (!mounted) return;
    await _showBreak(opens ? large : null);
  }

  Future<void> _showBreak(ActivityPicture? picture) => Navigator.of(context)
      .push<void>(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(
            milliseconds: gmMDurationTransition,
          ),
          reverseTransitionDuration: const Duration(
            milliseconds: gmMDurationTransition,
          ),
          pageBuilder: (context, _, _) => momentsInPlayerTheme(
            context,
            MomentsBreakView(
              scene: _image(picture) ?? _breakScene,
              wholePicture: picture != null,
              spoken: picture?.localizedLabel(context.l10n) ?? '',
              // The board of this round is done, so the next one is waiting.
              round: _step == MomentsSceneStep.look3 ? null : _round + 1,
              onCarryOn: () => Navigator.of(context).pop(),
              onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
            ),
          ),
          transitionsBuilder: (context, animation, _, child) =>
              MediaQuery.disableAnimationsOf(context)
              ? child
              : FadeTransition(opacity: animation, child: child),
        ),
      );

  Widget _pairsRound(List<ActivityPicture> board) {
    final ids = {for (final p in board) p.id};
    return GentleGamePage(
      pictures: [
        ...board,
        // A photo that cannot be opened makes room for another.
        if (_family)
          for (final photo in _rounds.usable)
            if (!ids.contains(photo.id)) photo,
      ],
      earlierPictures: [..._rounds.pool, ...widget.earlierPictures],
      keepPictureOrder: true,
      familyPhotos: _family,
      preferencesStore: widget.preferencesStore,
      ideasStore: widget.ideasStore,
      sessionStore: widget.sessionStore,
      sessionKey: _keyOf(_round),
      ideas: [(_) => _idea(_round - 1)],
      breakRound: _round,
      breakScene: _breakScene,
      breakPicture: _ofBoard,
      onBoardComplete: widget.onRoundPlayed,
      onBoardFinished: _boardFinished,
    );
  }

  Widget _moment() {
    final l10n = context.l10n;
    final last = _step == MomentsSceneStep.look3;
    final name = _large?.localizedLabel(l10n);
    return MomentsPictureMomentView(
      scene: _image(_large) ?? _breakScene,
      wholePicture: _large != null,
      spoken: name ?? '',
      roundLabel: l10n.momentsRoundOf(_round, 3),
      // The last one has the screen to itself, as a painted scene has.
      title: last || _family || name == null ? null : _asTitle(name, l10n),
      showIdeas: _showIdeas,
      idea: _idea(_round - 1),
      primaryLabel: last ? l10n.commonDone : l10n.momentsNextRound,
      primaryIcon: last ? GmMIcon.check : GmMIcon.arrowRight,
      onPrimary: _next,
      onTakeBreak: () => unawaited(_takeBreak()),
    );
  }

  Widget _screen() {
    final l10n = context.l10n;
    final board = _board;
    if (board == null) return const Scaffold(body: SizedBox.shrink());
    return switch (_step) {
      MomentsSceneStep.round1 || MomentsSceneStep.round2 => _pairsRound(board),
      MomentsSceneStep.end => MomentsPairsEndView(
        picture: _image(_large),
        spoken: _large?.localizedLabel(l10n) ?? '',
        themeName: widget.theme?.shortName(l10n),
        idea: _idea(3),
        showIdeas: _showIdeas,
        onPlayAgain: () => unawaited(_playAgain()),
        onThemes: widget.onThemes ?? () => Navigator.of(context).maybePop(),
        onPictures: widget.onPictures,
        onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
        onDone: widget.onDone,
      ),
      _ => _moment(),
    };
  }

  @override
  Widget build(BuildContext context) => momentsInPlayerTheme(
    context,
    MomentsFadeThrough(
      child: KeyedSubtree(
        key: ValueKey((_game, _board == null, _step)),
        child: _screen(),
      ),
    ),
  );
}

/// [name] with a capital first letter: some names in the picture library start
/// with a small one. Georgian has no capitals inside a sentence or a title.
String _asTitle(String name, AppLocalizations l10n) =>
    l10n.localeName.startsWith('ka')
    ? name
    : toBeginningOfSentenceCase(name, l10n.localeName);
