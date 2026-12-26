import 'dart:async';

import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_interests.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_info_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_views.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_language_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/l10n/language_names.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The choices in force, shown as the value of the Support level row
/// ("8 · Face up").
String momentsSupportValue(
  AppLocalizations l10n,
  GentlePreferences prefs, {
  required bool tablet,
}) {
  final pictures = 2 * momentsPairsFor(prefs.pairs, tablet: tablet);
  final start = prefs.keepVisible ? l10n.momentsFaceUp : l10n.momentsFaceDown;
  return '$pictures · $start';
}

/// "Support level": two separate choices, how the pictures start and how many
/// there are. Every number works both ways. Picking a row saves the existing
/// comfort choices at once.
///
/// 24 pictures are offered on an iPad only; saved there and opened on a
/// phone, the largest phone board is ticked and the saved choice is kept
/// until another is picked.
class MomentsSupportLevelPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const GentlePreferencesStore(),
    this.onChanged,
  });

  final GentlePreferencesStore store;

  /// Called after a choice was saved (the split view refreshes its list).
  final VoidCallback? onChanged;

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

  Future<void> _choose(GentlePreferences next) async {
    if (next == _prefs) return;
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
    final tablet = MomentsFormFactor.from(context).isTablet;
    final choices = momentsPairChoices(tablet: tablet);
    return MomentsCarerScaffold(
      title: l10n.momentsSupportLevel,
      intro: l10n.momentsSupportLevelIntro,
      back: true,
      children: [
        if (prefs != null) ...[
          MomentsCarerGroup(
            label: l10n.momentsHowPicturesStart,
            rows: [
              for (final (up, title, help) in [
                (true, l10n.momentsFaceUp, l10n.momentsFaceUpHelp),
                (false, l10n.momentsFaceDown, l10n.momentsFaceDownHelp),
              ])
                MomentsCarerRow(
                  title: title,
                  subtitle: help,
                  selected: prefs.keepVisible == up,
                  onTap: () =>
                      unawaited(_choose(prefs.copyWith(keepVisible: up))),
                ),
            ],
          ),
          MomentsCarerGroup(
            label: l10n.momentsHowManyPictures,
            rows: [
              for (final pairs in choices)
                MomentsCarerRow(
                  title: '${pairs * 2}',
                  subtitle: pairs == choices.last
                      ? l10n.momentsSmallestPictures
                      : null,
                  selected:
                      momentsPairsFor(prefs.pairs, tablet: tablet) == pairs,
                  onTap: () => unawaited(_choose(prefs.copyWith(pairs: pairs))),
                ),
            ],
          ),
        ],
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
              MomentsCarerSwitchRow(
                title: l10n.momentsShowIdeas,
                value: enabled,
                onChanged: (value) => unawaited(_set(enabled: value)),
              ),
            ],
            notes: [MomentsCarerNote(l10n.momentsIdeasIntro)],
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
              onTap: () => _open(context, const MomentsLanguagePage()),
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
              onTap: () => _open(context, const MomentsPrivacyPage()),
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
      backLabel: l10n.momentsSettingsGroup,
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
