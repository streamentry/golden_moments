import 'dart:async';
import 'dart:io';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_daily_moment_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/wellbeing/data/routines.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// "Plan my day" (`GM_REDESIGN`): what fits the part of the day and the
/// person. The suggestions are text; only activities of the app open. Nothing
/// is saved, ticked off or counted.
class MomentsPlanPage extends StatefulWidget {
  const new({
    super.key,
    this.photoDirectory = appFamilyPhotoDirectory,
    this.clock = DateTime.now,
  });

  final Future<Directory> Function() photoDirectory;
  final DateTime Function() clock;

  @override
  State<MomentsPlanPage> createState() => _MomentsPlanPageState();
}

class _MomentsPlanPageState extends State<MomentsPlanPage> {
  late PlanTime _time = planTimeAt(widget.clock());
  PlanFor _who = PlanFor.someoneICare;

  void _open(RoutineItem item) => unawaited(
    openActivityFromCarer(
      context,
      (_, done) => switch (item) {
        RoutineItem.dailyMoment => MomentsDailyMomentPage(onDone: done),
        _ => MomentsThemePickerPage(
          activity: item == RoutineItem.matchingGame
              ? MomentsThemeActivity.picturePairs
              : MomentsThemeActivity.lookTogether,
          photoDirectory: widget.photoDirectory,
          onDone: done,
        ),
      },
    ),
  );

  /// An activity has the name it has on Home.
  static String _label(RoutineItem item, AppLocalizations l10n) =>
      switch (item) {
        RoutineItem.dailyMoment => l10n.wellbeingHomeDailyMoment,
        RoutineItem.matchingGame => l10n.momentsPicturePairs,
        RoutineItem.lookTogether => l10n.commonLookTogether,
        RoutineItem.drinkWater => l10n.wellbeingItemDrinkWater,
        RoutineItem.stepOutside => l10n.wellbeingItemStepOutside,
        RoutineItem.teaTogether => l10n.wellbeingItemTeaTogether,
        RoutineItem.callSomeone => l10n.wellbeingItemCallSomeone,
        RoutineItem.dimLights => l10n.wellbeingItemDimLights,
        RoutineItem.planTogether => l10n.wellbeingItemPlanTogether,
        RoutineItem.keepQuiet => l10n.wellbeingItemKeepQuiet,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = carerRoutineFor(_time, _who);
    final activities = [
      for (final item in items)
        if (item.opens) item,
    ];
    return MomentsCarerScaffold(
      title: l10n.wellbeingHomePlanner,
      intro: l10n.wellbeingPlannerIntro,
      back: true,
      children: [
        MomentsCarerGroup(
          label: l10n.wellbeingPlannerTime,
          rows: [
            for (final (time, label) in [
              (PlanTime.morning, l10n.wellbeingPlannerMorning),
              (PlanTime.afternoon, l10n.wellbeingPlannerAfternoon),
              (PlanTime.evening, l10n.wellbeingPlannerEvening),
            ])
              MomentsCarerRow(
                title: label,
                selected: _time == time,
                onTap: () => setState(() => _time = time),
              ),
          ],
        ),
        MomentsCarerGroup(
          label: l10n.wellbeingPlannerWhoLabel,
          rows: [
            for (final (who, label) in [
              (PlanFor.me, l10n.wellbeingPlannerForMe),
              (PlanFor.someoneICare, l10n.wellbeingPlannerForCared),
            ])
              MomentsCarerRow(
                title: label,
                selected: _who == who,
                onTap: () => setState(() => _who = who),
              ),
          ],
        ),
        MomentsCarerGroupLabel(l10n.wellbeingPlannerRoutine),
        for (final item in items)
          if (!item.opens)
            Padding(
              padding: const EdgeInsets.only(bottom: gmMStack),
              child: MomentsBulletText(_label(item, l10n)),
            ),
        if (activities.isEmpty)
          const SizedBox(height: gmMStack)
        else
          MomentsCarerGroup(
            label: l10n.momentsPlanStart,
            rows: [
              for (final item in activities)
                MomentsCarerRow(
                  title: _label(item, l10n),
                  onTap: () => _open(item),
                ),
            ],
          ),
        MomentsCarerNote(l10n.momentsPlanNote),
      ],
    );
  }
}
