import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
///   whole scene and the end.
///
/// Every step forward is a tap; nothing advances by itself, nothing is
/// counted. A pairs board left unfinished is kept for that round.
class MomentsScenePlayPage extends StatefulWidget {
  const new({
    required this.scene,
    required this.activity,
    this.ideasStore = const ConversationIdeasStore(),
    this.preferencesStore = const GentlePreferencesStore(),
    @visibleForTesting this.pairsBuilder,
    super.key,
  });

  final MomentsScene scene;
  final MomentsThemeActivity activity;
  final ConversationIdeasStore ideasStore;

  /// The carer's number of pairs, so a sentence names only the things that
  /// were on the board.
  final GentlePreferencesStore preferencesStore;
  final MomentsScenePairsBuilder? pairsBuilder;

  @override
  State<MomentsScenePlayPage> createState() => _MomentsScenePlayPageState();
}

class _MomentsScenePlayPageState extends State<MomentsScenePlayPage> {
  late MomentsSceneStep _step = _pairs
      ? MomentsSceneStep.round1
      : MomentsSceneStep.moment1;

  /// Read once when the scene opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  /// How many things of a round are on its board; Look together shows
  /// all three.
  int _onBoard = 3;

  bool get _pairs => widget.activity == MomentsThemeActivity.picturePairs;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIdeas());
    if (_pairs) unawaited(_loadPairs());
  }

  /// The board takes the round's things in order: as many as the carer's
  /// number of pairs, never more than the three a round has.
  Future<void> _loadPairs() async {
    final chosen = (await widget.preferencesStore.load()).pairs;
    final fits = GentlePreferences.pairChoices.where((p) => p <= 3);
    final pairs = fits.contains(chosen) ? chosen : fits.last;
    if (mounted && pairs != _onBoard) setState(() => _onBoard = pairs);
  }

  /// The things of [round] that were (or are) on the board.
  List<ActivityPicture> _things(int round) =>
      widget.scene.pictures(round).take(_onBoard).toList();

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

  void _next() {
    const steps = MomentsSceneStep.values;
    var next = steps[_step.index + 1];
    if (!_pairs && next == MomentsSceneStep.round2) {
      next = MomentsSceneStep.moment2;
    }
    setState(() => _step = next);
  }

  String _idea(int index) {
    final ideas = widget.scene.theme.ideas;
    return ideas[index % ideas.length](context.l10n);
  }

  Future<void> _takeBreak() async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: gmMDurationTransition),
        reverseTransitionDuration: const Duration(
          milliseconds: gmMDurationTransition,
        ),
        pageBuilder: (context, _, _) => _inPlayerTheme(
          context,
          MomentsBreakView(
            scene: _roundScene,
            round: _round,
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
    final pictures = scene.pictures(round);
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
      roundLabel: _roundLabel,
      keepPictureOrder: true,
      onRoundFinished: _next,
      ideas: [(_) => _idea(round - 1)],
      breakRound: round,
      breakScene: _roundScene,
    );
  }

  Widget _moment({
    required ImageProvider scene,
    required String? title,
    required String idea,
    required String primary,
  }) {
    return MomentsPictureMomentView(
      key: ValueKey(_step),
      scene: scene,
      roundLabel: _roundLabel,
      title: title,
      showIdeas: _showIdeas,
      idea: idea,
      primaryLabel: primary,
      onPrimary: _next,
      onTakeBreak: () => unawaited(_takeBreak()),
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

  Widget _screen() {
    final l10n = context.l10n;
    final scene = widget.scene;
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
          title: null,
          idea: _idea(2),
          primary: l10n.momentsAllForToday,
        );
      case MomentsSceneStep.end:
        return MomentsSessionEndView(
          scene: scene.full,
          title: l10n.momentsSceneEndTitle,
          cards: [
            (label: momentsThingsList(l10n, _things(1)), image: scene.corner1),
            (label: momentsThingsList(l10n, _things(2)), image: scene.corner2),
          ],
          primaryLabel: l10n.momentsChooseAnotherScene,
          // The scene list is the screen underneath.
          onBackToHome: () => Navigator.of(context).pop(),
          secondaryLabel: l10n.momentsBackToHome,
          onOneMoreRound: () => Navigator.popUntil(context, (r) => r.isFirst),
        );
    }
  }

  @override
  Widget build(BuildContext context) => _inPlayerTheme(
    context,
    // Each step fades in over the last one (DESIGN.md › Motion).
    MomentsFadeThrough(
      child: KeyedSubtree(key: ValueKey(_step), child: _screen()),
    ),
  );
}

/// The player theme for a pushed Moments screen, following high contrast.
Widget _inPlayerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.player,
    ),
    child: child,
  );
}
