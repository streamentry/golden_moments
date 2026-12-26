import 'dart:io';

import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_annotations.dart';
import 'package:golden_moments/l10n/l10n.dart';

/// One family photo as the Moments pages show it.
class FamilyPhoto {
  const new({
    required this.id,
    required this.file,
    required this.number,
    required this.note,
  });

  final String id;

  /// The app's own copy.
  final File file;

  /// Its place in the collection, from 1: the name of a photo without a
  /// caption. It does not change when favorites do.
  final int number;
  final PhotoAnnotation note;

  String name(AppLocalizations l10n) => note.caption.isEmpty
      ? l10n.photosFamilyPhotoNumber(number)
      : note.caption;

  /// What a screen reader says while the photo is in view.
  String spoken(AppLocalizations l10n) => note.description.isEmpty
      ? name(l10n)
      : l10n.photosLabelWithDescription(name(l10n), note.description);
}

/// The photos the player can look at: hidden ones are left out and favorites
/// come first. Creates nothing where no photo was ever added, and throws when
/// the collection cannot be opened, so it is never taken for an empty one.
Future<List<FamilyPhoto>> shownFamilyPhotos(Directory directory) async {
  if (!directory.existsSync()) return const [];
  final store = FamilyPhotoStore(directory);
  final ids = await store.load();
  final notes = await PhotoAnnotationStore(directory).load();
  final photos = [
    for (final (index, id) in ids.indexed)
      FamilyPhoto(
        id: id,
        file: store.fileFor(id),
        number: index + 1,
        note: notes[id] ?? const PhotoAnnotation(),
      ),
  ].where((photo) => !photo.note.hidden);
  return [
    ...photos.where((photo) => photo.note.favorite),
    ...photos.where((photo) => !photo.note.favorite),
  ];
}

/// What there is to look at, for a page that offers the family photos.
enum FamilyPhotoState { some, none, allHidden, unreadable }

Future<FamilyPhotoState> familyPhotoState(Directory directory) async {
  try {
    if ((await shownFamilyPhotos(directory)).isNotEmpty) {
      return FamilyPhotoState.some;
    }
    return !directory.existsSync() ||
            (await FamilyPhotoStore(directory).load()).isEmpty
        ? FamilyPhotoState.none
        : FamilyPhotoState.allHidden;
  } on Object {
    return FamilyPhotoState.unreadable;
  }
}
