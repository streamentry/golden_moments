import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// How long the Hold button must stay pressed. A hold length, never shown as
/// a number or a countdown.
const momentsCarerHoldDuration = Duration(seconds: 2);

/// The carer look for a pushed or modal carer screen, following high
/// contrast like the player pages do.
Widget momentsCarerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.carer,
    ),
    child: child,
  );
}

/// Opens the hold-to-open gate over the current screen (`GM_REDESIGN`).
/// Completes with true once the gate has been opened, false when cancelled.
///
/// A bottom sheet on a phone; on an iPad a card centred on the screen, so
/// the Hold button is within reach of either hand.
Future<bool> showMomentsCarerGate(BuildContext context) async {
  final highContrast = context.read<HighContrastSetting?>()?.enabled ?? false;
  final theme = gmBuildMomentsTheme(
    highContrast: highContrast,
    area: GmMomentsArea.carer,
  );
  if (MomentsFormFactor.from(context).isTablet) {
    final opened = await showDialog<bool>(
      context: context,
      barrierColor: theme.colorScheme.scrim.withValues(alpha: gmMScrimOpacity),
      builder: (_) => Theme(
        data: theme,
        child: Dialog(
          backgroundColor: theme.colorScheme.surfaceContainerLowest,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(gmMRadiusSheet)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: gmMTabletSideColumn),
            child: const MomentsCarerGateSheet(),
          ),
        ),
      ),
    );
    return opened ?? false;
  }
  final opened = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // The cream carer page, as in the hi-fi; the rows' cards are white.
    backgroundColor: theme.colorScheme.surfaceContainerLowest,
    constraints: const BoxConstraints(maxWidth: gmMSheetMaxWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(gmMRadiusSheet)),
    ),
    builder: (_) => Theme(data: theme, child: const MomentsCarerGateSheet()),
  );
  return opened ?? false;
}

/// The gate: "Hold, not a quiz: easy for an adult, unlikely by accident."
///
/// The ring fills while a finger is down and empties if it lifts early;
/// reaching full pops the sheet with true. A plain tap does nothing. For
/// assistive technology the button also offers one tap action that opens
/// directly, since press-and-hold is not reliable with a screen reader.
class MomentsCarerGateSheet extends StatefulWidget {
  const new({super.key, this.holdDuration = momentsCarerHoldDuration});

  final Duration holdDuration;

  @override
  State<MomentsCarerGateSheet> createState() => _MomentsCarerGateSheetState();
}

class _MomentsCarerGateSheetState extends State<MomentsCarerGateSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
    // Emptying is quicker than filling.
    reverseDuration: widget.holdDuration ~/ 4,
  );
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _ring.addStatusListener((status) {
      if (status == AnimationStatus.completed) _open();
    });
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  void _open() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(true);
  }

  void _press() {
    if (!_closed) _ring.forward();
  }

  void _release() {
    if (!_closed && _ring.status != AnimationStatus.completed) {
      _ring.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(gmMSheetInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: MomentsCappedText(
              l10n.momentsForCarers,
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onSurface,
              ),
              cap: gmMCapTitle,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            l10n.momentsHoldToOpen,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            cap: gmMCapBody,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: gmMSheetInset),
          Center(
            child: _HoldButton(
              progress: _ring,
              label: l10n.momentsHold,
              spokenLabel: l10n.momentsOpenCarerArea,
              onPress: _press,
              onRelease: _release,
              onAssistiveTap: _open,
            ),
          ),
          const SizedBox(height: gmMSheetInset),
          MomentsOutlineButton(
            label: l10n.commonCancel,
            onTap: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

/// Side of the round Hold button, ring included (at least 96).
const _holdSize = 112.0;

/// How wide a line of its label may be before it wraps.
const _holdText = 72.0;

class _HoldButton extends StatelessWidget {
  const new({
    required this.progress,
    required this.label,
    required this.spokenLabel,
    required this.onPress,
    required this.onRelease,
    required this.onAssistiveTap,
  });

  final Animation<double> progress;
  final String label;
  final String spokenLabel;
  final VoidCallback onPress;
  final VoidCallback onRelease;
  final VoidCallback onAssistiveTap;

  /// The label's size over as many lines as it needs, no word broken.
  Size _measure(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textAlign: TextAlign.center,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: gmMCapSmall / (style?.fontSize ?? gmMCapSmall)),
    )..layout();
    painter.layout(maxWidth: math.max(_holdText, painter.minIntrinsicWidth));
    final size = Size(painter.width.ceilToDouble(), painter.height);
    painter.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: scheme.onPrimary);
    // "Hold" is two or three words in many languages. The circle is then as
    // large as the words and the lock need, so none of it runs over the edge.
    final text = _measure(context, style);
    final around = math.sqrt(
      math.pow(text.width, 2) + math.pow(text.height + gmMIconSize, 2),
    );
    return Semantics(
      container: true,
      button: true,
      label: spokenLabel,
      // Only assistive technology invokes this; a finger must hold.
      onTap: onAssistiveTap,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onPress(),
        onPointerUp: (_) => onRelease(),
        onPointerCancel: (_) => onRelease(),
        child: CustomPaint(
          foregroundPainter: _RingPainter(
            progress: progress,
            track: scheme.outlineVariant,
            fill: scheme.primary,
          ),
          child: Padding(
            padding: const EdgeInsets.all(gmMStackTight + gmMStrokeSelected),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: math.max(
                  _holdSize - 2 * (gmMStackTight + gmMStrokeSelected),
                  around,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: text.width),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MomentsIcon(GmMIcon.lock, color: scheme.onPrimary),
                        MomentsCappedText(
                          label,
                          style: style,
                          cap: gmMCapSmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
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

/// A quiet track with the filled part drawn over it, clockwise from the top.
/// The fill is progress, so it moves even when the system asks for less
/// motion.
class _RingPainter extends CustomPainter {
  new({required this.progress, required this.track, required this.fill})
    : super(repaint: progress);

  final Animation<double> progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = gmMStrokeSelected;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (progress.value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.value,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.track != track || old.fill != fill || old.progress != progress;
}
