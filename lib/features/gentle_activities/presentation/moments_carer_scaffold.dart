import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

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
    this.topEnd,
    this.topStart,
    this.intro,
    this.bottom,
  });

  final String title;
  final List<Widget> children;

  /// Show the back link to the carer area.
  final bool back;

  /// Plain text at the top start instead of the back link ("Step 1 of 3").
  final Widget? topStart;

  /// A fixed bar under the scrolling page (the first run's "Continue"); the
  /// page scrolls above it.
  final Widget? bottom;

  /// A text button at the top end.
  final Widget? topEnd;

  /// One line under the title.
  final String? intro;

  @override
  Widget build(BuildContext context) {
    return momentsCarerTheme(
      context,
      Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final page = SingleChildScrollView(
            padding: const EdgeInsets.all(gmMSheetInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (back || topStart != null || topEnd != null)
                  Row(
                    children: [
                      if (back) const Flexible(child: _BackToCarerArea()),
                      if (topStart != null) Flexible(child: topStart!),
                      const Spacer(),
                      // Pinned to the end: a loose Flexible alone
                      // would leave "Done" floating mid-row.
                      if (topEnd != null)
                        Flexible(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: topEnd,
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: gmMStackTight),
                Semantics(
                  header: true,
                  child: MomentsCappedText(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onSurface,
                    ),
                    cap: gmMCapTitle,
                  ),
                ),
                if (intro != null) ...[
                  const SizedBox(height: gmMStackTight),
                  MomentsCappedText(
                    intro!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    cap: gmMCapBody,
                  ),
                ],
                const SizedBox(height: gmMSheetInset),
                ...children,
              ],
            ),
          );
          final bar = bottom;
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: SafeArea(
              // Top, not centre: a short page must not float down the screen.
              child: Align(
                alignment: Alignment.topCenter,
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
                                padding: const EdgeInsets.fromLTRB(
                                  gmMSheetInset,
                                  gmMStackTight,
                                  gmMSheetInset,
                                  gmMSheetInset,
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
        },
      ),
    );
  }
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
        padding: const EdgeInsets.symmetric(horizontal: gmMStack),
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
              style: theme.textTheme.labelLarge?.copyWith(color: color),
              cap: gmMCapButton,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackToCarerArea extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => MomentsCarerTextButton(
    label: context.l10n.momentsCarerArea,
    icon: GmMIcon.arrowLeft,
    onTap: () => Navigator.of(context).maybePop(),
  );
}

/// A group heading, a card of rows and the space below it: 8 / 24 / 16.
class MomentsCarerGroup extends StatelessWidget {
  const new({required this.rows, super.key, this.label});

  final String? label;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: gmMSheetInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) MomentsCarerGroupLabel(label!),
          MomentsCarerCard(rows: rows),
        ],
      ),
    );
  }
}
