import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The activity a theme is being chosen for.
enum MomentsThemeActivity { picturePairs, lookTogether }

/// How many theme cards the picker shows at once (a 2 × 2 grid).
const int momentsThemesPerSet = 4;

/// The Moments "Choose a theme" screen (`GM_REDESIGN`).
///
/// A Back button, the activity's name, the title and four theme cards in a
/// 2 × 2 grid. "More themes" swaps the next four into the same places and
/// loops back to the first four after the last; it is never a list. The
/// caller wraps it in the player theme and owns the navigation.
class MomentsThemePickerView extends StatefulWidget {
  const new({
    required this.activity,
    required this.onBack,
    required this.onChoose,
    this.themes = momentsThemes,
    super.key,
  });

  final MomentsThemeActivity activity;
  final VoidCallback onBack;
  final ValueChanged<MomentsTheme> onChoose;
  final List<MomentsTheme> themes;

  @override
  State<MomentsThemePickerView> createState() => _MomentsThemePickerViewState();
}

class _MomentsThemePickerViewState extends State<MomentsThemePickerView> {
  /// Index of the first theme shown; always a multiple of the set size.
  int _start = 0;

  void _more() {
    final next = _start + momentsThemesPerSet;
    setState(() => _start = next >= widget.themes.length ? 0 : next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = widget.themes.skip(_start).take(momentsThemesPerSet).toList();
    final activityName = switch (widget.activity) {
      MomentsThemeActivity.picturePairs => l10n.momentsPicturePairs,
      MomentsThemeActivity.lookTogether => l10n.commonLookTogether,
    };

    Widget card(int place) {
      if (place >= shown.length) return const SizedBox.shrink();
      final item = shown[place];
      return MomentsThemeCard(
        key: ValueKey('theme-card-$place'),
        label: item.name(l10n),
        image: item.scene,
        onTap: () => widget.onChoose(item),
      );
    }

    Widget row(int first) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: card(first)),
          const SizedBox(width: gmMTileGap),
          Expanded(child: card(first + 1)),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            padding: const EdgeInsets.all(gmMSheetMargin),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: viewport.maxHeight - gmMSheetMargin * 2,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: gmMSheetMaxWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: MomentsSecondaryButton(
                          label: l10n.commonBack,
                          icon: GmMIcon.arrowLeft,
                          onTap: widget.onBack,
                        ),
                      ),
                      const SizedBox(height: gmMBoxInset),
                      MomentsSheet(
                        children: [
                          MomentsCappedText(
                            activityName,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            cap: gmMCapSmall,
                          ),
                          const SizedBox(height: gmMStackTight),
                          Semantics(
                            header: true,
                            child: MomentsCappedText(
                              l10n.momentsChooseTheme,
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: scheme.onSurface,
                              ),
                              cap: gmMCapDisplay,
                            ),
                          ),
                          const SizedBox(height: gmMSheetInset),
                          row(0),
                          const SizedBox(height: gmMTileGap),
                          row(2),
                          const SizedBox(height: gmMSheetInset),
                          // On an iPad it stops at 400 and is centred.
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: gmMThemeMoreMaxWidth,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: MomentsOutlineButton(
                                  label: l10n.momentsMoreThemes,
                                  icon: GmMIcon.refresh,
                                  onTap: _more,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
