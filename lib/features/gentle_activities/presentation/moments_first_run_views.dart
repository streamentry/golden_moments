import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_interests.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// How many steps the first run has.
const momentsFirstRunSteps = 3;

/// "Step 1 of 3" at the top start of a carer step.
class _StepLabel extends StatelessWidget {
  const new(this.step);

  final int step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MomentsCappedText(
      context.l10n.momentsStepOf(step, momentsFirstRunSteps),
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      cap: gmMCapSmall,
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
    return MomentsCarerScaffold(
      title: l10n.momentsWhoPlays,
      topStart: const _StepLabel(1),
      topEnd: MomentsCarerTextButton(label: l10n.momentsSkip, onTap: onSkip),
      children: [
        for (final (who, label, line, file) in cards) ...[
          MomentsChoiceCard(
            label: label,
            line: line,
            illustration: AssetImage('assets/images/moments/$file'),
            onTap: () => onChoose(who),
          ),
          const SizedBox(height: gmMBoxInset),
        ],
      ],
    );
  }
}

/// The six interest tiles in a 2 × 3 grid. Each is a switch: tapping it adds
/// or removes its theme in [selected]. Used by step 2 and by the carer area.
class MomentsInterestGrid extends StatelessWidget {
  const new({required this.selected, required this.onToggle, super.key});

  /// Theme ids currently chosen.
  final List<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget tile(MomentsInterest interest) => Expanded(
      child: MomentsInterestTile(
        key: ValueKey('interest-${interest.themeId}'),
        label: interest.label(l10n),
        image: interest.image,
        selected: selected.contains(interest.themeId),
        onTap: () => onToggle(interest.themeId),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < momentsInterests.length; i += 2) ...[
          if (i > 0) const SizedBox(height: gmMTileGap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(momentsInterests[i]),
                const SizedBox(width: gmMTileGap),
                if (i + 1 < momentsInterests.length)
                  tile(momentsInterests[i + 1])
                else
                  const Spacer(),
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
    super.key,
  });

  final List<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MomentsCarerScaffold(
      title: l10n.momentsWhatEnjoy,
      intro: l10n.momentsWhatEnjoyLine,
      topStart: const _StepLabel(2),
      topEnd: MomentsCarerTextButton(label: l10n.momentsSkip, onTap: onSkip),
      bottom: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: gmMButtonMaxWidth),
          child: SizedBox(
            width: double.infinity,
            child: MomentsCarerButton(
              label: selected.isEmpty
                  ? l10n.commonContinue
                  : l10n.momentsContinueChosen(selected.length),
              onTap: onContinue,
            ),
          ),
        ),
      ),
      children: [MomentsInterestGrid(selected: selected, onToggle: onToggle)],
    );
  }
}

/// Step 3 (`GM_REDESIGN`, player look): what stays on the device, then the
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
          l10n.momentsStepOf(3, momentsFirstRunSteps),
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
        MomentsPrimaryButton(label: l10n.momentsStartPlaying, onTap: onStart),
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(
          label: l10n.momentsAddFamilyPhotos,
          onTap: onAddPhotos,
        ),
      ],
    );
  }
}
