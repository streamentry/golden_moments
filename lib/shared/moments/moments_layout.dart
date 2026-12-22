import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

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
