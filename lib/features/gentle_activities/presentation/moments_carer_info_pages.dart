import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/language/presentation/language_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_links.dart';
import 'package:golden_moments/features/reminders/data/nudges.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/features/reminders/presentation/reminder_controller.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/l10n/language_names.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:golden_moments/shared/rating/review_request.dart';
import 'package:golden_moments/shared/utils/support_info.dart';
import 'package:golden_moments/shared/widgets/gm_copyable_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

/// "Language": the device's language, then every language in its own words.
/// A tap changes the app at once and keeps the choice.
class MomentsLanguagePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.watch<AppLanguage>();
    final choices = LanguagePage.pickable(AppLocalizations.supportedLocales);
    return MomentsCarerScaffold(
      title: l10n.languageTitle,
      intro: l10n.languageIntro,
      back: true,
      backLabel: l10n.momentsSettingsGroup,
      children: [
        MomentsCarerGroup(
          rows: [
            MomentsCarerRow(
              key: const ValueKey('language-device'),
              title: l10n.languageDevice,
              selected: language.locale == null,
              onTap: () => unawaited(language.choose(null)),
            ),
            for (final locale in choices)
              MomentsCarerRow(
                title:
                    nativeLanguageNames[locale.toLanguageTag()] ??
                    locale.toLanguageTag(),
                selected: language.locale == locale,
                onTap: () => unawaited(language.choose(locale)),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Privacy": what stays on the device, the switch for anonymous usage
/// statistics, and the public pages that say more. Viewing makes no network
/// request; an address opens only after a tap.
///
/// A build that sends no statistics (no endpoint and key) has no switch and
/// says nothing about them, as `TelemetrySettingsSection` elsewhere.
class MomentsPrivacyPage extends StatelessWidget {
  const new({super.key, this.opener = launchExternalLink});

  final LinkOpener opener;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final telemetry = context.watch<AppTelemetry?>();
    MomentsCarerRow link(String title, String description, String url) =>
        MomentsCarerRow(
          title: title,
          subtitle: description,
          onTap: () => unawaited(openLegalLink(context, url, opener: opener)),
        );
    return MomentsCarerScaffold(
      title: l10n.momentsPrivacy,
      intro: l10n.legalNoAccount,
      back: true,
      backLabel: l10n.momentsSettingsGroup,
      children: [
        if (telemetry != null && telemetry.isAvailable)
          MomentsCarerGroup(
            label: l10n.telemetryHeading,
            rows: [
              MomentsCarerSwitchRow(
                title: l10n.telemetrySwitchTitle,
                subtitle: l10n.telemetrySwitchSubtitle,
                value: telemetry.isEnabled,
                onChanged: (on) => unawaited(telemetry.setConsent(consent: on)),
              ),
            ],
            notes: [MomentsCarerNote(l10n.telemetryExplain)],
          ),
        MomentsCarerGroup(
          rows: [
            link(
              l10n.legalPrivacyPolicyLink,
              l10n.legalPrivacyPolicyDescription,
              legalPrivacyUrl,
            ),
            link(
              l10n.legalPrivacyChoicesLink,
              l10n.legalPrivacyChoicesDescription,
              legalPrivacyChoicesUrl,
            ),
            link(
              l10n.legalTermsLink,
              l10n.legalTermsDescription,
              legalTermsUrl,
            ),
            link(
              l10n.legalSafetyLink,
              l10n.legalSafetyDescription,
              legalSafetyUrl,
            ),
            link(
              l10n.legalSupportLink,
              l10n.legalSupportDescription,
              legalSupportUrl,
            ),
          ],
          notes: [
            MomentsCarerNote(l10n.legalBuiltInPictures),
            MomentsCarerNote(l10n.legalPublisher),
          ],
        ),
        GmCopyableText(
          supportEmail,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// One help topic: its existing paragraphs as plain text, offline.
class MomentsHelpTopicPage extends StatelessWidget {
  const new({required this.title, required this.paragraphs, super.key});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MomentsCarerScaffold(
      title: title,
      back: true,
      backLabel: l10n.momentsHelpAndContact,
      children: [
        for (final paragraph in paragraphs) ...[
          MomentsCarerNote(paragraph),
          const SizedBox(height: gmMStack),
        ],
      ],
    );
  }
}

/// "Help and contact": the help texts that were in the old help page, and the
/// ways to reach us. Nothing leaves the app unless the person reviews it and
/// chooses a destination in the share sheet; a link opens only after a tap.
class MomentsHelpPage extends StatefulWidget {
  const new({
    super.key,
    this.sharer = shareText,
    this.storeOpener = openStorePage,
    this.linkOpener = launchExternalLink,
  });

  final TextSharer sharer;

  /// Opens the store review page, only after "Rate" is tapped.
  final StoreOpener storeOpener;

  /// Opens the privacy policy, only after its row is tapped.
  final LinkOpener linkOpener;

  @override
  State<MomentsHelpPage> createState() => _MomentsHelpPageState();
}

class _MomentsHelpPageState extends State<MomentsHelpPage> {
  String? _status;

  Future<void> _send(String text, String subject) async {
    final outcome = await widget.sharer(text, subject);
    if (!mounted) return;
    setState(() => _status = helpShareStatusText(context.l10n, outcome));
  }

  Future<void> _writeNote() async {
    final note = await askForHelpNote(context);
    if (note == null || !mounted) return;
    await _send(feedbackMessage(note), context.l10n.helpNoteSubject);
  }

  Future<void> _reportProblem() async {
    final kind = await askForHelpProblem(context);
    if (kind == null || !mounted) return;
    await _send(
      diagnosticSummary(kind, context.l10n),
      context.l10n.helpProblemSubject,
    );
  }

  Future<void> _rate() async {
    if (await widget.storeOpener(storeReviewUrl()) || !mounted) return;
    final message = context.l10n.helpStatusStoreFailed;
    setState(() => _status = message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _status;
    return MomentsCarerScaffold(
      title: l10n.momentsHelpAndContact,
      intro: l10n.helpWorksOffline,
      back: true,
      children: [
        MomentsCarerGroup(
          rows: [
            MomentsCarerRow(
              title: l10n.helpTogetherHeading,
              onTap: () => _push(
                context,
                MomentsHelpTopicPage(
                  title: l10n.helpTogetherHeading,
                  paragraphs: [
                    l10n.helpTogetherInterests,
                    l10n.helpTogetherNotMedical,
                  ],
                ),
              ),
            ),
            MomentsCarerRow(
              title: l10n.helpPhotosHeading,
              onTap: () => _push(
                context,
                MomentsHelpTopicPage(
                  title: l10n.helpPhotosHeading,
                  paragraphs: [
                    l10n.helpPhotosChoose,
                    l10n.helpPhotosBackups,
                    l10n.helpPhotosLibrary,
                  ],
                ),
              ),
            ),
            MomentsCarerRow(
              title: l10n.helpTroubleHeading,
              onTap: () => _push(
                context,
                MomentsHelpTopicPage(
                  title: l10n.helpTroubleHeading,
                  paragraphs: [
                    l10n.helpTroublePhotos,
                    l10n.helpTroubleGame,
                    l10n.helpTroubleTextSize,
                  ],
                ),
              ),
            ),
          ],
        ),
        MomentsCarerGroup(
          label: l10n.helpReachHeading,
          rows: [
            MomentsCarerRow(
              title: l10n.helpWriteNote,
              onTap: () => unawaited(_writeNote()),
            ),
            MomentsCarerRow(
              title: l10n.commonReportProblem,
              onTap: () => unawaited(_reportProblem()),
            ),
            MomentsCarerRow(
              title: l10n.legalPrivacyPolicyLink,
              onTap: () => unawaited(
                openLegalLink(
                  context,
                  legalPrivacyUrl,
                  opener: widget.linkOpener,
                ),
              ),
            ),
            MomentsCarerRow(
              title: l10n.helpRateButton,
              onTap: () => unawaited(_rate()),
            ),
            MomentsCarerRow(title: l10n.helpVersion(appVersion)),
          ],
          notes: [
            if (status != null)
              Semantics(liveRegion: true, child: MomentsCarerNote(status)),
          ],
        ),
        GmCopyableText(
          supportEmail,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// "Reminders": a daily note on this device, as in the old reminder page,
/// with the same permission and failure handling (iOS only).
class MomentsRemindersPage extends StatefulWidget {
  const new({
    super.key,
    this.native = const GmNative(),
    this.store = const ReminderSettingsStore(),
    this.clock = DateTime.now,
    this.nudges = const NudgeInputsStore(countOwnPhotos: countFamilyPhotos),
    this.onChanged,
  });

  /// Told after a change, so the list beside this page shows it.
  final VoidCallback? onChanged;
  final GmNative native;
  final ReminderSettingsStore store;

  /// The time reminders are planned from; replaceable in tests.
  final DateTime Function() clock;
  final NudgeInputsStore nudges;

  @override
  State<MomentsRemindersPage> createState() => _MomentsRemindersPageState();
}

class _MomentsRemindersPageState extends State<MomentsRemindersPage> {
  late final ReminderController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReminderController(
      native: widget.native,
      store: widget.store,
      clock: widget.clock,
      nudges: widget.nudges,
    )..addListener(_tell);
    unawaited(_controller.load());
  }

  bool? _told;

  /// Tells the list only when the reminder was turned on or off.
  void _tell() {
    final on = _controller.settings?.enabled;
    if (_controller.busy || on == null || on == _told) return;
    final first = _told == null;
    _told = on;
    if (!first) widget.onChanged?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _chooseTime() async {
    final s = _controller.settings;
    if (s == null || _controller.busy) return;
    // Read before the await so the scheduled text matches the screen.
    final l10n = context.l10n;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.hour, minute: s.minute),
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => momentsCarerTheme(context, child!),
    );
    if (picked == null || !mounted) return;
    await _controller.setTime(picked.hour, picked.minute, l10n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final s = _controller.settings;
        final status = _controller.status;
        return MomentsCarerScaffold(
          title: l10n.momentsReminders,
          intro: l10n.reminderIntro,
          back: true,
          children: [
            if (s != null) ...[
              MomentsCarerGroup(
                rows: [
                  MomentsCarerSwitchRow(
                    title: l10n.commonGentleReminder,
                    value: s.enabled,
                    onChanged: _controller.busy
                        ? null
                        : (on) => unawaited(
                            on
                                ? _controller.turnOn(l10n)
                                : _controller.turnOff(l10n),
                          ),
                  ),
                  MomentsCarerRow(
                    title: l10n.reminderTime,
                    value: MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay(hour: s.hour, minute: s.minute),
                    ),
                    onTap: () => unawaited(_chooseTime()),
                  ),
                  MomentsCarerRow(
                    title: l10n.reminderDays,
                    value: reminderDaysText(s, l10n),
                    onTap: () => _push(
                      context,
                      MomentsReminderDaysPage(controller: _controller),
                    ),
                  ),
                ],
                notes: [
                  if (status != null)
                    Semantics(
                      liveRegion: true,
                      child: MomentsCarerNote(reminderStatusText(status, l10n)),
                    ),
                  MomentsCarerNote(l10n.reminderHowItWorks),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The seven days of the reminder, each ticked or not. At least one stays on.
class MomentsReminderDaysPage extends StatelessWidget {
  const new({required this.controller, super.key});

  final ReminderController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final days = controller.settings?.weekdays ?? const <int>{};
        return MomentsCarerScaffold(
          title: l10n.reminderDays,
          back: true,
          backLabel: l10n.momentsReminders,
          children: [
            MomentsCarerGroup(
              rows: [
                for (final MapEntry(key: day, value: names) in reminderDayNames(
                  l10n,
                ).entries)
                  MomentsCarerRow(
                    title: names.$2,
                    selected: days.contains(day),
                    onTap: () {
                      if (!controller.busy) {
                        unawaited(controller.toggleDay(day, l10n));
                      }
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
