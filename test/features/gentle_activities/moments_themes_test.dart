import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';

void main() {
  final library = {for (final p in ActivityPicture.samples) p.id};

  test('the eight themes are in the hi-fi order', () {
    expect(momentsThemes.map((t) => t.id), [
      'garden',
      'kitchen',
      'seaside',
      'music',
      'animals',
      'travel',
      'homelife',
      'work',
    ]);
  });

  test('theme names are in the hi-fi order', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(momentsThemes.map((t) => t.name(l10n)), [
      'In the garden',
      'Kitchen',
      'At the seaside',
      'Music',
      'Animals',
      'Cars and travel',
      'Home life',
      'Work and trades',
    ]);
  });

  for (final theme in momentsThemes) {
    group(theme.id, () {
      test('every id exists in the library', () {
        for (final id in theme.pictureIds) {
          expect(library, contains(id));
        }
      });

      test('has no duplicate id', () {
        expect(theme.pictureIds.toSet().length, theme.pictureIds.length);
      });

      test('has at least 8 pictures, all resolved in order', () {
        expect(theme.pictureIds.length, greaterThanOrEqualTo(8));
        expect(theme.pictures.map((p) => p.id), theme.pictureIds);
      });
    });
  }

  test('every drawing the app has is in a theme, so a player can reach it', () {
    final shown = {for (final t in momentsThemes) ...t.pictureIds};
    final all = {for (final p in ActivityPicture.samples) p.id};
    expect(all.difference(shown), isEmpty);
    expect(shown, hasLength(183));
  });
}
