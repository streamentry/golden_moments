import 'dart:async';
import 'dart:io';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_info_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_habits_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_hardest_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_history_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_library_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_styles_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_plan_page.dart';
import 'package:golden_moments/features/reminders/data/reminder_scheduler.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:golden_moments/shared/sharing/share_invitation.dart';
import 'package:material_ui/material_ui.dart';

/// Shares the app through the system share sheet; replaceable in tests.
typedef AppSharer = Future<bool> Function(AppLocalizations l10n);

/// The carer area (`GM_REDESIGN`), opened from Home's "For carers" once the
/// gate is passed: one list in groups, every row showing its value.
/// "Done" always returns to the player's Home.
///
/// The old menu of the app is not part of the redesign and is not offered
/// here.
class MomentsCarerAreaPage extends StatefulWidget {
  const new({
    super.key,
    this.showReminder = false,
    this.native = const GmNative(),
    this.preferencesStore = const GentlePreferencesStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.firstRunStore = const MomentsFirstRunStore(),
    this.stylesStore = const PictureStylesStore(),
    this.reminderStore = const ReminderSettingsStore(),
    this.countPhotos = countFamilyPhotos,
    this.photoDirectory = appFamilyPhotoDirectory,
    this.sharer = shareAndRemember,
  });

  /// Reminders are offered only where the platform supports them.
  final bool showReminder;
  final GmNative native;
  final GentlePreferencesStore preferencesStore;
  final ConversationIdeasStore ideasStore;
  final MomentsFirstRunStore firstRunStore;
  final PictureStylesStore stylesStore;
  final ReminderSettingsStore reminderStore;
  final Future<int> Function() countPhotos;
  final Future<Directory> Function() photoDirectory;
  final AppSharer sharer;

  @override
  State<MomentsCarerAreaPage> createState() => _MomentsCarerAreaPageState();
}

/// The Moments pages that open in the right pane of the iPad split view.
enum _Pane {
  supportLevel,
  pictureStyles,
  conversationIdeas,
  interests,
  library,
  photos,
  reminders,
  history,
  hardest,
  plan,
  habits,
  settings,
  help,
}

class _MomentsCarerAreaPageState extends State<MomentsCarerAreaPage> {
  _Pane _pane = _Pane.supportLevel;

  /// The pages open in the right pane, kept while the iPad turns.
  final GlobalKey<NavigatorState> _paneNavigator = GlobalKey();

  /// The row of the open page, to keep it in sight in the list.
  final GlobalKey _currentRow = GlobalKey();
  bool _wasSplit = false;
  GentlePreferences? _prefs;
  bool? _ideas;
  MomentsPictureStyles? _styles;
  List<String>? _interests;
  int? _photos;
  bool? _reminders;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Reads each value on its own; one that cannot be read is simply left
  /// out of its row rather than shown wrong.
  Future<void> _load() async {
    final prefs = await widget.preferencesStore.load();
    final ideas = await widget.ideasStore.load();
    final styles = await widget.stylesStore.load();
    final interests = await widget.firstRunStore.loadInterests();
    int? photos;
    try {
      photos = await widget.countPhotos();
    } on Object {
      photos = null;
    }
    bool? reminders;
    if (widget.showReminder) {
      try {
        reminders = (await widget.reminderStore.load()).enabled;
      } on Object {
        reminders = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _ideas = ideas;
      _styles = styles;
      _interests = interests;
      _photos = photos;
      _reminders = reminders;
    });
  }

  /// Opens [page] and reads the values again when it closes, so a row shows
  /// what was just changed.
  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) unawaited(_load());
  }

  /// Brings the open page's row into sight when the list is taller than the
  /// screen (an iPad on its side, large text).
  void _showCurrentRow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row == null || !row.mounted) return;
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(row, alignmentPolicy: policy);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The size or the text size may have changed under the list.
    MediaQuery.sizeOf(context);
    MediaQuery.textScalerOf(context);
    _showCurrentRow();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A list and a page side by side from 820 wide on a tablet; a phone and a
    // narrow Split View window push each page as before.
    final split =
        MomentsFormFactor.from(context).isTablet &&
        MediaQuery.sizeOf(context).width >= gmMSplitMinWidth;
    final list = MomentsCarerScaffold(
      title: l10n.momentsCarerArea,
      topStart: MomentsCarerTextButton(
        label: l10n.momentsHome,
        icon: GmMIcon.home,
        // Straight Home, whatever is open in the right pane.
        onTap: () => Navigator.of(context).pop(),
      ),
      children: _groups(l10n, split: split),
    );
    if (split && !_wasSplit) _showCurrentRow();
    _wasSplit = split;
    if (!split) return list;
    return momentsCarerTheme(
      context,
      Builder(
        builder: (context) => Row(
          children: [
            SizedBox(width: gmMCarerListWidth, child: list),
            VerticalDivider(
              width: gmMStrokeHairline,
              thickness: gmMStrokeHairline,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            Expanded(
              child: MomentsCarerPaneScope(
                // A stack of its own, so a page opened from a page stays
                // beside the list; Back leaves that page first.
                child: NavigatorPopHandler(
                  onPopWithResult: (_) =>
                      _paneNavigator.currentState?.maybePop(),
                  // A page hides what is under it from a screen reader; the
                  // container keeps that inside the pane, so the list beside
                  // it can still be read.
                  child: Semantics(
                    container: true,
                    child: Navigator(
                      key: _paneNavigator,
                      onGenerateRoute: (_) => _route(_pane),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Route<void> _route(_Pane pane) => PageRouteBuilder<void>(
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => _page(pane),
  );

  /// Shows [pane] beside the list, closing any page opened from the last one.
  void _select(_Pane pane) {
    final navigator = _paneNavigator.currentState;
    if (pane == _pane) {
      navigator?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _pane = pane);
    navigator?.pushAndRemoveUntil(_route(pane), (_) => false);
    _showCurrentRow();
    // The page just left may have changed what its row shows.
    unawaited(_load());
  }

  /// The reminders name the pictures of their day, which may be others now.
  void _refreshReminders() {
    if (!widget.showReminder) return;
    unawaited(
      ReminderScheduler(
        native: widget.native,
        store: widget.reminderStore,
      ).refresh(context.l10n),
    );
  }

  /// The page of a row; the same one on a phone and in the pane.
  Widget _page(_Pane pane) => switch (pane) {
    _Pane.supportLevel => MomentsSupportLevelPage(
      onChanged: () => unawaited(_load()),
    ),
    _Pane.pictureStyles => MomentsPictureStylesPage(
      store: widget.stylesStore,
      photoDirectory: widget.photoDirectory,
      onChanged: () {
        unawaited(_load());
        _refreshReminders();
      },
    ),
    _Pane.conversationIdeas => MomentsConversationIdeasPage(
      onChanged: () => unawaited(_load()),
    ),
    _Pane.interests => MomentsInterestsPage(
      store: widget.firstRunStore,
      onChanged: () => unawaited(_load()),
    ),
    _Pane.library => MomentsLibraryPage(onShownChanged: _refreshReminders),
    _Pane.photos => MomentsPhotosPage(
      directory: widget.photoDirectory,
      onChanged: () => unawaited(_load()),
    ),
    _Pane.reminders => MomentsRemindersPage(
      native: widget.native,
      store: widget.reminderStore,
      onChanged: () => unawaited(_load()),
    ),
    _Pane.history => const MomentsHistoryPage(),
    _Pane.hardest => MomentsHardestPage(
      photoDirectory: widget.photoDirectory,
      onPhotosChanged: () => unawaited(_load()),
    ),
    _Pane.plan => MomentsPlanPage(photoDirectory: widget.photoDirectory),
    _Pane.habits => const MomentsHabitsPage(),
    _Pane.settings => const MomentsSettingsGroupPage(),
    _Pane.help => const MomentsHelpPage(),
  };

  /// A row that opens [pane]: beside the list in the split view, or pushed.
  Widget _row(
    _Pane pane, {
    required String title,
    required GmMIcon icon,
    required bool split,
    String? value,
  }) {
    final current = split && _pane == pane;
    return KeyedSubtree(
      key: current ? _currentRow : null,
      child: MomentsCarerRow(
        title: title,
        leadingIcon: icon,
        value: value,
        current: current,
        onTap: split
            ? () => _select(pane)
            : () => unawaited(_open(_page(pane))),
      ),
    );
  }

  List<Widget> _groups(AppLocalizations l10n, {required bool split}) {
    final prefs = _prefs;
    final photos = _photos;
    final interests = _interests;
    String onOff(bool on) => on ? l10n.momentsOn : l10n.momentsOff;
    return [
      MomentsCarerGroup(
        label: l10n.momentsGroupPlay,
        rows: [
          _row(
            _Pane.supportLevel,
            title: l10n.momentsSupportLevel,
            icon: GmMIcon.sliders,
            value: prefs == null
                ? null
                : momentsSupportValue(
                    l10n,
                    prefs,
                    tablet: MomentsFormFactor.from(context).isTablet,
                  ),
            split: split,
          ),
          _row(
            _Pane.pictureStyles,
            title: l10n.momentsPictureStyles,
            icon: GmMIcon.pictures,
            value: switch (_styles) {
              final styles? => l10n.momentsStylesOn(styles.enabled.length),
              null => null,
            },
            split: split,
          ),
          _row(
            _Pane.conversationIdeas,
            title: l10n.momentsConversationIdeas,
            icon: GmMIcon.chat,
            value: _ideas == null ? null : onOff(_ideas!),
            split: split,
          ),
          _row(
            _Pane.interests,
            title: l10n.momentsTheirInterests,
            icon: GmMIcon.eye,
            value: interests == null
                ? null
                : interests.isEmpty
                ? l10n.momentsNone
                : l10n.momentsChosenCount(interests.length),
            split: split,
          ),
          _row(
            _Pane.library,
            title: l10n.momentsLibrary,
            icon: GmMIcon.library,
            split: split,
          ),
        ],
      ),
      MomentsCarerGroup(
        label: l10n.momentsGroupAboutThem,
        rows: [
          _row(
            _Pane.photos,
            title: l10n.momentsFamilyPhotos,
            icon: GmMIcon.photo,
            value: photos == null
                ? null
                : photos == 0
                ? l10n.momentsNone
                : '$photos',
            split: split,
          ),
          if (widget.showReminder)
            _row(
              _Pane.reminders,
              title: l10n.momentsReminders,
              icon: GmMIcon.bell,
              value: _reminders == null ? null : onOff(_reminders!),
              split: split,
            ),
          _row(
            _Pane.history,
            title: l10n.momentsHistory,
            icon: GmMIcon.clock,
            split: split,
          ),
        ],
      ),
      MomentsCarerGroup(
        label: l10n.momentsGroupHelpForYou,
        rows: [
          _row(
            _Pane.hardest,
            title: l10n.todayTitle,
            icon: GmMIcon.idea,
            split: split,
          ),
          _row(
            _Pane.plan,
            title: l10n.wellbeingHomePlanner,
            icon: GmMIcon.calendar,
            split: split,
          ),
          _row(
            _Pane.habits,
            title: l10n.habitsHomeButton,
            icon: GmMIcon.leaf,
            split: split,
          ),
        ],
      ),
      MomentsCarerGroup(
        rows: [
          _row(
            _Pane.settings,
            title: l10n.momentsSettingsGroup,
            icon: GmMIcon.globe,
            split: split,
          ),
          _row(
            _Pane.help,
            title: l10n.momentsHelpAndContact,
            icon: GmMIcon.help,
            split: split,
          ),
          MomentsCarerRow(
            title: l10n.momentsShareApp,
            leadingIcon: GmMIcon.share,
            onTap: () => unawaited(widget.sharer(l10n)),
          ),
        ],
      ),
    ];
  }
}
