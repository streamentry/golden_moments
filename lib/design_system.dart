import 'dart:async';
import 'dart:math' as math;

import 'package:golden_moments/data/services/sound_service.dart';
import 'package:golden_moments/shared/widgets/pressable.dart';
/*
───────────────────────────────────────────────────────────────────────────────
 Golden Moments – design system implementation (Flutter)
───────────────────────────────────────────────────────────────────────────────
 DESIGN.md at the repository root is the contract: its YAML tokens are
 normative and this file implements them. Change both together.

 ▸ Every constant, style and widget here is **prefix-scoped (gm…)** so it
   cannot clash with 3rd-party libs.
 ▸ Screens should use stock Material widgets and `Theme.of(context)` roles;
   component styling lives in `gmBuildTheme`, not in individual screens.
 ▸ Sizes are logical pixels at 100% text size and scale with the system
   text setting between 100% and 200% ([gmTextScaleBuilder]), the range
   every screen is tested at.

*/

import 'package:material_ui/material_ui.dart';

///////////////////////////////////////////////////////////////////////////////
/// 1. COLOR TOKENS – “Golden Hour” (DESIGN.md › Colors)
///////////////////////////////////////////////////////////////////////////////
// Surfaces & text neutrals
const gmSurfRaised = Color(0xFFFFFDF7); // surface-raised: the print's white mat
const gmSurf50 = Color(0xFFFDF9F0); // background: parchment page
const gmSurf100 = Color(0xFFF5EDE0); // surface: linen tiles and cards
const gmSurf200 = Color(0xFFEADFCB); // surface-sunken: hidden-tile backs
const gmCharcoal900 = Color(0xFF222222); // on-surface: ink, primary text
const gmWalnut600 = Color(0xFF4F4539); // on-surface-variant: secondary text
const gmDriftwood500 = Color(0xFF7D7366); // outline: resting borders (≥3:1)
// High contrast (DESIGN.md › colors): used only when the person turns it on.
const gmHighContrastSurface = Color(0xFFFFFFFF); // high-contrast-surface
const gmHighContrastOnSurface = Color(0xFF111111); // high-contrast-on-surface
const gmUmber900 = Color(0xFF3C2C0A); // shadow-ink: the tint of every shadow

// Text on ink (the website footer and inverse surfaces).
const gmOnInk = Color(0xFFF3EAD9); // on-ink: reading text on ink
const gmOnInkVariant = Color(0xFFD9CFBD); // on-ink-variant: fine print on ink
const gmOnInkLink = Color(0xFFFFE9B0); // on-ink-link: links on ink

// Gold ramp. Only Antique Gold (800) and Deep Antique (700) may carry text
// or outlines; the bright golds measure below 3:1 on parchment and stay
// decorative.
const gmGold200 = Color(0xFFFFE9B0); // accent-pale: the pale edge of a glow
const gmGold300 = Color(0xFFFFE08A); // primary-container: selection fills
const gmGold400 = Color(0xFFF2C95C); // accent-deep: the warm centre of a glow
const gmGold600 = Color(0xFFC99200); // accent: ornament only, never text
const gmGold700 = Color(0xFF5F4300); // primary-deep: pressed and hovered fills
const gmGold800 = Color(0xFF7A5600); // primary: actions (6.7:1 with white)

// Status colors (always paired with an icon and a word)
const gmGreen600 = Color(0xFF256B29); // success: ready / downloaded
const gmOrange600 = Color(0xFF8C4A00); // warning: needs attention

// Functional accents
const gmSapphire50 = Color(0xFFEEF5F8); // secondary-container: notice fills
const gmSapphire100 = Color(0xFFC7DBE5); // secondary-outline: notice borders
const gmSapphire500 = Color(0xFF16688C); // secondary: informational accents
const Color gmEmerald500 = gmGreen600; // success
const gmBrick500 = Color(0xFFB03127); // error: real failures only

///////////////////////////////////////////////////////////////////////////////
/// 2. TYPOGRAPHY (DESIGN.md › Typography)
///////////////////////////////////////////////////////////////////////////////
// Two bundled families, so text renders identically offline on every
// platform and still scales with the system text size:
//  • Roboto (400/500/700) for everything that is read: body, labels,
//    buttons, chips and small titles.
//  • Fraunces Bold (a static, Latin-subset instance of the variable font at
//    opsz 48, SOFT 50, WONK 0) for headlines and large titles only: the
//    warm, soft serif of a family album. Never below 24, never for body.
// Every style names its family so component styles never fall back to
// another font. Nothing is smaller than 16.
const gmFontFamily = 'Roboto';
const gmDisplayFontFamily = 'Fraunces';

TextTheme _gmTextTheme(Color onSurface) {
  TextStyle style(double size, FontWeight weight, double height) => TextStyle(
    fontFamily: gmFontFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: onSurface,
    letterSpacing: 0,
  );
  // Fraunces is wider and taller than Roboto: tracking stays at 0 so word
  // shapes stay open for aging eyes; line heights follow the tokens.
  TextStyle display(double size, double height) => TextStyle(
    fontFamily: gmDisplayFontFamily,
    fontFamilyFallback: const [gmFontFamily],
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: height,
    color: onSurface,
    letterSpacing: 0,
  );

  return TextTheme(
    displayLarge: display(32, 1.2), // headline-display
    displayMedium: display(32, 1.2),
    displaySmall: display(30, 1.2),
    headlineLarge: display(30, 1.2), // headline-lg
    headlineMedium: display(28, 1.25), // headline-md
    headlineSmall: display(24, 1.3), // headline-sm
    titleLarge: display(24, 1.3), // title-lg
    titleMedium: style(20, FontWeight.w700, 1.35), // title-md
    titleSmall: style(18, FontWeight.w700, 1.35), // title-sm
    bodyLarge: style(20, FontWeight.w400, 1.5), // body-lg: default reading
    bodyMedium: style(18, FontWeight.w400, 1.5), // body-md
    bodySmall: style(16, FontWeight.w400, 1.5), // body-sm: the floor
    labelLarge: style(20, FontWeight.w700, 1.2), // label-lg: buttons
    labelMedium: style(18, FontWeight.w700, 1.2), // label-md: chips, nav
    labelSmall: style(16, FontWeight.w700, 1.2), // label-sm: badges
  );
}

///////////////////////////////////////////////////////////////////////////////
/// 3. SHAPES, SPACING, SIZES, ELEVATION (DESIGN.md › Layout, Shapes)
///////////////////////////////////////////////////////////////////////////////
const double gmRadiusSm = 4; // the picture inside a print mat
const double gmRadiusMd = 8; // chips, badges, snackbars, the print mat
const double gmRadiusLg = 16; // tiles, cards
const double gmRadiusXl = 28; // sheets, dialogs

const double gmSpaceXs = 4;
const double gmSpaceSm = 8;
const double gmTileGap = 12;
const double gmSpaceMd = 16;
const double gmSpaceLg = 24; // screen gutter
const double gmSpaceXl = 32; // section break

const double gmTargetMin = 48; // every control
const double gmTargetPrimary = 56; // buttons
const double gmTargetHero = 64; // the one main action on Home
const double gmTileMin = 64; // picture tiles never shrink below this
const double gmContentMaxWidth = 720; // single centered column

const double gmElevationCard = 2;
const double gmElevationModal = 8;

const double gmBorderResting = 1;
const double gmBorderSelected = 4;
const double gmMatInset = 6; // the print-white border around a mounted picture

///////////////////////////////////////////////////////////////////////////////
/// 4. THEME BUILDER  (light only: the app has no dark mode)
///////////////////////////////////////////////////////////////////////////////
ThemeData gmBuildTheme({bool highContrast = false}) {
  final onSurface = highContrast ? gmHighContrastOnSurface : gmCharcoal900;
  final background = highContrast ? gmHighContrastSurface : gmSurf50;
  final surface = highContrast ? gmHighContrastSurface : gmSurf100;

  final scheme = ColorScheme(
    brightness: Brightness.light,
    primary: gmGold800,
    onPrimary: Colors.white,
    primaryContainer: gmGold300,
    onPrimaryContainer: gmCharcoal900,
    secondary: gmSapphire500,
    onSecondary: Colors.white,
    tertiary: gmSapphire500,
    onTertiary: Colors.white,
    error: gmBrick500,
    onError: Colors.white,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: highContrast ? gmHighContrastOnSurface : gmWalnut600,
    surfaceContainerLowest: background,
    surfaceContainerLow: background,
    surfaceContainer: surface,
    surfaceContainerHigh: background,
    surfaceContainerHighest: gmSurf200,
    outline: highContrast ? gmHighContrastOnSurface : gmDriftwood500,
    outlineVariant: gmSurf200,
    inverseSurface: onSurface,
    onInverseSurface: background,
  );

  final text = _gmTextTheme(onSurface);
  const pill = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: gmSpaceLg,
    vertical: gmSpaceSm,
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: gmFontFamily,
    useMaterial3: true,
    textTheme: text,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: background,
    dividerColor: scheme.outlineVariant,
    iconTheme: IconThemeData(color: onSurface, size: 28),
    appBarTheme: AppBarTheme(
      // Content scrolled under the bar shows by tone, not a shadow: the bar
      // turns linen, like a card edge (DESIGN.md › Elevation).
      backgroundColor: WidgetStateColor.resolveWith(
        (states) =>
            states.contains(WidgetState.scrolledUnder) ? surface : background,
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: gmTargetHero,
      iconTheme: IconThemeData(color: onSurface, size: 28),
      actionsIconTheme: IconThemeData(color: onSurface, size: 28),
      titleTextStyle: text.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(gmTargetMin * 2, gmTargetPrimary),
        padding: buttonPadding,
        textStyle: text.labelLarge,
        iconSize: 28,
        shape: pill,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(gmTargetMin * 2, gmTargetPrimary),
        padding: buttonPadding,
        textStyle: text.labelLarge,
        iconSize: 28,
        shape: pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(gmTargetMin * 2, gmTargetPrimary),
            padding: buttonPadding,
            textStyle: text.labelLarge,
            iconSize: 28,
            foregroundColor: scheme.primary,
            shape: pill,
          ).copyWith(
            // A disabled button must not keep the gold "tap me" outline.
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                width: 2,
                color: states.contains(WidgetState.disabled)
                    ? scheme.onSurface.withValues(alpha: 0.24)
                    : scheme.primary,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(gmTargetMin, gmTargetPrimary),
        padding: const EdgeInsets.symmetric(horizontal: gmSpaceMd),
        textStyle: text.labelLarge,
        iconSize: 28,
        foregroundColor: scheme.primary,
        shape: pill,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(gmTargetMin),
        iconSize: 28,
      ),
    ),
    chipTheme: ChipThemeData(
      labelStyle: text.labelMedium,
      backgroundColor: background,
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      side: BorderSide(color: scheme.outline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmRadiusMd),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: gmSpaceSm,
        vertical: gmSpaceSm,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStatePropertyAll(scheme.outline),
    ),
    listTileTheme: ListTileThemeData(
      minVerticalPadding: gmSpaceSm,
      titleTextStyle: text.bodyLarge,
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      iconColor: onSurface,
    ),
    // DESIGN.md › Elevation: hierarchy from tone and borders, not shadows.
    // Content cards are linen with a 1px Driftwood border at elevation 0.
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: gmUmber900,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmRadiusLg),
        side: const BorderSide(color: gmDriftwood500),
      ),
    ),
    dialogTheme: DialogThemeData(
      // A narrower margin than Material's 40, so at large text a button
      // label wraps between words, never inside one (DESIGN.md › Text).
      insetPadding: const EdgeInsets.symmetric(
        horizontal: gmSpaceMd,
        vertical: gmSpaceLg,
      ),
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      // Shadows are warm umber, never grey (DESIGN.md › Elevation).
      shadowColor: gmUmber900,
      elevation: gmElevationModal,
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyLarge,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmRadiusXl),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      shadowColor: gmUmber900,
      modalBackgroundColor: background,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(gmRadiusXl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmRadiusMd),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: gmSurf200,
      circularTrackColor: gmSurf200,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(gmRadiusMd),
      ),
    ),
  );
}

///////////////////////////////////////////////////////////////////////////////
/// 5. ATOMS / MOLECULES
///////////////////////////////////////////////////////////////////////////////

/// PRIMARY CTA BUTTON  –  large touch target, antique-gold fill
class GmPrimaryButton extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.onTap,
    this.busy = false,
    this.disabled = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final bool disabled;

  @override
  Widget build(BuildContext parentContext) {
    final scheme = Theme.of(parentContext).colorScheme;
    final isDisabled = disabled || busy || onTap == null;
    final bg = isDisabled
        ? scheme.onSurface.withValues(alpha: 0.12)
        : scheme.primary;
    final fg = isDisabled
        ? scheme.onSurface.withValues(alpha: 0.6)
        : scheme.onPrimary;
    return Semantics(
      button: true,
      enabled: !isDisabled,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: gmTargetPrimary,
          minWidth: double.infinity,
        ),
        child: Material(
          color: bg,
          shape: const StadiumBorder(),
          child: Pressable(
            customBorder: const StadiumBorder(),
            onPressed: isDisabled ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: gmSpaceLg,
                vertical: gmSpaceSm,
              ),
              child: Center(
                child: busy
                    ? SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation(fg),
                        ),
                      )
                    : Text(
                        label,
                        textAlign: TextAlign.center,
                        style: Theme.of(parentContext).textTheme.labelLarge!
                            .copyWith(color: fg),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// OUTLINE BUTTON  –  secondary CTA
class GmOutlineButton extends StatelessWidget {
  const new({required this.label, super.key, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext parentContext) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {
          unawaited(SoundService().playTap());
          onTap?.call();
        },
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Two peer buttons that sit side by side only when both labels fit on one
/// line at the current text size, and otherwise stack full width, so a label
/// is never broken mid-phrase (GM-012). [labels] are the visible words of
/// [first] and [second]; [iconWidth] adds room for a leading icon.
///
/// When stacked, [secondOnTop] puts [second] first: use it when [second] is
/// the primary action, so reading order is action order.
class GmButtonPair extends StatelessWidget {
  const new({
    required this.first,
    required this.second,
    required this.labels,
    this.iconWidth = 0,
    this.secondOnTop = false,
    super.key,
  });

  final Widget first;
  final Widget second;
  final (String, String) labels;
  final double iconWidth;
  final bool secondOnTop;

  /// Matches the button padding and the 2px outline in [gmBuildTheme].
  static const double _chrome = gmSpaceLg * 2 + 2 * 2;

  /// Width a button needs to keep [label] on one line.
  static double neededWidth(
    BuildContext context,
    String label, {
    double iconWidth = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: Theme.of(context).textTheme.labelLarge,
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + _chrome + iconWidth;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gmSpaceMd) / 2;
        final sideBySide =
            neededWidth(context, labels.$1, iconWidth: iconWidth) <= half &&
            neededWidth(context, labels.$2, iconWidth: iconWidth) <= half;
        if (sideBySide) {
          return Row(
            children: [
              Expanded(child: first),
              const SizedBox(width: gmSpaceMd),
              Expanded(child: second),
            ],
          );
        }
        final ordered = secondOnTop ? [second, first] : [first, second];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ordered[0],
            const SizedBox(height: gmSpaceSm),
            ordered[1],
          ],
        );
      },
    );
  }
}

/// The two actions of a dialog in the [GmButtonPair] layout: side by side
/// with [primary] on the right when both labels fit, otherwise stacked full
/// width with [primary] first. In a confirmation the primary is the safe
/// choice, such as "Keep this board" (DESIGN.md › Dialogs and sheets).
/// [labels] are the visible words of ([other], [primary]).
///
/// A dialog sizes itself to its content, so the choice is made from the
/// widest the dialog can be rather than with a [LayoutBuilder]; side by
/// side, the row's own width then keeps the dialog wide enough for both.
List<Widget> gmDialogActions({
  required Widget other,
  required Widget primary,
  required (String, String) labels,
}) => [
  Builder(
    builder: (context) {
      final dialog = DialogTheme.of(context);
      final inset =
          dialog.insetPadding?.horizontal ?? _gmDialogInset.horizontal;
      final padding =
          dialog.actionsPadding?.horizontal ?? _gmDialogActionsPadding;
      // showDialog keeps the dialog inside the safe area (a notch or the
      // home indicator in landscape), and the padding it used up is gone
      // from the MediaQuery here, so read the window's own.
      final safe = MediaQueryData.fromView(View.of(context)).padding.horizontal;
      final room = MediaQuery.sizeOf(context).width - safe - inset - padding;
      final half = (room - gmSpaceMd) / 2;
      final sideBySide =
          GmButtonPair.neededWidth(context, labels.$1) <= half &&
          GmButtonPair.neededWidth(context, labels.$2) <= half;
      if (sideBySide) {
        return Row(
          children: [
            Expanded(child: other),
            const SizedBox(width: gmSpaceMd),
            Expanded(child: primary),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primary,
          const SizedBox(height: gmSpaceSm),
          other,
        ],
      );
    },
  ),
];

/// Material's dialog defaults, used when the theme leaves them unset.
const _gmDialogInset = EdgeInsets.symmetric(horizontal: 40, vertical: 24);
const double _gmDialogActionsPadding = gmSpaceLg * 2;

/// The back of a hidden tile: Oat with an inset Honey frame and a small dot
/// ornament, so it reads as the back of a card rather than a missing photo.
/// Purely decorative (DESIGN.md › Ornament); the tile's label says it is
/// hidden.
class GmTileBack extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(gmSpaceSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(gmRadiusMd),
          border: Border.all(color: gmGold600, width: 2),
        ),
        child: const Center(
          child: FractionallySizedBox(
            widthFactor: 0.3,
            heightFactor: 0.3,
            child: CustomPaint(painter: _DotOrnament()),
          ),
        ),
      ),
    );
  }
}

class _DotOrnament extends CustomPainter {
  const new();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = gmGold600;
    final step = size.shortestSide / 3;
    final radius = step / 5;
    final origin = Offset(
      (size.width - step * 3) / 2 + step / 2,
      (size.height - step * 3) / 2 + step / 2,
    );
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawCircle(
          origin + Offset(col * step, row * step),
          radius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DotOrnament oldDelegate) => false;
}

/// App-bar height that grows with the system text size, so a [GmTitle] can
/// wrap onto a second line instead of being cut off (GM-012).
/// The text sizes the app follows: the phone's own setting, held between
/// 100% (the 16px floor) and 200% (the largest size every layout is tested
/// at). The largest accessibility sizes, up to about 310% on iPhone, broke
/// single words across lines on a phone (maintainer decision, 2026-11-11).
const double gmTextScaleMin = 1;
const double gmTextScaleMax = 2;

/// A `MaterialApp.builder` that applies [gmTextScaleMin]–[gmTextScaleMax]
/// to everything below it, dialogs and sheets included.
Widget gmTextScaleBuilder(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: media.textScaler.clamp(
        minScaleFactor: gmTextScaleMin,
        maxScaleFactor: gmTextScaleMax,
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}

double gmToolbarHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  return scale <= 1.15 ? gmTargetHero : gmTargetHero * scale;
}

/// An app-bar title that wraps instead of ending in an ellipsis, at every
/// text size the app follows. Pair with [gmToolbarHeight].
class GmTitle extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, softWrap: true, maxLines: 3, overflow: TextOverflow.visible);
}

/// Gold check badge that marks a matched tile by shape, not color alone.
class GmMatchBadge extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(Icons.check, size: 28, color: scheme.onPrimary),
      ),
    );
  }
}

/// Tile outline for the resting, selected and matched states.
RoundedRectangleBorder gmTileShape(
  ColorScheme scheme, {
  bool emphasized = false,
}) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(gmRadiusLg),
  side: BorderSide(
    width: emphasized ? gmBorderSelected : gmBorderResting,
    color: emphasized ? scheme.primary : scheme.outline,
  ),
);

/// Columns for a square-tile board: the largest tiles that let the whole
/// board fit on screen, so nothing has to be remembered while scrolling.
/// Tiles never drop below [gmTileMin]; only then does the board scroll.
int gmBoardColumns({
  required int tileCount,
  required int maxColumns,
  required Size size,
}) {
  double tileFor(int columns) =>
      (size.width - (columns - 1) * gmTileGap) / columns;
  // The tile the board really gets: as wide as a column, as tall as the
  // rows allow, never below the minimum (then the board scrolls).
  double fitted(int columns) {
    final rows = (tileCount / columns).ceil();
    final byHeight = size.height.isFinite
        ? (size.height - (rows - 1) * gmTileGap) / rows
        : double.infinity;
    return math.max(gmTileMin, math.min(tileFor(columns), byHeight));
  }

  final upper = maxColumns < 2 ? 2 : maxColumns;
  var chosen = upper;
  for (var columns = 2; columns <= upper; columns++) {
    final tile = tileFor(columns);
    if (tile < gmTileMin) break;
    final rows = (tileCount / columns).ceil();
    if (!size.height.isFinite ||
        rows * tile + (rows - 1) * gmTileGap <= size.height) {
      chosen = columns;
      break;
    }
    if (columns == upper) chosen = upper;
  }
  while (chosen > 2 && tileFor(chosen) < gmTileMin) {
    chosen--;
  }
  // A last row with a tile or two on its own is avoided whenever a layout
  // with full rows gives tiles at least as large (4 tiles as 2 x 2, not
  // 3 + 1), preferring the fewest rows.
  if (tileCount % chosen != 0) {
    final tile = fitted(chosen);
    for (var columns = chosen - 1; columns >= 2; columns--) {
      if (tileCount % columns == 0 && fitted(columns) >= tile - 0.5) {
        return columns;
      }
    }
  }
  return chosen;
}

/// MEMORY TILE  (face-down / revealed / selected / matched) for the
/// picture-pack library. Selected and matched tiles get the 4px Antique Gold
/// border, so state is never shown by color alone. [onTap] is null when the
/// tile cannot be chosen; the caller decides, because a face-up mismatch is
/// tappable (its tap starts the next turn).
class GmMemoryTile extends StatelessWidget {
  const new({
    required this.revealed,
    required this.image,
    this.matched = false,
    this.selected = false,
    this.onTap,
    super.key,
  });
  final bool revealed;
  final bool matched;
  final bool selected;
  final ImageProvider image;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext parentContext) {
    final scheme = Theme.of(parentContext).colorScheme;
    final border = gmTileShape(scheme, emphasized: matched || selected);
    final reduceMotion = MediaQuery.disableAnimationsOf(parentContext);
    return Material(
      color: revealed ? scheme.surface : gmSurf200,
      shape: border,
      clipBehavior: Clip.antiAlias,
      child: Pressable(
        customBorder: border,
        onPressed: matched ? null : onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              switchInCurve: Curves.easeOut,
              transitionBuilder: (c, a) =>
                  RotationYTransition(turns: a, child: c),
              // The picture fills the tile to its border (no mat), clipped
              // by the tile's rounded shape; the selected and matched
              // outline is painted over its edge (DESIGN.md › Mounted print).
              child: revealed
                  ? Image(
                      key: const ValueKey('front'),
                      image: image,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : const GmTileBack(key: ValueKey('back')),
            ),
            if (matched)
              const Positioned(
                top: gmSpaceSm,
                right: gmSpaceSm,
                child: GmMatchBadge(),
              ),
          ],
        ),
      ),
    );
  }
}

// Flip helper
class RotationYTransition extends AnimatedWidget {
  const new({required Animation<double> turns, required this.child, super.key})
    : super(listenable: turns);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final val = (listenable as Animation<double>).value;
    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.001) // Perspective
      ..rotateY(val * 3.1416); // 0 → 180°

    return Transform(
      transform: transform,
      alignment: Alignment.center,
      child: val <= 0.5
          ? child
          : Transform(
              transform: Matrix4.rotationY(3.1416),
              alignment: Alignment.center,
              child: child,
            ),
    );
  }
}

///////////////////////////////////////////////////////////////////////////////
/// 6. ACCESSIBILITY SHORTCUTS
///////////////////////////////////////////////////////////////////////////////
extension GmAccessible on BuildContext {
  bool get isLargeText => MediaQuery.textScalerOf(this).scale(1) > 1.2;
}

///////////////////////////////////////////////////////////////////////////////
/// See DESIGN.md › Components for usage.

///////////////////////////////////////////////////////////////////////////////
/// 7. MOMENTS REDESIGN  (behind GM_REDESIGN compile flag)
///////////////////////////////////////////////////////////////////////////////
// Activate with: flutter run -d <device> --dart-define=GM_REDESIGN=true
// When false (default) the app looks exactly as before this PR.
const bool gmRedesign = bool.fromEnvironment('GM_REDESIGN');

/// Developer widget gallery (--dart-define=GM_GALLERY=true).
/// Only active when [gmRedesign] is also true; never shipped.
const bool gmGallery = bool.fromEnvironment('GM_GALLERY');

/// Which half of the screen the Moments theme is being applied to.
/// Player: dark forest-green surfaces, gold actions.
/// Carer: warm parchment surfaces, forest-green actions.
enum GmMomentsArea { player, carer }

// ── Font families ──────────────────────────────────────────────────────────
/// Atkinson Hyperlegible Next v2.001 (variable, OFL 1.1) – all UI text.
const gmMFontFamily = 'Atkinson Hyperlegible Next';

/// Charis SIL Bold (OFL 1.1) – display/scene-title role only.
const gmMDisplayFontFamily = 'Charis SIL';

// ── Dynamic Type caps ──────────────────────────────────────────────────────
// Max rendered size (pt/dp/px) so play screens need not scroll at large text.
// Apply at the widget level by clamping MediaQuery.textScaler per role.
const double gmMTextFloor = 17; // no text is drawn smaller (moments-small)
const double gmMCapDisplay = 47;
const double gmMCapTitle = 34;
const double gmMCapLead = 43;
const double gmMCapButton = 29;
const double gmMCapLabel = 26;
const double gmMCapBody = 59; // body scales freely to aid legibility
const double gmMCapSmall = 23;
// Carer area: every role scales as far as body text does (59 / 19), so a title
// is never smaller than the rows under it. Where one word would not fit the
// line, the text stops at the size that fits it (never split mid-word).
const double gmMCarerTextScaleMax = gmMCapBody / 19;
// From this text scale a carer row puts its value under its title.
const double gmMCarerStackedScale = 1.3;

// ── Player area – standard ─────────────────────────────────────────────────
const gmMPlayerSceneFade = Color(0xFF13422C); // page/scene background
const gmMPlayerSheet = Color(0xFF1E5A39); // card / sheet surface
const gmMPlayerSheetTexture = Color(0xFF155332); // inner texture layer
const gmMPlayerRaised = Color(0xFF13422C); // raised element over sheet
const gmMPlayerTile = Color(0xFF0F2B18); // tile face
const gmMPlayerTileEdge = Color(0xFF001A08); // deep edge / ledge
const gmMPlayerSelected = Color(0xFFFFFFFF); // selected ring / fill
const gmMPlayerTextPrimary = Color(0xFFFFFFFF); // primary text on green
const gmMPlayerTextSecondary = Color(0xFFFBF7E7); // secondary / caption
const gmMPlayerTextOnLight = Color(0xFF0F2B18); // dark text on gold/white
const gmMPlayerActionPrimary = Color(0xFFFFD86C); // gold button fill
const gmMPlayerActionTexture = Color(0xFFF5CE62); // inner texture on button
const gmMPlayerActionEdge = Color(0xFFF39430); // bottom ledge edge
const gmMPlayerActionPressed = Color(0xFFFFECAC); // pressed / highlighted
const gmMPlayerActionLabel = Color(0xFF0F2B18); // text on gold button
const gmMPlayerSecondaryLine = Color(0xFFFBF7E7); // hairline / divider
const gmMPlayerChip = Color(0xFF1E5A39); // chip background
const gmMPlayerChipEdge = Color(0xFF13422C); // chip border
const gmMPlayerMatchedBadge = Color(0xFFFFD86C); // match checkmark circle
const gmMPlayerFocus = Color(0xFFFFD86C); // focus ring
const gmMPlayerCardBack = Color(0xFF2C7444); // face-down card panel

// ── Player area – high-contrast overrides ─────────────────────────────────
const gmMPlayerSheetHc = Color(0xFF13422C);
const gmMPlayerSheetTextureHc = Color(0xFF13422C);
const gmMPlayerRaisedHc = Color(0xFF0F2B18);
const gmMPlayerTextSecondaryHc = Color(0xFFFFFFFF);
const gmMPlayerActionPrimaryHc = Color(0xFFFFECAC);
const gmMPlayerActionTextureHc = Color(0xFFFFECAC);
const gmMPlayerActionPressedHc = Color(0xFFFFF7CE);
const gmMPlayerSecondaryLineHc = Color(0xFFFFFFFF);
const gmMPlayerChipHc = Color(0xFF13422C);
const gmMPlayerChipEdgeHc = Color(0xFF0F2B18);

// ── Carer area – standard ──────────────────────────────────────────────────
const gmMCarerBg = Color(0xFFFBF7E7); // warm parchment page
const gmMCarerSurface = Color(0xFFFFFFFF); // card / sheet surface
const gmMCarerText = Color(0xFF0F2B18); // primary text
const gmMCarerTextSecondary = Color(0xFF4D4F3F); // caption / helper
const gmMCarerBorder = Color(0xFF7C7C68); // resting border (≥3:1)
const gmMCarerDivider = Color(0xFFE5DDBD); // section divider
const gmMCarerAction = Color(0xFF1E5A39); // button / link fill
const gmMCarerActionLabel = Color(0xFFFFFFFF); // text on green button
const gmMCarerFocus = Color(0xFF9B4900); // focus ring
const gmMCarerSelectedBg = Color(0xFFEFFCE2); // selected item highlight
const gmMCarerError = Color(0xFF8F2D24); // error text / icon
// First-run choice card ("Who will play?"): cream-gold all over with a
// gold-brown line and ledge, as in the hi-fi. The words carry the meaning.
const gmMCarerChoice = Color(0xFFF6E7B0);
const gmMCarerChoicePressed = Color(0xFFEEDB97);
const gmMCarerChoiceEdge = Color(0xFFE6D18A);

// ── Carer area – high-contrast overrides ──────────────────────────────────
const gmMCarerBgHc = Color(0xFFFFFFFF);
const gmMCarerTextHc = Color(0xFF001A08);
const gmMCarerTextSecondaryHc = Color(0xFF373A2C);
const gmMCarerBorderHc = Color(0xFF4D4F3F);
const gmMCarerDividerHc = Color(0xFF7C7C68);
const gmMCarerActionHc = Color(0xFF13422C);
const gmMCarerFocusHc = Color(0xFF0F2B18);
const gmMCarerSelectedBgHc = Color(0xFFE0F6CB);
const gmMCarerErrorHc = Color(0xFF7A231B);
const gmMCarerChoiceEdgeHc = Color(0xFF4D4F3F);

// ── Feedback (shared across both areas) ───────────────────────────────────
const gmMFbErrorText = Color(0xFF8F2D24);
const gmMFbErrorBg = Color(0xFFFBEAE6);
const gmMFbWarningText = Color(0xFF5D2400);
const gmMFbWarningBg = Color(0xFFFFF7CE);
const gmMFbInfoText = Color(0xFF274B76);
const gmMFbInfoBg = Color(0xFFE6EEF8);

// Home activity marks: the small landscape print on the Picture pairs and
// Look together tiles. Decoration only; the tile's words carry the meaning.
const gmMMarkMat = Color(0xFFF4F8F1);
const gmMMarkSky = Color(0xFFA9D19E);
const gmMMarkSun = Color(0xFFD9602A);
const gmMMarkHillBack = Color(0xFF4E8A50);
const gmMMarkHillFront = Color(0xFF3B7444);

// Foil: the one mark of a scene with its own sound and movement (board 54c).
// Decoration only; the sound and movement speak for themselves.
const gmMFoilLilac = Color(0xFFE9D4FF);
const gmMFoilPink = Color(0xFFF6CDE8);
const gmMFoilCream = Color(0xFFFFE7AA);
const gmMFoilMint = Color(0xFFC8F3D6);
const gmMFoilSky = Color(0xFFACD9F9);
const gmMFoilSheen = Color(0xFF5FBFAE);
const double gmMStrokeFoil = 3;
const double gmMFoilSheenOpacity = 0.2;
const double gmMRadiusFoilFrame = 40;
const gmMFoilRimWhite = Color(0xFFF7FBFF); // the chrome highlight in the rim
const double gmMFoilRim = 6; // the foil rim round a scene card
// The light sweep of a foil scene card (holographic card): one 2.4 s pass,
// then 6 s at rest. Stops under Reduce Motion. Tuấn, 2026-12-13.
const int gmMDurationFoilSweep = 2400;
const int gmMDurationFoilRest = 6000;
// Strength of the light on the picture's foil print and on the rim, and
// the width of the band as a share of the card's diagonal (Tuấn,
// 2026-12-13: two thirds as wide as first built, light on the picture,
// strong on the rim).
const double gmMFoilSweepOpacity = 0.25;
const double gmMFoilSweepRimOpacity = 0.8;
const double gmMFoilSweepWidth = 1 / 3;
// Only the picture's bright parts are "printed in foil" and catch the
// light: fully from this brightness (0..1) plus the ramp, none below it.
const double gmMFoilHoloFrom = 0.45;
const double gmMFoilHoloRamp = 0.2;
// The rainbow of the light passing over a foil scene card
// (decoration, never a signal).
const gmMFoilWashViolet = Color(0xFFB07CFF);
const gmMFoilWashPink = Color(0xFFFF6FA8);
const gmMFoilWashYellow = Color(0xFFFFD84D);
const gmMFoilWashGreen = Color(0xFF6EE07A);
const gmMFoilWashBlue = Color(0xFF4FC3F7);
const double gmMFoilCardAspect = 1.1; // width : height of a foil scene card
const double gmMFoilCardTitle = 28; // the scene name on a foil card (Charis)

// ── Spacing (4pt grid) ─────────────────────────────────────────────────────
const double gmMSheetMargin = 8;
const double gmMSheetInset = 24;
const double gmMBoxInset = 16;
const double gmMStackTight = 8;
const double gmMStack = 12;
const double gmMSection = 20;
const double gmMTileGap = 12;
const double gmMTileInset = 8;
// Picture pairs boards of 4 to 24 tiles: the frame around a tile's picture.
const double gmMBoardTileInset = 4;
// Four columns on a phone leave this gap.
const double gmMBoardGapDense = 8;
// Face-down card back (hi-fi 49): the lattice's spacing along a row and the
// largest emblem disc.
const double gmMCardBackLatticeStep = 18.3;
const double gmMCardBackEmblem = 76;
const double gmMChipInsetX = 16;
const double gmMLedge = 4; // hard bottom edge on every Moments pressable block
const double gmMButtonGap = 10; // icon-to-label gap in secondary buttons
// Idle-hint fade for the other tiles: still clearly visible and tappable.
const double gmMDimmedOpacity = 0.45;

/// The least room under the last button of a screen with a Home bar: 20 above
/// the bar, whose top edge is 13 from the bottom of the screen.
const double gmMHomeBarRoom = 33;

/// The heart on a picture card is drawn this large; it takes touches on 56.
const double gmMHeartSize = 44;
// The player's main button never stretches past this on a wide phone; on an
// iPad every button is the full width of its (already narrow) column.
const double gmMButtonMaxWidth = 400;
// The player sheet never grows wider than this on iPad.
const double gmMSheetMaxWidth = 640;

// ── iPad layouts ───────────────────────────────────────────────────────────
// A screen whose shortest side is at least this is a tablet.
const double gmMTabletShortestSide = 600;
// The carer area shows a list and a page side by side from this width.
const double gmMSplitMinWidth = 820;
// Portrait: the picture screens' sheet, centred at the bottom.
const double gmMTabletSheetWidth = 560;
// Landscape: the column on the right half of a picture screen.
const double gmMTabletSideColumn = 480;
// First-run form column.
const double gmMFormMaxWidth = 600;
// Landscape play: the instruction and the conversation idea beside the board.
const double gmMIdeaColumn = 300;
const double gmMTabletTileMaxPortrait = 320;
const double gmMTabletTileMaxLandscape = 280;
// Carer area: the list pane of the split view.
const double gmMCarerListWidth = 380;
// The bar at the start edge of the row whose page is open beside the list.
const double gmMCarerCurrentBar = 4;
// Theme chooser: a card's picture is square where there is room. On a small
// phone the 46 high place of the name gives way until the picture is 88 tall,
// then the picture down to 64; below that the page scrolls.
const double gmMThemePictureMin = 60;
const double gmMThemePictureTarget = 88;
const double gmMThemeNameMin = 46;
// Carer pages: the bar under the status bar that holds Back or Done, the
// link centred in it.
const double gmMCarerNavHeight = 60;
// First-run choice card: its least height and the person's square, which
// is taller than the card and stands on its bottom edge.
const double gmMChoiceMinHeight = 128;
const double gmMChoiceFigure = 148;
// First-run interest tile: the picture band's height (the picture is shown
// whole on cream inside it).
const double gmMInterestPhoto = 104;
// First-run style tile on a phone: the band its picture fills.
const double gmMStylePhoto = 120;
// Shade over the top of a scene so the status bar and chips stay legible.
const double gmMSceneShadeOpacity = 0.6;
// Player Home (hi-fi 2a): the scene shade under the status bar and the chip
// (0.6 at the top, 0.2 at 8 %, gone at 16 % of the screen), then the
// picture melts into the scene background: clear at half the screen, 0.55
// at 68 %, solid at 84 %.
const gmMHomeFadeStops = <double>[0, 0.08, 0.16, 0.5, 0.68, 0.84];
const gmMHomeFadeAlphas = <double>[0.6, 0.2, 0, 0, 0.55, 1];
// The height of a scene picture for its width. On a screen taller than that
// (an iPhone) Home shows the whole picture at the top, and the fade follows
// the picture: solid exactly at its bottom edge.
const double gmMScenePictureAspect = 1.5;
const gmMHomePictureFadeStops = <double>[0, 0.116, 0.232, 0.6, 0.8, 1];
// A scene picture above content (break, picture moment; hi-fi 3b): a shade
// as strong as [gmMSceneShadeOpacity] under the whole status bar, gone this
// far below it.
const double gmMPictureShadeFade = 44;
// Under the status bar the picture is also blurred, strongest at the top
// edge and easing to sharp just below the status bar (its height times
// gmMSceneBlurReach): this many bands, each a little less blurred than the
// one above.
const double gmMSceneBlurSigma = 12;
const int gmMSceneBlurBands = 8;
const double gmMSceneBlurReach = 1.2;
// The barrier behind a centred card (the iPad carer gate) dims the whole
// screen, picture included, by this much.
const double gmMScrimOpacity = 0.6;

/// The scrim behind a carer question, over the carer text colour.
const double gmMCarerScrimOpacity = 0.5;

/// How much paper covers a hidden picture in the library.
const double gmMHiddenVeilOpacity = 0.6;

/// The soft edge under a question whose words scroll.
const double gmMDialogFade = 56;

/// A question keeps its buttons in view from this height up; lower, the
/// whole card scrolls.
const double gmMDialogPinnedMinHeight = 420;

/// A carer row with a switch.
const double gmMCarerSwitchRowHeight = 64;

/// From this text size on, tiles stand one above the other.
const double gmMStackTextScale = 1.5;

/// iPad on its side: how far below the middle a held row of buttons ends.
const double gmMTabletSideHold = 160;

// ── Loading screen ─────────────────────────────────────────────────────────
// The mark above the name, and where the bottom of the name sits above the
// screen's bottom edge, per form factor (phone / iPad portrait / iPad
// landscape). The native iOS launch screen pins the name at the same place,
// so nothing moves when Flutter takes over.
const double gmMLoadingMarkPhone = 104;
const double gmMLoadingMarkTabletPortrait = 136;
const double gmMLoadingMarkTabletLandscape = 120;
const double gmMLoadingNameBottomPhone = 166;
const double gmMLoadingNameBottomTabletPortrait = 199;
const double gmMLoadingNameBottomTabletLandscape = 199;
// The scene's fade, top to bottom, into the page green: stop positions and
// the green's opacity at each (hi-fi 53, launch/SPEC.md).
const gmMLoadingFadeStops = <double>[0, 0.08, 0.16, 0.42, 0.6, 0.76];
const gmMLoadingFadeAlphas = <double>[0.6, 0.2, 0, 0, 0.7, 1];
const gmMLoadingFadeStopsLandscape = <double>[0, 0.08, 0.16, 0.34, 0.56, 0.7];
const gmMLoadingFadeAlphasLandscape = <double>[0.6, 0.2, 0, 0, 0.8, 1];
// iPad sizes of the two text roles on this screen (DESIGN.md type roles).
const double gmMTabletDisplaySize = 48;
const double gmMTabletBodySize = 20;
// Three pulsing dots: size, and the opacity of the lead, middle and last dot.
// The brightness moves along them on a 1.6 s ease-in-out loop.
const double gmMPulseDotSize = 8;
const List<double> gmMPulseDotOpacities = [1, 0.55, 0.25];
const int gmMPulseLoopMs = 1600;
// Home's sheet slides up this far (a share of its own height) as it arrives.
const double gmMSheetRiseOffset = 0.2;
// Where the dots sit on a scene that is still being decoded: this far down
// the picture, as an Alignment y (-1 top, 1 bottom).
const double gmMScenePlaceholderDotsY = -0.5;

// ── Radii ──────────────────────────────────────────────────────────────────
const double gmMRadiusSheet = 48;
const double gmMRadiusTile = 28;
const double gmMRadiusTileImage = 20;
// A board tile, and one narrower than gmMBoardTileSmallBelow.
const double gmMRadiusBoardTile = 24;
const double gmMRadiusBoardTileSmall = 18;
const double gmMRadiusBox = 24;
const double gmMRadiusThumb = 20;
const double gmMThumbSize = 64;

/// Pictures on the carer's cards are decoded for a card this wide.
const double gmMCardDecodeWidth = 210;

/// The least height a family photo keeps on a player screen; with less room
/// the screen scrolls.
const double gmMPhotoMinHeight = 224;

/// The square photo on the Family photos tile above the scenes.
const double gmMPhotosTilePicture = 112;

/// Where an upright family photo is cropped to a board tile, from -1 (top) to
/// 1 (bottom).
const double gmMPhotoTileAlignY = -0.5;

/// The square picture on the Today's pictures tile above them.
const double gmMTodayTilePicture = 80;

/// The box a family photo is shown whole in on its options page.
const double gmMPhotoOptionsHeight = 240;

/// "Make bigger" shows a family photo at least this many times larger, or as
/// large as fills the screen when that is more.
const double gmMPhotoBigger = 2;

/// The large picture on a carer page about one picture, by the room there is.
const double gmMCarerPictureHeight = 300;
const double gmMCarerPictureHeightShort = 200;
const double gmMCarerPictureHeightWide = 400;

/// A screen lower than this (an iPhone SE) gets the short picture.
const double gmMCarerShortScreen = 700;

/// A carer page this wide shows three cards in a row, a narrower one two.
const double gmMCarerThreeCardWidth = 560;
const double gmMRadiusField = 16;
// Buttons, chips and badges use StadiumBorder (pill = full radius).

// ── Strokes ────────────────────────────────────────────────────────────────
const double gmMStrokeHairline = 1;
const double gmMStrokeControl = 2;
const double gmMStrokeChoice = 1.5;
const double gmMStrokeIcon = 2.5;
const double gmMStrokeCarerRule = 4;
const double gmMStrokeSelected = 4;
// The dark line inside the white frame of the picked board tile.
const double gmMStrokeSelectedInner = 3;
const double gmMStrokeFocus = 4;
const double gmMStrokeFocusGap = 3;

// ── Sizes ──────────────────────────────────────────────────────────────────
const double gmMTileMin = 120;
const double gmMBadgeSize = 36;

/// A board tile never gets smaller than this; then the page scrolls. The
/// smallest supported iPhone shows 16 tiles at 62.
const double gmMBoardTileMin = 56;
const double gmMBoardTileSmallBelow = 100;
const double gmMBoardBadgeSize = 28;
const double gmMBoardBadgeIcon = 20;

/// A phone lower than this (an iPhone SE) has closer spacing on a board.
const double gmMBoardShortPhone = 700;
const double gmMIconSize = 24;
const double gmMPlayerIconSize = 28;

// ── Motion ─────────────────────────────────────────────────────────────────
const int gmMDurationFeedback = 150;
const int gmMDurationTransition = 200;
// Moments: how long a mismatched pair stays in view before it turns back on
// its own, so the rule of the game shows itself (Tuấn, 2026-12-13).
const int gmMDurationMismatchPause = 1000;
// Moments, face-down levels: how long a new board shows its pictures before
// it turns over on its own, whatever its size. A glimpse of how the game
// goes, not time to memorise (product owner Tuấn, 2026-12-13).
const int gmMDurationPreview = 2000;
const Curve gmMCurve = Cubic(0.2, 0, 0, 1);
// reduced-motion: 0ms, fades only (never translate/scale).

// ── Text theme helper ──────────────────────────────────────────────────────
TextTheme _gmMTextTheme(Color onSurface) {
  // Atkinson ships as one variable font: fontWeight alone would make the
  // engine fake bold, so the weight axis is set explicitly too.
  TextStyle body(double size, FontWeight weight, double height) => TextStyle(
    fontFamily: gmMFontFamily,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    height: height,
    color: onSurface,
    letterSpacing: 0,
  );
  TextStyle display(double size, double height) => TextStyle(
    fontFamily: gmMDisplayFontFamily,
    fontFamilyFallback: const [gmMFontFamily],
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: height,
    color: onSurface,
    letterSpacing: 0,
  );

  return TextTheme(
    // Charis SIL: scene/display titles only
    displayLarge: display(40, 1.08), // moments-display
    displayMedium: display(40, 1.08),
    displaySmall: display(40, 1.08),
    // Atkinson Bold: section and app-bar titles
    headlineLarge: body(28, FontWeight.w700, 1.15), // moments-title
    headlineMedium: body(28, FontWeight.w700, 1.15),
    headlineSmall: body(24, FontWeight.w400, 1.3), // moments-lead
    titleLarge: body(28, FontWeight.w700, 1.15), // moments-title
    titleMedium: body(19, FontWeight.w700, 1.2), // moments-label
    titleSmall: body(17, FontWeight.w700, 1.2), // moments-small (floor)
    // Atkinson Regular: reading text
    bodyLarge: body(19, FontWeight.w400, 1.35), // moments-body
    bodyMedium: body(19, FontWeight.w400, 1.35),
    bodySmall: body(17, FontWeight.w700, 1.2), // moments-small (floor)
    // Atkinson Bold: interactive labels
    labelLarge: body(22, FontWeight.w700, 1), // moments-button
    labelMedium: body(19, FontWeight.w700, 1.2), // moments-label
    labelSmall: body(17, FontWeight.w700, 1.2), // moments-small (floor)
  );
}

// ── Theme builder ──────────────────────────────────────────────────────────

/// Builds a Material [ThemeData] from the Moments design tokens.
///
/// [area] selects the player (dark forest-green) or carer (warm parchment)
/// palette. [highContrast] applies the HC overrides documented in DESIGN.md.
///
/// The player area uses dark surfaces with gold actions; its ColorScheme
/// brightness is [Brightness.dark]. The app always runs at
/// [ThemeMode.light] — the dark-green player look is a design choice, not
/// system dark mode. Carer DARK mode is deferred.
ThemeData gmBuildMomentsTheme({
  required bool highContrast,
  required GmMomentsArea area,
}) => switch (area) {
  GmMomentsArea.player => _gmMPlayerTheme(highContrast: highContrast),
  GmMomentsArea.carer => _gmMCarerTheme(highContrast: highContrast),
};

ThemeData _gmMPlayerTheme({required bool highContrast}) {
  final sheet = highContrast ? gmMPlayerSheetHc : gmMPlayerSheet;
  final actionPrimary = highContrast
      ? gmMPlayerActionPrimaryHc
      : gmMPlayerActionPrimary;
  final actionPressed = highContrast
      ? gmMPlayerActionPressedHc
      : gmMPlayerActionPressed;
  final textSecondary = highContrast
      ? gmMPlayerTextSecondaryHc
      : gmMPlayerTextSecondary;
  final secondaryLine = highContrast
      ? gmMPlayerSecondaryLineHc
      : gmMPlayerSecondaryLine;
  final raised = highContrast ? gmMPlayerRaisedHc : gmMPlayerRaised;
  final chipEdge = highContrast ? gmMPlayerChipEdgeHc : gmMPlayerChipEdge;

  final scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: actionPrimary,
    onPrimary: gmMPlayerActionLabel,
    primaryContainer: actionPressed,
    onPrimaryContainer: gmMPlayerActionLabel,
    secondary: secondaryLine,
    onSecondary: gmMPlayerTextOnLight,
    secondaryContainer: raised,
    onSecondaryContainer: gmMPlayerTextPrimary,
    tertiary: gmMPlayerMatchedBadge,
    onTertiary: gmMPlayerTextOnLight,
    tertiaryContainer: gmMPlayerTile,
    onTertiaryContainer: gmMPlayerTextPrimary,
    error: gmMFbErrorText,
    onError: Colors.white,
    errorContainer: gmMFbErrorBg,
    onErrorContainer: gmMFbErrorText,
    surface: sheet,
    onSurface: gmMPlayerTextPrimary,
    onSurfaceVariant: textSecondary,
    surfaceContainerLowest: gmMPlayerSceneFade,
    surfaceContainerLow: gmMPlayerSceneFade,
    surfaceContainer: sheet,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: gmMPlayerTile,
    outline: secondaryLine,
    outlineVariant: chipEdge,
    inverseSurface: gmMPlayerSelected,
    onInverseSurface: gmMPlayerTextOnLight,
    scrim: Colors.black,
  );

  final text = _gmMTextTheme(gmMPlayerTextPrimary);
  const pill = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: gmMSheetInset,
    vertical: gmMStackTight,
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: gmMFontFamily,
    useMaterial3: true,
    textTheme: text,
    scaffoldBackgroundColor: gmMPlayerSceneFade,
    dividerColor: scheme.outlineVariant,
    iconTheme: const IconThemeData(
      color: gmMPlayerTextPrimary,
      size: gmMPlayerIconSize,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          gmMTileMin,
          gmMTileMin,
        ), // 120×64 player primary
        padding: buttonPadding,
        textStyle: text.labelLarge,
        shape: pill,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(gmMTileMin, 56),
        padding: buttonPadding,
        textStyle: text.labelLarge,
        shape: pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(gmMTileMin, 56),
            padding: buttonPadding,
            textStyle: text.labelLarge,
            foregroundColor: actionPrimary,
            shape: pill,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                width: gmMStrokeControl,
                color: states.contains(WidgetState.disabled)
                    ? scheme.onSurface.withValues(alpha: 0.24)
                    : actionPrimary,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(gmMTileMin, 56),
        padding: const EdgeInsets.symmetric(horizontal: gmMBoxInset),
        textStyle: text.labelLarge,
        foregroundColor: actionPrimary,
        shape: pill,
      ),
    ),
    chipTheme: ChipThemeData(
      labelStyle: text.labelMedium,
      backgroundColor: highContrast ? gmMPlayerChipHc : gmMPlayerChip,
      selectedColor: actionPressed,
      checkmarkColor: gmMPlayerActionLabel,
      side: BorderSide(color: chipEdge, width: gmMStrokeControl),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: gmMChipInsetX),
    ),
    cardTheme: CardThemeData(
      color: sheet,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmMRadiusTile),
        side: BorderSide(color: chipEdge),
      ),
    ),
  );
}

ThemeData _gmMCarerTheme({required bool highContrast}) {
  final bg = highContrast ? gmMCarerBgHc : gmMCarerBg;
  final carerText = highContrast ? gmMCarerTextHc : gmMCarerText;
  final textSecondary = highContrast
      ? gmMCarerTextSecondaryHc
      : gmMCarerTextSecondary;
  final border = highContrast ? gmMCarerBorderHc : gmMCarerBorder;
  final divider = highContrast ? gmMCarerDividerHc : gmMCarerDivider;
  final action = highContrast ? gmMCarerActionHc : gmMCarerAction;
  final error = highContrast ? gmMCarerErrorHc : gmMCarerError;
  final selectedBg = highContrast ? gmMCarerSelectedBgHc : gmMCarerSelectedBg;
  final focus = highContrast ? gmMCarerFocusHc : gmMCarerFocus;
  final choiceEdge = highContrast ? gmMCarerChoiceEdgeHc : gmMCarerChoiceEdge;

  final scheme = ColorScheme(
    brightness: Brightness.light,
    primary: action,
    onPrimary: gmMCarerActionLabel,
    primaryContainer: selectedBg,
    onPrimaryContainer: carerText,
    secondary: focus,
    onSecondary: gmMCarerActionLabel,
    secondaryContainer: selectedBg,
    onSecondaryContainer: carerText,
    tertiary: gmMFbInfoText,
    onTertiary: Colors.white,
    tertiaryContainer: gmMFbInfoBg,
    onTertiaryContainer: gmMFbInfoText,
    error: error,
    onError: Colors.white,
    errorContainer: gmMFbErrorBg,
    onErrorContainer: error,
    surface: gmMCarerSurface,
    // The first-run choice card: fill, pressed fill and its line and ledge.
    secondaryFixed: gmMCarerChoice,
    secondaryFixedDim: gmMCarerChoicePressed,
    onSecondaryFixedVariant: choiceEdge,
    onSurface: carerText,
    onSurfaceVariant: textSecondary,
    surfaceContainerLowest: bg,
    surfaceContainerLow: bg,
    surfaceContainer: gmMCarerSurface,
    surfaceContainerHigh: gmMCarerSurface,
    surfaceContainerHighest: selectedBg,
    outline: border,
    outlineVariant: divider,
    inverseSurface: carerText,
    onInverseSurface: bg,
    scrim: Colors.black,
  );

  final text = _gmMTextTheme(carerText);
  const pill = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: gmMSheetInset,
    vertical: gmMStackTight,
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: gmMFontFamily,
    useMaterial3: true,
    textTheme: text,
    scaffoldBackgroundColor: bg,
    dividerColor: divider,
    // As the hi-fi: a green track when on, the resting border colour when
    // off (>=3:1 on white), a white knob, no extra outline. Shown as the
    // platform's own switch (Switch.adaptive) on iOS.
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(gmMCarerSurface),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? action : border,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    iconTheme: IconThemeData(color: carerText, size: gmMIconSize),
    appBarTheme: AppBarTheme(
      backgroundColor: WidgetStateColor.resolveWith(
        (states) =>
            states.contains(WidgetState.scrolledUnder) ? gmMCarerSurface : bg,
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: gmTargetHero,
      iconTheme: IconThemeData(color: carerText, size: gmMIconSize),
      actionsIconTheme: IconThemeData(color: carerText, size: gmMIconSize),
      titleTextStyle: text.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(gmTargetMin * 2, 56),
        padding: buttonPadding,
        textStyle: text.labelLarge,
        shape: pill,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(gmTargetMin * 2, 56),
        padding: buttonPadding,
        textStyle: text.labelLarge,
        shape: pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(gmTargetMin * 2, 56),
            padding: buttonPadding,
            textStyle: text.labelLarge,
            foregroundColor: action,
            shape: pill,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                width: gmMStrokeControl,
                color: states.contains(WidgetState.disabled)
                    ? scheme.onSurface.withValues(alpha: 0.24)
                    : action,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(gmTargetMin, 56),
        padding: const EdgeInsets.symmetric(horizontal: gmMBoxInset),
        textStyle: text.labelLarge,
        foregroundColor: action,
        shape: pill,
      ),
    ),
    chipTheme: ChipThemeData(
      labelStyle: text.labelMedium,
      backgroundColor: bg,
      selectedColor: selectedBg,
      checkmarkColor: carerText,
      side: BorderSide(color: border),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: gmMChipInsetX),
    ),
    cardTheme: CardThemeData(
      color: gmMCarerSurface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmMRadiusBox),
        side: BorderSide(color: border),
      ),
    ),
    dialogTheme: DialogThemeData(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: gmMBoxInset,
        vertical: gmMSheetInset,
      ),
      backgroundColor: gmMCarerSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyLarge,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(gmMRadiusSheet),
      ),
    ),
  );
}
