import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';

/// Moments motion (DESIGN.md › Motion): the player's screens fade in over
/// 200 ms instead of sliding, so nothing travels across the screen. With
/// Reduce Motion they change at once.
///
/// The iOS back swipe from the left edge still works: while a finger drags
/// the page, it follows the finger as a normal iOS page does (the person is
/// moving it), and lets go the iOS way. The page below never shifts.
class MomentsPlayerRoute<T> extends PageRoute<T> {
  new({required this.builder, super.settings});

  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      const Duration(milliseconds: gmMDurationTransition);

  @override
  Duration get reverseTransitionDuration =>
      const Duration(milliseconds: gmMDurationTransition);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: builder(context),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final dragging = popGestureInProgress;
    final still = MediaQuery.disableAnimationsOf(context);
    // The same widgets in every state, so the page keeps its state when a
    // swipe starts or ends; only the animations they follow change.
    return CupertinoRouteTransitionMixin.buildPageTransitions<T>(
      this,
      context,
      dragging ? animation : kAlwaysCompleteAnimation,
      kAlwaysDismissedAnimation,
      FadeTransition(
        opacity: dragging || still
            ? kAlwaysCompleteAnimation
            : CurvedAnimation(parent: animation, curve: gmMCurve),
        child: child,
      ),
    );
  }
}

/// Shows [child] and fades the next one in when [child]'s key changes: the
/// screen that is left goes at once and the next fades in over 200 ms
/// ("fade through"), so two screens never show through each other. With
/// Reduce Motion the change is instant.
class MomentsFadeThrough extends StatelessWidget {
  const new({required this.child, super.key});

  /// Give it a key that changes with the step it shows.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: gmMDurationTransition);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: gmMCurve,
      switchOutCurve: const Threshold(1),
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.passthrough, children: [...previous, ?current]),
      child: child,
    );
  }
}

/// Swaps one short text or block for another with a 150 ms cross-fade
/// ("Another idea"). Instant with Reduce Motion.
class MomentsCrossFade extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: gmMDurationFeedback);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: gmMCurve,
      switchOutCurve: gmMCurve,
      layoutBuilder: (current, previous) =>
          Stack(children: [...previous, ?current]),
      child: child,
    );
  }
}

/// Haptics as in the hi-fi (App rules, iOS): a selection tick when a
/// picture is chosen, a soft impact on a match, nothing on a mismatch.
/// Haptics need no permission and send nothing anywhere.
abstract final class MomentsHaptics {
  static Future<void> choose() => HapticFeedback.selectionClick();
  static Future<void> match() => HapticFeedback.lightImpact();
}
