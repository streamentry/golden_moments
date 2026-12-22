import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The picture that stands for a theme in the library.
const _covers = {
  'garden-cottage',
  'kitchen-farmhouse',
  'seaside-harbour',
  'music-parlour',
  'animals-woodland',
  'travel-lane',
  'home-sewing',
  'work-carpenter',
};

List<MomentsScene> get _painted => [
  for (final scene in momentsScenes)
    if (scene.ready) scene,
];

/// The carer's choices as the library's pages share them: read once, changed
/// through one place, so every open page shows the same.
class _Choices extends ChangeNotifier {
  new(this._store, this._onShownChanged) {
    unawaited(_load());
  }

  final ScenePreferencesStore _store;

  /// Called when a picture was hidden or shown again.
  final VoidCallback? _onShownChanged;

  /// Null while they are read.
  ScenePreferences? preferences;
  bool readable = true;

  /// The last change was not kept by the device.
  bool notSaved = false;

  /// Whether the choices were cleared, or could not be; null before.
  bool? cleared;
  bool _closed = false;

  bool get ready => preferences != null;
  bool get canChange => ready && readable;

  Future<void> _load() async {
    final saved = await _store.load();
    preferences = saved.preferences;
    readable = saved.readable;
    _notify();
  }

  Future<void> setFavorite(MomentsScene scene, {required bool favorite}) =>
      _change(_store.setFavorite(scene, favorite: favorite));

  Future<void> setHidden(MomentsScene scene, {required bool hide}) async {
    await _change(_store.setHidden(scene, hide: hide));
    if (!_closed) _onShownChanged?.call();
  }

  Future<void> _change(Future<ScenePreferencesChange> change) async {
    final outcome = await change;
    notSaved = outcome == ScenePreferencesChange.unsaved;
    cleared = null;
    await _load();
  }

  Future<void> clear() async {
    cleared = await _store.clear();
    await _load();
    if (cleared! && !_closed) _onShownChanged?.call();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

/// "Picture library" (`GM_REDESIGN`): the painted pictures by theme, the
/// favorites and the hidden ones. Only the carer's own choices are kept;
/// saved choices that cannot be read are left alone until they are cleared.
class MomentsLibraryPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const ScenePreferencesStore(),
    this.onShownChanged,
  });

  final ScenePreferencesStore store;

  /// Which pictures the activities use has changed.
  final VoidCallback? onShownChanged;

  @override
  State<MomentsLibraryPage> createState() => _MomentsLibraryPageState();
}

class _MomentsLibraryPageState extends State<MomentsLibraryPage> {
  late final _Choices _choices = _Choices(widget.store, widget.onShownChanged);
  bool _asking = false;

  @override
  void dispose() {
    _choices.dispose();
    super.dispose();
  }

  Future<void> _clear() async {
    if (_asking) return;
    _asking = true;
    final l10n = context.l10n;
    final sure = await momentsAsk(
      context,
      title: l10n.momentsLibraryClearTitle,
      body: l10n.momentsLibraryClearBody,
      cancel: l10n.commonCancel,
      action: l10n.momentsLibraryClear,
    );
    if (sure) await _choices.clear();
    _asking = false;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _choices,
    builder: (context, _) {
      final l10n = context.l10n;
      final painted = _painted;
      final prefs = _choices.preferences;
      final locked = !_choices.canChange;
      final favorites = painted.where((s) => prefs?.isFavorite(s) ?? false);
      final hidden = painted.where((s) => prefs?.isHidden(s) ?? false);
      String count(int n) =>
          n == 0 ? l10n.momentsNone : l10n.momentsPictureCount(n);
      final unreadable = _choices.ready && !_choices.readable;
      return MomentsCarerScaffold(
        title: l10n.momentsLibrary,
        intro: unreadable
            ? l10n.momentsLibraryIntroShort(painted.length)
            : l10n.momentsLibraryIntro(painted.length),
        back: true,
        children: [
          if (_choices.cleared ?? false)
            _spaced(
              MomentsNotice(
                l10n.momentsLibraryCleared,
                kind: MomentsNoticeKind.done,
              ),
            )
          else if (unreadable) ...[
            _spaced(
              MomentsNotice(
                _choices.cleared == null
                    ? l10n.momentsLibraryUnreadable
                    : l10n.momentsLibraryClearFailed,
                kind: MomentsNoticeKind.problem,
              ),
            ),
            _spaced(
              MomentsCarerButton(
                label: l10n.momentsLibraryClear,
                outlined: true,
                onTap: () => unawaited(_clear()),
              ),
            ),
          ] else
            ?_notSaved(context, _choices),
          MomentsCarerGroup(
            rows: [
              MomentsCarerRow(
                title: l10n.momentsFavorites,
                leadingIcon: GmMIcon.heart,
                value: locked ? null : count(favorites.length),
                disabled: locked,
                onTap: () => _open(context, _FavoritesPage(_choices)),
              ),
              MomentsCarerRow(
                title: l10n.momentsHidden,
                leadingIcon: GmMIcon.eyeOff,
                value: locked ? null : count(hidden.length),
                disabled: locked,
                onTap: () => _open(context, _HiddenPage(_choices)),
              ),
            ],
          ),
          MomentsCarerGroupLabel(l10n.momentsLibraryThemes),
          _CardGrid([
            for (final theme in momentsThemes)
              if (_paintedOf(theme) case final scenes when scenes.isNotEmpty)
                MomentsThemeTile(
                  name: theme.name(l10n),
                  detail: _themeCount(l10n, scenes),
                  image: scenes
                      .firstWhere(
                        (s) => _covers.contains(s.id),
                        orElse: () => scenes.first,
                      )
                      .full,
                  onTap: () => _open(context, _ThemePage(_choices, theme)),
                ),
          ]),
        ],
      );
    },
  );

  String _themeCount(AppLocalizations l10n, List<MomentsScene> scenes) {
    final hidden = scenes
        .where((s) => _choices.preferences?.isHidden(s) ?? false)
        .length;
    return hidden == 0
        ? l10n.momentsPictureCount(scenes.length)
        : l10n.momentsPictureCountHidden(scenes.length, hidden);
  }
}

List<MomentsScene> _paintedOf(MomentsTheme theme) => [
  for (final scene in momentsScenesOf(theme))
    if (scene.ready) scene,
];

void _open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

Widget _spaced(Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: gmMSheetInset),
  child: child,
);

Widget? _notSaved(BuildContext context, _Choices choices) => choices.notSaved
    ? _spaced(
        MomentsNotice(
          context.l10n.momentsLibraryNotSaved,
          kind: MomentsNoticeKind.problem,
        ),
      )
    : null;

/// Two cards to a row, three on a wide page and one at large text. The cards
/// of a row are equally tall.
class _CardGrid extends StatelessWidget {
  const new(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
        gmMCarerStackedScale;
    return LayoutBuilder(
      builder: (context, box) {
        final perRow = large
            ? 1
            : box.maxWidth >= gmMCarerThreeCardWidth
            ? 3
            : 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gmMTileGap,
          children: [
            for (var first = 0; first < cards.length; first += perRow)
              if (perRow == 1)
                cards[first]
              else
                MomentsEqualRow(
                  columns: perRow,
                  spacing: gmMTileGap,
                  children: cards.skip(first).take(perRow).toList(),
                ),
          ],
        );
      },
    );
  }
}

/// The card of [scene], opening its options. [from] names the page Back
/// returns to.
Widget _card(
  BuildContext context,
  _Choices choices,
  MomentsScene scene, {
  required String from,
}) {
  final l10n = context.l10n;
  final name = scene.name(l10n);
  final prefs = choices.preferences;
  final favorite = prefs?.isFavorite(scene) ?? false;
  return MomentsPictureCard(
    key: ValueKey(scene.id),
    name: name,
    image: scene.full,
    favorite: favorite,
    favoriteLabel: l10n.momentsFavoriteLabel(name),
    onFavorite: choices.canChange
        ? () => unawaited(choices.setFavorite(scene, favorite: !favorite))
        : null,
    hiddenLabel: (prefs?.isHidden(scene) ?? false) ? l10n.momentsHidden : null,
    onTap: () => _open(context, _PicturePage(choices, scene, from: from)),
  );
}

/// One theme's pictures.
class _ThemePage extends StatelessWidget {
  const new(this.choices, this.theme);

  final _Choices choices;
  final MomentsTheme theme;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: choices,
    builder: (context, _) {
      final l10n = context.l10n;
      final locked = choices.ready && !choices.readable;
      return MomentsCarerScaffold(
        title: theme.name(l10n),
        intro: locked ? null : l10n.momentsLibraryThemeIntro,
        back: true,
        backLabel: l10n.momentsLibrary,
        children: [
          if (locked)
            _spaced(
              MomentsNotice(
                l10n.momentsLibraryUnreadableTheme,
                kind: MomentsNoticeKind.problem,
              ),
            )
          else
            ?_notSaved(context, choices),
          _CardGrid([
            for (final scene in _paintedOf(theme))
              _card(context, choices, scene, from: theme.name(l10n)),
          ]),
        ],
      );
    },
  );
}

/// The favorites. One taken off keeps its place, with an empty heart, until
/// the page is left, so nothing moves under the finger and it can be undone.
class _FavoritesPage extends StatefulWidget {
  const new(this.choices);

  final _Choices choices;

  @override
  State<_FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<_FavoritesPage> {
  late final List<MomentsScene> _listed = [
    for (final scene in _painted)
      if (widget.choices.preferences?.isFavorite(scene) ?? false) scene,
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.choices,
    builder: (context, _) {
      final l10n = context.l10n;
      return MomentsCarerScaffold(
        title: l10n.momentsFavorites,
        intro: _listed.isEmpty
            ? l10n.momentsLibraryFavoritesEmpty
            : l10n.momentsLibraryFavoritesIntro,
        back: true,
        backLabel: l10n.momentsLibrary,
        children: [
          ?_notSaved(context, widget.choices),
          if (_listed.isNotEmpty)
            _CardGrid([
              for (final scene in _listed)
                _card(
                  context,
                  widget.choices,
                  scene,
                  from: l10n.momentsFavorites,
                ),
            ]),
        ],
      );
    },
  );
}

/// The hidden pictures, each with a way back.
class _HiddenPage extends StatelessWidget {
  const new(this.choices);

  final _Choices choices;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: choices,
    builder: (context, _) {
      final l10n = context.l10n;
      final hidden = [
        for (final scene in _painted)
          if (choices.preferences?.isHidden(scene) ?? false) scene,
      ];
      return MomentsCarerScaffold(
        title: l10n.momentsHidden,
        intro: hidden.isEmpty
            ? l10n.momentsLibraryHiddenEmpty
            : l10n.momentsLibraryHiddenIntro,
        back: true,
        backLabel: l10n.momentsLibrary,
        children: [
          ?_notSaved(context, choices),
          if (hidden.isNotEmpty)
            MomentsCarerCard(
              rows: [
                for (final scene in hidden)
                  MomentsHiddenPictureRow(
                    key: ValueKey(scene.id),
                    name: scene.name(l10n),
                    detail: scene.theme.name(l10n),
                    image: scene.full,
                    actionLabel: l10n.momentsShowAgain,
                    actionSemantics: l10n.momentsShowAgainLabel(
                      scene.name(l10n),
                    ),
                    onAction: () =>
                        unawaited(choices.setHidden(scene, hide: false)),
                  ),
              ],
            ),
        ],
      );
    },
  );
}

/// One picture and its two switches.
class _PicturePage extends StatelessWidget {
  const new(this.choices, this.scene, {required this.from});

  final _Choices choices;
  final MomentsScene scene;
  final String from;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: choices,
    builder: (context, _) {
      final l10n = context.l10n;
      final prefs = choices.preferences ?? const ScenePreferences();
      final hidden = prefs.isHidden(scene);
      final locked = !choices.canChange;
      // The last few always stay in the activities.
      final mustStay = !hidden && !momentsMayHideScene(prefs);
      return MomentsCarerScaffold(
        title: scene.name(l10n),
        intro: scene.theme.name(l10n),
        back: true,
        backLabel: from,
        leading: _LargePicture(scene.full),
        children: [
          if (choices.ready && locked)
            _spaced(
              MomentsNotice(
                l10n.momentsLibraryUnreadableOptions,
                kind: MomentsNoticeKind.problem,
              ),
            )
          else
            ?_notSaved(context, choices),
          MomentsCarerCard(
            rows: [
              MomentsCarerSwitchRow(
                title: l10n.momentsFavorite,
                subtitle: hidden
                    ? l10n.momentsFavoriteLocked
                    : l10n.momentsFavoriteHelp,
                value: prefs.isFavorite(scene),
                onChanged: locked || hidden
                    ? null
                    : (on) =>
                          unawaited(choices.setFavorite(scene, favorite: on)),
              ),
              MomentsCarerSwitchRow(
                title: l10n.momentsShowInActivities,
                subtitle: hidden
                    ? l10n.momentsShowInActivitiesOff
                    : mustStay
                    ? l10n.momentsShowInActivitiesMinimum(momentsMinShownScenes)
                    : l10n.momentsShowInActivitiesHelp,
                value: !hidden,
                onChanged: locked || mustStay
                    ? null
                    : (on) => unawaited(choices.setHidden(scene, hide: !on)),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _LargePicture extends StatelessWidget {
  const new(this.image);

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < gmMCarerShortScreen;
    return LayoutBuilder(
      builder: (context, box) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(gmMRadiusTile),
          child: SizedBox(
            height: short
                ? gmMCarerPictureHeightShort
                : box.maxWidth >= gmMCarerThreeCardWidth
                ? gmMCarerPictureHeightWide
                : gmMCarerPictureHeight,
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              child: Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
