part of 'moments_widgets.dart';

/// A few words side by side of which one is chosen (`Player/Style row`): the
/// kind of picture above the themes. Choosing changes colours only; nothing
/// moves or grows.
///
/// All in one row while the system text is below 130% and every word fits on
/// one line, long words in wider cells; two in a row otherwise. The whole
/// height of a cell takes touches, 56 at least, while its pill is drawn 4
/// inside.
class MomentsSegmentRow extends StatelessWidget {
  const new({
    required this.labels,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final List<String> labels;

  /// Which of [labels] is chosen.
  final int selected;
  final ValueChanged<int> onSelect;

  /// Around the pill of a cell, on the side of each.
  static const double _inset = gmMLedge;

  /// What a word has at least on each side inside its pill for all cells to
  /// be the same.
  static const double _wordRoom = gmMStack;

  static TextStyle? _style(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall;

  /// How wide each label's cell is in one row of [width]: all the same while
  /// every word has [_wordRoom] beside it, otherwise by the length of the
  /// words with the same room beside each. Which one is chosen makes no
  /// difference. Null when they do not fit in one row.
  static List<double>? _oneRow(
    BuildContext context,
    List<String> labels,
    double width,
  ) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (scale >= gmMCarerStackedScale) return null;
    final words = [
      for (final label in labels)
        momentsLineWidth(context, label, _style(context), gmMCapSmall) +
            2 * _inset,
    ];
    final whole = width - _inset;
    final same = whole / labels.length;
    if (words.every((word) => word + 2 * _wordRoom - _inset <= same)) {
      return [for (final _ in labels) same];
    }
    double sum(List<double> widths) => widths.reduce((a, b) => a + b);
    final share = (whole - sum(words)) / labels.length;
    if (share >= 0 && words.every((word) => word + share >= gmTargetPrimary)) {
      return [for (final word in words) word + share];
    }
    // A very short word still has a cell wide enough to tap.
    final needs = [for (final word in words) math.max(gmTargetPrimary, word)];
    final spare = (whole - sum(needs)) / labels.length;
    return spare < 0 ? null : [for (final need in needs) need + spare];
  }

  /// The widths of the cells of one line of the row.
  static List<double> _widths(
    BuildContext context,
    List<String> labels,
    double width,
  ) {
    final perRow = math.min(2, labels.length);
    return _oneRow(context, labels, width) ??
        List.filled(perRow, (width - _inset) / perRow);
  }

  static double _cellHeight(
    BuildContext context,
    List<String> labels,
    List<double> widths,
  ) => [
    gmTargetPrimary,
    for (final (index, label) in labels.indexed)
      momentsTextHeight(
            context,
            label,
            _style(context),
            gmMCapSmall,
            widths[index % widths.length] - 2 * _inset,
          ) +
          4 * _inset,
  ].reduce(math.max);

  /// How tall the row is on a page [width] wide.
  static double heightOf(
    BuildContext context,
    List<String> labels,
    double width,
  ) {
    final widths = _widths(context, labels, width);
    return (labels.length / widths.length).ceil() *
        _cellHeight(context, labels, widths);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scheme = Theme.of(context).colorScheme;
      final widths = _widths(context, labels, box.maxWidth);
      final perRow = widths.length;
      final height = _cellHeight(context, labels, widths);
      Widget cell(int index) {
        final chosen = index == selected;
        return KeyedSubtree(
          key: ValueKey('segment-$index'),
          child: _Pressable(
            // The same cream as the small text of the player area, so the
            // chosen one stands out without the white of a chosen picture.
            fill: chosen
                ? scheme.onSurfaceVariant
                : scheme.surfaceContainerHighest,
            pressedFill: chosen
                ? scheme.onSurfaceVariant
                : scheme.surfaceContainerHigh,
            onTap: () => onSelect(index),
            minHeight: height - 2 * _inset,
            minWidth: 0,
            faceInset: const EdgeInsets.symmetric(
              vertical: _inset,
              horizontal: _inset / 2,
            ),
            ringInside: true,
            selected: chosen,
            exclusive: true,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _inset / 2),
                child: MomentsCappedText(
                  labels[index],
                  style: _style(context)?.copyWith(
                    color: chosen ? scheme.onInverseSurface : scheme.onSurface,
                  ),
                  cap: gmMCapSmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      }

      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(gmTargetPrimary / 2),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset / 2),
          child: Column(
            children: [
              for (var from = 0; from < labels.length; from += perRow)
                SizedBox(
                  height: height,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, width) in widths.indexed)
                        SizedBox(
                          width: width,
                          child: from + i < labels.length
                              ? cell(from + i)
                              : null,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
