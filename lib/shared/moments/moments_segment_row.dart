part of 'moments_widgets.dart';

/// A few words side by side of which one is chosen (`Player/Style row`): the
/// kind of picture above the themes. Choosing changes colours only; nothing
/// moves or grows.
///
/// All in one row while the system text is below 130% and every word is on
/// one line; two in a row otherwise. The whole height of a cell takes
/// touches, 56 at least, while its pill is drawn 4 inside.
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

  static TextStyle? _style(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall;

  /// How many cells one row of [width] has.
  static int _perRow(BuildContext context, List<String> labels, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (scale >= gmMCarerStackedScale) return math.min(2, labels.length);
    final room = _textRoom(width, labels.length);
    final fits = labels.every(
      (label) =>
          momentsLineWidth(context, label, _style(context), gmMCapSmall) <=
          room,
    );
    return fits ? labels.length : math.min(2, labels.length);
  }

  static double _textRoom(double width, int perRow) =>
      (width - _inset) / perRow - _inset - gmMStackTight;

  static double _cellHeight(
    BuildContext context,
    List<String> labels,
    double width,
    int perRow,
  ) => [
    gmTargetPrimary,
    for (final label in labels)
      momentsTextHeight(
            context,
            label,
            _style(context),
            gmMCapSmall,
            _textRoom(width, perRow),
          ) +
          4 * _inset,
  ].reduce(math.max);

  /// How tall the row is on a page [width] wide.
  static double heightOf(
    BuildContext context,
    List<String> labels,
    double width,
  ) {
    final perRow = _perRow(context, labels, width);
    return (labels.length / perRow).ceil() *
        _cellHeight(context, labels, width, perRow);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scheme = Theme.of(context).colorScheme;
      final perRow = _perRow(context, labels, box.maxWidth);
      final height = _cellHeight(context, labels, box.maxWidth, perRow);
      Widget cell(int index) {
        final chosen = index == selected;
        return Semantics(
          key: ValueKey('segment-$index'),
          inMutuallyExclusiveGroup: true,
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
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: gmMStackTight / 2,
                ),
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
                      for (var i = from; i < from + perRow; i++)
                        Expanded(
                          child: i < labels.length
                              ? cell(i)
                              : const SizedBox.shrink(),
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
