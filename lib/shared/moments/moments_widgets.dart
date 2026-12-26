import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_foil.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:golden_moments/shared/moments/moments_motion.dart';
import 'package:material_ui/material_ui.dart';

part 'moments_button_row.dart';
part 'moments_carer_parts.dart';
part 'moments_segment_row.dart';

// ── Shared building blocks ──────────

/// Press-feedback duration: zero when the system asks for reduced motion.
Duration _feedback(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: gmMDurationFeedback);

/// The player area runs a dark color scheme; the carer area a light one.
bool _isPlayer(BuildContext context) =>
    Theme.of(context).colorScheme.brightness == Brightness.dark;

/// Text that follows the system text size up to its role's Dynamic Type cap
/// (`gmMCap…`). It never truncates: long text wraps and the parent grows.
///
/// With [carer] the text follows the carer-area policy instead: every role
/// scales as far as body text does ([gmMCarerTextScaleMax]), so a title is
/// never smaller than the rows under it, but never so far that one of its
/// words would not fit the line, so a word is never split in the middle. It
/// measures its width, so it cannot sit in an intrinsic-size parent.
///
/// Where the caller knows the width the text gets, [wordRoom] gives the
/// player area the same rule: the text is drawn smaller, down to the text
/// floor, until its longest word fits.
class MomentsCappedText extends StatelessWidget {
  const new(
    this.data, {
    super.key,
    required this.style,
    required this.cap,
    this.textAlign,
    this.carer = false,
    this.wordRoom,
  });

  final String data;
  final TextStyle? style;
  final double cap;
  final TextAlign? textAlign;
  final bool carer;
  final double? wordRoom;

  @override
  Widget build(BuildContext context) {
    final size = style?.fontSize ?? gmMCapSmall;
    final base = cap / size;
    if (!carer) {
      if (wordRoom case final room?) {
        final wanted = MediaQuery.textScalerOf(context).scale(size) / size;
        final fit = _wholeWordFactor(
          data,
          style,
          room,
          Directionality.of(context),
        );
        final factor = math.max(gmMTextFloor / size, fit);
        return Text(
          data,
          style: style,
          textAlign: textAlign,
          textScaler: TextScaler.linear(
            math.min(math.min(wanted, base), factor),
          ),
        );
      }
      return Text(
        data,
        style: style,
        textAlign: textAlign,
        textScaler: MediaQuery.textScalerOf(context)
            .clamp(maxScaleFactor: base),
      );
    }
    final policy = math.max(base, gmMCarerTextScaleMax);
    return LayoutBuilder(
      builder: (context, box) {
        var factor = policy;
        if (box.hasBoundedWidth) {
          final fit = _wholeWordFactor(
            data,
            style,
            box.maxWidth,
            Directionality.of(context),
          );
          factor = math.min(factor, math.max(1, fit));
        }
        return Text(
          data,
          style: style,
          textAlign: textAlign,
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: factor),
        );
      },
    );
  }
}

/// Scripts written without spaces between words, whose lines break inside a
/// run of letters: what stands between two spaces is not one word there.
final RegExp _breaksAnywhere = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}'
  r'\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}]',
  unicode: true,
);

/// How many times larger than its natural size the longest word of [text]
/// can be drawn and still fit [width].
double _wholeWordFactor(
  String text,
  TextStyle? style,
  double width,
  TextDirection direction,
) {
  var widest = 1.0;
  for (final word in text.split(RegExp(r'\s+'))) {
    if (word.isEmpty || _breaksAnywhere.hasMatch(word)) continue;
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: direction,
      textScaler: TextScaler.noScaling,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  // A little room, so a word that only just fits is never split by rounding.
  return width / widest * 0.96;
}

/// Whether every word of [names] fits [width] in [style] without being drawn
/// smaller than the text floor.
bool momentsWordsFit(
  BuildContext context,
  Iterable<String> names,
  TextStyle? style,
  double width,
) {
  final least = gmMTextFloor / (style?.fontSize ?? gmMCapSmall);
  final direction = Directionality.of(context);
  return names.every(
    (name) => _wholeWordFactor(name, style, width, direction) >= least,
  );
}

/// The height of the tallest of [names] under a picture [width] wide, as
/// [MomentsPictureTile] draws them, so every tile of a board keeps the same
/// room.
double momentsNamesHeight(
  BuildContext context,
  Iterable<String> names,
  double width,
) {
  final style = Theme.of(context).textTheme.titleMedium;
  final size = style?.fontSize ?? gmMCapSmall;
  final wanted = MediaQuery.textScalerOf(context).scale(size) / size;
  final direction = Directionality.of(context);
  var tallest = 0.0;
  for (final name in names) {
    final whole = _wholeWordFactor(name, style, width, direction);
    final painter = TextPainter(
      text: TextSpan(text: name, style: style),
      textDirection: direction,
      textAlign: TextAlign.center,
      textScaler: TextScaler.linear(
        math.min(
          math.min(wanted, gmMCapLabel / size),
          math.max(gmMTextFloor / size, whole),
        ),
      ),
    )..layout(maxWidth: width);
    tallest = math.max(tallest, painter.height);
    painter.dispose();
  }
  return tallest;
}

/// One pressable block: fill, optional 4 pt solid ledge, optional outline,
/// colour-only press feedback, keyboard focus ring and button semantics.
///
/// The ledge is a hard, unblurred shadow offset by [gmMLedge], with the same
/// space reserved below the block, so the block grows with its content.
class _Pressable extends StatefulWidget {
  const new({
    required this.fill,
    required this.pressedFill,
    required this.onTap,
    required this.child,
    this.edge,
    this.outline,
    this.outlineWidth = gmMStrokeControl,
    this.radius,
    this.minHeight = gmTargetPrimary,
    this.minWidth = gmTargetPrimary,
    this.padding = EdgeInsets.zero,
    this.ringInside = false,
    this.selected,
    this.exclusive = false,
    this.toggled,
    this.semanticsLabel,
    this.excludeChildSemantics = false,
    this.foreground,
    this.faceInset = EdgeInsets.zero,
  });

  final Color fill;
  final Color pressedFill;
  final VoidCallback? onTap;
  final Widget child;
  final Color? edge;
  final Color? outline;
  final double outlineWidth;

  /// Corner radius; null draws a pill.
  final double? radius;
  final double minHeight;
  final double minWidth;
  final EdgeInsetsGeometry padding;

  /// Draws the focus ring inside the block (rows inside a clipped card).
  final bool ringInside;
  final bool? selected;

  /// One of a few of which only one is [selected].
  final bool exclusive;

  /// Set for a switch: it is announced as on or off, not as a button.
  final bool? toggled;
  final String? semanticsLabel;
  final bool excludeChildSemantics;

  /// Painted over the face, sinking with it (the foil edge of a card back).
  final CustomPainter? foreground;

  /// How far the face is drawn inside the area that takes touches.
  final EdgeInsets faceInset;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _focused = false;

  /// 0 at rest, 1 sunk onto the ledge. Driven by the finger, never a timer.
  late final AnimationController _sink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: gmMDurationFeedback),
  );

  @override
  void dispose() {
    _sink.dispose();
    super.dispose();
  }

  bool _sinks(BuildContext context) =>
      widget.edge != null && !MediaQuery.disableAnimationsOf(context);

  void _setPressed(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
  }

  void _down() {
    _setPressed(true);
    if (_sinks(context)) _sink.forward();
  }

  /// A quick tap still sinks all the way before it comes back up, so the
  /// press is felt even when the finger lifts at once.
  void _up() {
    _setPressed(false);
    if (!_sinks(context)) return;
    _sink.forward().whenCompleteOrCancel(() {
      if (mounted && !_pressed) _sink.reverse();
    });
  }

  void _cancel() {
    _setPressed(false);
    _sink.reverse();
  }

  ShapeBorder _shape(BorderSide side) => widget.radius == null
      ? StadiumBorder(side: side)
      : RoundedRectangleBorder(
          side: side,
          borderRadius: BorderRadius.circular(widget.radius!),
        );

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final outline = widget.outline;
    final side = outline == null
        ? BorderSide.none
        : BorderSide(color: outline, width: widget.outlineWidth);
    final edge = widget.edge;

    Widget face = AnimatedContainer(
      duration: _feedback(context),
      curve: gmMCurve,
      constraints: BoxConstraints(
        minHeight: widget.minHeight,
        minWidth: widget.minWidth,
      ),
      padding: widget.padding,
      decoration: ShapeDecoration(
        color: _pressed && enabled ? widget.pressedFill : widget.fill,
        shape: _shape(side),
      ),
      child: widget.child,
    );
    final foreground = widget.foreground;
    if (foreground != null) {
      face = CustomPaint(foregroundPainter: foreground, child: face);
    }

    if (edge != null) {
      // The ledge stays put behind the face; held, the face sinks onto it
      // and covers it (DESIGN.md › Motion). With Reduce Motion only the
      // colour changes.
      face = Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: _shape(BorderSide.none),
                shadows: [
                  BoxShadow(color: edge, offset: const Offset(0, gmMLedge)),
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _sink,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, gmMCurve.transform(_sink.value) * gmMLedge),
              child: child,
            ),
            child: face,
          ),
        ],
      );
    }

    if (_focused) {
      face = CustomPaint(
        foregroundPainter: _FocusRingPainter(
          color: _isPlayer(context)
              ? gmMPlayerFocus
              : Theme.of(context).colorScheme.secondary,
          shape: _shape(BorderSide.none),
          inside: widget.ringInside,
        ),
        child: face,
      );
    }

    if (widget.faceInset != EdgeInsets.zero) {
      face = Padding(padding: widget.faceInset, child: face);
    }

    face = Semantics(
      container: true,
      button: widget.toggled == null,
      enabled: enabled,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.exclusive ? true : null,
      toggled: widget.toggled,
      label: widget.semanticsLabel,
      excludeSemantics: widget.excludeChildSemantics,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _down() : null,
        onTapUp: enabled ? (_) => _up() : null,
        onTapCancel: enabled ? _cancel : null,
        excludeFromSemantics: true,
        child: face,
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: edge == null ? 0 : gmMLedge),
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onTap?.call(),
          ),
        },
        child: face,
      ),
    );
  }
}

/// Keyboard focus: a 4 pt ring with a 3 pt gap, outside the block by default.
class _FocusRingPainter extends CustomPainter {
  const new({required this.color, required this.shape, required this.inside});

  final Color color;
  final ShapeBorder shape;
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    const offset = gmMStrokeFocusGap + gmMStrokeFocus / 2;
    final rect = inside
        ? (Offset.zero & size).deflate(offset)
        : (Offset.zero & size).inflate(offset);
    canvas.drawPath(
      shape.getOuterPath(rect),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = gmMStrokeFocus,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.color != color || old.shape != shape || old.inside != inside;
}

/// Icon and label side by side; the label wraps rather than overflowing.
class _IconLabel extends StatelessWidget {
  const new({
    required this.label,
    required this.style,
    required this.cap,
    required this.color,
    this.icon,
    this.gap = gmMStackTight,
  });

  final String label;
  final TextStyle? style;
  final double cap;
  final Color color;
  final GmMIcon? icon;
  final double gap;

  @override
  Widget build(BuildContext context) {
    // A forward arrow follows its word ("Next →"); every other icon leads.
    final trailing = icon == GmMIcon.arrowRight || icon == GmMIcon.chevronRight;
    final mark = icon == null ? null : MomentsIcon(icon!, color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mark != null && !trailing) ...[mark, SizedBox(width: gap)],
        Flexible(
          child: MomentsCappedText(
            label,
            style: style?.copyWith(color: color),
            cap: cap,
            textAlign: TextAlign.center,
          ),
        ),
        if (mark != null && trailing) ...[SizedBox(width: gap), mark],
      ],
    );
  }
}

// ── Player buttons and chips ──────────

/// The one main player action ("Start"): gold pill with an amber ledge.
///
/// At least 64 high, full width up to 400 so it never stretches on iPad.
class MomentsPrimaryButton extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.onTap,
    this.icon,
    this.minHeight = gmTargetHero,
  });

  final String label;
  final VoidCallback? onTap;
  final GmMIcon? icon;

  /// The least height of the face: more than 64 only where the button must
  /// stay as tall as with a longer label it has at other times.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // On a tablet the column is already narrow (at most 560) and every button
    // in it is the column's full width, as on iPhone. A wide phone (landscape)
    // keeps the 400 cap; Align loosens a parent's stretch so it holds.
    final tablet = MomentsFormFactor.from(context).isTablet;
    return Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: tablet ? double.infinity : gmMButtonMaxWidth,
        ),
        child: SizedBox(
          width: double.infinity,
          child: _Pressable(
            fill: scheme.primary,
            pressedFill: scheme.primaryContainer,
            edge: gmMPlayerActionEdge,
            onTap: onTap,
            minHeight: minHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: gmMSheetInset,
              vertical: gmMStackTight,
            ),
            child: Center(
              child: _IconLabel(
                label: label,
                icon: icon,
                gap: gmMButtonGap,
                style: Theme.of(context).textTheme.labelLarge,
                cap: gmMCapButton,
                color: scheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A player control during play, such as "Take a break".
///
/// Sheet-green pill with a raised-green ledge, icon and label, at least 56
/// high.
class MomentsSecondaryButton extends StatelessWidget {
  const new({required this.label, required this.icon, super.key, this.onTap});

  final String label;
  final GmMIcon icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.surfaceContainerHigh,
      edge: scheme.surfaceContainerHigh,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: gmMSection,
        vertical: gmMStackTight,
      ),
      child: Center(
        widthFactor: 1,
        child: _IconLabel(
          label: label,
          icon: icon,
          gap: gmMButtonGap,
          style: Theme.of(context).textTheme.titleMedium,
          cap: gmMCapLabel,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

/// A quiet secondary action ("Hide"): a 2 pt outline in the area's text
/// colour, no fill, at least 56 high. Works in both areas.
///
/// The label is as large as a filled button's; [compact] keeps the small
/// label for a control that sits beside text ("Hide", "Show").
class MomentsOutlineButton extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.onTap,
    this.icon,
    this.compact = false,
    this.alternative,
  });

  final String label;
  final VoidCallback? onTap;
  final GmMIcon? icon;
  final bool compact;

  /// The other label of a button that changes its words ("Show" for "Hide"):
  /// it keeps the room of the wider one, so a touch never changes its size.
  final String? alternative;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final player = _isPlayer(context);
    final color = player ? scheme.onSurfaceVariant : scheme.primary;
    // The same label size and weight as the filled button.
    final style = compact
        ? Theme.of(context).textTheme.labelSmall
        : Theme.of(context).textTheme.labelLarge;
    final cap = compact ? gmMCapSmall : gmMCapButton;
    final other = alternative;
    return _Pressable(
      minWidth: other == null
          ? gmTargetPrimary
          : math.max(
              gmTargetPrimary,
              2 * (gmMChipInsetX + gmMStrokeControl) +
                  (icon == null ? 0 : gmMIconSize + gmMStackTight) +
                  math.max(
                    momentsLineWidth(context, label, style, cap),
                    momentsLineWidth(context, other, style, cap),
                  ),
            ),
      fill: player ? scheme.surfaceContainerHigh : scheme.surface,
      pressedFill: player ? scheme.surface : scheme.primaryContainer,
      outline: color,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: gmMChipInsetX,
        vertical: gmMStackTight,
      ),
      child: Center(
        widthFactor: 1,
        child: _IconLabel(
          label: label,
          icon: icon,
          style: style,
          cap: cap,
          color: color,
        ),
      ),
    );
  }
}

/// A player chip. With [onTap] it is a button ("For carers": ledge, at least
/// 56 high); without it, a status label ("Round 1 of 3": no ledge, at least
/// 48 high, not announced as a button).
class MomentsChip extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.icon,
    this.onTap,
    this.minHeight = gmTargetMin,
  });

  final String label;
  final GmMIcon? icon;
  final VoidCallback? onTap;

  /// The least height of a status chip (a button is at least 56 anyway), so
  /// it can match the button it sits beside.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Center(
      widthFactor: 1,
      child: _IconLabel(
        label: label,
        icon: icon,
        style: Theme.of(context).textTheme.labelSmall,
        cap: gmMCapSmall,
        color: scheme.onSurface,
      ),
    );
    const padding = EdgeInsets.symmetric(
      horizontal: gmMChipInsetX,
      vertical: gmMStackTight,
    );
    if (onTap == null) {
      return Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        decoration: ShapeDecoration(
          color: scheme.surface,
          shape: const StadiumBorder(),
        ),
        child: content,
      );
    }
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.surfaceContainerHigh,
      edge: scheme.outlineVariant,
      onTap: onTap,
      padding: padding,
      child: content,
    );
  }
}

/// A round icon-only player button (Close, Look closer): sheet green with a
/// raised-green ledge, 64 across, announced as a button named by [label].
///
/// [outlined] draws it as the outlined button beside a main one (Previous):
/// raised green in a 2 pt outline, without the ledge.
class MomentsRoundIconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.outlined = false,
  });

  final GmMIcon icon;

  /// The spoken name; the icon is silent.
  final String label;
  final VoidCallback? onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = outlined ? scheme.onSurfaceVariant : scheme.onSurface;
    return _Pressable(
      fill: outlined ? scheme.surfaceContainerHigh : scheme.surface,
      pressedFill: outlined ? scheme.surface : scheme.surfaceContainerHigh,
      edge: outlined ? null : scheme.surfaceContainerHigh,
      outline: outlined ? color : null,
      onTap: onTap,
      minHeight: gmTargetHero,
      minWidth: gmTargetHero,
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Center(widthFactor: 1, child: MomentsIcon(icon, color: color)),
    );
  }
}

// ── Player surfaces ──────────

/// The green player sheet that holds a screen's content.
///
/// Radius 48 on every corner, or on the top corners only with [topOnly].
/// Children stack in a column inset by 24.
class MomentsSheet extends StatelessWidget {
  const new({required this.children, super.key, this.topOnly = false});

  final List<Widget> children;
  final bool topOnly;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(gmMRadiusSheet);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: topOnly
            ? const BorderRadius.vertical(top: radius)
            : const BorderRadius.all(radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(gmMSheetInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// How a [MomentsPictureTile] is shown.
enum MomentsTileState {
  /// Resting: dark tile, picture and white label.
  idle,

  /// Picked but not yet matched (one tile, or both after a mismatch): white
  /// tile and dark label. No badge: a tick means matched only.
  selected,

  /// Part of a found pair: the picture dimmed and a gold tick badge, so a
  /// match is never shown by colour alone.
  matched,

  /// Faded by the optional idle hint; still visible and tappable.
  dimmed,

  /// The picture is hidden; neither the picture nor its name is shown.
  faceDown,
}

/// A picture tile for pairs and look-together boards.
///
/// It fills the space its parent gives (at least 120 × 120): a square
/// picture on paper above a wrapping 19/700 label. The caller supplies a
/// localized [semanticsLabel] that already describes the state; for a
/// face-down tile it must not contain the picture name.
class MomentsPictureTile extends StatelessWidget {
  const new({
    required this.label,
    required this.image,
    required this.state,
    required this.semanticsLabel,
    super.key,
    this.onTap,
    this.foil = false,
    this.nameRoom,
    this.small = false,
    this.fit = BoxFit.contain,
    this.onImageError,
  });

  final String label;
  final ImageProvider? image;

  /// The app's own pictures are square. A family photo fills the tile
  /// ([BoxFit.cover]) and is cropped to it, keeping more of the top of an
  /// upright photo, where faces usually are.
  final BoxFit fit;

  /// The picture cannot be shown. Called after the frame, and again each time
  /// the tile is built.
  final VoidCallback? onImageError;
  final MomentsTileState state;
  final String semanticsLabel;
  final VoidCallback? onTap;

  /// The scene has its own sound and movement: face down, the card back
  /// gets the foil edge and sheen (DESIGN.md › Pictures with sound and
  /// movement). Face up the tile is unchanged.
  final bool foil;

  /// The height kept for the name under the picture, the same for every tile
  /// of a board ([momentsNamesHeight]). Null shows no name: the picture fills
  /// the tile, and the name is only spoken.
  final double? nameRoom;

  /// A tile of a board with many: tighter corners.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final outer = small ? gmMRadiusBoardTileSmall : gmMRadiusBoardTile;
    final inner = outer - gmMBoardTileInset;
    final scheme = Theme.of(context).colorScheme;
    final faceDown = state == MomentsTileState.faceDown;
    final selected = state == MomentsTileState.selected;
    final labelColor = selected ? scheme.onInverseSurface : scheme.onSurface;

    final matched = state == MomentsTileState.matched;
    Widget picture = ClipRRect(
      borderRadius: BorderRadius.circular(inner),
      child: ColoredBox(
        color: faceDown ? gmMPlayerCardBack : gmMPlayerTextSecondary,
        child: faceDown
            ? CustomPaint(
                painter: _TileBackPainter(
                  panel: gmMPlayerCardBack,
                  line: scheme.surface,
                  gold: scheme.primary,
                  sheen: foil,
                  radius: inner,
                ),
                child: const SizedBox.expand(),
              )
            : image == null
            ? const SizedBox.expand()
            : Image(
                image: image!,
                fit: fit,
                alignment: fit == BoxFit.cover
                    ? const Alignment(0, gmMPhotoTileAlignY)
                    : Alignment.center,
                excludeFromSemantics: true,
                // A missing photo leaves plain paper, never a broken image.
                errorBuilder: (_, _, _) {
                  if (onImageError case final report?) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => report(),
                    );
                  }
                  return const SizedBox.expand();
                },
              ),
      ),
    );
    // The white frame of a picked tile is lost against a pale picture, so a
    // thin dark line runs inside it. It lies over the picture's edge: only
    // its colour changes, never the picture's size.
    final line = scheme.surfaceContainerHigh;
    picture = AnimatedContainer(
      duration: _feedback(context),
      curve: gmMCurve,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(inner),
        border: Border.all(
          color: selected ? line : line.withValues(alpha: 0),
          width: gmMStrokeSelectedInner,
        ),
      ),
      child: picture,
    );
    // A found pair dims over 200 ms (DESIGN.md › Motion).
    picture = AnimatedOpacity(
      opacity: matched ? gmMDimmedOpacity : 1,
      duration: _transition(context),
      curve: gmMCurve,
      child: picture,
    );

    Widget tile = _Pressable(
      // As the hi-fi card back: a face-down card sits on the raised green.
      fill: selected
          ? scheme.inverseSurface
          : faceDown
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerHighest,
      pressedFill: selected
          ? scheme.inverseSurface
          : scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: outer,
      padding: const EdgeInsets.all(gmMBoardTileInset),
      selected: selected,
      semanticsLabel: semanticsLabel,
      excludeChildSemantics: true,
      foreground: foil && faceDown
          ? MomentsFoilPainter(radius: BorderRadius.all(Radius.circular(outer)))
          : null,
      child: Column(
        children: [
          Expanded(
            // The picture is square: it fills a square tile, and over a name
            // at large text it may be narrower than the tile. A face-down
            // card's back fills the whole tile, as it has no name.
            child: nameRoom != null && !faceDown
                ? Center(child: AspectRatio(aspectRatio: 1, child: picture))
                : SizedBox.expand(child: picture),
          ),
          if (nameRoom case final room? when !faceDown)
            // The label's colour follows the tile's fill, so picking a tile
            // or turning a pair back changes it gently, never in a jump.
            SizedBox(
              height: room,
              child: Center(
                child: LayoutBuilder(
                  builder: (context, box) => TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: labelColor),
                    duration: _feedback(context),
                    curve: gmMCurve,
                    builder: (context, color, _) => MomentsCappedText(
                      label,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: color),
                      cap: gmMCapLabel,
                      textAlign: TextAlign.center,
                      wordRoom: box.maxWidth,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    // Turning a tile over is a flip in place: it never moves or resizes.
    tile = _Flip(
      child: KeyedSubtree(key: ValueKey(faceDown), child: tile),
    );

    if (matched) {
      tile = Stack(
        children: [
          tile,
          PositionedDirectional(
            top: gmMBoardTileInset,
            end: gmMBoardTileInset,
            child: ExcludeSemantics(
              child: _Appear(
                child: _Badge(
                  fill: scheme.tertiary,
                  tick: scheme.onTertiary,
                  size: gmMBoardBadgeSize,
                  iconSize: gmMBoardBadgeIcon,
                ),
              ),
            ),
          ),
        ],
      );
    }

    tile = AnimatedOpacity(
      opacity: state == MomentsTileState.dimmed ? gmMDimmedOpacity : 1,
      duration: _transition(context),
      curve: gmMCurve,
      child: tile,
    );
    // Fill the parent's space; in an unbounded parent fall back to the
    // smallest tile, square.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : gmMTileMin;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : width;
        return SizedBox(width: width, height: height, child: tile);
      },
    );
  }
}

/// The back of a face-down tile, as the hi-fi card back: a green panel with
/// a quiet diamond lattice and, in the middle, the Golden Moments mark in
/// gold inside a gold ring, so it reads as a card waiting to be turned and
/// not as an empty slot. Gold is a shape here, never text.
class _TileBackPainter extends CustomPainter {
  const new({
    required this.panel,
    required this.line,
    required this.gold,
    this.sheen = false,
    this.radius = gmMRadiusTileImage,
  });

  /// The panel's corners.
  final double radius;

  final Color panel;
  final Color line;
  final Color gold;

  /// A soft diagonal foil sheen under the emblem (a scene with its own
  /// sound and movement).
  final bool sheen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = panel);
    final lattice = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = gmMStrokeHairline;
    // Lines at the hi-fi's angle (186 down for every 189.3 across), from
    // the centre out so the pattern sits evenly in any tile.
    const slope = 189.283 / 186;
    final run = size.height * slope;
    final centre = size.center(Offset.zero);
    final first =
        centre.dx -
        run / 2 -
        ((centre.dx + run) / gmMCardBackLatticeStep).ceil() *
            gmMCardBackLatticeStep;
    for (var d = first; d < size.width + run; d += gmMCardBackLatticeStep) {
      canvas
        ..drawLine(Offset(d, 0), Offset(d + run, size.height), lattice)
        ..drawLine(Offset(d + run, 0), Offset(d, size.height), lattice);
    }
    if (sheen) {
      // Two soft diagonal bands, teal to mint to cream, at 20 %.
      const sheenColors = [
        Color(0x00000000),
        gmMFoilSheen,
        gmMFoilMint,
        gmMFoilCream,
        Color(0x00000000),
        gmMFoilSheen,
        gmMFoilMint,
        Color(0x00000000),
      ];
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(size.width, size.height),
            [
              for (final c in sheenColors)
                c.withValues(alpha: c.a * gmMFoilSheenOpacity),
            ],
            const [0.0, 0.18, 0.26, 0.34, 0.5, 0.66, 0.76, 0.9],
          ),
      );
    }
    // The panel's inner edge.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(gmMStrokeHairline * 0.75),
        Radius.circular(radius),
      ),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = gmMStrokeHairline * 1.5,
    );
    // The emblem: a disc with a gold ring, never larger than in the hi-fi.
    final diameter = math.min(gmMCardBackEmblem, size.shortestSide * 0.52);
    final ring = diameter * 2.5 / gmMCardBackEmblem;
    canvas
      ..drawCircle(centre, diameter / 2, Paint()..color = line)
      ..drawCircle(
        centre,
        diameter / 2 - ring / 2,
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring,
      );
    // The mark, 42 wide in a 76 disc.
    final scale = diameter * 42 / gmMCardBackEmblem / _markSize.width;
    canvas
      ..save()
      ..translate(
        centre.dx - _markSize.width * scale / 2,
        centre.dy - _markSize.height * scale / 2,
      )
      ..scale(scale)
      ..drawPath(_markPath, Paint()..color = gold)
      ..restore();
  }

  @override
  bool shouldRepaint(_TileBackPainter old) =>
      old.panel != panel ||
      old.line != line ||
      old.gold != gold ||
      old.sheen != sheen ||
      old.radius != radius;
}

/// The Golden Moments mark in one colour (two petals and a drop), as drawn
/// in the hi-fi card back: 42 × 31.54 in its own units.
const Size _markSize = Size(42.0075, 31.5386);
final Path _markPath = Path()
  ..moveTo(11.057, 11.058)
  ..quadraticBezierTo(9.725, 12.389, 8.791, 14.024)
  ..quadraticBezierTo(7.857, 15.659, 7.386, 17.483)
  ..quadraticBezierTo(6.916, 19.306, 6.941, 21.189)
  ..quadraticBezierTo(6.967, 23.072, 7.487, 24.882)
  ..lineTo(3.603, 20.997)
  ..quadraticBezierTo(1.954, 19.348, 1.023, 17.210)
  ..quadraticBezierTo(0.092, 15.071, 0.008, 12.741)
  ..quadraticBezierTo(-0.076, 10.410, 0.700, 8.210)
  ..quadraticBezierTo(1.475, 6.011, 3.002, 4.248)
  ..quadraticBezierTo(4.529, 2.485, 6.595, 1.403)
  ..quadraticBezierTo(8.661, 0.322, 10.980, 0.071)
  ..quadraticBezierTo(13.298, -0.179, 15.548, 0.437)
  ..quadraticBezierTo(17.797, 1.053, 19.665, 2.450)
  ..close()
  ..moveTo(30.936, 11.058)
  ..quadraticBezierTo(32.267, 12.389, 33.201, 14.024)
  ..quadraticBezierTo(34.136, 15.659, 34.606, 17.483)
  ..quadraticBezierTo(35.077, 19.306, 35.051, 21.189)
  ..quadraticBezierTo(35.026, 23.072, 34.505, 24.882)
  ..lineTo(38.390, 20.997)
  ..quadraticBezierTo(40.039, 19.348, 40.970, 17.210)
  ..quadraticBezierTo(41.901, 15.071, 41.985, 12.741)
  ..quadraticBezierTo(42.068, 10.410, 41.293, 8.210)
  ..quadraticBezierTo(40.518, 6.011, 38.991, 4.248)
  ..quadraticBezierTo(37.464, 2.485, 35.398, 1.403)
  ..quadraticBezierTo(33.332, 0.322, 31.013, 0.071)
  ..quadraticBezierTo(28.694, -0.179, 26.445, 0.437)
  ..quadraticBezierTo(24.196, 1.053, 22.328, 2.450)
  ..close()
  ..moveTo(13.542, 13.541)
  ..lineTo(20.996, 6.088)
  ..lineTo(28.450, 13.541)
  ..quadraticBezierTo(29.933, 15.024, 30.736, 16.962)
  ..quadraticBezierTo(31.538, 18.899, 31.538, 20.996)
  ..quadraticBezierTo(31.538, 23.093, 30.736, 25.030)
  ..quadraticBezierTo(29.933, 26.968, 28.450, 28.450)
  ..quadraticBezierTo(26.968, 29.934, 25.030, 30.736)
  ..quadraticBezierTo(23.093, 31.538, 20.996, 31.538)
  ..quadraticBezierTo(18.899, 31.538, 16.962, 30.736)
  ..quadraticBezierTo(15.024, 29.934, 13.541, 28.450)
  ..quadraticBezierTo(12.059, 26.968, 11.256, 25.030)
  ..quadraticBezierTo(10.454, 23.093, 10.454, 20.996)
  ..quadraticBezierTo(10.454, 18.899, 11.256, 16.962)
  ..quadraticBezierTo(12.059, 15.024, 13.542, 13.541)
  ..close();

class _Badge extends StatelessWidget {
  const new({
    required this.fill,
    required this.tick,
    this.size = gmMBadgeSize,
    this.iconSize = gmMIconSize,
    this.outline,
  });

  final Color fill;
  final Color tick;

  /// The line around an empty one.
  final Color? outline;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: switch (outline) {
          final color? => Border.all(color: color, width: gmMStrokeControl),
          null => null,
        },
      ),
      alignment: Alignment.center,
      child: MomentsIcon(GmMIcon.check, color: tick, size: iconSize),
    );
  }
}

/// A Home activity tile ("Picture pairs", "Look together"): dark tile with a
/// ledge, an illustration slot and a wrapping 19/700 label. At least 120.
class MomentsActivityTile extends StatelessWidget {
  const new({
    required this.label,
    required this.illustration,
    super.key,
    this.onTap,
  });

  final String label;
  final Widget illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pressable(
      fill: scheme.surfaceContainerHighest,
      pressedFill: scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      // As in the hi-fi: room above the picture, the same room between it
      // and the label, a little less below.
      padding: const EdgeInsets.fromLTRB(
        gmMStack,
        gmMSheetInset,
        gmMStack,
        gmMSection,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Shrinks, never clips, when a narrow screen leaves less room.
          ExcludeSemantics(
            child: FittedBox(fit: BoxFit.scaleDown, child: illustration),
          ),
          const SizedBox(height: gmMSheetInset),
          MomentsCappedText(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: scheme.onSurface),
            cap: gmMCapLabel,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// A scene with its own sound and movement in the scene list (board 54,
/// frame C7): the picture fills a card with a rainbow foil rim and a soft
/// rainbow wash, a few still sparkles, and at the bottom its name with one
/// line on what moves and sounds. Never a lock, price or "full set" word:
/// every scene is open. It keeps the 4 pt ledge and sinks when held.
class MomentsFoilSceneCard extends StatefulWidget {
  const new({
    required this.label,
    required this.line,
    required this.image,
    required this.onTap,
    super.key,
    this.width,
  });

  final String label;

  /// The card's width where the caller knows it: a long word of the name is
  /// then drawn smaller rather than broken in the middle.
  final double? width;

  /// What moves and sounds ("Ripples and a dragonfly").
  final String line;
  final ImageProvider image;
  final VoidCallback? onTap;

  @override
  State<MomentsFoilSceneCard> createState() => _MomentsFoilSceneCardState();
}

/// Runs the light sweep: a pass of light over the rim and the picture, as
/// on a holographic card, then a rest; cards start at different points so
/// they do not all shine at once. Off under Reduce Motion.
class _MomentsFoilSceneCardState extends State<MomentsFoilSceneCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cycle = AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: gmMDurationFoilSweep + gmMDurationFoilRest,
    ),
    // A start point of its own, from the name.
    value: (widget.label.hashCode % 97) / 97,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
    final run =
        momentsFoilSweepEnabled && !MediaQuery.disableAnimationsOf(context);
    if (run && !_cycle.isAnimating) {
      _cycle.repeat();
    } else if (!run) {
      _cycle
        ..stop()
        ..value = 1;
    }
  }

  /// The decoded picture, for the foil print
  /// ([MomentsFoilSweepPainter.holo]).
  ui.Image? _holo;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (!mounted) return;
    setState(() => _holo = info.image);
  });

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void didUpdateWidget(MomentsFoilSceneCard old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) _resolve();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final line = widget.line;
    final image = widget.image;
    final onTap = widget.onTap;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const inner = gmMRadiusTile - gmMFoilRim;
    final shade = scheme.surfaceContainerLowest;
    // Large words climb out of the hi-fi's fade into the bright picture, so
    // the shade then stands behind all of them.
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final picture = Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: image,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) =>
              ColoredBox(color: scheme.surfaceContainerHigh),
        ),
        const CustomPaint(painter: _SparklePainter()),
        CustomPaint(
          painter: MomentsFoilSweepPainter(cycle: _cycle, holo: _holo),
        ),
        // The bottom fades into the sheet green under the words.
        if (!large)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  shade.withValues(alpha: 0),
                  shade.withValues(alpha: 0),
                  shade.withValues(alpha: 0.92),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
      ],
    );
    final words = Padding(
      padding: const EdgeInsets.all(gmMSheetInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MomentsCappedText(
            label,
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
              fontSize: gmMFoilCardTitle,
            ),
            cap: gmMCapTitle,
            wordRoom: switch (widget.width) {
              final width? => width - 2 * (gmMFoilRim + gmMSheetInset),
              null => null,
            },
          ),
          const SizedBox(height: gmMStackTight / 2),
          MomentsCappedText(
            line,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapBody,
          ),
        ],
      ),
    );
    return _Pressable(
      fill: gmMFoilCream,
      pressedFill: gmMFoilCream,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      semanticsLabel: '$label, $line',
      excludeChildSemantics: true,
      child: CustomPaint(
        foregroundPainter: MomentsFoilSweepPainter(
          cycle: _cycle,
          rim: true,
          radius: gmMRadiusTile,
          rimWidth: gmMFoilRim,
        ),
        // The foil rim: the rainbow runs diagonally round the card and
        // flows along it while the light passes.
        painter: MomentsFoilRimPainter(cycle: _cycle, radius: gmMRadiusTile),
        child: Padding(
          padding: const EdgeInsets.all(gmMFoilRim),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(inner),
            // The picture sets the height (width / 1.1); at large text the
            // words may need more, and the card grows instead of clipping.
            child: Stack(
              children: [
                const AspectRatio(aspectRatio: gmMFoilCardAspect),
                Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: gmMTileMin),
                    child: words,
                  ),
                ),
                Positioned.fill(child: picture),
                Positioned.fill(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (large) ...[
                        SizedBox(
                          height: gmMSheetInset,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  shade.withValues(alpha: 0),
                                  shade.withValues(alpha: 0.85),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ColoredBox(
                          key: const ValueKey('foil-words-shade'),
                          color: shade.withValues(alpha: 0.85),
                          child: words,
                        ),
                      ] else
                        words,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three still four-point sparkles on the upper right of a foil card.
class _SparklePainter extends CustomPainter {
  const new();

  static const _spots = [
    (0.84, 0.13, 9.0),
    (0.76, 0.26, 5.0),
    (0.9, 0.36, 6.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    for (final (x, y, r) in _spots) {
      final c = Offset(size.width * x, size.height * y);
      final w = r * 0.28;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + w * 0.4, c.dy - w * 0.4, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx + w * 0.4, c.dy + w * 0.4, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx - w * 0.4, c.dy + w * 0.4, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx - w * 0.4, c.dy - w * 0.4, c.dx, c.dy - r)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => false;
}

/// A theme card on the theme picker: dark tile with a ledge, the theme's
/// scene picture cover-cropped in a rounded frame and its name below, which
/// wraps rather than truncating. Announced as a button named by [label].
///
/// By default the picture is square and room for [labelLines] lines of name is
/// kept. A chooser that must fit its screen gives the [pictureHeight] and the
/// [labelHeight] of all its cards instead ([heightOf]), so they line up.
///
/// A card with a [note] ("Coming soon") has no picture yet: a plain frame
/// with a picture outline, the name and the note below, in the muted text
/// colour. It is not a button and is announced as [semanticsLabel].
class MomentsThemeCard extends StatelessWidget {
  const new({
    required this.label,
    required this.image,
    required this.onTap,
    super.key,
    this.labelLines = 2,
    this.pictureHeight,
    this.labelHeight = 0,
    this.labelSize,
    this.wholePicture = false,
    this.note,
    this.semanticsLabel,
    this.width,
  });

  final String label;

  /// How tall the picture is; as tall as it is wide when null.
  final double? pictureHeight;

  /// The least room for the name.
  final double labelHeight;

  /// The size of the name; the usual one when null.
  final double? labelSize;

  /// Shows a drawing whole where [pictureHeight] would cut it.
  final bool wholePicture;

  /// How tall a card with [pictureHeight] and [labelHeight] is.
  static double heightOf(double pictureHeight, double labelHeight) =>
      2 * gmMTileInset + pictureHeight + gmMStackTight + labelHeight + gmMLedge;

  /// The card's width where the caller knows it: a long word of the name is
  /// then drawn smaller rather than broken in the middle.
  final double? width;

  /// Null while the picture is not in the app yet (with a [note]).
  final ImageProvider? image;
  final VoidCallback? onTap;
  final int labelLines;

  /// A line under the name, e.g. "Coming soon".
  final String? note;

  /// What a screen reader says; [label] when null.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final image = this.image;
    final note = this.note;
    final labelStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: note == null ? scheme.onSurface : scheme.onSurfaceVariant,
      fontSize: labelSize,
    );
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(gmMRadiusTileImage),
      child: ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: image == null
            ? Center(
                child: MomentsIcon(
                  GmMIcon.photo,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : Image(
                image: image,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                // A missing picture leaves a plain frame, never a broken
                // image.
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              ),
      ),
    );
    // Room for [labelLines] lines is always kept, so a short name and a
    // wrapping one give cards of the same height and a picker that swaps
    // its themes never shifts. A shorter name sits in the middle of it.
    final name = Stack(
      alignment: Alignment.center,
      children: [
        if (pictureHeight == null)
          Opacity(
            opacity: 0,
            child: ExcludeSemantics(
              child: MomentsCappedText(
                List.filled(labelLines - 1, '\n').join(),
                style: labelStyle,
                cap: gmMCapLabel,
              ),
            ),
          )
        else
          SizedBox(height: labelHeight),
        MomentsCappedText(
          label,
          style: labelStyle,
          cap: gmMCapLabel,
          textAlign: TextAlign.center,
          wordRoom: switch (width) {
            final width? => width - 2 * gmMTileInset,
            null => null,
          },
        ),
      ],
    );
    return _Pressable(
      fill: scheme.surfaceContainerHighest,
      pressedFill: scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      padding: const EdgeInsets.all(gmMTileInset),
      semanticsLabel: semanticsLabel ?? label,
      excludeChildSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pictureHeight case final height? when wholePicture)
            // A whole drawing is square: the frame takes its shape.
            Center(
              child: SizedBox.square(dimension: height, child: picture),
            )
          else if (pictureHeight case final height?)
            SizedBox(height: height, child: picture)
          else
            AspectRatio(aspectRatio: 1, child: picture),
          const SizedBox(height: gmMStackTight),
          name,
          if (note != null)
            MomentsCappedText(
              note,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
              cap: gmMCapSmall,
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

/// The "Conversation idea" box beside a board or picture.
///
/// Raised green, radius 24. A header with the chat icon, a title and an
/// optional [action] (usually a [MomentsOutlineButton] "Hide"), then the
/// idea itself. All text comes from the caller.
class MomentsPromptBox extends StatelessWidget {
  const new({required this.title, super.key, this.body, this.action});

  final String title;

  /// The idea itself; null while the box is folded.
  final String? body;
  final Widget? action;

  /// The height of the line with [title] and the button that says one of
  /// [actions], in a box [width] wide.
  static double headerHeight(
    BuildContext context, {
    required String title,
    required List<String> actions,
    required double width,
  }) {
    final style = Theme.of(context).textTheme.labelSmall;
    final button = math.max(
      gmTargetPrimary,
      2 * (gmMChipInsetX + gmMStrokeControl) +
          actions
              .map((a) => momentsLineWidth(context, a, style, gmMCapSmall))
              .reduce(math.max),
    );
    final room =
        width - 2 * gmMBoxInset - gmMIconSize - 2 * gmMStackTight - button;
    return math.max(
      gmTargetPrimary + gmMLedge,
      momentsTextHeight(context, title, style, gmMCapSmall, room),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final words = body == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(
              top: gmMStack,
              bottom: gmMSection - gmMBoxInset,
            ),
            child: MomentsCrossFade(
              child: MomentsCappedText(
                body!,
                key: ValueKey(body),
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                cap: gmMCapBody,
              ),
            ),
          );
    return Container(
      padding: const EdgeInsets.all(gmMBoxInset),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(gmMRadiusBox),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MomentsIcon(GmMIcon.chat, color: scheme.onSurfaceVariant),
              const SizedBox(width: gmMStackTight),
              Expanded(
                child: Semantics(
                  header: true,
                  child: MomentsCappedText(
                    title,
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    cap: gmMCapSmall,
                  ),
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: gmMStackTight),
                action!,
              ],
            ],
          ),
          // Opening and folding grow and shrink the box over 200 ms; a new
          // idea cross-fades in. Both are instant with Reduce Motion.
          if (MediaQuery.disableAnimationsOf(context))
            words
          else
            AnimatedSize(
              duration: const Duration(milliseconds: gmMDurationTransition),
              curve: gmMCurve,
              alignment: AlignmentDirectional.topStart,
              child: words,
            ),
        ],
      ),
    );
  }
}

// ── Carer area ──────────

/// A white carer card with a 1 pt border, radius 24, a 4 pt ledge and
/// dividers between its rows.
class MomentsCarerCard extends StatelessWidget {
  const new({required this.rows, super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final divider = scheme.outlineVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: gmMLedge),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(gmMRadiusBox),
          boxShadow: [
            BoxShadow(color: divider, offset: const Offset(0, gmMLedge)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(gmMRadiusBox),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: gmMStrokeHairline,
                    thickness: gmMStrokeHairline,
                    color: divider,
                  ),
                rows[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A carer list row, at least 56 high: optional leading icon, a 19/400
/// title, an optional 17 subtitle and a trailing widget. A tappable row
/// without a trailing widget shows its [value] (if any) and a chevron.
///
/// A row that offers a choice sets [selected]: the chosen one shows a check
/// and is announced as selected. A [disabled] row stays visible, dimmed and
/// announced as unavailable. Pressable rows are one button whose spoken label
/// is the title, the value and the subtitle together.
class MomentsCarerRow extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.value,
    this.selected,
    this.current = false,
    this.disabled = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final GmMIcon? leadingIcon;
  final Widget? trailing;

  /// The setting's current value, shown before the chevron.
  final String? value;

  /// Null for a plain row; true or false for one choice among several.
  final bool? selected;

  /// The row whose page is open beside the list (iPad split view): a tinted
  /// fill, a bar at the start edge and announced as selected, so colour is
  /// not the only signal. The words keep their weight and size.
  final bool current;

  /// A choice that exists but cannot be used here; [onTap] is ignored.
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) =>
          _build(context, box.hasBoundedWidth ? box.maxWidth : double.infinity),
    );
  }

  /// Whether [title] and [value] fit side by side on one line of a row
  /// [width] wide, with the icon, the chevron and the gaps between.
  bool _fitsOnOneLine(
    BuildContext context,
    double width,
    TextStyle? titleStyle,
    TextStyle? valueStyle, {
    required bool chevron,
  }) {
    if (!width.isFinite) return true;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String data, TextStyle? style) {
      final size = style?.fontSize ?? gmMCapSmall;
      final painter = TextPainter(
        text: TextSpan(text: data, style: style),
        textDirection: direction,
        maxLines: 1,
        textScaler: scaler.clamp(
          maxScaleFactor: math.max(gmMCapBody / size, gmMCarerTextScaleMax),
        ),
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    final fixed =
        2 * gmMBoxInset +
        (leadingIcon == null ? 0 : gmMIconSize + gmMStack) +
        gmMStack +
        (chevron ? gmMStackTight + gmMIconSize : 0);
    return measure(title, titleStyle) + measure(value!, valueStyle) + fixed <=
        width;
  }

  Widget _build(BuildContext context, double width) {
    final maxTrailing = width / 2;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final tap = disabled ? null : onTap;
    final titleStyle = text.bodyLarge?.copyWith(color: scheme.onSurface);
    final valueStyle = text.bodyLarge?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w400,
      fontVariations: const [FontVariation.weight(400)],
    );
    // At large text, or when the title and the value do not fit on one line
    // (a narrow iPad sidebar), the value goes under the title, so neither
    // is squeezed into half a line and a word is never split.
    final stacked =
        value != null &&
        trailing == null &&
        selected == null &&
        (MediaQuery.textScalerOf(context).scale(19) / 19 >=
                gmMCarerStackedScale ||
            !_fitsOnOneLine(
              context,
              width,
              titleStyle,
              valueStyle,
              chevron: tap != null,
            ));
    final Widget? trailingWidget;
    if (trailing != null) {
      trailingWidget = trailing;
    } else if (selected != null) {
      // Always the same width, so a choice never shifts its neighbours.
      trailingWidget = SizedBox(
        width: gmMIconSize,
        child: selected!
            ? MomentsIcon(GmMIcon.check, color: scheme.primary)
            : null,
      );
    } else if (stacked) {
      trailingWidget = tap == null
          ? null
          : MomentsIcon(GmMIcon.chevronRight, color: scheme.onSurfaceVariant);
    } else if (value != null || tap != null) {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Flexible(
              child: MomentsCappedText(
                value!,
                carer: true,
                style: valueStyle,
                cap: gmMCapBody,
                textAlign: TextAlign.end,
              ),
            ),
          if (value != null && tap != null)
            const SizedBox(width: gmMStackTight),
          if (tap != null)
            MomentsIcon(GmMIcon.chevronRight, color: scheme.onSurfaceVariant),
        ],
      );
    } else {
      trailingWidget = null;
    }
    final titleText = MomentsCappedText(
      title,
      carer: true,
      style: titleStyle,
      cap: gmMCapBody,
    );
    final subtitleText = subtitle == null
        ? null
        : MomentsCappedText(
            subtitle!,
            carer: true,
            style: _smallRegular(context, scheme.onSurfaceVariant),
            cap: gmMCapSmall,
          );
    final valueText = !stacked
        ? null
        : MomentsCappedText(
            value!,
            carer: true,
            style: valueStyle,
            cap: gmMCapBody,
          );
    final Widget content;
    if (stacked) {
      // The icon is centred against the whole text, as on a one-line row,
      // not left at the top when the text wraps.
      content = Row(
        children: [
          if (leadingIcon != null) ...[
            MomentsIcon(leadingIcon!, color: scheme.primary),
            const SizedBox(width: gmMStack),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleText,
                if (subtitleText != null) ...[
                  const SizedBox(height: gmMLedge),
                  subtitleText,
                ],
                ?valueText,
              ],
            ),
          ),
          if (trailingWidget != null) ...[
            const SizedBox(width: gmMStack),
            trailingWidget,
          ],
        ],
      );
    } else {
      content = Row(
        children: [
          if (leadingIcon != null) ...[
            MomentsIcon(leadingIcon!, color: scheme.primary),
            const SizedBox(width: gmMStack),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleText,
                if (subtitleText != null) ...[
                  const SizedBox(height: gmMLedge),
                  subtitleText,
                ],
              ],
            ),
          ),
          if (trailingWidget != null) ...[
            const SizedBox(width: gmMStack),
            // At most half the line, so a long value wraps beside its title.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTrailing),
              child: trailingWidget,
            ),
          ],
        ],
      );
    }
    const padding = EdgeInsets.symmetric(
      horizontal: gmMBoxInset,
      vertical: gmMStack,
    );
    if (tap == null) {
      final plain = Container(
        constraints: const BoxConstraints(minHeight: gmTargetPrimary),
        padding: padding,
        alignment: AlignmentDirectional.centerStart,
        child: content,
      );
      if (!disabled) return MergeSemantics(child: plain);
      return Semantics(
        container: true,
        button: true,
        enabled: false,
        selected: selected,
        label: _spoken,
        excludeSemantics: true,
        child: Opacity(opacity: gmMDimmedOpacity, child: plain),
      );
    }
    final row = _Pressable(
      fill: current ? scheme.primaryContainer : scheme.surface,
      pressedFill: scheme.primaryContainer,
      onTap: tap,
      radius: 0,
      padding: padding,
      ringInside: true,
      selected: current ? true : selected,
      semanticsLabel: _spoken,
      excludeChildSemantics: true,
      child: Align(alignment: AlignmentDirectional.centerStart, child: content),
    );
    if (!current) return row;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        row,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: gmMCarerCurrentBar,
          child: IgnorePointer(child: ColoredBox(color: scheme.primary)),
        ),
      ],
    );
  }

  String get _spoken => [title, ?value, ?subtitle].join(', ');
}

/// A carer group heading in sentence case, 17/700 secondary text.
class MomentsCarerGroupLabel extends StatelessWidget {
  const new(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Flush with the card's edge, as in the hi-fi.
      padding: const EdgeInsetsDirectional.only(bottom: gmMStackTight),
      child: Semantics(
        header: true,
        child: MomentsCappedText(
          label,
          carer: true,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          cap: gmMCapSmall,
        ),
      ),
    );
  }
}

/// A carer action: green pill with a white label, at least 56 high.
/// [outlined] gives the quieter green-outline variant; [danger] the brick
/// outline of an action that removes something for good.
class MomentsCarerButton extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.onTap,
    this.outlined = false,
    this.danger = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final bool danger;
  final GmMIcon? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final outlined = this.outlined || danger;
    final line = danger ? scheme.error : scheme.primary;
    // A main button that waits (its label says for what) is plain sand.
    final waiting = onTap == null && !outlined;
    // Whatever removes something has the bin beside its words.
    final icon = this.icon ?? (danger ? GmMIcon.trash : null);
    final color = waiting
        ? scheme.onSurfaceVariant
        : outlined
        ? line
        : scheme.onPrimary;
    return _Pressable(
      fill: waiting
          ? scheme.outlineVariant
          : outlined
          ? scheme.surface
          : scheme.primary,
      pressedFill: danger
          ? scheme.errorContainer
          : outlined
          ? scheme.primaryContainer
          : scheme.onSurface,
      outline: outlined ? line : null,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: gmMSheetInset,
        vertical: gmMStackTight,
      ),
      child: Center(
        widthFactor: 1,
        child: _IconLabel(
          label: label,
          icon: icon,
          style: Theme.of(context).textTheme.labelMedium,
          cap: gmMCapLabel,
          color: color,
        ),
      ),
    );
  }
}

// ── First run ──────────

/// A choice card of the first run (`GM_REDESIGN`, carer look), as in the
/// hi-fi: cream-gold all over with a gold-brown line and ledge. A person's
/// illustration, a square taller than the card, stands on the start side
/// with its feet below the bottom edge; a bold label and one line sit beside
/// it. One button, announced as the label and the line. The illustration is
/// decorative.
class MomentsChoiceCard extends StatelessWidget {
  const new({
    required this.label,
    required this.line,
    required this.illustration,
    required this.onTap,
    super.key,
    this.stacked = false,
  });

  final String label;
  final String line;
  final ImageProvider illustration;
  final VoidCallback? onTap;

  /// Words on top and the person under them, standing on the card's bottom
  /// edge (iPad grid), instead of the person beside the words.
  final bool stacked;

  /// The card's least height inside its line (the line takes its own room).
  static const double _inner = gmMChoiceMinHeight - 2 * gmMStrokeChoice;

  Widget _figure() => Image(
    image: illustration,
    width: gmMChoiceFigure,
    height: gmMChoiceFigure,
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    excludeFromSemantics: true,
    // A missing picture leaves a gap, never a broken image.
    errorBuilder: (_, _, _) =>
        const SizedBox.square(dimension: gmMChoiceFigure),
  );

  Widget _words(TextTheme text, ColorScheme scheme, {required bool centred}) {
    final align = centred ? TextAlign.center : TextAlign.start;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centred
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        MomentsCappedText(
          label,
          textAlign: align,
          style: text.titleMedium?.copyWith(color: scheme.onSurface),
          cap: gmMCapLabel,
        ),
        const SizedBox(height: gmMLedge),
        MomentsCappedText(
          line,
          textAlign: align,
          // The hi-fi's 17 pt line: the small role, in the regular weight.
          style: text.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w400,
            // One variable font: the weight axis has to follow.
            fontVariations: [FontVariation.weight(FontWeight.w400.value * 1.0)],
          ),
          cap: gmMCapSmall,
        ),
      ],
    );
  }

  Widget _card(ColorScheme scheme, Widget child) => _Pressable(
    fill: scheme.secondaryFixed,
    pressedFill: scheme.secondaryFixedDim,
    edge: scheme.onSecondaryFixedVariant,
    outline: scheme.onSecondaryFixedVariant,
    outlineWidth: gmMStrokeChoice,
    onTap: onTap,
    radius: gmMRadiusTile,
    minHeight: gmMChoiceMinHeight,
    semanticsLabel: '$label, $line',
    excludeChildSemantics: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(gmMRadiusTile),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (stacked) {
      // iPad grid: the words, then the person standing on the bottom edge.
      return _card(
        scheme,
        Padding(
          padding: const EdgeInsets.only(
            top: gmMSheetInset,
            left: gmMBoxInset,
            right: gmMBoxInset,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _words(text, scheme, centred: true),
              const SizedBox(height: gmMStack),
              _figure(),
            ],
          ),
        ),
      );
    }
    // Phone: the person on the start side, as tall as the figure square and
    // centred on a card of at least 128, so their feet go past the bottom
    // edge and are cut there; the card grows with its words, never with the
    // picture.
    return _card(
      scheme,
      Stack(
        children: [
          PositionedDirectional(
            start: 0,
            bottom: (_inner - gmMChoiceFigure) / 2,
            child: _figure(),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: gmMChoiceFigure + gmMBoxInset,
              end: gmMBoxInset,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _inner),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: gmMStack),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _words(text, scheme, centred: false),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A picture tile that can be switched on or off (carer look): the painted
/// object whole on a cream band with its label under it. Unchosen: white
/// with a fine divider line. Chosen: light-green fill, a 4 pt green line and
/// a tick. The tile never changes size. Announced as a button that is
/// selected or not.
class MomentsInterestTile extends StatelessWidget {
  const new({
    required this.label,
    required this.images,
    required this.selected,
    required this.onTap,
    super.key,
    this.width,
    this.pictureHeight = gmMInterestPhoto,
    this.whole = true,
  });

  final String label;

  /// One picture, or three as a mosaic: the first above the other two.
  final List<ImageProvider> images;
  final bool selected;
  final VoidCallback? onTap;

  /// The tile's width where the caller knows it: a long word of the name is
  /// then drawn smaller rather than broken in the middle.
  final double? width;
  final double pictureHeight;

  /// Shows the picture whole on cream; false lets it fill its band.
  final bool whole;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget picture(ImageProvider image) => Image(
      image: image,
      fit: whole ? BoxFit.contain : BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox.expand(),
    );
    final tile = _Pressable(
      fill: selected ? scheme.primaryContainer : scheme.surface,
      pressedFill: scheme.primaryContainer,
      edge: scheme.outlineVariant,
      // Unchosen: a fine divider line; chosen: the 4 pt green line. The
      // inset gives back what the thinner line does not take, so the tile
      // never changes size.
      outline: selected ? scheme.primary : scheme.outlineVariant,
      outlineWidth: selected ? gmMStrokeSelected : gmMStrokeChoice,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      padding: EdgeInsets.all(
        gmMTileInset + (selected ? 0 : gmMStrokeSelected - gmMStrokeChoice),
      ),
      selected: selected,
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A band of fixed height, as in the hi-fi, so all six tiles fit a
          // phone screen; the picture is shown whole on cream, never cut.
          SizedBox(
            height: pictureHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: ColoredBox(
                color: scheme.surfaceContainerLowest,
                child: images.length < 3
                    ? picture(images.first)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: gmMLedge,
                        children: [
                          Expanded(child: picture(images.first)),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: gmMLedge,
                              children: [
                                for (final image in images.skip(1))
                                  Expanded(child: picture(image)),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: scheme.onSurface),
            cap: gmMCapLabel,
            textAlign: TextAlign.center,
            wordRoom: switch (width) {
              final width? => width - 2 * (gmMTileInset + gmMStrokeSelected),
              null => null,
            },
          ),
        ],
      ),
    );
    // The circle is always there, empty or with the tick: only its colours
    // change.
    return Stack(
      children: [
        tile,
        PositionedDirectional(
          top: gmMTileInset + gmMStrokeSelected,
          end: gmMTileInset + gmMStrokeSelected,
          child: ExcludeSemantics(
            child: selected
                ? _Badge(fill: scheme.primary, tick: scheme.onPrimary)
                : _Badge(
                    fill: scheme.surface,
                    tick: scheme.surface,
                    outline: scheme.outline,
                  ),
          ),
        ),
      ],
    );
  }
}

Duration _transition(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: gmMDurationTransition);

/// Turns a tile over in place when its child's key changes: the old face
/// narrows to an edge around the vertical axis, the new face opens out
/// from it. 200 ms in all; instant with Reduce Motion. Only the face that
/// is arriving can be tapped or is announced.
class _Flip extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _transition(context),
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.passthrough, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final t = animation.value;
          final leaving = animation.status == AnimationStatus.reverse;
          // Both faces use the same turn: edge-on at the half-way point.
          final angle = (1 - gmMCurve.transform(t)) * math.pi;
          return IgnorePointer(
            ignoring: leaving,
            child: ExcludeSemantics(
              excluding: leaving,
              child: Visibility(
                visible: t >= 0.5,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
      child: child,
    );
  }
}

/// Fades its child in and lets it grow the last little way (0.8 to 1, no
/// overshoot) over 150 ms when it first appears: the gold tick of a match.
/// Instant with Reduce Motion.
class _Appear extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still
          ? Duration.zero
          : const Duration(milliseconds: gmMDurationFeedback),
      curve: gmMCurve,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
      ),
    );
  }
}
