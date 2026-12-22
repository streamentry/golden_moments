import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/language/presentation/language_page.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/l10n/language_names.dart';
import 'package:golden_moments/l10n/language_search.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// "Language" (`GM_REDESIGN`): the device's language and the one in use
/// first, then every language in its own words, with what it is called in the
/// language of the app under it. Either name finds it. A tap changes the app
/// at once and keeps the choice.
class MomentsLanguagePage extends StatefulWidget {
  const new({super.key, this.native = const GmNative()});

  final GmNative native;

  @override
  State<MomentsLanguagePage> createState() => _MomentsLanguagePageState();
}

class _MomentsLanguagePageState extends State<MomentsLanguagePage> {
  final _search = TextEditingController();

  /// In the order of their own names, those in Latin letters first.
  late final List<Locale> _all =
      LanguagePage.pickable(AppLocalizations.supportedLocales)..sort(
        (a, b) =>
            plainLanguageText(_own(a)).compareTo(plainLanguageText(_own(b))),
      );

  /// The language [_names] are in.
  Locale? _namesIn;
  Map<String, String> _names = const {};

  static String _own(Locale locale) =>
      nativeLanguageNames[locale.toLanguageTag()] ?? locale.toLanguageTag();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inUse = Localizations.localeOf(context);
    if (inUse == _namesIn) return;
    _namesIn = inUse;
    _names = const {};
    unawaited(_loadNames(inUse));
  }

  Future<void> _loadNames(Locale inUse) async {
    final names = await widget.native.languageNames([
      for (final locale in _all) locale.toLanguageTag(),
    ], inLanguage: inUse.toLanguageTag());
    // The app may be in another language by now.
    if (mounted && inUse == _namesIn) setState(() => _names = names);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// What [locale] is called in the language of the app, in English where
  /// the system has no name for it.
  String _called(Locale locale) {
    final tag = locale.toLanguageTag();
    return _names[tag] ?? englishLanguageNames[tag] ?? tag;
  }

  /// Nothing under a name that would only repeat it.
  String? _under(Locale locale) {
    final called = _called(locale);
    return plainLanguageText(called) == plainLanguageText(_own(locale))
        ? null
        : called;
  }

  Widget _row(AppLanguage language, Locale locale) => MomentsCarerRow(
    key: ValueKey('language-${locale.toLanguageTag()}'),
    title: _own(locale),
    subtitle: _under(locale),
    selected: language.locale == locale,
    onTap: () => unawaited(language.choose(locale)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.watch<AppLanguage>();
    return MomentsCarerScaffold(
      title: l10n.languageTitle,
      intro: l10n.languageIntro,
      back: true,
      backLabel: l10n.momentsSettingsGroup,
      children: [
        MomentsSearchField(
          hint: l10n.momentsLanguageSearch,
          clearLabel: l10n.momentsLanguageClearSearch,
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: gmMSheetInset),
        if (plainLanguageText(_search.text).isEmpty)
          ..._everything(l10n, language)
        else
          _found(l10n, language),
      ],
    );
  }

  List<Widget> _everything(AppLocalizations l10n, AppLanguage language) {
    final chosen = language.locale;
    final device = resolveAppLocale(
      View.of(context).platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    );
    return [
      MomentsCarerGroup(
        rows: [
          MomentsCarerRow(
            key: const ValueKey('language-device'),
            title: l10n.languageDevice,
            subtitle: _own(device),
            selected: chosen == null,
            onTap: () => unawaited(language.choose(null)),
          ),
          if (chosen != null)
            MomentsCarerRow(
              key: const ValueKey('language-chosen'),
              title: _own(chosen),
              subtitle: _under(chosen),
              selected: true,
              onTap: () => unawaited(language.choose(chosen)),
            ),
        ],
      ),
      MomentsCarerGroup(
        label: l10n.momentsLanguageAll,
        rows: [for (final locale in _all) _row(language, locale)],
      ),
    ];
  }

  Widget _found(AppLocalizations l10n, AppLanguage language) {
    final found = [
      for (final locale in _all)
        if (languageMatches(_search.text, [_own(locale), _called(locale)]))
          locale,
    ];
    // The heading alone is announced as the search changes, not every row.
    if (found.isEmpty) {
      return Semantics(
        container: true,
        liveRegion: true,
        child: MomentsNotice(
          l10n.momentsLanguageNoneBody,
          title: l10n.momentsLanguageNone,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          child: MomentsCarerGroupLabel(
            l10n.momentsLanguageFound(found.length),
          ),
        ),
        MomentsCarerGroup(
          rows: [for (final locale in found) _row(language, locale)],
        ),
      ],
    );
  }
}
