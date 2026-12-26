import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Sets the status bar for a Moments screen: light text over a dark surface
/// (the player's green, a scene picture under its shade), dark text over a
/// light one (the carer area's and the first run's cream).
///
/// Wrap the screen's [Scaffold] in it, where its background is chosen.
class MomentsStatusBar extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.background,
    this.overPicture = false,
  });

  final Widget child;

  /// The colour under the status bar; the theme's page background when null.
  final Color? background;

  /// A scene picture (with its dark top shade) is under the status bar.
  final bool overPicture;

  /// The style for text over [background].
  static SystemUiOverlayStyle styleOver(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: overPicture
        ? SystemUiOverlayStyle.light
        : styleOver(background ?? Theme.of(context).scaffoldBackgroundColor),
    child: child,
  );
}

/// The room under the last button of a player screen: clear of the Home bar
/// where the device has one, the usual inset where it has none.
double momentsBottomInset(BuildContext context) {
  final safe = MediaQuery.paddingOf(context).bottom;
  return safe > 0 ? math.max(safe, gmMHomeBarRoom) : gmMSheetInset;
}

/// How much room a Moments screen has: a phone, or a tablet held upright or
/// on its side. Decided from the size the app really has (so Split View on
/// an iPad counts as a phone when the window is narrow).
enum MomentsFormFactor {
  phone,
  tabletPortrait,
  tabletLandscape;

  /// The form factor of a screen of [size].
  static MomentsFormFactor of(Size size) {
    if (size.shortestSide < gmMTabletShortestSide) return phone;
    return size.width > size.height ? tabletLandscape : tabletPortrait;
  }

  /// The form factor of the app window in [context].
  static MomentsFormFactor from(BuildContext context) =>
      of(MediaQuery.sizeOf(context));

  /// [from] without listening to later changes; safe in `initState` and after
  /// an `await`.
  static MomentsFormFactor read(BuildContext context) => of(
    context.getInheritedWidgetOfExactType<MediaQuery>()?.data.size ?? Size.zero,
  );

  bool get isTablet => this != phone;
  bool get isLandscape => this == tabletLandscape;

  /// How wide the content of a `MomentsSceneLayout` is on a screen of
  /// [size] (before the sheet's own inset is taken off each side).
  static double sceneContentWidth(Size size) => switch (of(size)) {
    phone => math.min(size.width - 2 * gmMSheetInset, gmMSheetMaxWidth),
    // The sheet is 560 wide including its own inset.
    tabletPortrait => math.min(
      size.width - 2 * gmMSheetInset,
      gmMTabletSheetWidth - 2 * gmMSheetInset,
    ),
    tabletLandscape => math.min(
      size.width / 2 - 2 * gmMSheetInset,
      gmMTabletSideColumn,
    ),
  };
}
