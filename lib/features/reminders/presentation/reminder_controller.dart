import 'package:flutter/foundation.dart';
import 'package:golden_moments/features/reminders/data/nudges.dart';
import 'package:golden_moments/features/reminders/data/reminder_scheduler.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/native/gm_native.dart';

/// What the status line under the reminder controls reports, turned into
/// words in the app's language only when it is shown.
enum ReminderStatus { couldNotSet, couldNotSave, notificationsOff, off }

/// The words of a [ReminderStatus].
String reminderStatusText(ReminderStatus status, AppLocalizations l10n) =>
    switch (status) {
      ReminderStatus.couldNotSet => l10n.reminderCouldNotSet,
      ReminderStatus.couldNotSave => l10n.reminderCouldNotSave,
      ReminderStatus.notificationsOff => l10n.reminderNotificationsOff,
      ReminderStatus.off => l10n.reminderIsOff,
    };

/// Short chip text and the full name read aloud, Monday first.
Map<int, (String, String)> reminderDayNames(AppLocalizations l10n) => {
  DateTime.monday: (l10n.reminderDayMondayShort, l10n.reminderDayMonday),
  DateTime.tuesday: (l10n.reminderDayTuesdayShort, l10n.reminderDayTuesday),
  DateTime.wednesday: (
    l10n.reminderDayWednesdayShort,
    l10n.reminderDayWednesday,
  ),
  DateTime.thursday: (l10n.reminderDayThursdayShort, l10n.reminderDayThursday),
  DateTime.friday: (l10n.reminderDayFridayShort, l10n.reminderDayFriday),
  DateTime.saturday: (l10n.reminderDaySaturdayShort, l10n.reminderDaySaturday),
  DateTime.sunday: (l10n.reminderDaySundayShort, l10n.reminderDaySunday),
};

/// "Every day", or the chosen days in full, in week order.
String reminderDaysText(ReminderSettings s, AppLocalizations l10n) {
  if (s.weekdays.length == 7) return l10n.reminderEveryDay;
  final names = reminderDayNames(l10n);
  return ([
    ...s.weekdays,
  ]..sort()).map((d) => names[d]!.$2).join(l10n.reminderDayListSeparator);
}

/// The reminder's saved choices and the work of changing them: permission,
/// scheduling on the device, saving. Shared by the legacy and the Moments
/// reminder pages so both keep identical permission and failure handling.
class ReminderController extends ChangeNotifier {
  new({
    required this.native,
    required this.nudges,
    this.store = const ReminderSettingsStore(),
    this.clock = DateTime.now,
  });

  final GmNative native;
  final ReminderSettingsStore store;

  /// The time reminders are planned from; replaceable in tests.
  final DateTime Function() clock;

  /// The device's line order and whether own photos exist.
  final NudgeInputsStore nudges;

  ReminderSettings? settings;
  ReminderStatus? status;
  bool busy = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    ReminderSettings loaded;
    try {
      loaded = await store.load();
    } on Object {
      loaded = const ReminderSettings();
    }
    settings = loaded;
    notifyListeners();
  }

  Future<bool> _schedule(ReminderSettings s, AppLocalizations l10n) async {
    final inputs = await nudges.load();
    return await native.scheduleDatedReminders(
      await ReminderScheduler.remindersOf(s, clock(), l10n, inputs),
    );
  }

  /// Saves [next]; when the reminder is on, reschedules it first so the saved
  /// choice always matches what the device will show. [l10n] is read by the
  /// caller before any await so the scheduled text matches the screen.
  Future<void> _apply(
    ReminderSettings next,
    AppLocalizations l10n, {
    ReminderStatus? done,
  }) async {
    busy = true;
    notifyListeners();
    var result = done;
    var saved = next;
    try {
      if (next.enabled && !await _schedule(next, l10n)) {
        result = ReminderStatus.couldNotSet;
        saved = settings!;
      } else {
        await store.save(next);
      }
    } on Object {
      result = ReminderStatus.couldNotSave;
      saved = settings!;
    }
    busy = false;
    settings = saved;
    status = result;
    notifyListeners();
  }

  Future<void> turnOn(AppLocalizations l10n) async {
    busy = true;
    notifyListeners();
    var permission = await native.reminderPermission();
    if (permission == ReminderPermission.notDetermined) {
      permission = await native.requestReminderPermission();
    }
    if (_disposed) return;
    if (permission != ReminderPermission.granted) {
      busy = false;
      status = ReminderStatus.notificationsOff;
      notifyListeners();
      return;
    }
    // The summary that appears is the announcement.
    await _apply(settings!.copyWith(enabled: true), l10n);
  }

  Future<void> turnOff(AppLocalizations l10n) async {
    busy = true;
    notifyListeners();
    await native.cancelReminders();
    if (_disposed) return;
    await _apply(
      settings!.copyWith(enabled: false),
      l10n,
      done: ReminderStatus.off,
    );
  }

  Future<void> toggleDay(int day, AppLocalizations l10n) async {
    final days = {...settings!.weekdays};
    if (!days.remove(day)) days.add(day);
    // At least one day stays chosen; turning the reminder off is separate.
    if (days.isEmpty) return;
    await _apply(settings!.copyWith(weekdays: days), l10n);
  }

  Future<void> setTime(int hour, int minute, AppLocalizations l10n) =>
      _apply(settings!.copyWith(hour: hour, minute: minute), l10n);
}
