import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Developer gallery for the Moments redesign: every shared widget and state
/// and all 27 icons, in the player and carer areas, with a high-contrast
/// switch.
///
/// Shown only in a build with both `GM_REDESIGN` and `GM_GALLERY` set. Its
/// strings are English developer samples, not product copy.
class MomentsGallery extends StatefulWidget {
  const new({super.key});

  @override
  State<MomentsGallery> createState() => _MomentsGalleryState();
}

class _MomentsGalleryState extends State<MomentsGallery> {
  bool _highContrast = false;

  ThemeData _theme(GmMomentsArea area) =>
      gmBuildMomentsTheme(highContrast: _highContrast, area: area);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _theme(GmMomentsArea.carer),
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            backgroundColor: scheme.surfaceContainerLowest,
            appBar: AppBar(
              title: const Text('Moments gallery'),
              backgroundColor: scheme.surfaceContainerLowest,
            ),
            body: ListView(
              padding: const EdgeInsets.all(gmMBoxInset),
              children: [
                MomentsCarerCard(
                  rows: [
                    MomentsCarerRow(
                      title: 'High contrast',
                      leadingIcon: GmMIcon.eye,
                      trailing: Switch.adaptive(
                        value: _highContrast,
                        onChanged: (value) =>
                            setState(() => _highContrast = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: gmMSection),
                Theme(
                  data: _theme(GmMomentsArea.player),
                  child: const _PlayerSamples(),
                ),
                const SizedBox(height: gmMSection),
                const _CarerSamples(),
                const SizedBox(height: gmMSection),
                Theme(
                  data: _theme(GmMomentsArea.player),
                  child: const _IconSamples(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: gmMStackTight),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PlayerSamples extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void tap() {}
    const states = {
      MomentsTileState.idle: ('Rose', 'Rose'),
      MomentsTileState.selected: ('Rose', 'Rose, chosen'),
      MomentsTileState.matched: ('Watering can', 'Watering can, pair found'),
      MomentsTileState.dimmed: ('Teapot', 'Teapot'),
      MomentsTileState.faceDown: ('Teapot', 'Picture 5, face down'),
    };
    return Container(
      padding: const EdgeInsets.all(gmMSheetMargin),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(gmMRadiusSheet),
      ),
      child: MomentsSheet(
        children: [
          const _Heading('Primary button'),
          MomentsPrimaryButton(label: 'Start', onTap: tap),
          const SizedBox(height: gmMStack),
          const _Heading('Secondary, outline and chips'),
          Wrap(
            spacing: gmMStack,
            runSpacing: gmMStack,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MomentsSecondaryButton(
                label: 'Take a break',
                icon: GmMIcon.pause,
                onTap: tap,
              ),
              MomentsOutlineButton(compact: true, label: 'Hide', onTap: tap),
              MomentsChip(label: 'For carers', icon: GmMIcon.carer, onTap: tap),
              const MomentsChip(label: 'Round 1 of 3'),
            ],
          ),
          const SizedBox(height: gmMStack),
          const _Heading(
            'Picture tiles: idle, selected, matched, dimmed, '
            'face down',
          ),
          Wrap(
            spacing: gmMTileGap,
            runSpacing: gmMTileGap,
            children: [
              for (final MapEntry(key: state, value: (label, spoken))
                  in states.entries)
                SizedBox.square(
                  dimension: gmMTileMin + gmMSection,
                  child: MomentsPictureTile(
                    label: label,
                    image: null,
                    state: state,
                    semanticsLabel: spoken,
                    onTap: tap,
                  ),
                ),
            ],
          ),
          const SizedBox(height: gmMStack),
          const _Heading('Activity tiles'),
          Row(
            children: [
              Expanded(
                child: MomentsActivityTile(
                  label: 'Picture pairs',
                  illustration: MomentsIcon(
                    GmMIcon.photo,
                    size: gmMBadgeSize,
                    color: scheme.onSurface,
                  ),
                  onTap: tap,
                ),
              ),
              const SizedBox(width: gmMTileGap),
              Expanded(
                child: MomentsActivityTile(
                  label: 'Look together',
                  illustration: MomentsIcon(
                    GmMIcon.eye,
                    size: gmMBadgeSize,
                    color: scheme.onSurface,
                  ),
                  onTap: tap,
                ),
              ),
            ],
          ),
          const SizedBox(height: gmMStack),
          const _Heading('Conversation idea'),
          MomentsPromptBox(
            title: 'Conversation idea',
            body: 'Ask: “What colour flowers do you like best?”',
            action: MomentsOutlineButton(
              compact: true,
              label: 'Hide',
              onTap: tap,
            ),
          ),
        ],
      ),
    );
  }
}

class _CarerSamples extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    void tap() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MomentsCarerGroupLabel('Help during play'),
        MomentsCarerCard(
          rows: [
            MomentsCarerRow(
              title: 'Family photos',
              subtitle: '12 photos on this iPhone',
              leadingIcon: GmMIcon.photo,
              onTap: tap,
            ),
            MomentsCarerRow(
              title: 'Reminders',
              leadingIcon: GmMIcon.bell,
              onTap: tap,
            ),
            MomentsCarerRow(
              title: 'Fade other pictures after a while',
              trailing: Switch.adaptive(value: true, onChanged: (_) {}),
            ),
          ],
        ),
        const SizedBox(height: gmMSection),
        MomentsCarerButton(label: 'Add photos', icon: GmMIcon.plus, onTap: tap),
        const SizedBox(height: gmMStack),
        MomentsCarerButton(label: 'Not now', outlined: true, onTap: tap),
      ],
    );
  }
}

class _IconSamples extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(gmMSheetInset),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(gmMRadiusBox),
      ),
      child: Wrap(
        spacing: gmMSection,
        runSpacing: gmMSection,
        children: [
          for (final icon in GmMIcon.values)
            Tooltip(
              message: icon.name,
              child: MomentsIcon(
                icon,
                size: gmMPlayerIconSize,
                color: scheme.onSurface,
                accentColor: scheme.tertiary,
                semanticLabel: icon.name,
              ),
            ),
        ],
      ),
    );
  }
}
