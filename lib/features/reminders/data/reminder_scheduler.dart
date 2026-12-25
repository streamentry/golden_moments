import 'package:golden_moments/design_system.dart' show gmRedesign;
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/reminders/data/nudges.dart';
import 'package:golden_moments/features/reminders/data/reminder_plan.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/native/gm_native.dart';

/// Plans the reminders afresh whenever the app is opened (see
/// [planReminders]): in the app's current language, with nothing for today,
/// and slowing down then stopping if the app goes unused. It never asks for
/// permission; only the reminder screen does that.
class ReminderScheduler {
  const new({
    this.native = const GmNative(),
    this.store = const ReminderSettingsStore(),
    this.clock = DateTime.now,
    this.nudges = const NudgeInputsStore(countOwnPhotos: countFamilyPhotos),
  });

  final GmNative native;
  final ReminderSettingsStore store;
  final DateTime Function() clock;

  /// The device's line order and whether own photos exist.
  final NudgeInputsStore nudges;

  /// Schedules [settings] (or the saved settings) from now. Returns whether
  /// reminders are scheduled; any failure leaves the app as it was.
  Future<bool> refresh(
    AppLocalizations l10n, {
    ReminderSettings? settings,
  }) async {
    if (!native.isSupported) return false;
    final ReminderSettings current;
    try {
      current = settings ?? await store.load();
    } on Object {
      return false;
    }
    if (!current.enabled) return false;
    if (await native.reminderPermission() != ReminderPermission.granted) {
      return false;
    }
    final inputs = await nudges.load();
    return await native.scheduleDatedReminders(
      await remindersOf(current, clock(), l10n, inputs),
    );
  }

  /// The reminders of this build of the app. In the redesign every one of them
  /// opens Today's pictures, so it is named that and names the pictures it
  /// will show.
  static Future<List<PlannedReminder>> remindersOf(
    ReminderSettings settings,
    DateTime now,
    AppLocalizations l10n,
    NudgeInputs inputs, {
    bool redesign = gmRedesign,
  }) async {
    if (!redesign) return planReminders(settings, now, l10n, inputs: inputs);
    final available = await MomentsAvailablePictures.load();
    return planReminders(
      settings,
      now,
      l10n,
      inputs: NudgeInputs(
        seed: inputs.seed,
        // No line about their photos while these are not among the activities.
        hasOwnPhotos: inputs.hasOwnPhotos && available.styles.familyPhotos,
      ),
      pictureNames: await _dayPictures(l10n, available),
      activityName: l10n.momentsTodaysPictures,
    );
  }

  /// The day's three pictures as `MomentsDailyMomentPage` will show them: the
  /// painted scenes the carer has not hidden, or single pictures while Start
  /// plays a theme.
  static Future<DayPictureNames> _dayPictures(
    AppLocalizations l10n,
    MomentsAvailablePictures available,
  ) async {
    final session = await const TodayProgressStore().load();
    final avoid = session != null && session.unfinished
        ? session.sceneId
        : null;
    List<String> names(DateTime day) => [
      if (available.styles.startPlaysTheme)
        for (final picture in momentsDaySinglePictures(day, available))
          picture.name(l10n)
      else
        for (final scene in momentsDailyScenes(
          day,
          available.scenes,
          avoid: avoid,
        ))
          scene.name(l10n),
    ];
    return names;
  }
}
