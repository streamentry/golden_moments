import 'dart:async';
import 'dart:math';

import 'package:golden_moments/app/view/main_navigation.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_start_theme.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_comfort_sheet.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/home_menu_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_area_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_collection_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_together_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/picture_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/features/habits/presentation/habits_page.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/features/language/presentation/language_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_info_page.dart';
import 'package:golden_moments/features/reminders/data/reminder_scheduler.dart';
import 'package:golden_moments/features/reminders/presentation/reminder_page.dart';
import 'package:golden_moments/features/telemetry/presentation/telemetry_settings_section.dart';
import 'package:golden_moments/features/today/presentation/today_page.dart';
import 'package:golden_moments/features/todays_activity/data/todays_activity.dart';
import 'package:golden_moments/features/todays_activity/presentation/todays_activity_card.dart';
import 'package:golden_moments/features/wellbeing/presentation/activity_planner_page.dart';
import 'package:golden_moments/features/wellbeing/presentation/daily_moment_page.dart';
import 'package:golden_moments/features/wellbeing/presentation/progress_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:golden_moments/shared/rating/review_request.dart';
import 'package:golden_moments/shared/sharing/share_invitation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Local activities remain usable even when the optional pack service is down.
class GentleHomePage extends StatefulWidget {
  const new({
    this.preferencesStore = const GentlePreferencesStore(),
    this.native = const GmNative(),
    super.key,
  });

  /// Where comfort choices are saved; replaceable in tests.
  final GentlePreferencesStore preferencesStore;

  /// Reminders are offered only where the platform supports them (iOS).
  final GmNative native;

  @override
  State<GentleHomePage> createState() => _GentleHomePageState();
}

class _GentleHomePageState extends State<GentleHomePage>
    with WidgetsBindingObserver {
  /// True while a tapped reminder is opening the day's activity, so a tap
  /// reported twice (event and launch flag) opens it once.
  bool _openingFromReminder = false;

  /// Moments redesign: the unfinished Today session, if one is saved.
  TodayProgress? _today;

  /// Moments redesign: the scene Start plays next, picked ahead so Home can
  /// show its first corner picture.
  MomentsScene? _upcoming;

  /// The interests [_upcoming] was picked for: when they change (the first
  /// run or the carer area saves new ones) Start picks again.
  String? _upcomingFor;

  /// The theme Start plays next while it does not play a painted scene,
  /// picked ahead for the same reason.
  MomentsStartTheme? _startTheme;

  /// The picture behind Home now. It follows [_wantedPicture] once that is
  /// decoded.
  ({ImageProvider image, bool pale}) _picture = _garden;

  /// Moments redesign: Home is ready once the saved Today session is read
  /// and the scene is decoded; the loading screen shows until then.
  bool _todayLoaded = false;
  bool _sceneReady = false;
  bool _sceneRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (gmRedesign && !_sceneRequested) {
      _sceneRequested = true;
      // Whether it decodes or not, Home must not wait for it forever.
      unawaited(
        precacheImage(
          momentsHomeScene,
          context,
        ).catchError((Object _) {}).whenComplete(() {
          if (mounted) setState(() => _sceneReady = true);
        }),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    if (gmRedesign) {
      unawaited(_loadToday());
      unawaited(const ConversationIdeasStore().load());
      unawaited(const MomentsFirstRunStore().loadInterests());
    }
    WidgetsBinding.instance.addObserver(this);
    widget.native.listenForReminderTaps(() => unawaited(_openFromReminder()));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_onAppOpened()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_onAppOpened());
  }

  void _planReminders() =>
      unawaited(ReminderScheduler(native: widget.native).refresh(context.l10n));

  /// Each time the app is opened: plan the reminders afresh (none today,
  /// in the current language), and open the day's activity if a reminder
  /// was tapped to get here.
  Future<void> _onAppOpened() async {
    if (!mounted) return;
    _planReminders();
    // The day may have changed while the app was away.
    if (gmRedesign && _todayLoaded) unawaited(_loadToday());
    if (await widget.native.takeReminderTap()) await _openFromReminder();
  }

  /// A tapped reminder named today's activity; open it, but only from Home,
  /// never on top of something the person is already doing.
  Future<void> _openFromReminder() async {
    if (_openingFromReminder || !mounted) return;
    _openingFromReminder = true;
    try {
      unawaited(widget.native.takeReminderTap());
      final onHome = ModalRoute.of(context)?.isCurrent ?? false;
      if (!onHome || !todaysActivityEnabled) return;
      final activity = await const TodaysActivityStore().load(DateTime.now());
      if (mounted) _openTodaysActivity(activity);
    } finally {
      _openingFromReminder = false;
    }
  }

  void _open(Widget page) {
    unawaited(
      Navigator.of(context)
          .push(
            gmRedesign
                ? MomentsPlayerRoute<void>(builder: (_) => page)
                : MaterialPageRoute<void>(builder: (_) => page),
          )
          // Back on Home after a finished game is the one voluntary pause
          // where the system rating prompt may appear (DESIGN.md › Ratings).
          .then((_) {
            if (!mounted) return null;
            // Continue appears or goes away with what the person did there.
            if (gmRedesign) {
              unawaited(_loadToday());
              // The day's pictures step aside for an unfinished session, and
              // the reminders name them.
              _planReminders();
            }
            return askForReviewOnReturnHome();
          }),
    );
  }

  /// The theme of the unfinished session's scene, for the Home card title.
  MomentsTheme? get _todayTheme {
    final id = _today?.sceneId;
    for (final scene in momentsScenes) {
      if (scene.id == id) return scene.theme;
    }
    return null;
  }

  Future<void> _loadToday() async {
    // A record without a scene (saved before scenes were picked) cannot be
    // carried on: Home offers Start, which picks a fresh scene.
    final progress = await const TodayProgressStore().load();
    if (!mounted) return;
    final usable = momentsUsableScenes(
      (await const ScenePreferencesStore().load()).preferences,
    );
    bool canUse(String? id) => usable.any((scene) => scene.id == id);
    // A session whose scene has been hidden since waits, still saved, until
    // the scene is shown again or another one is started.
    // The same while Painted is off. With another style chosen to come first
    // it is still offered.
    final painted = (await const PictureStylesStore().load()).isOn(
      MomentsPictureStyle.painted,
    );
    final unfinished =
        painted &&
        progress != null &&
        progress.unfinished &&
        canUse(progress.sceneId);
    // Keep the scene Home already shows until it has been played.
    var upcoming = _upcoming;
    final last = await const TodayProgressStore().loadLastScene();
    final interests = await const MomentsFirstRunStore().loadInterests();
    final pickedFor = interests.join(',');
    final daily = await _dailySceneIds();
    if (upcoming == null ||
        upcoming.id == last ||
        pickedFor != _upcomingFor ||
        daily.contains(upcoming.id) ||
        !canUse(upcoming.id)) {
      upcoming = pickMomentsScene(
        interests: interests,
        lastSceneId: last,
        scenes: usable,
        avoid: daily,
      );
    }
    final startTheme = PictureStylesStore.lastKnown.startPlaysTheme
        ? await MomentsStartTheme.pick(now: _startTheme)
        : null;
    final shown = _pictureOf(
      unfinished ? _sceneById(progress.sceneId) : upcoming,
      unfinished ? null : startTheme,
    );
    if (mounted) {
      // Home appears with its picture ready, not fading in from paper.
      await precacheImage(shown.image, context).catchError((Object _) {});
    }
    if (!mounted) return;
    setState(() {
      _today = unfinished ? progress : null;
      _upcoming = upcoming;
      _upcomingFor = pickedFor;
      _startTheme = startTheme;
      _picture = shown;
      _todayLoaded = true;
    });
  }

  /// Start leaves the day's three pictures to Today's pictures.
  static Future<Set<String>> _dailySceneIds() async => {
    for (final scene in await const DailyMomentStore().peek(DateTime.now()))
      scene.id,
  };

  static MomentsScene? _sceneById(String? id) {
    for (final scene in momentsScenes) {
      if (scene.id == id && scene.ready) return scene;
    }
    return null;
  }

  static const ({ImageProvider image, bool pale}) _garden = (
    image: momentsHomeScene,
    pale: false,
  );

  /// The picture of what Start or Continue opens: that of the theme, or the
  /// first corner of the painted scene.
  static ({ImageProvider image, bool pale}) _pictureOf(
    MomentsScene? scene,
    MomentsStartTheme? theme,
  ) => switch ((theme?.homePicture, scene)) {
    (final picture?, _) => (image: picture, pale: true),
    (_, final scene?) => (image: scene.corner1, pale: false),
    _ => _garden,
  };

  ({ImageProvider image, bool pale}) get _wantedPicture => _today != null
      ? _pictureOf(_sceneById(_today?.sceneId), null)
      : _pictureOf(_upcoming, _startTheme);

  Future<void> _showWantedPicture() async {
    final wanted = _wantedPicture;
    await precacheImage(wanted.image, context).catchError((Object _) {});
    if (mounted && wanted == _wantedPicture) setState(() => _picture = wanted);
  }

  /// Start opens the painted scene or the theme Home shows
  /// ([MomentsPictureStyles.startPlaysTheme]).
  void _openStart() {
    final styles = PictureStylesStore.lastKnown;
    if (!styles.startPlaysTheme) return _openToday();
    final theme = _startTheme;
    // A choice made a moment ago may be ahead of the pick.
    _open(
      MomentsStartThemePage(
        start: theme != null && theme.fits(styles) ? theme : null,
      ),
    );
  }

  /// The painted session: Continue opens the saved one at its step.
  void _openToday([TodayProgress? resume]) =>
      _open(TodaySessionPage(resume: resume, scene: _upcoming));

  Future<void> _startAfterFirstRun() async {
    final interests = await const MomentsFirstRunStore().loadInterests();
    final saved = await const ScenePreferencesStore().load();
    final daily = await _dailySceneIds();
    if (!mounted) return;
    final pickedFor = interests.join(',');
    if (pickedFor != _upcomingFor) {
      setState(() {
        _upcoming = pickMomentsScene(
          interests: interests,
          lastSceneId: _upcoming?.id,
          scenes: momentsUsableScenes(saved.preferences),
          avoid: daily,
        );
        _upcomingFor = pickedFor;
      });
    }
    final startTheme = PictureStylesStore.lastKnown.startPlaysTheme
        ? await MomentsStartTheme.pick(now: _startTheme)
        : null;
    if (!mounted) return;
    _startTheme = startTheme;
    unawaited(_showWantedPicture());
    // A style they just chose opens even over an unfinished painted session,
    // which stays saved behind Continue on Home.
    _today == null || PictureStylesStore.lastKnown.startPlaysTheme
        ? _openStart()
        : _openToday(_today);
  }

  /// Starts the scene Home shows again from round 1, not another one.
  Future<void> _startTodayAgain() async {
    final shown = _sceneById(_today?.sceneId);
    await TodaySessionPage.reset();
    if (!mounted) return;
    setState(() {
      _today = null;
      if (shown != null) _upcoming = shown;
    });
    _openToday();
  }

  void _openTodaysActivity(TodaysActivity activity) => _open(switch (activity) {
    _ when gmRedesign => const MomentsReminderPictures(),
    TodaysActivity.dailyMoment => const DailyMomentPage(
      pictures: ActivityPicture.samples,
    ),
    TodaysActivity.lookTogether => const PhotoTogetherPage(
      pictures: ActivityPicture.samples,
    ),
  });

  /// Moments redesign: a hold gate, then the carer area. Done returns to
  /// Home. The old menu is not reachable in the redesign.
  Future<void> _openCarerArea() async {
    if (!await showMomentsCarerGate(context) || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MomentsCarerAreaPage(
          showReminder: widget.native.isSupported,
          native: widget.native,
          preferencesStore: widget.preferencesStore,
        ),
      ),
    );
    // Contrast or a reset may have changed while away; Continue may too.
    if (mounted) unawaited(_loadToday());
  }

  /// The menu closes with the person's choice; Home then opens that page, so
  /// Back from it lands on Home rather than on the menu.
  Future<void> _openMenu() async {
    final action = await Navigator.of(context).push<HomeMenuAction>(
      MaterialPageRoute(
        builder: (_) => HomeMenuPage(showReminder: widget.native.isSupported),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case HomeMenuAction.exploreLibrary:
        _open(const MainNavigation());
      case HomeMenuAction.dailyMoment:
        _open(const DailyMomentPage(pictures: ActivityPicture.samples));
      case HomeMenuAction.planner:
        _open(const ActivityPlannerPage());
      case HomeMenuAction.progress:
        _open(const ProgressPage());
      case HomeMenuAction.caregiverToday:
        _open(const TodayPage());
      case HomeMenuAction.healthyHabits:
        _open(const HabitsPage());
      case HomeMenuAction.reminder:
        _open(ReminderPage(native: widget.native));
      case HomeMenuAction.language:
        _open(const LanguagePage());
      case HomeMenuAction.comfortSettings:
        unawaited(_showComfort());
      case HomeMenuAction.guide:
        _showGuide();
    }
  }

  /// A helper (or the person) can set tile count and picture view before
  /// anyone plays: the same choices as in the activity, saved the same way.
  Future<void> _showComfort() async {
    final store = widget.preferencesStore;
    // Read before the first await, so the app-wide setting is updated safely.
    final contrastSetting = context.read<HighContrastSetting?>();
    final initial = await store.load();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => GentleComfortSheet(
        initial: initial,
        maxPairs: ActivityPicture.samples.length,
        closeLabel: context.l10n.commonDone,
        onChanged: (next) async {
          final saved = await store.save(next);
          if (mounted) {
            contrastSetting?.set(enabled: next.highContrast);
          }
          return (prefs: next, saved: saved);
        },
        onReset: () async {
          await store.reset();
          return const GentlePreferences();
        },
      ),
    );
  }

  void _showGuide() {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.homeGuideTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: gmSpaceMd),
              Text(context.l10n.homeGuideInterests),
              const SizedBox(height: gmSpaceMd),
              Text(context.l10n.homeGuideNotMedical),
              const SizedBox(height: gmSpaceMd),
              Text(context.l10n.homeGuidePhotoCopies),
              const TelemetrySettingsSection(),
              const SizedBox(height: gmSpaceLg),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _open(const HelpPrivacyPage());
                },
                icon: const Icon(Icons.help_outline),
                label: Text(context.l10n.homeGuideMoreHelp),
              ),
              const SizedBox(height: gmSpaceSm),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _open(const LegalInfoPage());
                },
                icon: const Icon(Icons.privacy_tip_outlined),
                label: Text(context.l10n.commonPrivacyTermsSupport),
              ),
              const SizedBox(height: gmSpaceMd),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.commonClose),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Moments redesign: same behaviour, new player screen. The two
    // activities choose a theme first; Start opens the Today session and
    // Continue picks up an unfinished one; "For carers" opens the carer area
    // behind a hold gate.
    if (gmRedesign) {
      // Until the first run is finished it shows instead of Home; "Start
      // playing" there opens the Today session on top of Home (the saved
      // step when one is unfinished, so nothing already saved is lost).
      return MomentsFirstRunGate(
        homeReady: _todayLoaded && _sceneReady,
        // The interests were saved a moment ago: pick for them first.
        onStartPlaying: () => unawaited(_startAfterFirstRun()),
        home: MomentsHomeView(
          riseIn: true,
          scene: _picture.image,
          pale: _picture.pale,
          onStart: _openStart,
          todayRound: _today?.step.round,
          todayTitle: _todayTheme?.name,
          onContinue: () => _openToday(_today),
          onStartAgain: () => unawaited(_startTodayAgain()),
          onPicturePairs: () => _open(
            const MomentsThemePickerPage(
              activity: MomentsThemeActivity.picturePairs,
            ),
          ),
          onLookTogether: () => _open(
            const MomentsThemePickerPage(
              activity: MomentsThemeActivity.lookTogether,
            ),
          ),
          onForCarers: () => unawaited(_openCarerArea()),
        ),
      );
    }
    final theme = Theme.of(context);
    const heroSize = Size.fromHeight(gmTargetHero);
    final largeText = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.5;
    final l10n = context.l10n;
    final heading = Text(
      l10n.homeHeading,
      style: theme.textTheme.headlineMedium,
    );
    final start = FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: heroSize),
      onPressed: () =>
          _open(const GentleGamePage(pictures: ActivityPicture.samples)),
      icon: const Icon(Icons.grid_view),
      label: Text(l10n.homeStartGentleGame),
    );
    final children = <Widget>[
      // The one dominant action stays in the first view (GM-001):
      // directly under the heading, and above it at large text. A
      // small picture of the activity sits between them.
      if (!largeText) ...[
        heading,
        const SizedBox(height: gmSpaceLg),
        const _StarterPreview(),
        const SizedBox(height: gmSpaceLg),
      ],
      start,
      const SizedBox(height: gmSpaceSm),
      Text(l10n.homeStartGentleGameHint, style: theme.textTheme.bodyLarge),
      if (largeText) ...[const SizedBox(height: gmSpaceLg), heading],
      if (todaysActivityEnabled) ...[
        const SizedBox(height: gmSpaceXl),
        TodaysActivityCard(onBegin: _openTodaysActivity),
      ],
      const SizedBox(height: gmSpaceXl),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: heroSize),
        onPressed: () => _open(const PhotoCollectionPage()),
        icon: const Icon(Icons.photo_library_outlined),
        label: Text(l10n.commonYourFamilyPhotos),
      ),
      const SizedBox(height: gmSpaceMd),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: heroSize),
        onPressed: () =>
            _open(const PhotoTogetherPage(pictures: ActivityPicture.samples)),
        icon: const Icon(Icons.chat_bubble_outline),
        label: Text(l10n.commonLookTogether),
      ),
      const SizedBox(height: gmSpaceXl),
      Text(
        // The ARB text keeps a non-breaking hyphen in "Wi‑Fi".
        l10n.homeOfflineNote,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: gmSpaceLg),
      // Always available, never pushed (DESIGN.md › Sharing). Everything else
      // lives in the menu.
      Center(
        child: ShareWithFamilyButton(
          onPressed: () => unawaited(shareAndRemember(context.l10n)),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, page) => Scaffold(
        appBar: AppBar(
          toolbarHeight: gmToolbarHeight(context),
          title: GmTitle(l10n.appTitle),
          actions: [
            // A labelled button, not an icon: the menu holds everything else.
            // Capped in width so a long word at large text (Arabic at 200%)
            // wraps inside the taller app bar instead of overflowing it.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: page.maxWidth * 0.45),
              child: TextButton(
                onPressed: _openMenu,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.menu),
                    const SizedBox(width: gmSpaceSm),
                    Flexible(child: Text(l10n.menuTitle, softWrap: true)),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: gmContentMaxWidth),
              // On tall screens (iPad) the content sits in the middle rather
              // than clinging to the top; on small ones it simply scrolls.
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  padding: const EdgeInsets.all(gmSpaceLg),
                  child: ConstrainedBox(
                    // Never negative: a keyboard over the page (Home stays
                    // laid out under the photo pages) can leave less than
                    // the padding.
                    constraints: BoxConstraints(
                      minHeight: max(0, viewport.maxHeight - gmSpaceLg * 2),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small, decorative picture of the activity: two matching pairs of the
/// shared drawings on large tiles, so a first visit shows what a game looks
/// like before anyone taps. Screen readers skip it; the button and sentence
/// beside it say the same.
class _StarterPreview extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = gmTileShape(scheme);
    final byId = {for (final p in ActivityPicture.samples) p.id: p};
    final first = byId['teacup'] ?? ActivityPicture.samples[0];
    final second = byId['sunflower'] ?? ActivityPicture.samples[1];
    final pictures = [first, second, second, first];
    return ExcludeSemantics(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Row(
            children: [
              for (var i = 0; i < pictures.length; i++) ...[
                if (i > 0) const SizedBox(width: gmTileGap),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Material(
                      color: scheme.surface,
                      shape: shape,
                      clipBehavior: Clip.antiAlias,
                      child: PictureView(
                        picture: pictures[i],
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
