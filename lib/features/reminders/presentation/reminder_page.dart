import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/reminders/data/nudges.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/features/reminders/presentation/reminder_controller.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:material_ui/material_ui.dart';

/// Optional, caregiver-chosen reminders (GM-038, approved 2026-10-30). Off
/// by default; the system permission question appears only after "Turn on
/// reminder" is tapped. Reminders are scheduled on this device and never
/// count days, streaks or missed sessions.
///
/// Each reminder names that day's activity and is planned afresh, in the app's
/// language, whenever the app is opened (`ReminderScheduler`); there is none
/// on a day the app was already opened, and they slow down and stop if it
/// goes unused (`planReminders`).
class ReminderPage extends StatefulWidget {
  const new({
    this.native = const GmNative(),
    this.store = const ReminderSettingsStore(),
    this.clock = DateTime.now,
    this.nudges = const NudgeInputsStore(countOwnPhotos: countFamilyPhotos),
    super.key,
  });

  final GmNative native;
  final ReminderSettingsStore store;

  /// The time reminders are planned from; replaceable in tests.
  final DateTime Function() clock;

  /// The device's line order and whether own photos exist.
  final NudgeInputsStore nudges;

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  late final ReminderController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReminderController(
      native: widget.native,
      store: widget.store,
      clock: widget.clock,
      nudges: widget.nudges,
    )..addListener(_changed);
    unawaited(_controller.load());
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _chooseTime() async {
    final s = _controller.settings!;
    // Read before the await so the scheduled text matches the screen.
    final l10n = context.l10n;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.hour, minute: s.minute),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked == null || !mounted) return;
    await _controller.setTime(picked.hour, picked.minute, l10n);
  }

  String _summary(ReminderSettings s, AppLocalizations l10n) {
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay(hour: s.hour, minute: s.minute));
    return l10n.reminderSummary(reminderDaysText(s, l10n), time);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final s = _controller.settings;
    final busy = _controller.busy;
    final status = _controller.status;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: gmSpaceLg, bottom: gmSpaceSm),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: gmToolbarHeight(context),
        title: GmTitle(l10n.commonGentleReminder),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: gmContentMaxWidth),
            child: s == null
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.all(gmSpaceLg),
                    children: [
                      Text(
                        l10n.reminderIntro,
                        style: theme.textTheme.bodyLarge,
                      ),
                      heading(l10n.reminderDays),
                      Wrap(
                        spacing: gmSpaceSm,
                        runSpacing: gmSpaceSm,
                        children: [
                          for (final MapEntry(key: day, value: names)
                              in reminderDayNames(l10n).entries)
                            Semantics(
                              label: names.$2,
                              excludeSemantics: true,
                              selected: s.weekdays.contains(day),
                              button: true,
                              child: FilterChip(
                                label: Text(names.$1),
                                selected: s.weekdays.contains(day),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.padded,
                                onSelected: busy
                                    ? null
                                    : (_) => unawaited(
                                        _controller.toggleDay(day, l10n),
                                      ),
                              ),
                            ),
                        ],
                      ),
                      heading(l10n.reminderTime),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : _chooseTime,
                          icon: const Icon(Icons.schedule),
                          label: Text(
                            MaterialLocalizations.of(context).formatTimeOfDay(
                              TimeOfDay(hour: s.hour, minute: s.minute),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: gmSpaceXl),
                      if (s.enabled) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l10n.reminderIsOn(_summary(s, l10n)),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        const SizedBox(height: gmSpaceMd),
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => unawaited(_controller.turnOff(l10n)),
                          icon: const Icon(Icons.notifications_off_outlined),
                          label: Text(l10n.reminderTurnOff),
                        ),
                      ] else
                        FilledButton.icon(
                          onPressed: busy
                              ? null
                              : () => unawaited(_controller.turnOn(l10n)),
                          icon: const Icon(Icons.notifications_none),
                          label: Text(l10n.reminderTurnOn),
                        ),
                      if (status != null) ...[
                        const SizedBox(height: gmSpaceMd),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            reminderStatusText(status, l10n),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ],
                      const SizedBox(height: gmSpaceLg),
                      Text(
                        l10n.reminderHowItWorks,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: gmSpaceMd),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.commonDoneForNow),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
