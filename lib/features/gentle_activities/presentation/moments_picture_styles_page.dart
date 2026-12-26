import 'dart:async';
import 'dart:io';

import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_views.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_game_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// "Picture styles" (`GM_REDESIGN`, carer area): which styles the activities
/// use, which comes first, and whether the family photos are among them. Each
/// change is saved at once and nothing is deleted. The last style that is on
/// cannot be turned off.
class MomentsPictureStylesPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const PictureStylesStore(),
    this.photoDirectory = appFamilyPhotoDirectory,
    this.onChanged,
  });

  final PictureStylesStore store;

  /// Where the family photos are: the first one stands for them.
  final Future<Directory> Function() photoDirectory;

  /// Called after a choice was saved.
  final VoidCallback? onChanged;

  @override
  State<MomentsPictureStylesPage> createState() =>
      _MomentsPictureStylesPageState();
}

class _MomentsPictureStylesPageState extends State<MomentsPictureStylesPage> {
  MomentsPictureStyles? _styles;

  /// The photos in the activities; null while they cannot be read.
  List<FamilyPhoto>? _photos;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final styles = await widget.store.load();
    List<FamilyPhoto>? photos;
    try {
      photos = await shownFamilyPhotos(await widget.photoDirectory());
    } on Object {
      photos = null;
    }
    if (!mounted) return;
    setState(() {
      _styles = styles;
      _photos = photos;
    });
  }

  Future<void> _change(
    MomentsPictureStyles Function(MomentsPictureStyles now) change,
  ) async {
    final saved = await widget.store.change(change);
    // A switch moves only once the choice is kept.
    if (mounted && saved) {
      setState(() => _styles = PictureStylesStore.lastKnown);
    }
    if (saved) widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final styles = _styles;
    final photos = _photos;
    return MomentsCarerScaffold(
      title: l10n.momentsPictureStyles,
      intro: l10n.momentsPictureStylesLine,
      back: true,
      children: [
        if (styles != null) ...[
          MomentsCarerGroup(
            label: l10n.momentsPictureStyle,
            rows: [
              for (final style in MomentsPictureStyle.values)
                MomentsCarerSwitchRow(
                  key: ValueKey('style-${style.name}'),
                  title: momentsStyleName(l10n, style),
                  subtitle: momentsStyleLine(l10n, style),
                  image: momentsStyleImage(style),
                  value: styles.isOn(style),
                  onChanged: styles.isOn(style) && !styles.mayTurnOff(style)
                      ? null
                      : (on) => unawaited(
                          _change((now) => now.withStyle(style, on: on)),
                        ),
                ),
            ],
            notes: [MomentsCarerNote(l10n.momentsOneStyleOn)],
          ),
          MomentsCarerGroup(
            label: l10n.momentsShowFirst,
            rows: [
              for (final style in MomentsPictureStyle.values)
                if (styles.isOn(style))
                  MomentsCarerRow(
                    key: ValueKey('first-${style.name}'),
                    title: momentsStyleName(l10n, style),
                    selected: styles.enabled.first == style,
                    onTap: () =>
                        unawaited(_change((now) => now.withFirst({style}))),
                  ),
            ],
          ),
          MomentsCarerGroup(
            label: l10n.momentsAlsoShow,
            rows: [
              MomentsCarerSwitchRow(
                key: const ValueKey('family'),
                title: l10n.momentsFamilyPhotos,
                subtitle: switch (photos) {
                  null => null,
                  [] => l10n.momentsNone,
                  _ => l10n.momentsPhotoCount(photos.length),
                },
                image: photos == null || photos.isEmpty
                    ? null
                    : FileImage(photos.first.file),
                value: styles.familyPhotos,
                onChanged: (on) =>
                    unawaited(_change((now) => now.withFamilyPhotos(on: on))),
              ),
            ],
          ),
          if (styles.isOn(MomentsPictureStyle.oldDays))
            MomentsCarerGroup(
              label: l10n.momentsOldDaysPlaces,
              rows: [
                for (final places in MomentsOldDaysPlaces.values)
                  MomentsCarerRow(
                    key: ValueKey('places-${places.name}'),
                    title: switch (places) {
                      MomentsOldDaysPlaces.mix => l10n.momentsPlacesMix,
                      MomentsOldDaysPlaces.asia => l10n.momentsPlacesAsia,
                      MomentsOldDaysPlaces.europe => l10n.momentsPlacesEurope,
                    },
                    selected: styles.places == places,
                    onTap: () =>
                        unawaited(_change((now) => now.withPlaces(places))),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}
