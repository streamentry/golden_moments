import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_interests.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_views.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/home/presentation/moments_loading_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where the first run has got to.
enum _Phase { loading, whoPlays, interests, styles, privacy, done }

/// Shows the first run (`GM_REDESIGN`) instead of [home] until it has been
/// finished, then [home] itself, so the player's Home is what lies underneath
/// once play starts.
///
/// Four steps: who plays, what they enjoy, which pictures they like, what
/// stays on the device. Skip on the first three only moves on, and the second
/// and third have Back. "Start playing" is the one thing that
/// finishes it: it saves the done flag, shows [home] and calls
/// [onStartPlaying] (which opens the first round on top of it). When
/// [enabled] is false the gate is invisible and [home] shows at once.
class MomentsFirstRunGate extends StatefulWidget {
  const new({
    required this.home,
    required this.onStartPlaying,
    super.key,
    this.enabled = gmRedesign,
    this.homeReady = true,
    this.store = const MomentsFirstRunStore(),
    this.stylesStore = const PictureStylesStore(),
    this.photosPageBuilder = _familyPhotosPage,
  });

  final Widget home;
  final VoidCallback onStartPlaying;
  final bool enabled;

  /// False while [home] is still getting ready (its saved state is being
  /// read, its picture decoded): the loading screen shows until it is true.
  /// Only Home waits; the first run's own steps never do.
  final bool homeReady;
  final MomentsFirstRunStore store;
  final PictureStylesStore stylesStore;

  /// The page "Add family photos" opens; replaceable in tests.
  final Widget Function() photosPageBuilder;

  @override
  State<MomentsFirstRunGate> createState() => _MomentsFirstRunGateState();
}

Widget _familyPhotosPage() => Builder(
  builder: (context) => MomentsPhotosPage(backLabel: context.l10n.commonBack),
);

class _MomentsFirstRunGateState extends State<MomentsFirstRunGate> {
  late _Phase _phase = widget.enabled ? _Phase.loading : _Phase.done;
  List<String> _interests = const [];
  Set<MomentsPictureStyle> _styles = const {};
  bool _notSure = false;

  /// The saving of [_styles]: what opens after the first run depends on it.
  Future<bool>? _stylesSaved;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) unawaited(_check());
  }

  Future<void> _check() async {
    final done = await widget.store.isDone();
    // Home orders its themes by these, so they are read in either case.
    await widget.store.loadInterests();
    if (!mounted) return;
    setState(() => _phase = done ? _Phase.done : _Phase.whoPlays);
  }

  void _go(_Phase next) => setState(() => _phase = next);

  void _chooseWho(MomentsWhoPlays who) {
    unawaited(widget.store.saveWhoPlays(who));
    _go(_Phase.interests);
  }

  void _toggle(String themeId) {
    // Kept in the order the tiles are shown, whatever order they were tapped.
    final next = [
      for (final i in momentsInterests)
        if ((i.themeId == themeId) != _interests.contains(i.themeId)) i.themeId,
    ];
    setState(() => _interests = next);
  }

  void _continueFromInterests() {
    unawaited(widget.store.saveInterests(_interests));
    _go(_Phase.styles);
  }

  void _toggleStyle(MomentsPictureStyle style) => setState(() {
    _notSure = false;
    _styles = {
      for (final other in MomentsPictureStyle.values)
        if ((other == style) != _styles.contains(other)) other,
    };
  });

  void _toggleNotSure() => setState(() {
    _notSure = !_notSure;
    _styles = const {};
  });

  /// The chosen styles come first; the others stay on after them. Nothing
  /// chosen is the usual order, also when they came back and changed it.
  void _continueFromStyles(Set<MomentsPictureStyle> chosen) {
    _stylesSaved = widget.stylesStore.change(
      (now) => MomentsPictureStyles(
        off: now.off,
        familyPhotos: now.familyPhotos,
      ).withFirst(chosen),
    );
    _go(_Phase.privacy);
  }

  Future<void> _start() async {
    await _stylesSaved;
    // Never throws; if it could not be kept the first run simply shows again
    // next time, which is harmless.
    await widget.store.markDone();
    if (!mounted) return;
    _go(_Phase.done);
    widget.onStartPlaying();
  }

  void _addPhotos() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => widget.photosPageBuilder()));
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _Phase.done) {
      return widget.homeReady ? widget.home : const MomentsLoadingView();
    }
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: gmMDurationTransition);
    return AnimatedSwitcher(
      duration: duration,
      // Fade through, not across: the step that is left goes at once and
      // the next one fades in, so two steps never show through each other
      // (the step 2 tiles drawn over the step 1 cards mid-fade).
      switchOutCurve: const Threshold(1),
      child: KeyedSubtree(key: ValueKey(_phase), child: _step(context)),
    );
  }

  Widget _step(BuildContext context) {
    switch (_phase) {
      case _Phase.loading:
      case _Phase.done:
        // The loading screen for the moment the saved flag is read.
        return const MomentsLoadingView();
      case _Phase.whoPlays:
        return MomentsWhoPlaysView(
          onChoose: _chooseWho,
          onSkip: () => _go(_Phase.interests),
        );
      case _Phase.interests:
        return MomentsInterestsView(
          selected: _interests,
          onToggle: _toggle,
          onContinue: _continueFromInterests,
          onSkip: () => _go(_Phase.styles),
          onBack: () => _go(_Phase.whoPlays),
        );
      case _Phase.styles:
        return MomentsStylesView(
          selected: _styles,
          notSure: _notSure,
          onToggle: _toggleStyle,
          onNotSure: _toggleNotSure,
          onContinue: () => _continueFromStyles(_styles),
          onSkip: () => _continueFromStyles(const {}),
          onBack: () => _go(_Phase.interests),
        );
      case _Phase.privacy:
        return _playerTheme(
          context,
          MomentsPrivacyView(
            onStart: () => unawaited(_start()),
            onAddPhotos: _addPhotos,
          ),
        );
    }
  }
}

Widget _playerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.player,
    ),
    child: child,
  );
}
