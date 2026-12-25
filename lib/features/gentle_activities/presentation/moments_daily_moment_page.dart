import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The Daily moment of the redesign (`GM_REDESIGN`): the day's three painted
/// pictures, one at a time, each with one question to ask out loud. Nothing
/// is matched, timed or counted, and it can be left at any picture; only
/// Finish on the last one records the day in History.
///
/// Leaving halfway saves nothing: next time it starts at the first picture.
/// The same day always shows the same three.
class MomentsDailyMomentPage extends StatefulWidget {
  const new({
    super.key,
    this.onDone,
    this.dailyStore = const DailyMomentStore(),
    this.historyStore = const MomentHistoryStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.clock = DateTime.now,
  });

  /// Opened from the carer area: the end's main button is "Done", which
  /// returns to the page it was opened from. From Home it is "Back to home".
  final VoidCallback? onDone;
  final DailyMomentStore dailyStore;
  final MomentHistoryStore historyStore;
  final ConversationIdeasStore ideasStore;
  final DateTime Function() clock;

  @override
  State<MomentsDailyMomentPage> createState() => _MomentsDailyMomentPageState();
}

class _MomentsDailyMomentPageState extends State<MomentsDailyMomentPage> {
  /// Null until the day's pictures are known and the first one is decoded.
  List<MomentsScene>? _scenes;
  int _index = 0;
  bool _showIdeas = ConversationIdeasStore.lastKnown;
  bool _ideaOpen = true;
  bool _finishing = false;

  /// Null until Finish; then whether the day was recorded.
  bool? _saved;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final scenes = await widget.dailyStore.open(widget.clock());
    final ideas = await widget.ideasStore.load();
    if (!mounted) return;
    await precacheImage(scenes.first.corner1, context).catchError((Object _) {
      // The picture's place then stays calm green paper.
    });
    if (!mounted) return;
    setState(() {
      _scenes = scenes;
      _showIdeas = ideas;
    });
    for (final scene in scenes.skip(1)) {
      if (!mounted) return;
      await precacheImage(scene.corner1, context).catchError((Object _) {});
    }
  }

  Future<void> _next() async {
    if (_index < _scenes!.length - 1) {
      setState(() => _index++);
      return;
    }
    if (_finishing) return;
    _finishing = true;
    final saved = await widget.historyStore.markDone(widget.clock());
    _finishing = false;
    if (mounted) setState(() => _saved = saved);
  }

  void _lookAgain() => setState(() {
    _index = 0;
    _saved = null;
  });

  void _leave() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    final scenes = _scenes;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: Builder(
        builder: (context) => scenes == null
            ? const Scaffold(body: SizedBox.shrink())
            : MomentsFadeThrough(
                child: KeyedSubtree(
                  key: ValueKey(_saved == null),
                  child: _saved == null
                      ? _picture(context, scenes)
                      : _end(context, scenes.last, saved: _saved!),
                ),
              ),
      ),
    );
  }

  Widget _title(BuildContext context, String text) => MomentsCappedText(
    text,
    style: Theme.of(context).textTheme.displaySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
    cap: gmMCapDisplay,
  );

  Widget _picture(BuildContext context, List<MomentsScene> scenes) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scene = scenes[_index];
    final ideas = [
      l10n.momentsIdeaLike,
      l10n.momentsIdeaCatchesEye,
      l10n.momentsIdeaTalkOrMove,
    ];
    final last = _index == scenes.length - 1;
    return MomentsSceneLayout(
      scene: scene.corner1,
      sceneLabel: scene.name(l10n),
      holdButtons: true,
      topAction: MomentsExitButton(
        label: widget.onDone == null ? l10n.momentsHome : l10n.momentsCarerArea,
        icon: widget.onDone == null ? GmMIcon.home : GmMIcon.carer,
        onTap: _leave,
      ),
      children: [
        // One heading, read again for each new picture.
        Semantics(
          header: true,
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [
              MomentsCappedText(
                l10n.momentsLookCount(
                  l10n.wellbeingHomeDailyMoment,
                  _index + 1,
                  scenes.length,
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                cap: gmMCapSmall,
              ),
              _title(context, scene.name(l10n)),
            ],
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        if (_showIdeas) ...[
          MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: _ideaOpen ? ideas[_index % ideas.length] : null,
            action: MomentsOutlineButton(
              compact: true,
              label: _ideaOpen ? l10n.momentsHide : l10n.momentsShow,
              alternative: _ideaOpen ? l10n.momentsShow : l10n.momentsHide,
              onTap: () => setState(() => _ideaOpen = !_ideaOpen),
            ),
          ),
          const SizedBox(height: gmMSheetInset),
        ],
        MomentsStepButtons(
          previousLabel: l10n.togetherPrevious,
          nextLabel: last ? l10n.momentsFinish : l10n.togetherNext,
          otherNextLabel: last ? l10n.togetherNext : l10n.momentsFinish,
          nextIcon: last ? GmMIcon.check : GmMIcon.arrowRight,
          onPrevious: _index == 0 ? null : () => setState(() => _index--),
          onNext: () => unawaited(_next()),
        ),
      ],
    );
  }

  Widget _end(BuildContext context, MomentsScene scene, {required bool saved}) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = MomentsCappedText(
      saved ? l10n.momentsDailySaved : l10n.momentsDailyNotSaved,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      cap: gmMCapBody,
    );
    return MomentsSceneLayout(
      scene: scene.corner1,
      children: [
        Semantics(header: true, child: _title(context, l10n.momentsDailyEnd)),
        SizedBox(height: saved ? gmMStack : gmMSheetInset),
        Semantics(
          liveRegion: true,
          child: saved ? line : MomentsPlayerNotice(child: line),
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(
          label: widget.onDone == null ? l10n.momentsHome : l10n.commonDone,
          icon: widget.onDone == null ? GmMIcon.home : GmMIcon.check,
          onTap: widget.onDone ?? _leave,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          MomentsRowButton(
            label: l10n.momentsLookAgain,
            icon: GmMIcon.restart,
            onTap: _lookAgain,
          ),
        ]),
      ],
    );
  }
}
