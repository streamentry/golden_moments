import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<ActivityPicture> _all = [
  for (final pictures in momentsOldDaysAll.values) ...pictures,
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('four themes, eight pictures of each region, every file used', () {
    expect(momentsOldDaysThemes, hasLength(4));
    for (final theme in momentsOldDaysThemes) {
      expect(theme.oldDaysPictures!.keys.toSet(), {
        ...MomentsOldDaysRegion.values,
      });
      for (final pictures in theme.oldDaysPictures!.values) {
        expect(pictures, hasLength(8), reason: theme.id);
      }
      expect(theme.pictures, isEmpty);
      expect(theme.photoStylePictures, isEmpty);
      expect(theme.ideas, hasLength(3));
    }
    expect({for (final p in _all) p.id}, hasLength(64));
    for (final p in _all) {
      expect(File(p.asset!).existsSync(), isTrue, reason: p.id);
    }
    expect(Directory('assets/images/old_days').listSync(), hasLength(64));
  });

  test('every picture is recorded as generated, under its name', () {
    final register = jsonDecode(
      File('docs/old-days-image-sources.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final images = (register['images'] as List).cast<Map<String, dynamic>>();
    expect(
      {for (final i in images) i['id']: (i['name'], i['asset'])},
      {for (final p in _all) p.id: (p.label, p.asset)},
    );
    expect(register['meaning'], contains('generated'));
  });

  test(
    'names are translated in every app language, none twice on a board',
    () async {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = await AppLocalizations.delegate.load(locale);
        for (final theme in momentsOldDaysThemes) {
          for (final pictures in theme.oldDaysPictures!.values) {
            final names = [for (final p in pictures) p.localizedLabel(l10n)];
            expect(names.where((n) => n.trim().isEmpty), isEmpty);
            // Five languages have one word for a kettle and a teapot.
            expect(
              names.toSet().length,
              greaterThanOrEqualTo(
                const {
                      'ka',
                      'kk',
                      'lv',
                      'ro',
                      'tr',
                    }.contains(locale.languageCode)
                    ? 7
                    : 8,
              ),
              reason: '$locale ${theme.id}',
            );
            if (locale.languageCode == 'en') {
              expect(names, [for (final p in pictures) p.label]);
            }
          }
        }
      }
    },
  );

  test('a board has at most 16 tiles, on an iPad too, of one region', () {
    for (final theme in momentsOldDaysThemes) {
      for (final pictures in theme.oldDaysPictures!.values) {
        expect(
          momentsPairsFor(12, tablet: true, available: pictures.length),
          8,
        );
        expect(momentsPairsFor(3, tablet: true, available: pictures.length), 3);
        final board = momentsDifferentPictures(pictures, 8);
        expect({for (final p in board) p.id}, {for (final p in pictures) p.id});
      }
    }
  });

  test('with a mix the regions take turns; a fixed one stays', () async {
    Future<List<MomentsOldDaysRegion>> four(
      MomentsOldDaysPlaces places,
    ) async => [for (var i = 0; i < 4; i++) await nextOldDaysRegion(places)];
    const asia = MomentsOldDaysRegion.asia;
    const europe = MomentsOldDaysRegion.europe;
    expect(await four(MomentsOldDaysPlaces.mix), [europe, asia, europe, asia]);
    expect(await four(MomentsOldDaysPlaces.asia), everyElement(asia));
    expect(await four(MomentsOldDaysPlaces.europe), everyElement(europe));
    expect(await four(MomentsOldDaysPlaces.mix), [asia, europe, asia, europe]);
    SharedPreferences.setMockInitialValues({OldDaysRegionStore.storageKey: 3});
    expect(await const OldDaysRegionStore().load(), isNull);
  });

  test('the card of a theme does not change from game to game, and follows a '
      'fixed region', () {
    String cover(MomentsTheme theme, MomentsOldDaysPlaces places) =>
        MomentsThemePictures(
          theme,
          MomentsPictureStyles(places: places),
          const [],
        ).cover(MomentsPictureStyle.oldDays).assetName;
    for (final theme in momentsOldDaysThemes) {
      expect(cover(theme, MomentsOldDaysPlaces.asia), contains('-asia-'));
      expect(cover(theme, MomentsOldDaysPlaces.europe), contains('-eu-'));
    }
    expect(
      {
        for (final t in momentsOldDaysThemes)
          cover(t, MomentsOldDaysPlaces.mix).contains('-asia-'),
      },
      {true, false},
    );
  });
}
