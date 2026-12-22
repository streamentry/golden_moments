import 'dart:math' as math;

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
    // The first four say only the activity; a later set also says which
    // themes these are ("Picture pairs · 5–8 of 8").
    final kicker = _start == 0
        ? activityName
        : l10n.momentsThemesRange(
            activityName,
            _start + 1,
            _start + shown.length,
            widget.themes.length,
          );
    final phone = !MomentsFormFactor.from(context).isTablet;

    Widget card(int place, {bool expand = false, int labelLines = 2}) {
      if (place >= shown.length) return const SizedBox.shrink();
      final item = shown[place];
      return MomentsThemeCard(
        key: ValueKey('theme-card-$place'),
        label: item.name(l10n),
        image: item.scene,
        expand: expand,
        labelLines: labelLines,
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

    final heading = <Widget>[
      MomentsCappedText(
        kicker,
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
    ];
    // On an iPad it stops at 400 and is centred.
    final more = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: gmMThemeMoreMaxWidth),
        child: SizedBox(
          width: double.infinity,
          child: MomentsOutlineButton(
            label: l10n.momentsMoreThemes,
            icon: GmMIcon.refresh,
            onTap: _more,
          ),
        ),
      ),
    );
    final back = Align(
      alignment: AlignmentDirectional.centerStart,
      child: MomentsSecondaryButton(
        label: l10n.commonBack,
        icon: GmMIcon.arrowLeft,
        onTap: widget.onBack,
      ),
    );

    if (phone) {
      return Scaffold(
        backgroundColor: scheme.surfaceContainerLowest,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  gmMBoxInset,
                  gmMSheetMargin,
                  gmMBoxInset,
                  gmMSheetInset,
                ),
                child: back,
              ),
            ),
            // As in the hi-fi: a sheet from edge to edge that reaches the
            // bottom of the screen, the four cards sharing its height.
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(gmMRadiusSheet),
                  ),
                ),
                child: Builder(
                  builder: (context) => Padding(
                    // As the hi-fi: More themes 34 above the screen's edge,
                    // never closer than the sheet's own inset.
                    padding: EdgeInsets.fromLTRB(
                      gmMSheetInset,
                      gmMSheetInset,
                      gmMSheetInset,
                      math.max(
                        gmMSheetInset,
                        MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...heading,
                        const SizedBox(height: gmMSheetInset),
                        Expanded(
                          child: _PhoneGrid(
                            labels: [for (final t in shown) t.name(l10n)],
                            card: card,
                            labelStyle: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: gmMSheetInset),
                        more,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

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
                      back,
                      const SizedBox(height: gmMBoxInset),
                      MomentsSheet(
                        children: [
                          ...heading,
                          const SizedBox(height: gmMSheetInset),
                          row(0),
                          const SizedBox(height: gmMTileGap),
                          row(2),
                          const SizedBox(height: gmMSheetInset),
                          more,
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

/// The phone's 2 × 2 grid: two rows share the height they are given and
/// each picture fills its card. A row keeps as many lines of name as its
/// longer name needs. When the height is too small for pictures of at least
/// a tile (a short phone or large text), the grid scrolls with square
/// pictures instead.
class _PhoneGrid extends StatelessWidget {
  const new({
    required this.labels,
    required this.card,
    required this.labelStyle,
  });

  final List<String> labels;
  final Widget Function(int place, {bool expand, int labelLines}) card;
  final TextStyle? labelStyle;

  int _lines(BuildContext context, int first, double width) {
    final style = labelStyle;
    final size = style?.fontSize ?? gmMCapLabel;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: gmMCapLabel / size);
    var most = 1;
    for (final label in labels.skip(first).take(2)) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textAlign: TextAlign.center,
        textScaler: scaler,
      )..layout(maxWidth: width);
      most = math.max(most, painter.computeLineMetrics().length);
      painter.dispose();
    }
    return most;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cardWidth = (box.maxWidth - gmMTileGap) / 2;
        final textWidth = cardWidth - gmMTileInset * 2;
        final top = _lines(context, 0, textWidth);
        final bottom = _lines(context, 2, textWidth);
        final scaler = MediaQuery.textScalerOf(context);
        final lineHeight =
            scaler.scale(labelStyle?.fontSize ?? gmMCapLabel) *
            (labelStyle?.height ?? 1.2);
        // The card's own room around its picture: inset, gap, name, ledge.
        double chrome(int lines) =>
            gmMTileInset * 2 + gmMStackTight + lineHeight * lines + gmMLedge;
        final rowHeight = (box.maxHeight - gmMTileGap) / 2;
        final fits = rowHeight - chrome(math.max(top, bottom)) >= gmMTileMin;
        Widget line(int first, int lines, {required bool expand}) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: card(first, expand: expand, labelLines: lines),
            ),
            const SizedBox(width: gmMTileGap),
            Expanded(
              child: card(first + 1, expand: expand, labelLines: lines),
            ),
          ],
        );
        if (fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: line(0, top, expand: true)),
              const SizedBox(height: gmMTileGap),
              Expanded(child: line(2, bottom, expand: true)),
            ],
          );
        }
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(child: line(0, top, expand: false)),
              const SizedBox(height: gmMTileGap),
              IntrinsicHeight(child: line(2, bottom, expand: false)),
            ],
          ),
        );
      },
    );
  }
}
