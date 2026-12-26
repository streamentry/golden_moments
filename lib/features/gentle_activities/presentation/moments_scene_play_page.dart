import 'dart:async';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_end_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/features/live_scene/live_scene_pilot.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The steps of a scene, in order. Look together skips the two pairs rounds.
enum MomentsSceneStep { round1, moment1, round2, moment2, look3, end }

/// Builds a pairs round of a scene; replaceable in tests.
typedef MomentsScenePairsBuilder = Widget Function(
  BuildContext context, {
  required String sessionKey,
  required List<ActivityPicture> pictures,
  required String roundLabel,
  required VoidCallback onRoundFinished,
});

/// Where round [round] of [scene] keeps its saved board.
String momentsSceneRoundKey(MomentsScene scene, int round) =>
    'scene-${scene.id}-$round';

/// One scene chosen from the scene list (`GM_REDESIGN`), played in three
/// rounds as Today is:
///
/// - Picture pairs: the three things of the scene's left half, then its
///   first corner; the three of its right half, then its second corner; then
///   the whole scene and the end.
/// - Look together: the first corner with its three things, the second, the
///   whole scene and the end, on the screen Today's pictures has too
///   ([MomentsPictureView]), so one can also go back.
///
/// Every step forward is a tap; nothing advances by itself, nothing is
/// counted. A pairs board left unfinished is kept for that round.
class MomentsScenePlayPage extends StatefulWidget {
  const new({
    required this.scene,
    required this.activity,
    this.ideasStore = const ConversationIdeasStore(),
    this.preferencesStore = const GentlePreferencesStore(),
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.initial,
    this.seed,
    this.progressStore,
    this.sessionStore = const GentleSessionStore(),
    this.historyStore = const MomentHistoryStore(),
    this.clock = DateTime.now,
    this.onPlayAnother,
    this.onPlayAgain,
    this.onThemes,
    this.onPictures,
    this.onRoundPlayed,
    this.onDone,
    this.pairsBuilder,
    super.key,
  });

  final MomentsScene scene;
  final MomentsThemeActivity activity;
  final ConversationIdeasStore ideasStore;

  /// The carer's number of pairs, so a sentence names only the things that
  /// were on the board.
  final GentlePreferencesStore preferencesStore;

  /// Which scenes the carer has hidden.
  final ScenePreferencesStore scenePreferencesStore;

  /// The step to open at (the saved one when carrying on); the first step
  /// of the activity otherwise.
  final MomentsSceneStep? initial;

  /// Picks which two of a round's three things are on a board of two. The
  /// same seed gives the same two; null picks a new one for this play.
  final int? seed;

  /// When set, this play is the Today session: its scene, step and seed are
  /// saved at each step so Home can offer Continue, and cleared at the end.
  final TodayProgressStore? progressStore;
  final GentleSessionStore sessionStore;

  /// Where the day is recorded once the scene is finished; a carer sees it in
  /// History. A day that cannot be saved is not mentioned here: nothing the
  /// two of them did depends on it.
  final MomentHistoryStore historyStore;
  final DateTime Function() clock;

  /// Today only: "One more round" at the end plays another scene.
  final VoidCallback? onPlayAnother;

  /// The Painted pictures of a theme: Play again at the end plays another of
  /// its scenes, and the ways on are those of any other round
  /// ([MomentsRoundEndButtons]).
  final VoidCallback? onPlayAgain;

  /// Themes at that end; the page underneath when null.
  final VoidCallback? onThemes;

  /// Pictures at that end; null when the theme has no others.
  final VoidCallback? onPictures;

  /// Called when a board of pairs is finished.
  final VoidCallback? onRoundPlayed;

  /// Opened from the carer area: the end's main button is "Done", which
  /// returns to the carer page it was opened from.
  final VoidCallback? onDone;
  final MomentsScenePairsBuilder? pairsBuilder;

  @override
  State<MomentsScenePlayPage> createState() => _MomentsScenePlayPageState();
}

class _MomentsScenePlayPageState extends State<MomentsScenePlayPage> {
  late MomentsSceneStep _step =
      widget.initial ??
      (_pairs ? MomentsSceneStep.round1 : MomentsSceneStep.moment1);

  late final int _seed = widget.seed ?? Random().nextInt(1 << 30);

  /// Read once when the scene opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  /// How many pairs a round's board has; Look together shows a round's
  /// three things.
  int _onBoard = 3;

  /// Scenes the carer has hidden give no pictures to a large board.
  ScenePreferences _scenes = const ScenePreferences();

  /// False until the carer's number of pairs is read, so a board never
  /// opens with three things and then changes to two.
  late bool _pairsKnown = !_pairs;

  bool get _pairs => widget.activity == MomentsThemeActivity.picturePairs;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIdeas());
    if (_pairs) unawaited(_loadPairs());
    // A round that has opened is part of the session: a break taken before
    // a single tile is touched still brings Home back as Continue.
    if (_step == MomentsSceneStep.round1 || _step == MomentsSceneStep.round2) {
      unawaited(_save(_step));
    }
  }

  /// Today only: keeps the scene, the step and the seed for Continue.
  Future<void> _save(MomentsSceneStep step) async {
    final store = widget.progressStore;
    if (store == null) return;
    await store.save(
      TodayProgress(
        TodayStep.values.byName(step.name),
        sceneId: widget.scene.id,
        seed: _seed,
      ),
    );
  }

  /// The finished session leaves nothing to carry on with.
  Future<void> _finish() async {
    unawaited(
      widget.historyStore.markDone(
        widget.clock(),
        activity: widget.progressStore != null
            ? MomentActivity.todaysSession
            : _pairs
            ? MomentActivity.picturePairs
            : MomentActivity.lookTogether,
      ),
    );
    final store = widget.progressStore;
    if (store == null) return;
    await store.clear();
    for (final round in const [1, 2]) {
      await widget.sessionStore.clear(
        momentsSceneRoundKey(widget.scene, round),
      );
    }
  }

  /// The board has the carer's number of pairs, as far as this device offers
  /// it: of a round's three things a board of two takes two at random, and a
  /// board of more than three adds others of the theme (see
  /// [momentsRoundPictures]).
  Future<void> _loadPairs() async {
    final chosen = (await widget.preferencesStore.load()).pairs;
    final scenes = (await widget.scenePreferencesStore.load()).preferences;
    if (!mounted) return;
    setState(() {
      _scenes = scenes;
      _onBoard = momentsPairsFor(
        chosen,
        tablet: MomentsFormFactor.read(context).isTablet,
      );
      _pairsKnown = true;
    });
  }

  /// The scene's own things of [round] that were (or are) on the board; a
  /// sentence names these only, however large the board is.
  List<ActivityPicture> _things(int round) =>
      momentsRoundThings(widget.scene, round, _onBoard, _seed);

  Future<void> _loadIdeas() async {
    final show = await widget.ideasStore.load();
    if (mounted && show != _showIdeas) setState(() => _showIdeas = show);
  }

  int get _round => switch (_step) {
    MomentsSceneStep.round1 || MomentsSceneStep.moment1 => 1,
    MomentsSceneStep.round2 || MomentsSceneStep.moment2 => 2,
    _ => 3,
  };

  ImageProvider get _roundScene => switch (_round) {
    1 => widget.scene.corner1,
    2 => widget.scene.corner2,
    _ => widget.scene.full,
  };

  String get _roundLabel => context.l10n.momentsRoundOf(_round, 3);

  /// The round the break screen says is waiting: on a picture moment the
  /// round's board is already finished, so it is the next round; after the
  /// whole scene no round is left, so nothing is said.
  int? get _waitingRound => switch (_step) {
    MomentsSceneStep.round1 => 1,
    MomentsSceneStep.round2 || MomentsSceneStep.moment1 => 2,
    MomentsSceneStep.moment2 => 3,
    MomentsSceneStep.look3 || MomentsSceneStep.end => null,
  };

  void _next() {
    const steps = MomentsSceneStep.values;
    var next = steps[_step.index + 1];
    if (!_pairs && next == MomentsSceneStep.round2) {
      next = MomentsSceneStep.moment2;
    }
    setState(() => _step = next);
    unawaited(next == MomentsSceneStep.end ? _finish() : _save(next));
  }

  /// Look together only: the picture before this one.
  void _previous() => setState(
    () => _step = _step == MomentsSceneStep.look3
        ? MomentsSceneStep.moment2
        : MomentsSceneStep.moment1,
  );

  /// The scene list is the screen underneath.
  void _toThemes() => Navigator.of(context).pop();

  String _idea(int index) {
    final ideas = widget.scene.theme.ideas;
    return ideas[index % ideas.length](context.l10n);
  }

  Future<void> _takeBreak() async {
    await _save(_step);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: gmMDurationTransition),
        reverseTransitionDuration: const Duration(
          milliseconds: gmMDurationTransition,
        ),
        pageBuilder: (context, _, _) => momentsInPlayerTheme(
          context,
          MomentsBreakView(
            scene: _roundScene,
            foil: widget.scene.soundAndMovement,
            round: _waitingRound,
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
  }

  Widget _pairsRound(int round) {
    final scene = widget.scene;
    final key = momentsSceneRoundKey(scene, round);
    final pictures = momentsRoundPictures(
      scene,
      round,
      _onBoard,
      _seed,
      hidden: _scenes.isHidden,
    );
    final builder = widget.pairsBuilder;
    if (builder != null) {
      return builder(
        context,
        sessionKey: key,
        pictures: pictures,
        roundLabel: _roundLabel,
        onRoundFinished: _next,
      );
    }
    return GentleGamePage(
      // A new round is a new page, not the same board reused.
      key: ValueKey(key),
      pictures: pictures,
      sessionKey: key,
      keepPictureOrder: true,
      // Today: Continue on Home brings back this very layout.
      keepUntouchedBoard: widget.progressStore != null,
      onRoundFinished: _next,
      // The last pair found moves the saved step on, so a break (or leaving)
      // on the finished board never brings the round back.
      onBoardComplete: () {
        widget.onRoundPlayed?.call();
        unawaited(_save(MomentsSceneStep.values[_step.index + 1]));
      },
      ideas: [(_) => _idea(round - 1)],
      breakRound: round,
      breakScene: _roundScene,
      soundAndMovement: scene.soundAndMovement,
    );
  }

  Widget _moment({
    required ImageProvider scene,
    required String? title,
    required String idea,
    required String primary,
    GmMIcon icon = GmMIcon.arrowRight,
    Widget? livePicture,
  }) {
    return MomentsPictureMomentView(
      key: ValueKey(_step),
      scene: scene,
      livePicture: livePicture,
      roundLabel: _roundLabel,
      title: title,
      showIdeas: _showIdeas,
      idea: idea,
      primaryLabel: primary,
      primaryIcon: icon,
      onPrimary: _next,
      onTakeBreak: () => unawaited(_takeBreak()),
      foil: widget.scene.soundAndMovement,
    );
  }

  /// After a pairs round: "Rose, wheelbarrow and butterfly are together
  /// again." (only the things that were on the board); in Look together,
  /// just the three names to find.
  String _cornerTitle(int round) {
    final l10n = context.l10n;
    final things = momentsThingsList(l10n, _things(round));
    return _pairs ? l10n.momentsThingsTogether(things) : things;
  }

  bool get _looking => !_pairs && _step != MomentsSceneStep.end;

  /// The whole scene comes alive where it has sound and movement.
  Widget? get _live => hasLiveScene(widget.scene.id)
      ? LiveScene(sceneId: widget.scene.id, fallback: widget.scene.full)
      : null;

  /// Look together: the two corners, then the whole scene.
  Widget _look() {
    final l10n = context.l10n;
    final scene = widget.scene;
    final name = scene.name(l10n);
    final index = _round - 1;
    return MomentsPictureView(
      picture: _roundScene,
      livePicture: _step == MomentsSceneStep.look3 ? _live : null,
      spoken: name,
      group: scene.theme.name(l10n),
      index: index,
      count: 3,
      title: _step == MomentsSceneStep.look3 ? name : _cornerTitle(_round),
      idea: _showIdeas ? _idea(index) : null,
      foil: scene.soundAndMovement,
      exit: MomentsExitButton(
        label: l10n.momentsLibraryThemes,
        icon: GmMIcon.themes,
        onTap: _toThemes,
      ),
      onPrevious: _previous,
      onNext: _next,
    );
  }

  Widget _screen() {
    final l10n = context.l10n;
    final scene = widget.scene;
    if (!_pairsKnown) return const Scaffold(body: SizedBox.shrink());
    if (_looking) return _look();
    switch (_step) {
      case MomentsSceneStep.round1:
        return _pairsRound(1);
      case MomentsSceneStep.round2:
        return _pairsRound(2);
      case MomentsSceneStep.moment1:
        return _moment(
          scene: scene.corner1,
          title: _cornerTitle(1),
          idea: _idea(0),
          primary: l10n.momentsNextRound,
        );
      case MomentsSceneStep.moment2:
        return _moment(
          scene: scene.corner2,
          title: _cornerTitle(2),
          idea: _idea(1),
          primary: l10n.momentsNextRound,
        );
      case MomentsSceneStep.look3:
        return _moment(
          scene: scene.full,
          livePicture: _live,
          title: null,
          idea: _idea(2),
          // Only the Today session ends "for today"; a scene chosen from
          // the list is simply done.
          primary: widget.progressStore != null
              ? l10n.momentsAllForToday
              : l10n.commonDone,
          icon: GmMIcon.check,
        );
      case MomentsSceneStep.end:
        final cards = [
          (label: momentsThingsList(l10n, _things(1)), image: scene.corner1),
          (label: momentsThingsList(l10n, _things(2)), image: scene.corner2),
        ];
        final another = widget.onPlayAnother;
        if (another != null) {
          // Started from Home: Home, or one more scene.
          return MomentsSessionEndView(
            scene: scene.full,
            foil: scene.soundAndMovement,
            title: scene.endTitle(l10n),
            cards: cards,
            onBackToHome: () => Navigator.popUntil(context, (r) => r.isFirst),
            onOneMoreRound: another,
          );
        }
        final done = widget.onDone;
        if (!_pairs) {
          return MomentsSessionEndView(
            scene: scene.full,
            foil: scene.soundAndMovement,
            title: scene.endTitle(l10n),
            cards: cards,
            buttons: MomentsLookEndButtons(
              onLookAgain: () =>
                  setState(() => _step = MomentsSceneStep.moment1),
              onThemes: _toThemes,
              onDone: done,
            ),
          );
        }
        if (widget.onPlayAgain case final playAgain?) {
          return MomentsSessionEndView(
            scene: scene.full,
            foil: scene.soundAndMovement,
            title: scene.endTitle(l10n),
            cards: cards,
            topAction: momentsEndExit(
              l10n,
              onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
              onDone: done,
            ),
            buttons: MomentsRoundEndButtons(
              onPlayAgain: playAgain,
              onThemes: widget.onThemes ?? _toThemes,
              onPictures: widget.onPictures,
            ),
          );
        }
        if (done != null) {
          return MomentsSessionEndView(
            scene: scene.full,
            foil: scene.soundAndMovement,
            title: scene.endTitle(l10n),
            cards: cards,
            primaryLabel: l10n.commonDone,
            primaryIcon: GmMIcon.check,
            onBackToHome: done,
            secondaryLabel: l10n.momentsChooseAnotherScene,
            secondaryIcon: GmMIcon.themes,
            onOneMoreRound: () => Navigator.of(context).pop(),
          );
        }
        return MomentsSessionEndView(
          scene: scene.full,
          foil: scene.soundAndMovement,
          title: scene.endTitle(l10n),
          cards: cards,
          primaryLabel: l10n.momentsChooseAnotherScene,
          primaryIcon: GmMIcon.themes,
          onBackToHome: _toThemes,
          secondaryLabel: l10n.momentsHome,
          secondaryIcon: GmMIcon.home,
          onOneMoreRound: () => Navigator.popUntil(context, (r) => r.isFirst),
        );
    }
  }

  @override
  Widget build(BuildContext context) => momentsInPlayerTheme(
    context,
    // Each step fades in over the last one (DESIGN.md › Motion).
    MomentsFadeThrough(
      // Look together keeps one screen, so its buttons stay where they are.
      child: KeyedSubtree(
        key: ValueKey(_looking ? MomentsSceneStep.moment1 : _step),
        child: _screen(),
      ),
    ),
  );
}
