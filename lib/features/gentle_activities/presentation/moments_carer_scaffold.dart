import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Marks the carer pages shown in the right pane of the iPad split view. The
/// page a row opens has no "‹ Carer area" link (the list is beside it); a
/// page opened from it has its back link as on a phone. All start at the
/// pane's start edge.
class MomentsCarerPaneScope extends InheritedWidget {
  const new({required super.child, super.key});

  /// Whether [context] is inside the split view's right pane.
  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MomentsCarerPaneScope>() != null;

  @override
  bool updateShouldNotify(MomentsCarerPaneScope oldWidget) => false;
}

/// A page of the carer area (`GM_REDESIGN`): cream page, no app bar, content
/// in one scrolling column inset by 24 and no wider than the player sheet.
///
/// [topEnd] sits at the top end ("Done"); [back] at the top start ("‹ Carer
/// area"). Both stay above the title so neither scrolls out of reach of a
/// short line.
class MomentsCarerScaffold extends StatelessWidget {
  const new({
    required this.title,
    required this.children,
    super.key,
    this.back = false,
    this.backLabel,
    this.topEnd,
    this.topStart,
    this.intro,
    this.leading,
    this.bottom,
    this.form = false,
  });

  final String title;
  final List<Widget> children;

  /// Show the back link.
  final bool back;

  /// The page the back link returns to, by its title ("Language · Display ·
  /// Privacy" above Language). Defaults to the carer area.
  final String? backLabel;

  /// Plain text at the top start instead of the back link ("Step 1 of 3").
  final Widget? topStart;

  /// A fixed bar under the scrolling page (the first run's "Continue"); the
  /// page scrolls above it.
  final Widget? bottom;

  /// A text button at the top end.
  final Widget? topEnd;

  /// One line under the title.
  final String? intro;

  /// Above the title: the picture a page is about.
  final Widget? leading;

  /// A first-run form. On an iPad its column is at most [gmMFormMaxWidth]
  /// wide and centred both ways (it scrolls when it does not fit), the top
  /// row stays at the screen's top corners, and [bottom] sits under the
  /// children at the column's width instead of pinned.
  final bool form;

  @override
  Widget build(BuildContext context) {
    return momentsCarerTheme(
      context,
      Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final tabletForm = form && MomentsFormFactor.from(context).isTablet;
          final inPane = MomentsCarerPaneScope.of(context);
          final showBack =
              back && !(inPane && (ModalRoute.of(context)?.isFirst ?? true));
          final topRow = showBack || topStart != null || topEnd != null
              ? tabletForm
                    // On an iPad the start text keeps its own width and the
                    // end action fills the rest of the line, so it sits in
                    // the screen's corner.
                    ? Row(
                        children: [
                          ?topStart,
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: topEnd,
                            ),
                          ),
                        ],
                      )
                    // Space between, not a Spacer: a Spacer took a fixed
                    // share, so the room the start text did not use was
                    // left at the end and pushed "Skip" or "Done" inwards,
                    // by a different amount on each screen.
                    : Row(
                        // Alone, the end action still goes to the end.
                        mainAxisAlignment: showBack || topStart != null
                            ? MainAxisAlignment.spaceBetween
                            : MainAxisAlignment.end,
                        children: [
                          if (showBack)
                            Flexible(child: _Back(label: backLabel)),
                          if (topStart != null) Flexible(child: topStart!),
                          if (topEnd != null)
                            Flexible(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                widthFactor: 1,
                                child: topEnd,
                              ),
                            ),
                        ],
                      )
              : null;
          final content = <Widget>[
            if (leading != null) ...[
              leading!,
              const SizedBox(height: gmMSheetInset),
            ],
            Semantics(
              header: true,
              child: MomentsCappedText(
                title,
                carer: true,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: scheme.onSurface,
                ),
                cap: gmMCapTitle,
              ),
            ),
            if (intro != null) ...[
              const SizedBox(height: gmMStackTight),
              MomentsCarerNote(intro!),
            ],
            const SizedBox(height: gmMSheetInset),
            ...children,
          ];
          if (tabletForm) {
            final screen = Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              body: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (topRow != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          gmMSheetInset,
                          gmMSheetInset,
                          gmMSheetInset,
                          0,
                        ),
                        child: topRow,
                      ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, viewport) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: viewport.maxHeight,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(gmMSheetInset),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: gmMFormMaxWidth,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ...content,
                                      if (bottom != null) ...[
                                        const SizedBox(height: gmMSheetInset),
                                        bottom!,
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            return MomentsStatusBar(
              background: theme.scaffoldBackgroundColor,
              child: screen,
            );
          }
          // Carer pages sit closer to the screen edges and the top than the
          // first run's steps, as in the hi-fi (16 at the sides, the top row
          // right under the status bar).
          // The page scrolls under the home indicator, so a long list ends
          // at the screen's edge, not on a hard line above it; its end is
          // padded clear of the indicator.
          final safeBottom = bottom == null
              ? MediaQuery.paddingOf(context).bottom
              : 0.0;
          final page = SingleChildScrollView(
            padding: form
                ? EdgeInsets.fromLTRB(
                    gmMSheetInset,
                    gmMSheetInset,
                    gmMSheetInset,
                    gmMSheetInset + safeBottom,
                  )
                : EdgeInsets.fromLTRB(
                    gmMBoxInset,
                    0,
                    gmMBoxInset,
                    gmMSheetInset + safeBottom,
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // As the hi-fi: a 60 bar right under the status bar with the
                // link centred in it, then the title 8 below.
                if (topRow != null && form)
                  topRow
                else if (topRow != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: gmMCarerNavHeight,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: topRow,
                    ),
                  )
                // In the iPad's right pane the hi-fi keeps the bar, its Back
                // hidden, so the page title lines up with "Carer area".
                else if (inPane && !form)
                  const SizedBox(height: gmMCarerNavHeight),
                const SizedBox(height: gmMStackTight),
                ...content,
              ],
            ),
          );
          final bar = bottom;
          final screen = Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: SafeArea(
              bottom: false,
              // Top, not centre: a short page must not float down the screen.
              child: Align(
                alignment: inPane
                    ? AlignmentDirectional.topStart
                    : Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: gmMSheetMaxWidth),
                  child: bar == null
                      ? page
                      : Column(
                          children: [
                            Expanded(child: page),
                            // Paper behind the bar, so tiles scrolling under it
                            // never show beside the button.
                            ColoredBox(
                              color: theme.scaffoldBackgroundColor,
                              child: Padding(
                                // The bar keeps clear of the home indicator,
                                // as before the page scrolled under it.
                                padding: EdgeInsets.fromLTRB(
                                  gmMSheetInset,
                                  gmMStackTight,
                                  gmMSheetInset,
                                  gmMSheetInset +
                                      MediaQuery.paddingOf(context).bottom,
                                ),
                                child: bar,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          );
          return MomentsStatusBar(
            background: theme.scaffoldBackgroundColor,
            child: screen,
          );
        },
      ),
    );
  }
}

/// Opens a player activity from a carer page. It always covers the whole
/// screen, also from the iPad's right pane, and [builder] gets the callback
/// for "Done", which returns to the very page it was opened from with
/// whatever was typed there.
Future<void> openActivityFromCarer(
  BuildContext context,
  Widget Function(BuildContext context, VoidCallback done) builder,
) {
  final navigator = Navigator.of(context, rootNavigator: true);
  late final Route<void> route;
  route = MomentsPlayerRoute<void>(
    builder: (context) => builder(context, () {
      navigator
        ..popUntil((other) => identical(other, route))
        ..pop();
    }),
  );
  return navigator.push(route);
}

/// A text-style button for the top of a carer page: green label, optional
/// leading icon, at least 56 high.
class MomentsCarerTextButton extends StatelessWidget {
  const new({required this.label, required this.onTap, super.key, this.icon});

  final String label;
  final VoidCallback onTap;
  final GmMIcon? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(gmTargetMin, gmTargetPrimary),
        padding: const EdgeInsets.symmetric(horizontal: gmMStackTight),
        foregroundColor: color,
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            MomentsIcon(icon!, color: color),
            const SizedBox(width: gmMStackTight),
          ],
          Flexible(
            child: MomentsCappedText(
              label,
              carer: true,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
              cap: gmMCapButton,
            ),
          ),
        ],
      ),
    );
  }
}

class _Back extends StatelessWidget {
  const new({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => MomentsCarerTextButton(
    label: label ?? context.l10n.momentsCarerArea,
    icon: GmMIcon.chevronLeft,
    onTap: () => Navigator.of(context).maybePop(),
  );
}

/// The small grey note of a carer page: the line under the title and the
/// footnote under a group. 17 regular, the text floor, as the hi-fi's notes.
class MomentsCarerNote extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MomentsCappedText(
      text,
      carer: true,
      // The small size is bold in the theme; Atkinson is a variable font, so
      // the weight is set on its axis too.
      style: theme.textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w400,
        fontVariations: const [FontVariation.weight(400)],
        height: theme.textTheme.bodyLarge?.height,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      cap: gmMCapSmall,
    );
  }
}

/// A group heading, a card of rows, its notes and the space below it.
class MomentsCarerGroup extends StatelessWidget {
  const new({required this.rows, super.key, this.label, this.notes = const []});

  final String? label;
  final List<Widget> rows;

  /// Small notes right under the card (8 apart), as the hi-fi's footnotes;
  /// the next group still starts 24 below.
  final List<Widget> notes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: gmMSheetInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) MomentsCarerGroupLabel(label!),
          MomentsCarerCard(rows: rows),
          for (final note in notes) ...[
            const SizedBox(height: gmMStackTight),
            note,
          ],
        ],
      ),
    );
  }
}

/// Asks before something is removed for good, or, with [removes] false,
/// before another step worth a question. True only when the carer chose
/// [action]; Cancel, a tap outside and Back all leave things as they are.
Future<bool> momentsAsk(
  BuildContext context, {
  required String title,
  required String body,
  required String cancel,
  required String action,
  bool removes = true,
}) async {
  final theme = gmBuildMomentsTheme(
    highContrast: context.read<HighContrastSetting?>()?.enabled ?? false,
    area: GmMomentsArea.carer,
  );
  final answer = await showDialog<bool>(
    context: context,
    barrierColor: theme.colorScheme.onSurface.withValues(
      alpha: gmMCarerScrimOpacity,
    ),
    builder: (context) => Theme(
      data: theme,
      child: SafeArea(
        minimum: const EdgeInsets.all(gmMBoxInset),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: gmMButtonMaxWidth),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: Material(
                type: MaterialType.transparency,
                child: MomentsQuestionCard(
                  title: title,
                  body: body,
                  cancelLabel: cancel,
                  actionLabel: action,
                  removes: removes,
                  onCancel: () => Navigator.of(context).pop(false),
                  onAction: () => Navigator.of(context).pop(true),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return answer ?? false;
}
