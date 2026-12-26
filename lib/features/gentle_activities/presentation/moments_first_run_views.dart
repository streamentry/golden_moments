import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_interests.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_game_page.dart'
    show momentsStyleName;
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// How many steps the first run has.
const momentsFirstRunSteps = 4;

/// "Step 1 of 4" at the top start of a carer step, after Back where there is
/// a step to go back to.
class _StepLabel extends StatelessWidget {
  const new(this.step, {this.onBack});

  final int step;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = MomentsCappedText(
      context.l10n.momentsStepOf(step, momentsFirstRunSteps),
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      cap: gmMCapSmall,
    );
    final onBack = this.onBack;
    if (onBack == null) return label;
    // At large text the step goes under Back rather than break a word.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: gmMStackTight,
      children: [
        MomentsCarerTextButton(
          label: context.l10n.commonBack,
          icon: GmMIcon.chevronLeft,
          onTap: onBack,
        ),
        label,
      ],
    );
  }
}

/// Step 1 (`GM_REDESIGN`, carer look): "Who will play with you?" Four cards;
/// tapping one chooses and moves on. Skip moves on and keeps neutral wording.
class MomentsWhoPlaysView extends StatelessWidget {
  const new({required this.onChoose, required this.onSkip, super.key});

  final ValueChanged<MomentsWhoPlays> onChoose;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cards = <(MomentsWhoPlays, String, String, String)>[
      (
        MomentsWhoPlays.mumDad,
        l10n.momentsWhoMumDad,
        l10n.momentsWhoMumDadLine,
        'people_mum.png',
      ),
      (
        MomentsWhoPlays.grandparent,
        l10n.momentsWhoGrandparent,
        l10n.momentsWhoGrandparentLine,
        'people_grandad.png',
      ),
      (
        MomentsWhoPlays.partner,
        l10n.momentsWhoPartner,
        l10n.momentsWhoPartnerLine,
        'people_partner.png',
      ),
      (
        MomentsWhoPlays.someoneElse,
        l10n.momentsWhoSomeone,
        l10n.momentsWhoSomeoneLine,
        'people_friend.png',
      ),
    ];
    final tablet = MomentsFormFactor.from(context).isTablet;
    Widget card((MomentsWhoPlays, String, String, String) c) =>
        MomentsChoiceCard(
          label: c.$2,
          line: c.$3,
          illustration: AssetImage('assets/images/moments/${c.$4}'),
          stacked: tablet,
          onTap: () => onChoose(c.$1),
        );
    return MomentsCarerScaffold(
      title: l10n.momentsWhoPlays,
      form: true,
      topStart: const _StepLabel(1),
      topEnd: MomentsCarerTextButton(label: l10n.momentsSkip, onTap: onSkip),
      children: [
        if (tablet)
          // Two by two: words on top, the person on the card's bottom edge.
          for (var i = 0; i < cards.length; i += 2) ...[
            if (i > 0) const SizedBox(height: gmMTileGap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(cards[i])),
                  const SizedBox(width: gmMTileGap),
                  Expanded(child: card(cards[i + 1])),
                ],
              ),
            ),
          ]
        else
          for (final c in cards) ...[
            card(c),
            const SizedBox(height: gmMSection),
          ],
      ],
    );
  }
}

/// The six interest tiles in a 2 × 3 grid. Each is a switch: tapping it adds
/// or removes its theme in [selected]. Used by step 2 and by the carer area.
class MomentsInterestGrid extends StatelessWidget {
  const new({
    required this.selected,
    required this.onToggle,
    super.key,
    this.columns = 2,
  });

  /// Theme ids currently chosen.
  final List<String> selected;
  final ValueChanged<String> onToggle;

  /// Tiles per row: 2 on a phone, 3 on an iPad's first-run step.
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) =>
        _grid(context, (box.maxWidth - (columns - 1) * gmMTileGap) / columns),
  );

  Widget _grid(BuildContext context, double tileWidth) {
    final l10n = context.l10n;
    Widget tile(MomentsInterest interest) => Expanded(
      child: MomentsInterestTile(
        key: ValueKey('interest-${interest.themeId}'),
        label: interest.label(l10n),
        width: tileWidth,
        images: [interest.image],
        selected: selected.contains(interest.themeId),
        onTap: () => onToggle(interest.themeId),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < momentsInterests.length; i += columns) ...[
          if (i > 0) const SizedBox(height: gmMTileGap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) const SizedBox(width: gmMTileGap),
                  if (j < momentsInterests.length)
                    tile(momentsInterests[j])
                  else
                    const Spacer(),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Step 2 (`GM_REDESIGN`, carer look): "What do they enjoy?" Any number of
/// tiles; "Continue" is always available, with the count once some are chosen.
class MomentsInterestsView extends StatelessWidget {
  const new({
    required this.selected,
    required this.onToggle,
    required this.onContinue,
    required this.onSkip,
    required this.onBack,
    super.key,
  });

  final VoidCallback onBack;
  final List<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tablet = MomentsFormFactor.from(context).isTablet;
    return MomentsCarerScaffold(
      title: l10n.momentsWhatEnjoy,
      form: true,
      intro: l10n.momentsWhatEnjoyLine,
      topStart: _StepLabel(2, onBack: onBack),
      topEnd: MomentsCarerTextButton(label: l10n.momentsSkip, onTap: onSkip),
      bottom: _ContinueButton(chosen: selected.length, onTap: onContinue),
      children: [
        MomentsInterestGrid(
          selected: selected,
          onToggle: onToggle,
          columns: tablet ? 3 : 2,
        ),
      ],
    );
  }
}

/// "Continue", with the count once something is chosen.
class _ContinueButton extends StatelessWidget {
  const new({required this.chosen, required this.onTap});

  final int chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final button = MomentsCarerButton(
      label: chosen == 0
          ? l10n.commonContinue
          : l10n.momentsContinueChosen(chosen),
      onTap: onTap,
    );
    // On an iPad under the grid at the column's width.
    if (MomentsFormFactor.from(context).isTablet) return button;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: gmMButtonMaxWidth),
        child: SizedBox(width: double.infinity, child: button),
      ),
    );
  }
}

/// The same car in each picture style, to choose a style by. The old days has
/// things of its own.
AssetImage momentsStyleImage(MomentsPictureStyle style) => AssetImage(
  switch (style) {
    MomentsPictureStyle.photo => 'assets/images/photo_style/car-red-small.webp',
    MomentsPictureStyle.simple => 'assets/images/moments/style_simple.jpg',
    MomentsPictureStyle.painted => 'assets/images/moments/style_painted.jpg',
    MomentsPictureStyle.oldDays =>
      'assets/images/old_days/old-home-eu-television.webp',
  },
);

/// Step 3 (`GM_REDESIGN`, carer look): "Which pictures do they like?" Any
/// number of the three styles, or Not sure yet, which clears them; choosing a
/// style clears Not sure yet. "Continue" is always available.
class MomentsStylesView extends StatelessWidget {
  const new({
    required this.selected,
    required this.notSure,
    required this.onToggle,
    required this.onNotSure,
    required this.onContinue,
    required this.onSkip,
    required this.onBack,
    super.key,
  });

  final Set<MomentsPictureStyle> selected;
  final bool notSure;
  final ValueChanged<MomentsPictureStyle> onToggle;
  final VoidCallback onNotSure;
  final VoidCallback onContinue;
  final VoidCallback onSkip;
  final VoidCallback onBack;

  /// The order of the tiles, as drawn.
  static const List<MomentsPictureStyle> _styles = [
    MomentsPictureStyle.simple,
    MomentsPictureStyle.painted,
    MomentsPictureStyle.photo,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MomentsCarerScaffold(
      title: l10n.momentsStylesTitle,
      form: true,
      intro: l10n.momentsStylesTitleLine,
      topStart: _StepLabel(3, onBack: onBack),
      topEnd: MomentsCarerTextButton(label: l10n.momentsSkip, onTap: onSkip),
      bottom: _ContinueButton(chosen: selected.length, onTap: onContinue),
      children: [LayoutBuilder(builder: _grid)],
    );
  }

  Widget _grid(BuildContext context, BoxConstraints box) {
    final l10n = context.l10n;
    final form = MomentsFormFactor.from(context);
    final columns = form == MomentsFormFactor.tabletLandscape ? 4 : 2;
    final width = (box.maxWidth - (columns - 1) * gmMTileGap) / columns;
    final height = form.isTablet
        ? width - 2 * (gmMTileInset + gmMStrokeSelected)
        : gmMStylePhoto;
    final tiles = [
      for (final style in _styles)
        MomentsInterestTile(
          key: ValueKey('style-${style.name}'),
          label: momentsStyleName(l10n, style),
          width: width,
          pictureHeight: height,
          whole: false,
          images: [momentsStyleImage(style)],
          selected: selected.contains(style),
          onTap: () => onToggle(style),
        ),
      MomentsInterestTile(
        key: const ValueKey('style-not-sure'),
        label: l10n.momentsStyleNotSure,
        width: width,
        pictureHeight: height,
        whole: false,
        images: [
          for (final style in _styles.reversed) momentsStyleImage(style),
        ],
        selected: notSure,
        onTap: onNotSure,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gmMTileGap,
      children: [
        for (var i = 0; i < tiles.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gmMTileGap,
              children: [
                for (final tile in tiles.skip(i).take(columns))
                  Expanded(child: tile),
              ],
            ),
          ),
      ],
    );
  }
}

/// Step 4 (`GM_REDESIGN`, player look): what stays on the device, then the
/// hand-over. "Start playing" is the one main button.
class MomentsPrivacyView extends StatelessWidget {
  const new({required this.onStart, required this.onAddPhotos, super.key});

  final VoidCallback onStart;
  final VoidCallback onAddPhotos;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MomentsSceneLayout(
      scene: const AssetImage('assets/images/moments/scene_privacy.jpg'),
      children: [
        MomentsCappedText(
          l10n.momentsStepOf(4, momentsFirstRunSteps),
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          cap: gmMCapSmall,
        ),
        const SizedBox(height: gmMStackTight),
        Semantics(
          header: true,
          child: MomentsCappedText(
            l10n.momentsPrivacyTitle,
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapDisplay,
          ),
        ),
        const SizedBox(height: gmMStackTight),
        MomentsCappedText(
          l10n.momentsPrivacyLine,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          cap: gmMCapBody,
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(
          label: l10n.momentsStartPlaying,
          icon: GmMIcon.play,
          onTap: onStart,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          MomentsRowButton(
            label: l10n.momentsAddFamilyPhotos,
            icon: GmMIcon.photo,
            onTap: onAddPhotos,
          ),
        ]),
      ],
    );
  }
}
