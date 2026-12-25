import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_view.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Today's pictures (`GM_REDESIGN`, once "Daily moment"): the day's three
/// painted pictures, one at a time, each with a question of its theme to ask
/// out loud. It opens from the list of Look together or from a reminder.
/// Nothing is matched, timed or counted, and it can be left at any picture;
/// only Finish on the last one records the day in History.
///
/// Leaving halfway saves nothing: next time it starts at the first picture.
/// The same day always shows the same three.
class MomentsDailyMomentPage extends StatefulWidget {
  const new({
    super.key,
    this.onDone,
    this.onThemes,
    this.dailyStore = const DailyMomentStore(),
    this.historyStore = const MomentHistoryStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.clock = DateTime.now,
  });

  /// Opened from the carer area: the end has Done, which returns to the page
  /// it was opened from, in place of Home.
  final VoidCallback? onDone;

  /// Opened from a reminder, straight from Home: the way out is then Home, and
  /// this opens the list of pictures. Null when that list is underneath.
  final VoidCallback? onThemes;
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
    final saved = await widget.historyStore.markDone(
      widget.clock(),
      activity: MomentActivity.todaysPictures,
    );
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
    final scene = scenes[_index];
    final fromReminder = widget.onThemes != null;
    return MomentsPictureView(
      picture: scene.corner1,
      spoken: scene.name(l10n),
      group: l10n.momentsTodaysPictures,
      index: _index,
      count: scenes.length,
      title: scene.name(l10n),
      idea: _showIdeas ? momentsDailyIdeas(scenes)[_index](l10n) : null,
      exit: MomentsExitButton(
        label: fromReminder ? l10n.momentsHome : l10n.momentsLibraryThemes,
        icon: fromReminder ? GmMIcon.home : GmMIcon.themes,
        onTap: _leave,
      ),
      onPrevious: () => setState(() => _index--),
      onNext: () => unawaited(_next()),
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
        MomentsLookEndButtons(
          onLookAgain: _lookAgain,
          onThemes: widget.onThemes ?? _leave,
          onDone: widget.onDone,
        ),
      ],
    );
  }
}
