import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_annotations.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_importer.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Why the photos cannot be shown, or what did not work.
enum _Problem {
  newerVersion,
  unreadable,
  cannotOpen,
  cannotCheck,
  cannotRefresh,
  cannotAdd,
  cannotRemove,
}

/// What just finished well.
enum _Done { removedOne, removedAll }

/// The changes to one photo's details that are not saved yet: only what was
/// touched, so saving never resets the rest.
class _Edit {
  const new({this.caption, this.description, this.favorite, this.hidden});

  final String? caption;
  final String? description;
  final bool? favorite;
  final bool? hidden;

  _Edit and(_Edit later) => _Edit(
    caption: later.caption ?? caption,
    description: later.description ?? description,
    favorite: later.favorite ?? favorite,
    hidden: later.hidden ?? hidden,
  );

  PhotoAnnotation on(PhotoAnnotation note) => note.copyWith(
    caption: caption,
    description: description,
    favorite: favorite,
    hidden: hidden,
  );
}

/// The family photos as the page and its photos' pages share them.
class _Album extends ChangeNotifier {
  new(this._directory, this._importer, this._onChanged) {
    unawaited(load(recover: true));
  }

  final Future<Directory> Function() _directory;
  final PhotoImporter _importer;

  /// Called when photos were added or removed.
  final VoidCallback? _onChanged;

  FamilyPhotoStore? _store;
  PhotoAnnotationStore? _details;

  /// Null until the collection could be opened.
  List<String>? _ids;
  Map<String, PhotoAnnotation> _notes = const {};
  final Map<String, _Edit> _edits = {};
  bool _saving = false;
  bool _closed = false;

  /// Reading, adding or removing: nothing else is started meanwhile.
  bool busy = true;

  /// How much of the chosen photos is copied, from 0 to 1; null while none
  /// are being added.
  double? adding;
  _Problem? problem;

  /// The list is damaged in a way the carer may choose to set aside.
  bool canRecover = false;
  _Done? done;

  /// Some details could not be saved; they are kept and tried again.
  bool unsaved = false;

  /// Photos the system hands back after it closed the app during a choice.
  List<XFile> recovered = const [];

  List<FamilyPhoto>? get photos {
    final store = _store;
    final ids = _ids;
    if (store == null || ids == null) return null;
    return [
      for (final (index, id) in ids.indexed)
        FamilyPhoto(
          id: id,
          file: store.fileFor(id),
          number: index + 1,
          note: _note(id),
        ),
    ];
  }

  PhotoAnnotation _note(String id) {
    final saved = _notes[id] ?? const PhotoAnnotation();
    return _edits[id]?.on(saved) ?? saved;
  }

  Future<void> load({bool recover = false}) async {
    busy = true;
    problem = null;
    canRecover = false;
    _notify();
    try {
      final directory = await _directory();
      final store = FamilyPhotoStore(directory);
      final details = PhotoAnnotationStore(directory);
      final ids = await store.load();
      // Details are dropped only for photos the collection no longer lists.
      _notes = await details.keepOnly((await store.listed()).toSet());
      _store = store;
      _details = details;
      _ids = ids;
      if (recover) recovered = await _lost();
    } on UnreadablePhotoList catch (error) {
      _ids = null;
      problem = error.fromNewerVersion
          ? _Problem.newerVersion
          : _Problem.unreadable;
      canRecover = error.canSetAside;
    } on Object {
      _ids = null;
      problem = _Problem.cannotOpen;
    }
    busy = false;
    _notify();
  }

  /// Photos lost by the system are a help, never a reason not to open.
  Future<List<XFile>> _lost() async {
    try {
      return await _importer.recover();
    } on Object {
      return const [];
    }
  }

  /// Sets the unreadable list aside and shows every copy that is intact.
  Future<void> recoverList() async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await FamilyPhotoStore(await _directory()).setAsideDamagedList();
    } on Object {
      busy = false;
      problem = _Problem.cannotCheck;
      canRecover = false;
      _notify();
      return;
    }
    await load();
    _changed();
  }

  int get _room => FamilyPhotoStore.maxPhotos - (_ids?.length ?? 0);

  Future<void> choose() async {
    if (busy) return;
    busy = true;
    _notify();
    await _add(() => _importer.choose(_room));
  }

  Future<void> addRecovered() async {
    if (busy) return;
    busy = true;
    final files = recovered;
    recovered = const [];
    await _add(() async => files);
  }

  void leaveRecovered() {
    recovered = const [];
    _notify();
  }

  Future<void> _add(Future<List<XFile>> Function() choose) async {
    try {
      final files = await choose();
      problem = null;
      if (files.isNotEmpty) {
        done = null;
        adding = 0;
        _notify();
        if (files.length > _room) {
          throw const FormatException('Choose fewer photos.');
        }
        final images = <Uint8List>[];
        for (final file in files) {
          images.add(await _importer.normalize(file));
          adding = images.length / (files.length + 1);
          _notify();
        }
        _ids = await _store!.add(images);
        _changed();
      }
    } on Object {
      problem = _Problem.cannotAdd;
    }
    adding = null;
    busy = false;
    _notify();
  }

  /// Removes one copy, or all of them.
  Future<void> remove([String? id]) async {
    if (busy) return;
    busy = true;
    problem = null;
    done = null;
    _notify();
    final store = _store!;
    try {
      if (id == null) {
        await store.clear();
        _edits.clear();
      } else {
        await store.remove(id);
        _edits.remove(id);
      }
      done = id == null ? _Done.removedAll : _Done.removedOne;
    } on Object {
      problem = _Problem.cannotRemove;
    }
    try {
      _ids = await store.load();
      _notes = await _details!.keepOnly((await store.listed()).toSet());
      if (_edits.isEmpty) unsaved = false;
    } on Object {
      _ids = null;
      done = null;
      problem = _Problem.cannotRefresh;
    }
    busy = false;
    _notify();
    _changed();
  }

  /// Shows [edit] at once and saves it. Edits made while one is being saved
  /// are saved after it, the latest only.
  void edit(String id, _Edit edit) {
    _edits[id] = _edits[id]?.and(edit) ?? edit;
    done = null;
    _notify();
    unawaited(saveEdits());
  }

  Future<void> saveEdits() async {
    if (_saving) return;
    _saving = true;
    var failed = false;
    while (_edits.isNotEmpty && !failed) {
      final MapEntry(key: id, value: edit) = _edits.entries.first;
      try {
        _notes = await _details!.change(id, edit.on);
        if (identical(_edits[id], edit)) _edits.remove(id);
      } on Object {
        failed = true;
      }
    }
    _saving = false;
    unsaved = failed;
    _notify();
  }

  void _changed() {
    if (!_closed) _onChanged?.call();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  /// Typed words still being saved are saved to the end.
  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

/// "Your family photos" (`GM_REDESIGN`): choose photos, mark favorites and
/// open each one's options. Only photos chosen here are copied, and only the
/// app's own copies are ever changed or removed.
class MomentsPhotosPage extends StatefulWidget {
  const new({
    super.key,
    this.directory = appFamilyPhotoDirectory,
    this.importer,
    this.onChanged,
    this.backLabel,
  });

  /// The page Back returns to; the carer area when null.
  final String? backLabel;

  final Future<Directory> Function() directory;

  /// Replaced in tests, which have no photo picker.
  final PhotoImporter? importer;

  /// How many photos there are has changed.
  final VoidCallback? onChanged;

  @override
  State<MomentsPhotosPage> createState() => _MomentsPhotosPageState();
}

class _MomentsPhotosPageState extends State<MomentsPhotosPage> {
  late final _Album _album = _Album(
    widget.directory,
    widget.importer ?? PhotoImporter(),
    () => widget.onChanged?.call(),
  );
  bool _asking = false;

  @override
  void dispose() {
    _album.dispose();
    super.dispose();
  }

  Future<void> _ask(Future<bool> question, VoidCallback act) async {
    if (_asking) return;
    _asking = true;
    final sure = await question;
    _asking = false;
    if (sure && mounted) act();
  }

  void _removeAll() {
    final l10n = context.l10n;
    unawaited(
      _ask(
        momentsAsk(
          context,
          title: l10n.photosRemoveAllTitle,
          body: l10n.photosRemoveMessage,
          cancel: l10n.commonCancel,
          action: l10n.photosRemoveAllConfirm,
        ),
        () => unawaited(_album.remove()),
      ),
    );
  }

  void _recover() {
    final l10n = context.l10n;
    unawaited(
      _ask(
        momentsAsk(
          context,
          title: l10n.photosRecoverTitle,
          body: l10n.photosRecoverMessage,
          cancel: l10n.photosNotNow,
          action: l10n.photosRecoverConfirm,
          removes: false,
        ),
        () => unawaited(_album.recoverList()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _album,
    builder: (context, _) {
      final l10n = context.l10n;
      final photos = _album.photos;
      final some = photos != null && photos.isNotEmpty;
      final adding = _album.adding;
      final newer = _album.problem == _Problem.newerVersion;
      return MomentsCarerScaffold(
        title: l10n.commonYourFamilyPhotos,
        intro: some ? l10n.momentsPhotosIntro : l10n.photosIntro,
        back: true,
        backLabel: widget.backLabel,
        children: [
          if (photos != null) ..._choose(l10n, photos),
          if (adding != null)
            _spaced(
              Semantics(
                liveRegion: true,
                child: MomentsNotice(
                  l10n.momentsPhotosAddingBody,
                  title: l10n.momentsPhotosAddingTitle,
                  actions: [MomentsProgressBar(value: adding)],
                ),
              ),
            )
          else if (photos != null && _album.recovered.isNotEmpty)
            _spaced(
              MomentsNotice(
                l10n.photosRecoveredMessage,
                title: l10n.photosRecoveredTitle,
                actions: [
                  MomentsCarerButton(
                    label: l10n.photosRecoveredConfirm,
                    icon: GmMIcon.plus,
                    onTap: () => unawaited(_album.addRecovered()),
                  ),
                  MomentsCarerButton(
                    label: l10n.photosNotNow,
                    outlined: true,
                    onTap: _album.leaveRecovered,
                  ),
                ],
              ),
            )
          else
            ?_news(l10n),
          if (_album.unsaved) _spaced(_unsavedNotice(l10n, _album)),
          if (some)
            _spaced(
              MomentsCardGrid([
                for (final photo in photos) _card(context, photo),
              ]),
            ),
          // Nothing is said about adding photos the app cannot add to.
          if (!newer) MomentsNotice(l10n.photosPrivacyNote),
          if (some && adding == null && _album.recovered.isEmpty) ...[
            const SizedBox(height: gmMSheetInset),
            MomentsCarerButton(
              label: l10n.photosRemoveAll,
              danger: true,
              onTap: _removeAll,
            ),
          ],
        ],
      );
    },
  );

  /// The button and how many photos there are; no button when the
  /// collection is full or the page asks something first.
  List<Widget> _choose(AppLocalizations l10n, List<FamilyPhoto> photos) {
    final adding = _album.adding != null;
    final full = photos.length >= FamilyPhotoStore.maxPhotos;
    final asks = _album.recovered.isNotEmpty;
    return [
      if (!full && !asks) ...[
        MomentsCarerButton(
          label: adding ? l10n.momentsPhotosAdding : l10n.photosChoosePhotos,
          icon: GmMIcon.photo,
          onTap: adding ? null : () => unawaited(_album.choose()),
        ),
        SizedBox(height: photos.isEmpty ? gmMSheetInset : gmMStackTight),
      ],
      if (photos.isNotEmpty)
        _spaced(
          MomentsCarerNote(
            l10n.photosCount(photos.length, FamilyPhotoStore.maxPhotos),
          ),
        ),
      if (full) _spaced(MomentsNotice(l10n.momentsPhotosFull)),
    ];
  }

  Widget? _news(AppLocalizations l10n) {
    final problem = _album.problem;
    if (problem == null) {
      return switch (_album.done) {
        null => null,
        _Done.removedOne => _spaced(
          MomentsNotice(
            l10n.momentsPhotosRemovedOne,
            kind: MomentsNoticeKind.done,
          ),
        ),
        _Done.removedAll => _spaced(
          MomentsNotice(
            l10n.momentsPhotosRemovedAll,
            kind: MomentsNoticeKind.done,
          ),
        ),
      };
    }
    // Reading again is what helps when the photos do not show at all.
    final again = switch (problem) {
      _Problem.unreadable ||
      _Problem.cannotOpen ||
      _Problem.cannotCheck ||
      _Problem.cannotRefresh => true,
      _ => false,
    };
    return _spaced(
      MomentsNotice(
        switch (problem) {
          _Problem.newerVersion => l10n.photosErrorNewerVersion,
          _Problem.unreadable => l10n.photosErrorUnreadable,
          _Problem.cannotOpen => l10n.photosErrorCannotOpen,
          _Problem.cannotCheck => l10n.photosErrorCannotCheck,
          _Problem.cannotRefresh => l10n.photosErrorCannotRefresh,
          _Problem.cannotAdd => l10n.photosErrorCannotAdd,
          _Problem.cannotRemove => l10n.photosErrorCannotRemove,
        },
        kind: MomentsNoticeKind.problem,
        actions: [
          if (again)
            MomentsCarerButton(
              label: l10n.commonTryAgain,
              icon: GmMIcon.refresh,
              onTap: () => unawaited(_album.load()),
            ),
          if (_album.canRecover)
            MomentsCarerButton(
              label: l10n.photosShowMyPhotos,
              icon: GmMIcon.photo,
              outlined: true,
              onTap: _recover,
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, FamilyPhoto photo) {
    final l10n = context.l10n;
    final name = photo.name(l10n);
    final favorite = photo.note.favorite;
    return MomentsPictureCard(
      key: ValueKey(photo.id),
      name: name,
      image: FileImage(photo.file),
      favorite: favorite,
      favoriteLabel: l10n.momentsFavoriteLabel(name),
      onFavorite: () => _album.edit(photo.id, _Edit(favorite: !favorite)),
      hiddenLabel: photo.note.hidden ? l10n.momentsHidden : null,
      stateLabel: photo.note.description.isEmpty
          ? null
          : photo.note.description,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _PhotoPage(_album, photo)),
      ),
    );
  }
}

Widget _spaced(Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: gmMSheetInset),
  child: child,
);

Widget _unsavedNotice(AppLocalizations l10n, _Album album) => MomentsNotice(
  l10n.photosErrorCannotSaveDetails,
  kind: MomentsNoticeKind.problem,
  actions: [
    MomentsCarerButton(
      label: l10n.commonTryAgain,
      icon: GmMIcon.refresh,
      onTap: () => unawaited(album.saveEdits()),
    ),
  ],
);

/// One photo: its caption, its description for screen readers, two switches
/// and the way to remove the app's copy. There is no Save; what is typed is
/// kept as it is typed.
class _PhotoPage extends StatefulWidget {
  const new(this.album, this.photo);

  final _Album album;
  final FamilyPhoto photo;

  @override
  State<_PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<_PhotoPage> {
  late final _caption = TextEditingController(text: widget.photo.note.caption);
  late final _description = TextEditingController(
    text: widget.photo.note.description,
  );
  final GlobalKey _problem = GlobalKey();
  late bool _wasUnsaved = widget.album.unsaved;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    widget.album.addListener(_changed);
  }

  @override
  void dispose() {
    widget.album.removeListener(_changed);
    _caption.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Brings the notice into sight when a change was not saved.
  void _changed() {
    final unsaved = widget.album.unsaved;
    if (unsaved && !_wasUnsaved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final notice = _problem.currentContext;
        if (notice == null || !notice.mounted) return;
        Scrollable.ensureVisible(
          notice,
          alignment: 0.5,
          duration: MediaQuery.disableAnimationsOf(notice)
              ? Duration.zero
              : const Duration(milliseconds: gmMDurationTransition),
        );
      });
    }
    _wasUnsaved = unsaved;
  }

  void _edit(_Edit edit) => widget.album.edit(widget.photo.id, edit);

  Future<void> _remove() async {
    if (_asking) return;
    _asking = true;
    final l10n = context.l10n;
    final sure = await momentsAsk(
      context,
      title: l10n.photosRemoveOneTitle,
      body: l10n.photosRemoveMessage,
      cancel: l10n.commonCancel,
      action: l10n.photosRemoveOneConfirm,
    );
    _asking = false;
    if (!sure || !mounted) return;
    // What came of it is said on the page of all photos.
    Navigator.of(context).pop();
    await widget.album.remove(widget.photo.id);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.album,
    builder: (context, _) {
      final l10n = context.l10n;
      final photo = widget.album.photos
          ?.where((other) => other.id == widget.photo.id)
          .firstOrNull;
      final note = (photo ?? widget.photo).note;
      return MomentsCarerScaffold(
        title: l10n.photosOptionsTitle,
        intro: l10n.momentsPhotoOptionsIntro,
        back: true,
        backLabel: l10n.commonYourFamilyPhotos,
        children: [
          _spaced(_WholePhoto(widget.photo.file, spoken: note.description)),
          _spaced(
            MomentsTextField(
              label: l10n.photosCaptionLabel,
              controller: _caption,
              help: l10n.momentsPhotoCaptionHelp(PhotoAnnotation.maxCaption),
              maxLength: PhotoAnnotation.maxCaption,
              textInputAction: TextInputAction.done,
              onChanged: (text) => _edit(_Edit(caption: text)),
            ),
          ),
          _spaced(
            MomentsTextField(
              label: l10n.photosDescriptionLabel,
              controller: _description,
              help: l10n.momentsPhotoDescriptionHelp(
                PhotoAnnotation.maxDescription,
              ),
              maxLines: 4,
              maxLength: PhotoAnnotation.maxDescription,
              textInputAction: TextInputAction.done,
              onChanged: (text) => _edit(_Edit(description: text)),
            ),
          ),
          MomentsCarerCard(
            rows: [
              MomentsCarerSwitchRow(
                title: l10n.photosFavoriteSwitchTitle,
                subtitle: note.hidden
                    ? l10n.momentsFavoriteLocked
                    : l10n.photosFavoriteSwitchSubtitle,
                // Kept for when it shows again.
                value: note.favorite && !note.hidden,
                onChanged: note.hidden
                    ? null
                    : (on) => _edit(_Edit(favorite: on)),
              ),
              MomentsCarerSwitchRow(
                title: l10n.momentsShowInActivities,
                subtitle: note.hidden
                    ? l10n.momentsPhotoShowOff
                    : l10n.momentsPhotoShowHelp,
                value: !note.hidden,
                onChanged: (on) => _edit(_Edit(hidden: !on)),
              ),
            ],
          ),
          const SizedBox(height: gmMSheetInset),
          if (widget.album.unsaved)
            _spaced(
              KeyedSubtree(
                key: _problem,
                child: _unsavedNotice(l10n, widget.album),
              ),
            ),
          MomentsCarerButton(
            label: l10n.photosRemoveThisCopy,
            danger: true,
            onTap: () => unawaited(_remove()),
          ),
        ],
      );
    },
  );
}

class _WholePhoto extends StatelessWidget {
  const new(this.file, {required this.spoken});

  final File file;
  final String spoken;

  @override
  Widget build(BuildContext context) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(gmMRadiusTile),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.tertiaryContainer,
        child: SizedBox(
          height: gmMPhotoOptionsHeight,
          child: MomentsWholePhoto(FileImage(file)),
        ),
      ),
    );
    return spoken.isEmpty
        ? ExcludeSemantics(child: photo)
        : Semantics(image: true, label: spoken, child: photo);
  }
}
