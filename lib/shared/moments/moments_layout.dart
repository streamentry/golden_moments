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
}
