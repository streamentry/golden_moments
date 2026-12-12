import 'dart:async';
import 'dart:io';

import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_collection_page.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/features/reminders/presentation/reminder_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:golden_moments/shared/sharing/share_invitation.dart';
import 'package:material_ui/material_ui.dart';

/// Shares the app through the system share sheet; replaceable in tests.
typedef AppSharer = Future<bool> Function(AppLocalizations l10n);

/// The carer area (`GM_REDESIGN`), opened from Home's "For carers" once the
/// gate is passed: one list in three groups, every row showing its value.
/// "Done" always returns to the player's Home.
///
/// It only gathers settings and opens the pages that already exist; every
/// carer feature of the old menu stays reachable through "Other activities".
class MomentsCarerAreaPage extends StatefulWidget {
  const new({
    required this.onOtherActivities,
    super.key,
    this.showReminder = false,
    this.native = const GmNative(),
    this.preferencesStore = const GentlePreferencesStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.firstRunStore = const MomentsFirstRunStore(),
    this.reminderStore = const ReminderSettingsStore(),
    this.countPhotos = countFamilyPhotos,
    this.photoDirectory = appFamilyPhotoDirectory,
    this.sharer = shareAndRemember,
  });

  /// Opens the full menu of the older screens (planner, daily moment,
  /// library, habits and the rest).
  final VoidCallback onOtherActivities;

  /// Reminders are offered only where the platform supports them.
  final bool showReminder;
  final GmNative native;
  final GentlePreferencesStore preferencesStore;
  final ConversationIdeasStore ideasStore;
  final MomentsFirstRunStore firstRunStore;
  final ReminderSettingsStore reminderStore;
  final Future<int> Function() countPhotos;
  final Future<Directory> Function() photoDirectory;
  final AppSharer sharer;

  @override
  State<MomentsCarerAreaPage> createState() => _MomentsCarerAreaPageState();
}

class _MomentsCarerAreaPageState extends State<MomentsCarerAreaPage> {
  GentlePreferences? _prefs;
  bool? _ideas;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefs = _prefs;
    final photos = _photos;
    final interests = _interests;
    String onOff(bool on) => on ? l10n.momentsOn : l10n.momentsOff;
    return MomentsCarerScaffold(
      title: l10n.momentsCarerArea,
      topEnd: MomentsCarerTextButton(
        label: l10n.commonDone,
        onTap: () => Navigator.of(context).maybePop(),
      ),
      children: [
        MomentsCarerGroup(
          label: l10n.momentsGroupPlay,
          rows: [
            MomentsCarerRow(
              title: l10n.momentsSupportLevel,
              leadingIcon: GmMIcon.sliders,
              value: prefs == null ? null : momentsLevelValue(l10n, prefs),
              onTap: () => unawaited(_open(const MomentsSupportLevelPage())),
            ),
            MomentsCarerRow(
              title: l10n.momentsConversationIdeas,
              leadingIcon: GmMIcon.chat,
              value: _ideas == null ? null : onOff(_ideas!),
              onTap: () =>
                  unawaited(_open(const MomentsConversationIdeasPage())),
            ),
            MomentsCarerRow(
              title: l10n.momentsTheirInterests,
              leadingIcon: GmMIcon.eye,
              value: interests == null
                  ? null
                  : interests.isEmpty
                  ? l10n.momentsNone
                  : l10n.momentsChosenCount(interests.length),
              onTap: () => unawaited(
                _open(MomentsInterestsPage(store: widget.firstRunStore)),
              ),
            ),
          ],
        ),
        MomentsCarerGroup(
          label: l10n.momentsGroupAboutThem,
          rows: [
            MomentsCarerRow(
              title: l10n.momentsFamilyPhotos,
              leadingIcon: GmMIcon.photo,
              value: photos == null
                  ? null
                  : photos == 0
                  ? l10n.momentsNone
                  : '$photos',
              onTap: () => unawaited(
                _open(
                  PhotoCollectionPage(directoryProvider: widget.photoDirectory),
                ),
              ),
            ),
            if (widget.showReminder)
              MomentsCarerRow(
                title: l10n.momentsReminders,
                leadingIcon: GmMIcon.bell,
                value: _reminders == null ? null : onOff(_reminders!),
                onTap: () =>
                    unawaited(_open(ReminderPage(native: widget.native))),
              ),
          ],
        ),
        MomentsCarerGroup(
          rows: [
            MomentsCarerRow(
              title: l10n.momentsSettingsGroup,
              leadingIcon: GmMIcon.globe,
              onTap: () => unawaited(_open(const MomentsSettingsGroupPage())),
            ),
            MomentsCarerRow(
              title: l10n.momentsHelpAndContact,
              leadingIcon: GmMIcon.help,
              onTap: () => unawaited(_open(const HelpPrivacyPage())),
            ),
            MomentsCarerRow(
              title: l10n.momentsShareApp,
              leadingIcon: GmMIcon.share,
              onTap: () => unawaited(widget.sharer(l10n)),
            ),
            MomentsCarerRow(
              title: l10n.momentsOtherActivities,
              leadingIcon: GmMIcon.plus,
              onTap: widget.onOtherActivities,
            ),
          ],
        ),
      ],
    );
  }
}
