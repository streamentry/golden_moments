part of 'moments_widgets.dart';

/// How wide [label] is on one line in [style], as a button draws it: at the
/// system text size, up to [cap].
double momentsLineWidth(
  BuildContext context,
  String label,
  TextStyle? style,
  double cap,
) => _measure(context, label, style, cap).width;

/// How tall [label] is in [style] on lines [width] wide, as a button draws it.
double momentsTextHeight(
  BuildContext context,
  String label,
  TextStyle? style,
  double cap,
  double width,
) => _measure(context, label, style, cap, maxWidth: width).height;

/// The size [label] takes in [style] at the system text size (up to [cap]),
/// on one line or wrapped at [maxWidth].
Size _measure(
  BuildContext context,
  String label,
  TextStyle? style,
  double cap, {
  double maxWidth = double.infinity,
}) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textScaler: MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: cap / (style?.fontSize ?? cap)),
    textDirection: Directionality.of(context),
  )..layout(maxWidth: maxWidth);
  // A hair of room, so rounding never breaks a word.
  final size = Size(painter.width.ceilToDouble() + 1, painter.height);
  painter.dispose();
  return size;
}

/// One button of a [MomentsButtonRow].
class MomentsRowButton {
  const new({
    required this.label,
    required this.onTap,
    this.icon,
    this.main = false,
  });

  final String label;
  final VoidCallback? onTap;
  final GmMIcon? icon;

  /// The gold button of the screen; the others are outlined.
  final bool main;
}

/// One or two player buttons in one row, whatever the language or the text
/// size: the row never becomes a stack (DESIGN.md › Button rows).
///
/// While every label fits, the icon sits beside it; when one does not, every
/// button of the row puts its icon above its label. Two outlined buttons are
/// equally wide while both fit; beside a main button, or when only that lets
/// them fit, each is as wide as its words need.
///
/// It measures its words, so it holds no `LayoutBuilder` and can sit in a
/// `MomentsSceneLayout`. [width] is the room it gets; the width of a scene's
/// content when null.
class MomentsButtonRow extends StatelessWidget {
  const new(this.buttons, {super.key, this.width})
    : assert(buttons.length == 1 || buttons.length == 2, 'One or two buttons.');

  final List<MomentsRowButton> buttons;
  final double? width;

  static const double _inset = gmMStack + gmMStrokeControl;
  static const double _stackedInset = gmMStackTight + gmMStrokeControl;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final available = width ?? MomentsFormFactor.sceneContentWidth(size);
    // A wide phone keeps the main button's 400 cap.
    final total = MomentsFormFactor.of(size).isTablet
        ? available
        : math.min(available, gmMButtonMaxWidth);
    final style = Theme.of(context).textTheme.labelLarge;
    final room = total - (buttons.length - 1) * gmMStack;

    double inline(MomentsRowButton b) =>
        2 * _inset +
        (b.icon == null ? 0 : gmMIconSize + gmMStackTight) +
        momentsLineWidth(context, b.label, style, gmMCapButton);

    final needs = [for (final b in buttons) inline(b)];
    final sum = needs.reduce((a, b) => a + b);
    final hasMain = buttons.any((b) => b.main);
    final equal = room / buttons.length;
    final List<double> widths;
    final bool stacked;
    if (!hasMain && needs.every((need) => need <= equal)) {
      stacked = false;
      widths = [for (final _ in buttons) equal];
    } else if (sum <= room) {
      stacked = false;
      final spare = (room - sum) / buttons.length;
      widths = [for (final need in needs) need + spare];
    } else {
      stacked = true;
      widths = _stackedWidths(context, style, room);
    }

    return Align(
      heightFactor: 1,
      child: SizedBox(
        width: total,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gmMStack,
            children: [
              for (final (i, b) in buttons.indexed)
                Expanded(
                  flex: (widths[i] * 100).round(),
                  child: _button(context, b, widths[i], stacked: stacked),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Icon above label: shared by the longest word of each label, so a long
  /// word gets more of the row, within reason.
  List<double> _stackedWidths(
    BuildContext context,
    TextStyle? style,
    double room,
  ) {
    if (buttons.length == 1) return [room];
    final words = [
      for (final b in buttons)
        b.label
                .split(RegExp(r'\s+'))
                .map((w) => momentsLineWidth(context, w, style, gmMCapButton))
                .reduce(math.max) +
            2 * _stackedInset,
    ];
    final share = (words[0] / (words[0] + words[1])).clamp(0.4, 0.6);
    return [room * share, room * (1 - share)];
  }

  Widget _button(
    BuildContext context,
    MomentsRowButton b,
    double width, {
    required bool stacked,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final color = b.main ? scheme.onPrimary : scheme.onSurfaceVariant;
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: color);
    final mark = b.icon == null ? null : MomentsIcon(b.icon!, color: color);
    final content = stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: gmMLedge,
            children: [
              ?mark,
              MomentsCappedText(
                b.label,
                style: style,
                cap: gmMCapButton,
                textAlign: TextAlign.center,
                wordRoom: width - 2 * _stackedInset,
              ),
            ],
          )
        : _IconLabel(
            label: b.label,
            icon: b.icon,
            style: style,
            cap: gmMCapButton,
            color: color,
          );
    final padding = EdgeInsets.symmetric(
      horizontal: stacked ? gmMStackTight : gmMStack,
      vertical: stacked ? gmMButtonGap : gmMStackTight,
    );
    final radius = stacked ? gmMRadiusTile : null;
    if (b.main) {
      return _Pressable(
        fill: scheme.primary,
        pressedFill: scheme.primaryContainer,
        edge: gmMPlayerActionEdge,
        onTap: b.onTap,
        radius: radius,
        minHeight: gmTargetHero,
        padding: padding,
        child: Center(child: content),
      );
    }
    final button = _Pressable(
      fill: scheme.surfaceContainerHigh,
      pressedFill: scheme.surface,
      outline: color,
      onTap: b.onTap,
      radius: radius,
      padding: padding,
      child: Center(child: content),
    );
    if (!buttons.any((other) => other.main)) return button;
    // Level with the face of the main button beside it, not with its ledge.
    const inset = (gmTargetHero - gmTargetPrimary) / 2;
    return Padding(
      padding: const EdgeInsets.only(top: inset, bottom: inset + gmMLedge),
      child: button,
    );
  }
}

/// The way out of a player screen, at its top start: a pill with an icon and
/// the name of where it goes ("Home", "All pictures"), never just "Back".
class MomentsExitButton extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String label;
  final GmMIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: MomentsSecondaryButton(label: label, icon: icon, onTap: onTap),
  );
}

/// The rounds of a session as dots: a filled dot is a round finished or the
/// one being played ("● ● ○"). Decoration only; words beside it say the same.
class MomentsRoundDots extends StatelessWidget {
  const new({required this.current, required this.total, super.key});

  final int current;
  final int total;

  /// How wide the dots are together.
  static double widthOf(int total) =>
      total * gmMStack + (total - 1) * gmMStackTight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: gmMStackTight,
        children: [
          for (var i = 0; i < total; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current ? scheme.primary : null,
                border: Border.all(
                  color: i < current ? scheme.primary : scheme.onSurfaceVariant,
                  width: gmMStrokeControl,
                ),
              ),
              child: const SizedBox.square(dimension: gmMStack),
            ),
        ],
      ),
    );
  }
}

/// How a [MomentsPlayBar] fits its line.
enum _BarForm { inline, dotsAbove, iconAbove }

/// The top of a board: Take a break at the start and, in a session, which
/// round this is at the end, as dots and "1 of 3" with no frame round them.
///
/// Always one row. Where it is too narrow the dots go above their words
/// first, then the pause icon above its label.
class MomentsPlayBar extends StatelessWidget {
  const new({
    required this.breakLabel,
    required this.onBreak,
    super.key,
    this.round,
    this.width,
  });

  final String breakLabel;
  final VoidCallback onBreak;
  final MomentsRound? round;

  /// The room it gets; needed only with a [round].
  final double? width;

  static _BarForm _form(
    BuildContext context,
    String breakLabel,
    MomentsRound? round,
    double width,
  ) {
    if (round == null) return _BarForm.inline;
    final text = Theme.of(context).textTheme;
    final button =
        2 * gmMSection +
        gmMIconSize +
        gmMButtonGap +
        momentsLineWidth(context, breakLabel, text.titleMedium, gmMCapLabel);
    final words = momentsLineWidth(
      context,
      round.label,
      text.labelSmall,
      gmMCapSmall,
    );
    final dots = MomentsRoundDots.widthOf(round.total);
    final room = width - button - gmMBoxInset - gmMStackTight;
    if (dots + gmMStack + words <= room) return _BarForm.inline;
    return math.max(dots, words) <= room
        ? _BarForm.dotsAbove
        : _BarForm.iconAbove;
  }

  /// How tall the bar's face is in [width], so a board can leave room for it.
  static double heightOf(
    BuildContext context, {
    required String breakLabel,
    required MomentsRound? round,
    required double width,
  }) {
    final style = Theme.of(context).textTheme.titleMedium;
    if (_form(context, breakLabel, round, width) != _BarForm.iconAbove) {
      final line = _measure(context, breakLabel, style, gmMCapLabel).height;
      return math.max(gmTargetPrimary, line + 2 * gmMStackTight);
    }
    final words = _measure(
      context,
      breakLabel,
      style,
      gmMCapLabel,
      maxWidth: _stackedRoom(context, round!, width),
    );
    return words.height + gmMIconSize + gmMLedge + 2 * gmMButtonGap;
  }

  /// The words' room in a Take a break with its icon above.
  static double _stackedRoom(
    BuildContext context,
    MomentsRound round,
    double width,
  ) {
    final progress = math.max(
      MomentsRoundDots.widthOf(round.total),
      momentsLineWidth(
        context,
        round.label,
        Theme.of(context).textTheme.labelSmall,
        gmMCapSmall,
      ),
    );
    return width - progress - gmMBoxInset - gmMStackTight - 2 * gmMBoxInset;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final round = this.round;
    final room = width ?? double.infinity;
    assert(round == null || width != null, 'A round needs the width.');
    final form = _form(context, breakLabel, round, room);
    final Widget button;
    if (form == _BarForm.iconAbove) {
      button = _Pressable(
        fill: scheme.surface,
        pressedFill: scheme.surfaceContainerHigh,
        edge: scheme.surfaceContainerHigh,
        onTap: onBreak,
        radius: gmMRadiusTile,
        padding: const EdgeInsets.symmetric(
          horizontal: gmMBoxInset,
          vertical: gmMButtonGap,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: gmMLedge,
          children: [
            MomentsIcon(GmMIcon.pause, color: scheme.onSurface),
            MomentsCappedText(
              breakLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurface,
              ),
              cap: gmMCapLabel,
              textAlign: TextAlign.center,
              wordRoom: _stackedRoom(context, round!, room),
            ),
          ],
        ),
      );
    } else {
      button = MomentsSecondaryButton(
        label: breakLabel,
        icon: GmMIcon.pause,
        onTap: onBreak,
      );
    }
    if (round == null) return Row(children: [Flexible(child: button)]);
    final dots = MomentsRoundDots(current: round.current, total: round.total);
    final words = MomentsCappedText(
      round.label,
      style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurface),
      cap: gmMCapSmall,
    );
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: button,
          ),
        ),
        const SizedBox(width: gmMBoxInset),
        // Level with the button's face, not its ledge, and a little further
        // in than the pill: it has no edge of its own.
        Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: gmMLedge,
            end: gmMStackTight,
          ),
          child: Semantics(
            label: round.spoken,
            excludeSemantics: true,
            child: form == _BarForm.inline
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: gmMStack,
                    children: [dots, words],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: gmMLedge,
                    children: [dots, words],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Which round of a session this is, for [MomentsPlayBar].
class MomentsRound {
  const new({
    required this.current,
    required this.total,
    required this.label,
    required this.spoken,
  });

  final int current;
  final int total;

  /// "1 of 3": the dots say it is a round.
  final String label;

  /// "Round 1 of 3", for screen readers.
  final String spoken;
}
