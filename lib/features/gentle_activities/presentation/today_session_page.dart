import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Garden things of round 1 (library ids, in the order the board takes them).
const todayRound1Ids = [
  'rose',
  'watering-can',
  'tulip',
  'sunflower',
  'daisies',
  'butterfly',
];

/// Shed things of round 2.
const todayRound2Ids = [
  'potted-plant',
  // Not the bucket: a terracotta bucket looks too like the flower pot.
  'wheelbarrow',
  'bucket',
  'broom',
  'birdhouse',
  'ladybird',
];

/// Where each Today pairs round keeps its saved board.
const todayRound1Key = 'today-round-1';
const todayRound2Key = 'today-round-2';
const todayExtraKey = 'today-extra';

List<ActivityPicture> _pictures(List<String> ids) => [
  for (final id in ids)
    for (final picture in ActivityPicture.samples)
      if (picture.id == id) picture,
];

/// Builds a Today pairs round; replaceable in tests.
typedef TodayPairsBuilder = Widget Function(
  BuildContext context, {
  required String sessionKey,
  required List<ActivityPicture> pictures,
  required String? roundLabel,
  required VoidCallback onRoundFinished,
  required VoidCallback onBoardComplete,
});

/// The Today session (`GM_REDESIGN`): three rounds that walk round one
/// garden, a picture moment after each pairs round, and an end. It owns the
/// flow and saves the step at every tap forward, so Home can offer
/// "Continue". Every step forward is a tap; nothing advances by itself.
///
/// Back and "Go to home" leave the session saved; "Back to home" at the end
/// has nothing left to save.
class TodaySessionPage extends StatefulWidget {
  const new({
    this.initial = TodayStep.round1,
    this.store = const TodayProgressStore(),
    this.sessionStore = const GentleSessionStore(),
    this.ideasStore = const ConversationIdeasStore(),
    @visibleForTesting this.pairsBuilder,
    super.key,
  });

  /// The step to open at (the saved one when carrying on).
  final TodayStep initial;
  final TodayProgressStore store;
  final GentleSessionStore sessionStore;

  /// Whether the conversation idea box is shown in the picture moments.
  final ConversationIdeasStore ideasStore;
  final TodayPairsBuilder? pairsBuilder;

  /// Forgets the unfinished session and the boards of its rounds, so the
  /// next one starts at round 1.
  static Future<void> reset({
    TodayProgressStore store = const TodayProgressStore(),
    GentleSessionStore sessionStore = const GentleSessionStore(),
  }) async {
    await store.clear();
    for (final key in const [todayRound1Key, todayRound2Key, todayExtraKey]) {
      await sessionStore.clear(key);
    }
  }

  @override
  State<TodaySessionPage> createState() => _TodaySessionPageState();
}

class _TodaySessionPageState extends State<TodaySessionPage> {
  late TodayStep _step = widget.initial;
  bool _extraRound = false;

  /// Read once when the session opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIdeas());
    // A round that has opened is part of the session: a break taken before
    // a single tile is touched still brings Home back as Continue.
    if (_step == TodayStep.round1 || _step == TodayStep.round2) {
      unawaited(widget.store.save(TodayProgress(_step)));
    }
  }

  Future<void> _loadIdeas() async {
    final show = await widget.ideasStore.load();
    if (mounted && show != _showIdeas) setState(() => _showIdeas = show);
  }

  /// The scene of the round being played, shown behind the break screen.
  ImageProvider get _roundScene => switch (_step.round) {
    1 => momentsRosesScene,
    2 => momentsShedScene,
    _ => momentsVegScene,
  };

  String get _roundLabel =>
      context.l10n.momentsRoundOf(_step.round, todayRoundCount);

  Future<void> _advance() async {
    final next = _step.next;
    if (next == TodayStep.end) {
      // Finished: nothing is left to carry on with.
      await TodaySessionPage.reset(
        store: widget.store,
        sessionStore: widget.sessionStore,
      );
    } else {
      await widget.store.save(TodayProgress(next));
    }
    if (!mounted) return;
    setState(() => _step = next);
  }

  /// Saves the step, then shows the break screen over this one. Carry on
  /// returns to the same place; Go to home leaves with the step kept.
  Future<void> _takeBreak() async {
    await widget.store.save(TodayProgress(_step));
    if (!mounted) return;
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
            round: _extraRound ? null : _step.round,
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

  Widget _pairs({
    required String sessionKey,
    required List<String> ids,
    required String? roundLabel,
    required VoidCallback onFinished,
    List<String Function(AppLocalizations)>? ideas,
  }) {
    // The last pair found moves the saved step on, so a break (or leaving)
    // on the finished board never brings the round back.
    void onComplete() {
      if (!_extraRound) unawaited(widget.store.save(TodayProgress(_step.next)));
    }

    final builder = widget.pairsBuilder;
    if (builder != null) {
      return builder(
        context,
        sessionKey: sessionKey,
        pictures: _pictures(ids),
        roundLabel: roundLabel,
        onRoundFinished: onFinished,
        onBoardComplete: onComplete,
      );
    }
    return GentleGamePage(
      // A new round is a new page, not the same board reused.
      key: ValueKey(sessionKey),
      pictures: _pictures(ids),
      sessionKey: sessionKey,
      roundLabel: roundLabel,
      keepPictureOrder: true,
      onRoundFinished: onFinished,
      onBoardComplete: onComplete,
      ideas: ideas,
      breakRound: _extraRound ? null : _step.round,
      breakScene: _roundScene,
    );
  }

  Widget _screen() {
    final l10n = context.l10n;
    if (_extraRound) {
      return _pairs(
        sessionKey: todayExtraKey,
        ids: todayRound1Ids,
        roundLabel: null,
        onFinished: () => setState(() => _extraRound = false),
      );
    }
    switch (_step) {
      case TodayStep.round1:
        return _pairs(
          sessionKey: todayRound1Key,
          ids: todayRound1Ids,
          roundLabel: _roundLabel,
          onFinished: () => unawaited(_advance()),
          ideas: [(l10n) => l10n.momentsIdeaFlowers],
        );
      case TodayStep.round2:
        return _pairs(
          sessionKey: todayRound2Key,
          ids: todayRound2Ids,
          roundLabel: _roundLabel,
          onFinished: () => unawaited(_advance()),
          ideas: [(l10n) => l10n.momentsIdeaTools],
        );
      case TodayStep.moment1:
        return _moment(
          scene: momentsRosesScene,
          title: l10n.momentsRosesTogether,
          idea: l10n.momentsIdeaRoses,
          primary: l10n.momentsNextRound,
        );
      case TodayStep.moment2:
        return _moment(
          scene: momentsShedScene,
          title: l10n.momentsShedTogether,
          idea: l10n.momentsIdeaLikeToGrow,
          primary: l10n.momentsNextRound,
        );
      case TodayStep.look3:
        return _moment(
          scene: momentsVegScene,
          title: null,
          idea: l10n.momentsIdeaGrow,
          primary: l10n.momentsAllForToday,
        );
      case TodayStep.end:
        return MomentsSessionEndView(
          onBackToHome: () => Navigator.popUntil(context, (r) => r.isFirst),
          onOneMoreRound: () => setState(() => _extraRound = true),
        );
    }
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
      onPrimary: () => unawaited(_advance()),
      onTakeBreak: () => unawaited(_takeBreak()),
    );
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
