import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:material_ui/material_ui.dart';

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
class MomentsCappedText extends StatelessWidget {
  const new(
    this.data, {
    super.key,
    required this.style,
    required this.cap,
    this.textAlign,
    this.carer = false,
  });

  final String data;
  final TextStyle? style;
  final double cap;
  final TextAlign? textAlign;
  final bool carer;

  @override
  Widget build(BuildContext context) {
    final size = style?.fontSize ?? gmMCapSmall;
    final base = cap / size;
    if (!carer) {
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
    if (word.isEmpty) continue;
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
    this.minWidth = gmTargetMin,
    this.padding = EdgeInsets.zero,
    this.ringInside = false,
    this.selected,
    this.semanticsLabel,
    this.excludeChildSemantics = false,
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
  final String? semanticsLabel;
  final bool excludeChildSemantics;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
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
        shadows: edge == null
            ? null
            : [BoxShadow(color: edge, offset: const Offset(0, gmMLedge))],
      ),
      child: widget.child,
    );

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

    face = Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticsLabel,
      excludeSemantics: widget.excludeChildSemantics,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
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
  const new({required this.label, super.key, this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final GmMIcon? icon;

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
            minHeight: gmTargetHero,
            padding: const EdgeInsets.symmetric(
              horizontal: gmMSheetInset,
              vertical: gmMStackTight,
            ),
            child: Center(
              child: _IconLabel(
                label: label,
                icon: icon,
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
  });

  final String label;
  final VoidCallback? onTap;
  final GmMIcon? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final player = _isPlayer(context);
    final color = player ? scheme.onSurfaceVariant : scheme.primary;
    return _Pressable(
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
          // The same label size and weight as the filled button.
          style: compact
              ? Theme.of(context).textTheme.labelSmall
              : Theme.of(context).textTheme.labelLarge,
          cap: compact ? gmMCapSmall : gmMCapButton,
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

/// A round icon-only player button (Back over a picture): sheet green with
/// a raised-green ledge, 64 across, announced as a button named by [label].
class MomentsRoundIconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final GmMIcon icon;

  /// The spoken name; the icon is silent.
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.surfaceContainerHigh,
      edge: scheme.surfaceContainerHigh,
      onTap: onTap,
      minHeight: gmTargetHero,
      minWidth: gmTargetHero,
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Center(child: MomentsIcon(icon, color: scheme.onSurface)),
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
  });

  final String label;
  final ImageProvider? image;
  final MomentsTileState state;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final faceDown = state == MomentsTileState.faceDown;
    final selected = state == MomentsTileState.selected;
    final labelColor = selected ? scheme.onInverseSurface : scheme.onSurface;

    final matched = state == MomentsTileState.matched;
    Widget picture = ClipRRect(
      borderRadius: BorderRadius.circular(gmMRadiusTileImage),
      child: ColoredBox(
        color: faceDown ? scheme.surfaceContainerHigh : gmMPlayerTextSecondary,
        child: faceDown
            ? CustomPaint(
                painter: _TileBackPainter(
                  base: scheme.surfaceContainerHigh,
                  lattice: scheme.outlineVariant,
                  ring: scheme.primary,
                ),
                child: const SizedBox.expand(),
              )
            : image == null
            ? const SizedBox.expand()
            : Image(
                image: image!,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                // A missing photo leaves plain paper, never a broken image.
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              ),
      ),
    );
    if (matched) picture = Opacity(opacity: gmMDimmedOpacity, child: picture);

    Widget tile = _Pressable(
      fill: selected ? scheme.inverseSurface : scheme.surfaceContainerHighest,
      pressedFill: selected
          ? scheme.inverseSurface
          : scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      padding: const EdgeInsets.all(gmMTileInset),
      selected: selected,
      semanticsLabel: semanticsLabel,
      excludeChildSemantics: true,
      child: Column(
        children: [
          Expanded(
            child: Center(child: AspectRatio(aspectRatio: 1, child: picture)),
          ),
          if (!faceDown) ...[
            const SizedBox(height: gmMStackTight),
            MomentsCappedText(
              label,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: labelColor),
              cap: gmMCapLabel,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );

    if (matched) {
      tile = Stack(
        children: [
          tile,
          PositionedDirectional(
            top: gmMTileInset,
            end: gmMTileInset,
            child: ExcludeSemantics(
              child: _Badge(fill: scheme.tertiary, tick: scheme.onTertiary),
            ),
          ),
        ],
      );
    }

    if (state == MomentsTileState.dimmed) {
      tile = Opacity(opacity: gmMDimmedOpacity, child: tile);
    }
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

/// The back of a face-down tile: a quiet diamond lattice with a gold-ringed
/// emblem in the middle, so it reads as a card waiting to be turned and not
/// as an empty slot. Gold is a shape here, never text.
class _TileBackPainter extends CustomPainter {
  const new({required this.base, required this.lattice, required this.ring});

  final Color base;
  final Color lattice;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = lattice
      ..style = PaintingStyle.stroke
      ..strokeWidth = gmMStrokeHairline * 2;
    final step = size.shortestSide / 6;
    for (var d = -size.height; d < size.width; d += step) {
      canvas
        ..drawLine(Offset(d, 0), Offset(d + size.height, size.height), line)
        ..drawLine(Offset(d, size.height), Offset(d + size.height, 0), line);
    }
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide * 0.2;
    // The emblem sits on a plain disc so the lattice does not cross it.
    canvas
      ..drawCircle(centre, radius, Paint()..color = base)
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = gmMStrokeSelected * 0.75,
      );
    // Two soft petals inside the ring.
    final petal = Paint()..color = ring;
    final r = radius * 0.4;
    canvas
      ..drawCircle(centre + Offset(-r * 0.6, -r * 0.15), r, petal)
      ..drawCircle(centre + Offset(r * 0.6, -r * 0.15), r, petal)
      ..drawPath(
        Path()
          ..moveTo(centre.dx - r * 1.5, centre.dy + r * 0.2)
          ..lineTo(centre.dx, centre.dy + r * 1.45)
          ..lineTo(centre.dx + r * 1.5, centre.dy + r * 0.2)
          ..close(),
        petal,
      );
  }

  @override
  bool shouldRepaint(_TileBackPainter old) =>
      old.base != base || old.lattice != lattice || old.ring != ring;
}

class _Badge extends StatelessWidget {
  const new({required this.fill, required this.tick});

  final Color fill;
  final Color tick;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: gmMBadgeSize,
      height: gmMBadgeSize,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: MomentsIcon(GmMIcon.check, color: tick),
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
      padding: const EdgeInsets.all(gmMStack),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Shrinks, never clips, when a narrow screen leaves less room.
          ExcludeSemantics(
            child: FittedBox(fit: BoxFit.scaleDown, child: illustration),
          ),
          const SizedBox(height: gmMStackTight),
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

/// A theme card on the theme picker: dark tile with a ledge, the theme's
/// scene picture cover-cropped in a rounded frame and its name below, which
/// wraps rather than truncating. Announced as a button named by [label].
class MomentsThemeCard extends StatelessWidget {
  const new({
    required this.label,
    required this.image,
    required this.onTap,
    super.key,
  });

  final String label;
  final ImageProvider image;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: scheme.onSurface);
    return _Pressable(
      fill: scheme.surfaceContainerHighest,
      pressedFill: scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      padding: const EdgeInsets.all(gmMTileInset),
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: ColoredBox(
                color: scheme.surfaceContainerHigh,
                child: Image(
                  image: image,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  // A missing picture leaves a plain frame, never a broken
                  // image.
                  errorBuilder: (_, _, _) => const SizedBox.expand(),
                ),
              ),
            ),
          ),
          const SizedBox(height: gmMStackTight),
          // Room for two lines is always kept, so a short name and a
          // wrapping one give cards of the same height and a picker that
          // swaps its themes never shifts. A one-line name sits in the
          // middle of that room.
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0,
                child: ExcludeSemantics(
                  child: MomentsCappedText(
                    '\n',
                    style: labelStyle,
                    cap: gmMCapLabel,
                  ),
                ),
              ),
              MomentsCappedText(
                label,
                style: labelStyle,
                cap: gmMCapLabel,
                textAlign: TextAlign.center,
              ),
            ],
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
        gmMBoxInset,
        gmMBoxInset,
        gmMBoxInset,
        body == null ? gmMBoxInset : gmMSection,
      ),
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
          if (body case final body?) ...[
            const SizedBox(height: gmMStack),
            MomentsCappedText(
              body,
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              cap: gmMCapBody,
            ),
          ],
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
          border: Border.all(color: divider),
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
  /// fill, a bold title and announced as selected, so colour is not the only
  /// signal.
  final bool current;

  /// A choice that exists but cannot be used here; [onTap] is ignored.
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => _build(
        context,
        box.hasBoundedWidth ? box.maxWidth / 2 : double.infinity,
      ),
    );
  }

  Widget _build(BuildContext context, double maxTrailing) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final tap = disabled ? null : onTap;
    // At large text the value goes under the title, so neither is squeezed
    // into half a line and a word is never split.
    final stacked =
        value != null &&
        trailing == null &&
        selected == null &&
        MediaQuery.textScalerOf(context).scale(19) / 19 >= gmMCarerStackedScale;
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
                style: text.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                  fontVariations: const [FontVariation.weight(400)],
                ),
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
      style: text.bodyLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: current ? FontWeight.w700 : null,
        fontVariations: current ? const [FontVariation.weight(700)] : null,
      ),
      cap: gmMCapBody,
    );
    final subtitleText = subtitle == null
        ? null
        : MomentsCappedText(
            subtitle!,
            carer: true,
            style: text.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w400,
              fontVariations: const [FontVariation.weight(400)],
            ),
            cap: gmMCapSmall,
          );
    final valueText = !stacked
        ? null
        : MomentsCappedText(
            value!,
            carer: true,
            style: text.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w400,
              fontVariations: const [FontVariation.weight(400)],
            ),
            cap: gmMCapBody,
          );
    final Widget content;
    if (stacked) {
      content = Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The icon and the title share the first line.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (leadingIcon != null) ...[
                      MomentsIcon(leadingIcon!, color: scheme.primary),
                      const SizedBox(width: gmMStack),
                    ],
                    Expanded(child: titleText),
                  ],
                ),
                ?subtitleText,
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
              children: [titleText, ?subtitleText],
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
      vertical: gmMStackTight,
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
    return _Pressable(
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
      padding: const EdgeInsetsDirectional.only(
        start: gmMBoxInset,
        bottom: gmMStackTight,
      ),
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
/// [outlined] gives the quieter green-outline variant.
class MomentsCarerButton extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.onTap,
    this.outlined = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final GmMIcon? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = outlined ? scheme.primary : scheme.onPrimary;
    return _Pressable(
      fill: outlined ? scheme.surface : scheme.primary,
      pressedFill: outlined ? scheme.primaryContainer : scheme.onSurface,
      outline: outlined ? scheme.primary : null,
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

/// A choice card of the first run (`GM_REDESIGN`, carer look): a person's
/// illustration on the start side (about 40% of the card), then a bold label
/// and one line under it. One button, announced as the label and the line.
/// The illustration is decorative.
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

  /// Words on top and the picture under them, the person standing on the
  /// card's bottom edge (iPad grid), instead of the picture beside the words.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (stacked) return _stackedCard(context, text, scheme);
    // The picture side is at most a square of the card's least height, so
    // a wide card (iPad) never enlarges the person and crops their head.
    return LayoutBuilder(
      builder: (context, constraints) => _Pressable(
        fill: scheme.surface,
        pressedFill: scheme.primaryContainer,
        edge: scheme.outlineVariant,
        outline: scheme.outlineVariant,
        onTap: onTap,
        radius: gmMRadiusBox,
        minHeight: gmMTileMin,
        // The person stands on the card's bottom edge, as in the hi-fi: no
        // inset on the picture side, so the illustration bleeds to the edge.
        padding: const EdgeInsetsDirectional.only(end: gmMStack),
        semanticsLabel: '$label, $line',
        excludeChildSemantics: true,
        // The card is as tall as its words need (at least a tile); the
        // picture fills its side without adding height of its own.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: math.min(constraints.maxWidth * 2 / 5, gmMTileMin),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: gmMTileMin),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius:
                              const BorderRadiusDirectional.horizontal(
                                start: Radius.circular(gmMRadiusBox),
                              ).resolve(Directionality.of(context)),
                          child: Image(
                            image: illustration,
                            fit: BoxFit.cover,
                            alignment: Alignment.bottomCenter,
                            excludeFromSemantics: true,
                            // A missing picture leaves a gap, never a broken
                            // image.
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: gmMBoxInset),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: gmMStack),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MomentsCappedText(
                        label,
                        style: text.titleMedium?.copyWith(
                          color: scheme.onSurface,
                        ),
                        cap: gmMCapLabel,
                      ),
                      const SizedBox(height: gmMLedge),
                      MomentsCappedText(
                        line,
                        style: text.bodyLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        cap: gmMCapBody,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on MomentsChoiceCard {
  Widget _stackedCard(
    BuildContext context,
    TextTheme text,
    ColorScheme scheme,
  ) {
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.primaryContainer,
      edge: scheme.outlineVariant,
      outline: scheme.outlineVariant,
      onTap: onTap,
      radius: gmMRadiusBox,
      minHeight: gmMTileMin,
      semanticsLabel: '$label, $line',
      excludeChildSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(gmMBoxInset),
            child: Column(
              children: [
                MomentsCappedText(
                  label,
                  textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(color: scheme.onSurface),
                  cap: gmMCapLabel,
                ),
                const SizedBox(height: gmMLedge),
                MomentsCappedText(
                  line,
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  cap: gmMCapBody,
                ),
              ],
            ),
          ),
          // A fixed picture band, so the card is as tall as its words plus
          // one tile, never as tall as the picture would like to be at the
          // card's width. The whole person stands on the bottom edge.
          SizedBox(
            height: gmMTileMin,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(gmMRadiusBox),
              ),
              // A square, centred: the person is never enlarged past it.
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox.square(
                  dimension: gmMTileMin,
                  child: Image(
                    image: illustration,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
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
/// object on cream with its label under it. Chosen: light-green fill, a 4 pt
/// green inner line and a tick. The tile never changes size; the line is
/// always 4 pt, only its colour differs. Announced as a button that is
/// selected or not.
class MomentsInterestTile extends StatelessWidget {
  const new({
    required this.label,
    required this.image,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final ImageProvider image;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tile = _Pressable(
      fill: selected ? scheme.primaryContainer : scheme.surface,
      pressedFill: scheme.primaryContainer,
      edge: scheme.outlineVariant,
      // Unchosen: the line is there but in the fill colour, so it is unseen.
      outline: selected ? scheme.primary : scheme.surface,
      outlineWidth: gmMStrokeSelected,
      onTap: onTap,
      radius: gmMRadiusBox,
      minHeight: gmMTileMin,
      minWidth: gmMTileMin,
      padding: const EdgeInsets.all(gmMTileInset),
      selected: selected,
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: Image(
                image: image,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.expand(),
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
          ),
        ],
      ),
    );
    if (!selected) return tile;
    return Stack(
      children: [
        tile,
        PositionedDirectional(
          top: gmMTileInset + gmMStrokeSelected,
          end: gmMTileInset + gmMStrokeSelected,
          child: ExcludeSemantics(
            child: _Badge(fill: scheme.primary, tick: scheme.onPrimary),
          ),
        ),
      ],
    );
  }
}
