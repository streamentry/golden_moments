import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_interests.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_views.dart';
import 'package:golden_moments/features/language/presentation/language_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_info_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/l10n/language_names.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The spoken and shown text of a level, as one row of the picker.
String momentsLevelLabel(AppLocalizations l10n, SupportLevel level) =>
    switch (level.keepVisible) {
      true => l10n.momentsLevelFaceUp(level.number, level.pictures),
      false => l10n.momentsLevelFaceDown(level.number, level.pictures),
      null => l10n.momentsLevelPictures(level.number, level.pictures),
    };

/// The short form shown as the value of the Support level row.
String momentsLevelValue(AppLocalizations l10n, GentlePreferences prefs) {
  final level = SupportLevel.of(prefs);
  // Levels 5 and 6 keep their own face-up choice, so only 1 to 4 name it.
  return switch (level.keepVisible) {
    true => l10n.momentsLevelShort(level.number, level.pictures),
    false => l10n.momentsLevelShortDown(level.number, level.pictures),
    null => l10n.momentsLevelPictures(level.number, level.pictures),
  };
}

/// "Support level": one card of six choices, the chosen one ticked.
///
/// Picking a row saves the existing comfort choices at once. Levels 5 and 6
/// are shown on a phone, greyed with "Only on iPad", so the carer knows they
/// exist; a phone that already has one saved shows it as chosen and keeps it.
class MomentsSupportLevelPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const GentlePreferencesStore(),
    this.onChanged,
    @visibleForTesting this.tabletOverride,
  });

  final GentlePreferencesStore store;

  /// Called after a choice was saved (the split view refreshes its list).
  final VoidCallback? onChanged;

  /// Tests force the answer; otherwise the shortest screen side decides.
  final bool? tabletOverride;

  @override
  State<MomentsSupportLevelPage> createState() =>
      _MomentsSupportLevelPageState();
}

class _MomentsSupportLevelPageState extends State<MomentsSupportLevelPage> {
  GentlePreferences? _prefs;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.load();
    if (mounted) setState(() => _prefs = saved);
  }

  Future<void> _choose(SupportLevel level) async {
    final current = _prefs;
    if (current == null) return;
    final next = level.applyTo(current);
    if (next == current) return;
    final saved = await widget.store.save(next);
    // The tick moves only once the choice is kept, so it never shows
    // something the next game will not use.
    if (mounted && saved) setState(() => _prefs = next);
    if (saved) widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefs = _prefs;
    final tablet =
        widget.tabletOverride ?? MomentsFormFactor.from(context).isTablet;
    final chosen = prefs == null ? null : SupportLevel.of(prefs);
    return MomentsCarerScaffold(
      title: l10n.momentsSupportLevel,
      intro: l10n.momentsSupportLevelIntro,
      back: true,
      children: [
        if (prefs != null)
          MomentsCarerGroup(
            rows: [
              for (final level in SupportLevel.all)
                MomentsCarerRow(
                  title: momentsLevelLabel(l10n, level),
                  selected: level == chosen,
                  // A level already saved stays usable on a phone.
                  disabled: level.needsTablet && !tablet && level != chosen,
                  subtitle: level.needsTablet && !tablet && level != chosen
                      ? l10n.momentsOnlyOnIpad
                      : null,
                  onTap: () => unawaited(_choose(level)),
                ),
            ],
          ),
      ],
    );
  }
}

/// "Conversation ideas": one switch. Off hides the idea box everywhere in
/// play; it takes effect the next time a screen opens.
class MomentsConversationIdeasPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const ConversationIdeasStore(),
    this.onChanged,
  });

  final ConversationIdeasStore store;

  /// Called after the choice was saved.
  final VoidCallback? onChanged;

  @override
  State<MomentsConversationIdeasPage> createState() =>
      _MomentsConversationIdeasPageState();
}

class _MomentsConversationIdeasPageState
    extends State<MomentsConversationIdeasPage> {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.load();
    if (mounted) setState(() => _enabled = saved);
  }

  Future<void> _set({required bool enabled}) async {
    final saved = await widget.store.save(enabled: enabled);
    if (mounted && saved) setState(() => _enabled = enabled);
    if (saved) widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final enabled = _enabled;
    return MomentsCarerScaffold(
      title: l10n.momentsConversationIdeas,
      back: true,
      children: [
        if (enabled != null) ...[
          MomentsCarerGroup(
            rows: [
              MomentsCarerRow(
                title: l10n.momentsShowIdeas,
                trailing: Switch(
                  value: enabled,
                  onChanged: (value) => unawaited(_set(enabled: value)),
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) => MomentsCappedText(
              l10n.momentsIdeasIntro,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              cap: gmMCapBody,
            ),
          ),
        ],
      ],
    );
  }
}

/// "Their interests": the six tiles of the first run's second step. Each tap
/// saves at once; the tile changes only once the choice is kept.
class MomentsInterestsPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const MomentsFirstRunStore(),
    this.onChanged,
  });

  final MomentsFirstRunStore store;

  /// Called after a choice was saved.
  final VoidCallback? onChanged;

  @override
  State<MomentsInterestsPage> createState() => _MomentsInterestsPageState();
}

class _MomentsInterestsPageState extends State<MomentsInterestsPage> {
  List<String>? _chosen;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.loadInterests();
    if (mounted) setState(() => _chosen = saved);
  }

  Future<void> _toggle(String themeId) async {
    final current = _chosen;
    if (current == null) return;
    // Kept in the order the tiles are shown.
    final next = [
      for (final i in momentsInterests)
        if ((i.themeId == themeId) != current.contains(i.themeId)) i.themeId,
    ];
    final saved = await widget.store.saveInterests(next);
    if (mounted && saved) setState(() => _chosen = next);
    if (saved) widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chosen = _chosen;
    return MomentsCarerScaffold(
      title: l10n.momentsTheirInterests,
      intro: l10n.momentsWhatEnjoyLine,
      back: true,
      children: [
        if (chosen != null)
          MomentsInterestGrid(
            selected: chosen,
            onToggle: (id) => unawaited(_toggle(id)),
          ),
      ],
    );
  }
}

/// "Language · Display · Privacy": three rows, each with its value.
class MomentsSettingsGroupPage extends StatelessWidget {
  const new({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final highContrast =
        context.watch<HighContrastSetting?>()?.enabled ?? false;
    final language =
        nativeLanguageNames[Localizations.localeOf(context).toLanguageTag()];
    return MomentsCarerScaffold(
      title: l10n.momentsSettingsGroup,
      back: true,
      children: [
        MomentsCarerGroup(
          rows: [
            MomentsCarerRow(
              title: l10n.languageTitle,
              leadingIcon: GmMIcon.globe,
              value: language,
              onTap: () => _open(context, const LanguagePage()),
            ),
            MomentsCarerRow(
              title: l10n.momentsDisplay,
              leadingIcon: GmMIcon.textSize,
              value: highContrast
                  ? l10n.momentsHigherContrast
                  : l10n.momentsStandard,
              onTap: () => _open(context, const MomentsDisplayPage()),
            ),
            MomentsCarerRow(
              title: l10n.momentsPrivacy,
              leadingIcon: GmMIcon.lock,
              onTap: () => _open(context, const LegalInfoPage()),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Display": the contrast choice. Saved with the other comfort choices and
/// applied to every screen at once, exactly as the comfort sheet does.
class MomentsDisplayPage extends StatefulWidget {
  const new({super.key, this.store = const GentlePreferencesStore()});

  final GentlePreferencesStore store;

  @override
  State<MomentsDisplayPage> createState() => _MomentsDisplayPageState();
}

class _MomentsDisplayPageState extends State<MomentsDisplayPage> {
  GentlePreferences? _prefs;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.load();
    if (mounted) setState(() => _prefs = saved);
  }

  Future<void> _choose({required bool highContrast}) async {
    final current = _prefs;
    if (current == null || current.highContrast == highContrast) return;
    // Read before the await, so the app-wide setting updates safely.
    final setting = context.read<HighContrastSetting?>();
    final next = current.copyWith(highContrast: highContrast);
    // Applies to this run even if the choice could not be kept, as in the
    // comfort sheet.
    await widget.store.save(next);
    if (!mounted) return;
    setState(() => _prefs = next);
    setting?.set(enabled: highContrast);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefs = _prefs;
    final highContrast =
        context.watch<HighContrastSetting?>()?.enabled ??
        prefs?.highContrast ??
        false;
    return MomentsCarerScaffold(
      title: l10n.momentsDisplay,
      back: true,
      children: [
        if (prefs != null)
          MomentsCarerGroup(
            label: l10n.momentsContrast,
            rows: [
              MomentsCarerRow(
                title: l10n.momentsStandard,
                selected: !highContrast,
                onTap: () => unawaited(_choose(highContrast: false)),
              ),
              MomentsCarerRow(
                title: l10n.momentsHigherContrast,
                selected: highContrast,
                onTap: () => unawaited(_choose(highContrast: true)),
              ),
            ],
          ),
      ],
    );
  }
}
