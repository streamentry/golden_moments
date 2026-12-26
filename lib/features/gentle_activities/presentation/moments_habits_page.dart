import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// "Habits worth talking about" (`GM_REDESIGN`): something to read. It opens
/// with what is not proven, never promises, and has nothing to tick off,
/// count or open.
class MomentsHabitsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MomentsCarerScaffold(
      title: l10n.habitsTitle,
      back: true,
      children: [
        MomentsNotice(l10n.momentsHabitsIntro, title: l10n.momentsHabitsLead),
        const SizedBox(height: gmMSheetInset),
        MomentsCarerGroup(
          rows: [
            for (final (title, text) in [
              (l10n.habitsHearingVisionTitle, l10n.habitsHearingVisionBody),
              (l10n.habitsHeartTitle, l10n.habitsHeartBody),
              (l10n.habitsMoveTitle, l10n.habitsMoveBody),
              (l10n.habitsConnectTitle, l10n.habitsConnectBody),
              (l10n.habitsSmokeTitle, l10n.habitsSmokeBody),
              (l10n.habitsHeadTitle, l10n.habitsHeadBody),
            ])
              MomentsReadingRow(title: title, text: text),
          ],
        ),
        MomentsCappedText(
          l10n.habitsDoctorNote,
          carer: true,
          style: Theme.of(context).textTheme.bodyLarge,
          cap: gmMCapBody,
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsCarerGroupLabel(l10n.habitsSourcesTitle),
        // Selectable, so the address can be copied; the app opens nothing.
        SelectionArea(child: MomentsCarerNote(l10n.habitsSources)),
      ],
    );
  }
}
