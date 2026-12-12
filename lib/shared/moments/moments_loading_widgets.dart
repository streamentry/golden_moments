import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Three small dots whose brightness moves along them (1 / .55 / .25) on a
/// 1.6 s ease-in-out loop. The only motion of the loading screen. With
/// Reduce Motion they stay still. Decoration: excluded from semantics.
class MomentsPulseDots extends StatefulWidget {
  const new({super.key, this.color});

  /// The dot colour; the theme's `onSurface` (paper on the green) when null.
  final Color? color;

  @override
  State<MomentsPulseDots> createState() => _MomentsPulseDotsState();
}

class _MomentsPulseDotsState extends State<MomentsPulseDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: gmMPulseLoopMs),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Only touched when it moved: setting a value notifies, and this
      // runs while the tree is being built.
      if (_controller.isAnimating) _controller.stop();
      if (_controller.value != 0) _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The opacity of dot [index] when the loop is [t] of the way round: the
  /// lead moves 0 → 1 → 2 → 0, and each dot eases between the three levels.
  static double opacityOf(int index, double t) {
    const levels = gmMPulseDotOpacities;
    final position =
        ((index - t * levels.length) % levels.length + levels.length) %
        levels.length;
    final from = position.floor() % levels.length;
    final to = (from + 1) % levels.length;
    final eased = Curves.easeInOut.transform(position - position.floor());
    // Moving along the loop, a dot goes from level `from` to the next level
    // down, and the last one rises back to the lead.
    return levels[from] + (levels[to] - levels[from]) * eased;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < gmMPulseDotOpacities.length; i++) ...[
              if (i > 0) const SizedBox(width: gmMStackTight),
              Opacity(
                key: ValueKey('moments-pulse-dot-$i'),
                opacity: opacityOf(i, _controller.value),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                  child: const SizedBox.square(dimension: gmMPulseDotSize),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A Moments scene picture. While it is not decoded yet the screen shows
/// soft green paper with the pulse dots; then the picture fades in over
/// 200 ms (at once with Reduce Motion). A picture already in the image cache
/// shows at once, with no flash of paper. Decoration: excluded from
/// semantics.
class MomentsSceneImage extends StatelessWidget {
  const new({
    required this.image,
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.opacity = 1,
    this.placeholderDots = true,
  });

  final ImageProvider image;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double opacity;

  /// Whether the green paper shows the pulse dots while the picture is not
  /// there yet. False on the loading screen, which has its own dots.
  final bool placeholderDots;

  @override
  Widget build(BuildContext context) {
    final paper = Theme.of(context).colorScheme.surfaceContainerLowest;
    // Positioned.fill: the picture fills its place but adds no size of its
    // own, so it never stretches an IntrinsicHeight around it.
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image(
              image: image,
              fit: fit,
              alignment: alignment,
              opacity: opacity == 1 ? null : AlwaysStoppedAnimation(opacity),
              gaplessPlayback: true,
              frameBuilder: (context, child, frame, synchronous) {
                if (synchronous) return child;
                return _SceneFade(
                  paper: paper,
                  dots: placeholderDots,
                  loaded: frame != null,
                  child: child,
                );
              },
              // A scene that cannot be read stays calm green paper.
              errorBuilder: (_, _, _) => ColoredBox(color: paper),
            ),
          ),
        ],
      ),
    );
  }
}

class _SceneFade extends StatefulWidget {
  const new({
    required this.paper,
    required this.dots,
    required this.loaded,
    required this.child,
  });

  final Color paper;
  final bool dots;
  final bool loaded;
  final Widget child;

  @override
  State<_SceneFade> createState() => _SceneFadeState();
}

class _SceneFadeState extends State<_SceneFade> {
  /// Set once the picture is fully in, so the paper and its dots go away.
  bool _faded = false;

  @override
  Widget build(BuildContext context) {
    final instant = MediaQuery.disableAnimationsOf(context);
    final showPaper = !(widget.loaded && (_faded || instant));
    return Stack(
      fit: StackFit.expand,
      children: [
        if (showPaper)
          ColoredBox(
            color: widget.paper,
            child: widget.dots
                ? const Align(
                    alignment: Alignment(0, gmMScenePlaceholderDotsY),
                    child: MomentsPulseDots(),
                  )
                : null,
          ),
        AnimatedOpacity(
          opacity: widget.loaded ? 1 : 0,
          duration: instant
              ? Duration.zero
              : const Duration(milliseconds: gmMDurationTransition),
          curve: gmMCurve,
          // With Reduce Motion the paper is already gone, and this would fire
          // while the tree is being built.
          onEnd: instant
              ? null
              : () {
                  if (widget.loaded && mounted) setState(() => _faded = true);
                },
          child: widget.child,
        ),
      ],
    );
  }
}
