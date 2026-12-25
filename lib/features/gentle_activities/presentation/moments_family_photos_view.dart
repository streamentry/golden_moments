import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_annotations.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Looking at the family photos together (`GM_REDESIGN`): one whole photo at
/// a time, its caption if the carer wrote one, and a question to ask out
/// loud. A photo can be hidden from Look closer, and that can be taken back.
/// Nobody has to name or remember anyone; Finish on the last photo records
/// the day in History.
class MomentsFamilyPhotosView extends StatefulWidget {
  const new({
    super.key,
    this.directory = appFamilyPhotoDirectory,
    this.onDone,
    this.onChooseScene,
    this.historyStore = const MomentHistoryStore(),
    this.ideasStore = const ConversationIdeasStore(),
    this.scenePreferences = const ScenePreferencesStore(),
    this.clock = DateTime.now,
  });

  final Future<Directory> Function() directory;

  /// Opened from the carer area: the end's main button is "Done", which
  /// returns to the page it was opened from.
  final VoidCallback? onDone;

  /// Goes to the painted scenes; null when they are the page below.
  final VoidCallback? onChooseScene;
  final MomentHistoryStore historyStore;
  final ConversationIdeasStore ideasStore;
  final ScenePreferencesStore scenePreferences;
  final DateTime Function() clock;

  @override
  State<MomentsFamilyPhotosView> createState() =>
      _MomentsFamilyPhotosViewState();
}

class _MomentsFamilyPhotosViewState extends State<MomentsFamilyPhotosView> {
  /// Null until read.
  List<FamilyPhoto>? _photos;
  bool _failed = false;

  /// The painting beside the words when no photo is shown.
  MomentsScene? _painting;
  int _index = 0;
  bool _showIdeas = ConversationIdeasStore.lastKnown;

  /// Null until the person opens or folds the idea: then it is folded where
  /// it would take the photo's room.
  bool? _ideaOpen;

  /// The photo just hidden, and where it was.
  (FamilyPhoto, int)? _hidden;
  bool _hideFailed = false;
  bool _busy = false;

  /// Null until Finish; then whether the day was recorded.
  bool? _saved;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final ideas = await widget.ideasStore.load();
    final scenes = (await widget.scenePreferences.load()).preferences;
    final painted = momentsScenes.where((s) => s.ready && !scenes.isHidden(s));
    List<FamilyPhoto>? photos;
    try {
      photos = await shownFamilyPhotos(await widget.directory());
    } on Object {
      photos = null;
    }
    if (!mounted) return;
    if (photos != null && photos.isNotEmpty) {
      await precacheImage(
        FileImage(photos.first.file),
        context,
        onError: (_, _) {
          // The photo's place then shows a quiet mark.
        },
      );
    }
    if (!mounted) return;
    setState(() {
      _showIdeas = ideas;
      _painting = painted.firstWhere(
        (scene) => scene.id == 'seaside-harbour',
        orElse: () => painted.first,
      );
      _failed = photos == null;
      _photos = photos ?? const [];
    });
  }

  void _show(int index) => setState(() {
    _index = index;
    _hidden = null;
    _hideFailed = false;
  });

  Future<void> _next() async {
    if (_index < _photos!.length - 1) return _show(_index + 1);
    if (_busy) return;
    _busy = true;
    final saved = await widget.historyStore.markDone(
      widget.clock(),
      activity: MomentActivity.familyPhotos,
    );
    _busy = false;
    if (mounted) setState(() => _saved = saved);
  }

  Future<bool> _setHidden(FamilyPhoto photo, {required bool hidden}) async {
    try {
      await PhotoAnnotationStore(await widget.directory())
          .change(photo.id, (note) => note.copyWith(hidden: hidden));
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _hide() async {
    if (_busy) return;
    _busy = true;
    final photo = _photos![_index];
    final done = await _setHidden(photo, hidden: true);
    _busy = false;
    if (!mounted) return;
    setState(() {
      _hideFailed = !done;
      _hidden = done ? (photo, _index) : null;
      if (!done) return;
      _photos = [..._photos!]..removeAt(_index);
      _index = math.min(_index, math.max(0, _photos!.length - 1));
    });
  }

  Future<void> _undo() async {
    final (photo, index) = _hidden!;
    if (_busy) return;
    _busy = true;
    final done = await _setHidden(photo, hidden: false);
    _busy = false;
    // Not saved: the photo stays hidden and Undo stays there to try again.
    if (!mounted || !done) return;
    setState(() {
      _photos = [..._photos!]..insert(index, photo);
      _index = index;
      _hidden = null;
    });
  }

  void _chooseScene() {
    final choose = widget.onChooseScene;
    choose == null ? Navigator.of(context).pop() : choose();
  }

  void _home() => Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    final photos = _photos;
    final step = photos == null
        ? 0
        : _saved != null
        ? 1
        : photos.isEmpty
        ? 2
        : 3;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: Builder(
        builder: (context) => MomentsFadeThrough(
          child: KeyedSubtree(
            key: ValueKey(step),
            child: switch (step) {
              0 => const Scaffold(body: SizedBox.shrink()),
              1 => _end(context),
              2 => _none(context),
              _ => _photo(context, photos!),
            },
          ),
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, List<FamilyPhoto> photos) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final photo = photos[_index];
    final ideas = [
      l10n.momentsIdeaLike,
      l10n.momentsIdeaCatchesEye,
      l10n.momentsIdeaTalkOrMove,
    ];
    final last = _index == photos.length - 1;
    final open =
        _ideaOpen ??
        !(MediaQuery.sizeOf(context).height < gmMCarerShortScreen ||
            MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
                gmMCarerStackedScale);
    final message = _message(context);
    final image = FileImage(photo.file);
    Future<void> closer() async {
      final hide = await Navigator.of(context).push(
        MomentsPlayerRoute<bool>(
          builder: (_) =>
              MomentsPhotoCloser(photo: image, spoken: photo.spoken(l10n)),
        ),
      );
      if ((hide ?? false) && mounted) await _hide();
    }

    // Opened straight from a carer page, or from the list of pictures.
    final fromCarer = widget.onChooseScene != null;
    return MomentsSceneLayout(
      scene: image,
      sceneBackground: theme.colorScheme.surfaceContainerLowest,
      holdButtons: true,
      pictureArea: MomentsPhotoArea(
        photo: image,
        spoken: photo.spoken(l10n),
        exit: MomentsExitButton(
          label: fromCarer ? l10n.momentsCarerArea : l10n.momentsAllPictures,
          icon: fromCarer ? GmMIcon.carer : GmMIcon.themes,
          onTap: () => Navigator.of(context).pop(),
        ),
        closerLabel: l10n.momentsLookCloser,
        onCloser: () => unawaited(closer()),
      ),
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [
              MomentsCappedText(
                l10n.momentsLookCount(
                  l10n.momentsFamilyPhotos,
                  _index + 1,
                  photos.length,
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                cap: gmMCapSmall,
              ),
              if (photo.note.caption.isNotEmpty)
                MomentsCappedText(
                  photo.note.caption,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  cap: gmMCapTitle,
                ),
            ],
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        if (message != null) ...[
          message,
          const SizedBox(height: gmMSheetInset),
        ] else if (_showIdeas) ...[
          MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: open ? ideas[_index % ideas.length] : null,
            action: MomentsOutlineButton(
              compact: true,
              label: open ? l10n.momentsHide : l10n.momentsShow,
              alternative: open ? l10n.momentsShow : l10n.momentsHide,
              onTap: () => setState(() => _ideaOpen = !open),
            ),
          ),
          const SizedBox(height: gmMSheetInset),
        ],
        MomentsStepButtons(
          previousLabel: l10n.togetherPrevious,
          nextLabel: last ? l10n.momentsFinish : l10n.togetherNext,
          otherNextLabel: last ? l10n.togetherNext : l10n.momentsFinish,
          nextIcon: last ? GmMIcon.check : GmMIcon.arrowRight,
          onPrevious: _index == 0 ? null : () => _show(_index - 1),
          onNext: () => unawaited(_next()),
        ),
      ],
    );
  }

  /// What came of Hide this picture.
  Widget? _message(BuildContext context) {
    final l10n = context.l10n;
    if (_hideFailed) {
      return MomentsPhotoMessage(l10n.togetherHideFailed, problem: true);
    }
    if (_hidden == null) return null;
    return MomentsPhotoMessage(
      l10n.momentsPhotoHiddenNote,
      action: MomentsOutlineButton(
        compact: true,
        label: l10n.momentsUndo,
        onTap: () => unawaited(_undo()),
      ),
    );
  }

  Widget _title(BuildContext context, String text) => Semantics(
    header: true,
    child: MomentsCappedText(
      text,
      style: Theme.of(context).textTheme.displaySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
      cap: gmMCapDisplay,
    ),
  );

  Widget _line(BuildContext context, String text) => MomentsCappedText(
    text,
    style: Theme.of(context).textTheme.bodyLarge
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    cap: gmMCapBody,
  );

  Widget _end(BuildContext context) {
    final l10n = context.l10n;
    final done = widget.onDone;
    final saved = _saved!;
    final line = _line(
      context,
      saved ? l10n.momentsDailySaved : l10n.momentsDailyNotSaved,
    );
    return MomentsSceneLayout(
      scene: _painting!.corner1,
      children: [
        _title(context, l10n.momentsPhotosEnd),
        SizedBox(height: saved ? gmMStack : gmMSheetInset),
        Semantics(
          liveRegion: true,
          child: saved ? line : MomentsPlayerNotice(child: line),
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(
          label: done == null
              ? l10n.momentsChooseAnotherScene
              : l10n.commonDone,
          icon: done == null ? GmMIcon.themes : GmMIcon.check,
          onTap: done ?? _chooseScene,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          if (done == null)
            _homeButton(l10n)
          else
            MomentsRowButton(
              label: l10n.momentsChooseAnotherScene,
              icon: GmMIcon.themes,
              onTap: _chooseScene,
            ),
        ]),
      ],
    );
  }

  /// No photo to show: all are hidden or gone, or they cannot be opened.
  Widget _none(BuildContext context) {
    final l10n = context.l10n;
    final message = _message(context);
    return MomentsSceneLayout(
      scene: _painting!.corner1,
      children: [
        _title(context, l10n.togetherEmptyTitle),
        const SizedBox(height: gmMStack),
        _line(context, l10n.togetherEmptyBody),
        const SizedBox(height: gmMSheetInset),
        if (_failed || message != null) ...[
          message ??
              MomentsPhotoMessage(
                l10n.photosErrorCannotOpen,
                problem: true,
                action: MomentsOutlineButton(
                  compact: true,
                  label: l10n.commonTryAgain,
                  onTap: () => unawaited(_load()),
                ),
              ),
          const SizedBox(height: gmMSheetInset),
        ],
        MomentsPrimaryButton(
          label: l10n.togetherUseIncluded,
          icon: GmMIcon.themes,
          onTap: _chooseScene,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          if (widget.onDone case final done?)
            MomentsRowButton(
              label: l10n.commonDone,
              icon: GmMIcon.check,
              onTap: done,
            )
          else
            _homeButton(l10n),
        ]),
      ],
    );
  }

  MomentsRowButton _homeButton(AppLocalizations l10n) => MomentsRowButton(
    label: l10n.momentsHome,
    icon: GmMIcon.home,
    onTap: _home,
  );
}

/// One family photo or painted picture on the whole screen, without the status
/// bar. It opens whole; Make bigger, a touch (around that spot) or two fingers
/// enlarge it and a finger then moves it, never past the photo's edges. Close
/// returns to the photo as it was; Hide this picture returns `true`.
class MomentsPhotoCloser extends StatefulWidget {
  const new({
    required this.photo,
    required this.spoken,
    super.key,
    this.canHide = true,
  });

  final ImageProvider photo;
  final String spoken;

  /// Offers Hide this picture (family photos).
  final bool canHide;

  @override
  State<MomentsPhotoCloser> createState() => _MomentsPhotoCloserState();
}

class _MomentsPhotoCloserState extends State<MomentsPhotoCloser>
    with SingleTickerProviderStateMixin {
  late final TransformationController _view = TransformationController()
    ..addListener(_keepInside);
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: gmMDurationTransition),
  )..addListener(_follow);
  Matrix4Tween? _path;

  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    _size = Size(info.image.width.toDouble(), info.image.height.toDouble());
    info.dispose();
  }, onError: (_, _) {});

  /// The photo's own size, once it is known.
  Size? _size;
  Size _screen = Size.zero;

  /// The room above as the screen opened: hiding the status bar must not
  /// move Close from where Back was.
  double? _top;

  /// Where the last touch was.
  Offset _touch = Offset.zero;

  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.bottom],
      ),
    );
  }

  void _showStatusBar() =>
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream?.removeListener(_listener);
    _stream = widget.photo.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _showStatusBar();
    _stream?.removeListener(_listener);
    _motion.dispose();
    _view.dispose();
    super.dispose();
  }

  void _follow() {
    final path = _path;
    if (path != null) {
      _view.value = path.transform(gmMCurve.transform(_motion.value));
    }
  }

  bool _isBig(Matrix4 view) => view.getMaxScaleOnAxis() > 1.01;

  /// [view] moved so that the photo covers the screen where it is larger and
  /// stands in the middle where it is not.
  Matrix4 _inside(Matrix4 view) {
    final size = _size;
    if (size == null || size.isEmpty || _screen.isEmpty) return view;
    final scale = view.getMaxScaleOnAxis();
    final whole = applyBoxFit(BoxFit.contain, size, _screen).destination;
    double place(double moved, double room, double photo) {
      final start = (room - photo) / 2 * scale;
      final long = photo * scale;
      final edge = long <= room
          ? (room - long) / 2
          : (moved + start).clamp(room - long, 0.0);
      return edge - start;
    }

    final at = view.getTranslation();
    return view.clone()..setTranslationRaw(
      place(at.x, _screen.width, whole.width),
      place(at.y, _screen.height, whole.height),
      0,
    );
  }

  void _keepInside() {
    final view = _view.value;
    final inside = _inside(view);
    final off = view.getTranslation() - inside.getTranslation();
    if (off.length > gmMStrokeHairline / 2) _view.value = inside;
  }

  /// Larger around [spot], the middle of the screen when null, or whole again.
  void _toggle([Offset? spot]) {
    var target = Matrix4.identity();
    if (!_isBig(_view.value)) {
      final scale = _biggerScale(_screen);
      final around = spot ?? _screen.center(Offset.zero);
      target
        ..translateByDouble(
          around.dx * (1 - scale),
          around.dy * (1 - scale),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, scale, 1);
      target = _inside(target);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _view.value = target;
      return;
    }
    _path = Matrix4Tween(begin: _view.value, end: target);
    _motion.forward(from: 0);
  }

  /// Large enough to fill the screen, and always clearly larger.
  double _biggerScale(Size screen) {
    final size = _size;
    if (size == null || size.isEmpty) return gmMPhotoBigger;
    final wide = screen.width / size.width;
    final high = screen.height / size.height;
    return math.max(
      gmMPhotoBigger,
      math.max(wide, high) / math.min(wide, high),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    final screen = _screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final top = _top ??= safe.top;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: Builder(
        builder: (context) => MomentsStatusBar(
          overPicture: true,
          child: Scaffold(
            backgroundColor: Theme.of(context)
                .colorScheme
                .surfaceContainerLowest,
            body: Stack(
              fit: StackFit.expand,
              children: [
                InteractiveViewer(
                  transformationController: _view,
                  minScale: 1,
                  maxScale: _biggerScale(screen) * gmMPhotoBigger,
                  onInteractionStart: (_) => _motion.stop(),
                  child: Semantics(
                    image: true,
                    label: widget.spoken,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTapUp: (touch) => _touch = touch.globalPosition,
                      onTap: () => _toggle(_touch),
                      child: MomentsWholePhoto(widget.photo),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: math.max(top, safe.top) + gmMBoxInset,
                  start: gmMBoxInset,
                  end: gmMBoxInset,
                  child: Row(
                    spacing: gmMBoxInset,
                    children: [
                      MomentsRoundIconButton(
                        icon: GmMIcon.close,
                        label: l10n.commonClose,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      if (widget.canHide)
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: MomentsSecondaryButton(
                              icon: GmMIcon.eyeOff,
                              label: l10n.togetherHidePicture,
                              // The photo's screen hides it and offers Undo.
                              onTap: () => Navigator.of(context).pop(true),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: gmMBoxInset,
                  right: gmMBoxInset,
                  bottom: math.max(
                    safe.bottom + gmMBoxInset,
                    momentsBottomInset(context),
                  ),
                  child: Center(
                    child: ValueListenableBuilder(
                      valueListenable: _view,
                      builder: (context, view, _) => MomentsOutlineButton(
                        compact: true,
                        label: _isBig(view)
                            ? l10n.momentsMakeSmaller
                            : l10n.momentsMakeBigger,
                        alternative: _isBig(view)
                            ? l10n.momentsMakeBigger
                            : l10n.momentsMakeSmaller,
                        onTap: _toggle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
