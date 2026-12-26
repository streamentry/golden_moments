import 'dart:async';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_view.dart';
import 'package:golden_moments/features/live_scene/live_scene_pilot.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// One picture of a theme to look at together.
class MomentsLookPicture {
  const new({
    required this.image,
    required this.name,
    this.sceneId,
    this.foil = false,
  });

  final AssetImage image;
  final String Function(AppLocalizations) name;

  /// The painted scene it is; null for a picture of one thing.
  final String? sceneId;

  /// The scene has sound and movement.
  final bool foil;
}

/// The pictures of a theme for Look together, at most [most]: those of the
/// style shown first, then of the next ones while there is room. [random]
/// mixes each style, so two visits are not alike.
List<MomentsLookPicture> momentsLookPictures(
  MomentsThemePictures pictures,
  Random random, {
  int most = 12,
}) {
  // The old days: of one region a visit, either one with a mix.
  final region = pictures.theme.oldDaysPictures == null
      ? null
      : pictures.places.after(MomentsOldDaysRegion.values[random.nextInt(2)]);
  return [
    for (final style in pictures.styles)
      ...[
        for (final picture in pictures.pictures(style, region: region))
          MomentsLookPicture(
            image: AssetImage(picture.asset!),
            name: picture.localizedLabel,
          ),
        if (style == MomentsPictureStyle.painted)
          for (final scene in pictures.scenes)
            MomentsLookPicture(
              image: scene.full,
              name: scene.name,
              sceneId: scene.id,
              foil: scene.soundAndMovement,
            ),
      ]..shuffle(random),
  ].take(most).toList();
}

/// Look together of one theme (`GM_REDESIGN`): its pictures one at a time on
/// the screen Today's pictures has too, each with a question to ask. Nothing
/// is matched, timed or counted. Finish on the last one records the day.
class MomentsThemePicturesPage extends StatefulWidget {
  const new({
    required this.pictures,
    super.key,
    this.onDone,
    this.historyStore = const MomentHistoryStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.clock = DateTime.now,
    this.random,
  });

  final MomentsThemePictures pictures;

  /// Opened from the carer area: Done at the end returns there.
  final VoidCallback? onDone;
  final MomentHistoryStore historyStore;
  final ConversationIdeasStore ideasStore;
  final DateTime Function() clock;

  /// Replaceable in tests, so the order is predictable.
  final Random? random;

  @override
  State<MomentsThemePicturesPage> createState() =>
      _MomentsThemePicturesPageState();
}

class _MomentsThemePicturesPageState extends State<MomentsThemePicturesPage> {
  late final List<MomentsLookPicture> _pictures = momentsLookPictures(
    widget.pictures,
    widget.random ?? Random(),
  );
  int _index = 0;
  bool _ended = false;
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  MomentsTheme get _theme => widget.pictures.theme;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIdeas());
  }

  Future<void> _loadIdeas() async {
    final show = await widget.ideasStore.load();
    if (mounted && show != _showIdeas) setState(() => _showIdeas = show);
  }

  void _next() {
    if (_index < _pictures.length - 1) {
      setState(() => _index++);
      return;
    }
    setState(() => _ended = true);
    unawaited(
      widget.historyStore.markDone(
        widget.clock(),
        activity: MomentActivity.lookTogether,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => momentsInPlayerTheme(
    context,
    Builder(
      builder: (context) => MomentsFadeThrough(
        child: KeyedSubtree(
          key: ValueKey(_ended),
          child: _ended ? _end(context) : _picture(context),
        ),
      ),
    ),
  );

  Widget _picture(BuildContext context) {
    final l10n = context.l10n;
    final picture = _pictures[_index];
    final sceneId = picture.sceneId;
    final ideas = sceneId == null ? _theme.pictureIdeas : _theme.ideas;
    return MomentsPictureView(
      picture: picture.image,
      livePicture: sceneId != null && hasLiveScene(sceneId)
          ? LiveScene(
              key: ValueKey(sceneId),
              sceneId: sceneId,
              fallback: picture.image,
            )
          : null,
      framed: sceneId == null,
      foil: picture.foil,
      spoken: picture.name(l10n),
      group: _theme.name(l10n),
      index: _index,
      count: _pictures.length,
      title: picture.name(l10n),
      idea: _showIdeas ? ideas[_index % ideas.length](l10n) : null,
      exit: MomentsExitButton(
        label: l10n.momentsLibraryThemes,
        icon: GmMIcon.themes,
        onTap: () => Navigator.of(context).pop(),
      ),
      onPrevious: () => setState(() => _index--),
      onNext: _next,
    );
  }

  Widget _end(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final last = _pictures.last;
    final phone = !MomentsFormFactor.from(context).isTablet;
    return MomentsSceneLayout(
      scene: last.image,
      foil: last.foil,
      // A picture of one thing is shown whole, as before the end.
      sceneBackground: last.sceneId != null
          ? null
          : phone
          ? theme.colorScheme.surface
          : theme.colorScheme.surfaceContainerLowest,
      pictureArea: last.sceneId != null
          ? null
          : MomentsPhotoArea(
              photo: last.image,
              spoken: last.name(l10n),
              // The ways out are among the buttons below.
              exit: const SizedBox.shrink(),
              framed: true,
            ),
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: MomentsCappedText(
            l10n.momentsLookEnd(_theme.shortName(l10n)),
            style: theme.textTheme.displaySmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
            cap: gmMCapDisplay,
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsLookEndButtons(
          onLookAgain: () => setState(() {
            _index = 0;
            _ended = false;
          }),
          onThemes: () => Navigator.of(context).pop(),
          onDone: widget.onDone,
        ),
      ],
    );
  }
}
