import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_look_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_picker_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

/// "Choose a theme" for [activity] (`GM_REDESIGN`): a theme opens Picture
/// pairs or Look together with that theme's drawings only.
///
/// The themes the carer said they enjoy come first (first run or carer area ›
/// Their interests), then the rest in the usual order.
class MomentsThemePickerPage extends StatefulWidget {
  const new({
    required this.activity,
    super.key,
    this.store = const MomentsFirstRunStore(),
  });

  final MomentsThemeActivity activity;
  final MomentsFirstRunStore store;

  @override
  State<MomentsThemePickerPage> createState() => _MomentsThemePickerPageState();
}

class _MomentsThemePickerPageState extends State<MomentsThemePickerPage> {
  /// Starts from what Home already read, so the first frame is in order.
  List<String> _interests = MomentsFirstRunStore.lastKnownInterests;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.loadInterests();
    if (mounted && !listEquals(saved, _interests)) {
      setState(() => _interests = saved);
    }
  }

  void _choose(BuildContext context, MomentsTheme theme) {
    final page = switch (widget.activity) {
      // Each theme keeps its own saved board, so opening one theme never
      // clears the board saved for another.
      MomentsThemeActivity.picturePairs => GentleGamePage(
        pictures: theme.pictures,
        sessionKey: 'moments-${theme.id}',
        theme: theme,
      ),
      MomentsThemeActivity.lookTogether => MomentsLookPage(theme: theme),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return _inPlayerTheme(
      context,
      MomentsThemePickerView(
        activity: widget.activity,
        themes: momentsThemesInterestsFirst(momentsThemes, _interests),
        onBack: () => Navigator.of(context).pop(),
        onChoose: (theme) => _choose(context, theme),
      ),
    );
  }
}

/// Look together for one theme (`GM_REDESIGN`), bundled drawings only.
class MomentsLookPage extends StatefulWidget {
  const new({
    required this.theme,
    super.key,
    this.ideasStore = const ConversationIdeasStore(),
  });

  final MomentsTheme theme;
  final ConversationIdeasStore ideasStore;

  @override
  State<MomentsLookPage> createState() => _MomentsLookPageState();
}

class _MomentsLookPageState extends State<MomentsLookPage> {
  /// Read once when the screen opens (carer area › Conversation ideas).
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIdeas());
  }

  Future<void> _loadIdeas() async {
    final show = await widget.ideasStore.load();
    if (mounted && show != _showIdeas) setState(() => _showIdeas = show);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return _inPlayerTheme(
      context,
      MomentsLookView(
        showIdeas: _showIdeas,
        themeName: theme.name(context.l10n),
        themeShortName: theme.shortName(context.l10n),
        themeScene: theme.scene,
        ideas: [for (final idea in theme.ideas) idea(context.l10n)],
        pictures: theme.pictures,
        onBack: () => Navigator.of(context).pop(),
        // The picker is the screen underneath.
        onChooseAnother: () => Navigator.of(context).pop(),
        onGoHome: () => Navigator.popUntil(context, (r) => r.isFirst),
      ),
    );
  }
}
