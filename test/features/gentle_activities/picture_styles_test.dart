import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/reminders/data/nudges.dart';
import 'package:golden_moments/features/reminders/data/reminder_scheduler.dart';
import 'package:golden_moments/features/reminders/data/reminder_settings.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const MomentsPictureStyle _photo = MomentsPictureStyle.photo;
const MomentsPictureStyle _simple = MomentsPictureStyle.simple;
const MomentsPictureStyle _painted = MomentsPictureStyle.painted;
const MomentsPictureStyle _oldDays = MomentsPictureStyle.oldDays;

MomentsPictureStyles _off(Set<MomentsPictureStyle> off) =>
    MomentsPictureStyles(off: off);

MomentsTheme _theme(String id) => momentsThemes.firstWhere((t) => t.id == id);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PictureStylesStore.lastKnown = const MomentsPictureStyles();
  });

  group('the styles', () {
    test('all are on until a carer says otherwise, Photo-style first', () {
      const styles = MomentsPictureStyles();
      expect(styles.enabled, [_photo, _simple, _painted, _oldDays]);
      expect(styles.places, MomentsOldDaysPlaces.mix);
      expect(styles.familyPhotos, isTrue);
    });

    test('one style always stays on', () {
      final styles = _off({_photo, _simple, _oldDays});
      expect(styles.mayTurnOff(_painted), isFalse);
      expect(styles.withStyle(_painted, on: false), styles);
      expect(styles.withStyle(_painted, on: false).enabled, [_painted]);
    });

    test('a style that comes back has its place again', () {
      final styles = const MomentsPictureStyles().withFirst({_painted});
      expect(
        styles
            .withStyle(_painted, on: false)
            .withStyle(_painted, on: true)
            .enabled,
        [_painted, _photo, _simple, _oldDays],
      );
    });

    test('they are saved and read again', () async {
      const store = PictureStylesStore();
      expect(
        await store.change(
          (now) => now
              .withFirst({_simple})
              .withStyle(_painted, on: false)
              .withFamilyPhotos(on: false)
              .withPlaces(MomentsOldDaysPlaces.asia),
        ),
        isTrue,
      );
      final read = await store.load();
      expect(read.enabled, [_simple, _photo, _oldDays]);
      expect(read.places, MomentsOldDaysPlaces.asia);
      // Every change keeps the rest.
      expect(
        read.withFirst({_photo}).withStyle(_photo, on: false).places,
        MomentsOldDaysPlaces.asia,
      );
      expect(read.familyPhotos, isFalse);
    });

    for (final (saved, enabled) in [
      ('not json', MomentsPictureStyle.values),
      ('[]', MomentsPictureStyle.values),
      ('{"off":["photo","simple","painted"]}', MomentsPictureStyle.values),
      (
        '{"order":["later","painted"],"off":["x"]}',
        [_painted, _photo, _simple, _oldDays],
      ),
      ('{"order":"painted","off":["photo"]}', [_simple, _painted, _oldDays]),
      (
        '{"order":["photo","simple","painted","oldDays"],'
            '"off":["photo","simple","painted"],"places":"moon"}',
        [_oldDays],
      ),
      (
        '{"order":["photo","simple","painted","oldDays"],'
            '"off":["photo","simple","painted","oldDays"]}',
        MomentsPictureStyle.values,
      ),
    ]) {
      test('$saved never leaves a screen empty', () async {
        SharedPreferences.setMockInitialValues({
          PictureStylesStore.storageKey: saved,
        });
        expect((await const PictureStylesStore().load()).enabled, enabled);
      });
    }

    test('a value of another type is not trusted', () async {
      SharedPreferences.setMockInitialValues({
        PictureStylesStore.storageKey: 7,
      });
      expect(
        (await const PictureStylesStore().load()).enabled,
        MomentsPictureStyle.values,
      );
    });
  });

  group('what Start opens', () {
    const none = MomentsPictureStyles();

    test('is the painted session until somebody chose another style', () {
      expect(none.startPlaysTheme, isFalse);
      expect(none.withFirst({}).startPlaysTheme, isFalse);
      expect(none.withFirst({_painted}).startPlaysTheme, isFalse);
      // The same order as choosing nothing, but it was chosen.
      expect(none.withFirst({_photo}).order, none.order);
      expect(none.withFirst({_photo}).startPlaysTheme, isTrue);
      expect(none.withFirst({_simple}).startPlaysTheme, isTrue);
      expect(
        none.withFirst({_simple}).withFirst({_painted}).startPlaysTheme,
        isFalse,
      );
    });

    test('a switch is not a choice of what comes first', () {
      expect(none.withStyle(_photo, on: false).startPlaysTheme, isFalse);
      expect(none.withFamilyPhotos(on: false).startPlaysTheme, isFalse);
      expect(none.withStyle(_painted, on: false).startPlaysTheme, isTrue);
      final chosen = none.withFirst({_photo});
      expect(
        chosen
            .withStyle(_simple, on: false)
            .withFamilyPhotos(on: false)
            .startPlaysTheme,
        isTrue,
      );
      // With the chosen one off, the next one that is on counts.
      expect(
        none
            .withFirst({_photo})
            .withStyle(_photo, on: false)
            .withStyle(_simple, on: false)
            .startPlaysTheme,
        isFalse,
      );
    });

    test('a choice is saved and read again', () async {
      const store = PictureStylesStore();
      await store.change((now) => now.withFirst({_photo}));
      expect((await store.load()).startPlaysTheme, isTrue);
    });

    for (final (saved, playsTheme) in [
      // As earlier builds saved it, without "chosen".
      ('["photo","simple","painted"],"off":[]', false),
      ('["photo","simple","painted"],"off":["photo"]', false),
      ('["simple","photo","painted"],"off":[]', true),
      ('["photo","painted","simple"],"off":[]', true),
      ('["painted","photo","simple"],"off":[]', false),
      ('["photo","simple","painted"],"off":["painted"]', true),
    ]) {
      test('saved by an earlier build: $saved', () async {
        SharedPreferences.setMockInitialValues({
          PictureStylesStore.storageKey: '{"v":1,"order":$saved,"family":true}',
        });
        expect(
          (await const PictureStylesStore().load()).startPlaysTheme,
          playsTheme,
        );
      });
    }

    test('a record of an earlier build keeps its order, what is off and '
        'whether it was chosen; The old days joins at the end', () async {
      for (final (saved, enabled, chosen) in [
        (
          '"order":["simple","painted","photo"],"off":["painted"]',
          [_simple, _photo, _oldDays],
          true,
        ),
        (
          '"order":["photo","simple","painted"],"off":["photo"]',
          [_simple, _painted, _oldDays],
          false,
        ),
        (
          '"order":["photo","simple","painted"],"off":[],"chosen":true',
          [_photo, _simple, _painted, _oldDays],
          true,
        ),
      ]) {
        SharedPreferences.setMockInitialValues({
          PictureStylesStore.storageKey: '{"v":1,$saved,"family":false}',
        });
        final read = await const PictureStylesStore().load();
        expect(read.enabled, enabled);
        expect(read.chosen, chosen);
        expect(read.familyPhotos, isFalse);
        expect(read.places, MomentsOldDaysPlaces.mix);
      }
      SharedPreferences.setMockInitialValues({
        LastGameStore.storageKey: '{"v":1,"theme":"music","style":"simple"}',
      });
      final last = (await const LastGameStore().load())!;
      expect((last.themeId, last.style), ('music', _simple));
    });

    test('is a theme of The old days only when it comes first', () {
      List<String> themes(MomentsPictureStyles styles) => [
        for (final t in MomentsAvailablePictures(
          styles,
          momentsScenes,
        ).startThemes())
          t.theme.id,
      ];
      const old = [
        'old-days-home',
        'old-days-travel',
        'old-days-streets',
        'old-days-music',
      ];
      expect(themes(none.withFirst({_oldDays})), old);
      expect(themes(_off({_photo, _simple, _painted})), old);
      expect(themes(none.withFirst({_photo})), isNot(contains(old.first)));
      expect(themes(_off({_painted})), isNot(contains(old.first)));
      for (var day = 1; day < 9; day++) {
        final pictures = momentsDaySinglePictures(
          DateTime(2026, 12, day),
          MomentsAvailablePictures(none.withFirst({_oldDays}), momentsScenes),
        );
        expect(pictures, hasLength(momentsDailyCount));
        expect({
          for (final p in pictures) p.image.assetName.contains('-asia-'),
        }, hasLength(1));
      }
    });

    for (final style in [_photo, _simple]) {
      test('has only themes with ${style.name} pictures once it is chosen', () {
        final themes = MomentsAvailablePictures(
          none.withFirst({style}),
          momentsScenes,
        ).startThemes();
        expect(themes.length, greaterThanOrEqualTo(momentsDailyCount));
        expect({for (final t in themes) t.styles.first}, {style});
      });
    }
  });

  group('the pictures of a theme', () {
    test('take the preferred style, or the next that is on and has some', () {
      List<MomentsPictureStyle> of(String id, MomentsPictureStyles styles) =>
          MomentsThemePictures(_theme(id), styles, momentsScenes).styles;
      expect(of('animals', const MomentsPictureStyles()).first, _photo);
      // Music has no photo-style pictures.
      expect(of('music', const MomentsPictureStyles()), [_simple, _painted]);
      expect(of('music', _off({_simple})), [_painted]);
      expect(of('music', _off({_simple, _painted})), isEmpty);
    });

    test('leave out scenes the carer hid; with none left, no Painted', () {
      final kept = momentsScenes.where((s) => s.themeId != 'animals');
      expect(
        MomentsThemePictures(
          _theme('animals'),
          const MomentsPictureStyles(),
          kept,
        ).styles,
        [_photo, _simple],
      );
    });

    for (final style in MomentsPictureStyle.values) {
      test('with only ${style.name} on every theme offered is of that style '
          'and there are at least four', () {
        final available = MomentsAvailablePictures(
          _off({...MomentsPictureStyle.values}..remove(style)),
          momentsScenes,
        );
        final themes = [...available.themes(), ...available.oldDaysThemes];
        expect(themes.length, greaterThanOrEqualTo(4));
        for (final theme in themes) {
          expect(theme.styles, [style]);
          expect(theme.cover(style).assetName, isNotEmpty);
        }
      });
    }

    test('Places has the seaside and the scenery, and cars stay in Cars '
        'and travel', () {
      final places = _theme('seaside');
      final ids = [for (final p in places.photoStylePictures) p.id];
      expect(ids.any((id) => id.startsWith('landscape-')), isTrue);
      expect(ids.any((id) => id.startsWith('mountain-')), isTrue);
      expect(ids.any((id) => id.startsWith('car-')), isFalse);
      expect(
        _theme('travel').photoStylePictures
            .every((p) => p.id.startsWith('car-')),
        isTrue,
      );
    });
  });

  group('the last game', () {
    const store = LastGameStore();

    test('is kept with its theme, style and scene', () async {
      expect(await store.load(), isNull);
      await store.save(
        const MomentsLastGame.theme('garden', _painted, sceneId: 'garden-pond'),
      );
      final last = (await store.load())!;
      expect(last.themeId, 'garden');
      expect(last.style, _painted);
      expect(last.sceneId, 'garden-pond');
      expect(last.isFamilyPhotos, isFalse);
      await store.save(const MomentsLastGame.familyPhotos());
      expect((await store.load())!.isFamilyPhotos, isTrue);
    });

    for (final saved in ['x', '[]', '{}', '{"theme":3}']) {
      test('$saved is no game', () async {
        SharedPreferences.setMockInitialValues({
          LastGameStore.storageKey: saved,
        });
        expect(await store.load(), isNull);
      });
    }
  });

  group("the day's pictures agree with Start", () {
    final day = DateTime(2026, 12, 25);

    for (final (name, styles, single) in [
      ('nothing chosen', const MomentsPictureStyles(), false),
      (
        'Painted chosen',
        const MomentsPictureStyles().withFirst({_painted}),
        false,
      ),
      (
        'Photo-style chosen',
        const MomentsPictureStyles().withFirst({_photo}),
        true,
      ),
      (
        'Simple chosen',
        const MomentsPictureStyles().withFirst({_simple}),
        true,
      ),
    ]) {
      test('$name, and the reminder names them', () async {
        SharedPreferences.setMockInitialValues({
          PictureStylesStore.storageKey: jsonEncode(styles.toJson()),
        });
        final pictures = await const DailyMomentStore().pictures(day);
        expect(pictures, hasLength(momentsDailyCount));
        for (final p in pictures) {
          final asset = p.image.assetName;
          expect(asset.contains('/scenes/'), !single);
          if (single) {
            expect(
              asset.contains('photo_style/'),
              styles.order.first == _photo,
            );
          }
        }
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));
        // The first reminder is for the day after.
        final planned = await ReminderScheduler.remindersOf(
          const ReminderSettings(enabled: true),
          day,
          l10n,
          const NudgeInputs(),
          redesign: true,
        );
        final text = [for (final r in planned) '${r.title} ${r.body}'].join();
        expect(
          [for (final s in momentsScenes) s.name(l10n)].any(text.contains),
          !single,
        );
      });
    }
  });

  group("the day's pictures while Painted is off", () {
    final day = DateTime(2026, 12, 25);
    final available = MomentsAvailablePictures(_off({_painted}), momentsScenes);

    test('are three single ones of three themes, the same all day', () {
      final pictures = momentsDaySinglePictures(day, available);
      expect(pictures, hasLength(momentsDailyCount));
      expect({for (final p in pictures) p.image.assetName}, hasLength(3));
      for (final p in pictures) {
        expect(p.image.assetName, isNot(contains('/scenes/')));
      }
      String key(DateTime d) => [
        for (final p in momentsDaySinglePictures(d, available))
          p.image.assetName,
      ].join();
      expect(key(DateTime(2026, 12, 25, 22)), key(day));
      expect({
        for (var i = 0; i < 5; i++) key(DateTime(2026, 12, 25 + i)),
      }, hasLength(greaterThan(3)));
    });

    test('are the ones the reminder names', () async {
      SharedPreferences.setMockInitialValues({
        PictureStylesStore.storageKey: jsonEncode(_off({_painted}).toJson()),
      });
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      final planned = await ReminderScheduler.remindersOf(
        const ReminderSettings(enabled: true),
        day,
        l10n,
        const NudgeInputs(),
        redesign: true,
      );
      final text = [for (final r in planned) '${r.title} ${r.body}'].join('\n');
      final scenes = [for (final s in momentsScenes) s.name(l10n)];
      expect(scenes.where(text.contains), isEmpty);
    });
  });
}
