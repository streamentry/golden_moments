/// Suggested routines for the day (Activity Planner). Suggestions only: the
/// person or caregiver chooses what fits and skips the rest.
///
/// Each step is either an existing place in the app or a plain suggestion
/// with no action. Nothing here measures, scores or times anything.
enum PlanTime { morning, afternoon, evening }

enum PlanFor { me, someoneICare }

enum RoutineItem {
  /// Opens the Daily moment.
  dailyMoment,

  /// Opens the picture matching game.
  matchingGame,

  /// Opens "Look at pictures together".
  lookTogether,

  /// Plain suggestions, with no action.
  drinkWater,
  stepOutside,
  teaTogether,
  callSomeone,
  dimLights,
  planTogether,
  keepQuiet;

  /// Whether tapping the step opens a page in the app.
  bool get opens => switch (this) {
    dailyMoment || matchingGame || lookTogether => true,
    _ => false,
  };
}

/// The three steps for [time] and [who], in the order shown.
List<RoutineItem> routineFor(PlanTime time, PlanFor who) {
  return switch ((time, who)) {
    (PlanTime.morning, PlanFor.me) => const [
      RoutineItem.drinkWater,
      RoutineItem.dailyMoment,
      RoutineItem.matchingGame,
    ],
    (PlanTime.morning, PlanFor.someoneICare) => const [
      RoutineItem.planTogether,
      RoutineItem.dailyMoment,
      RoutineItem.lookTogether,
    ],
    (PlanTime.afternoon, PlanFor.me) => const [
      RoutineItem.stepOutside,
      RoutineItem.callSomeone,
      RoutineItem.lookTogether,
    ],
    (PlanTime.afternoon, PlanFor.someoneICare) => const [
      RoutineItem.teaTogether,
      RoutineItem.matchingGame,
      RoutineItem.dailyMoment,
    ],
    (PlanTime.evening, PlanFor.me) => const [
      RoutineItem.dimLights,
      RoutineItem.dailyMoment,
      RoutineItem.lookTogether,
    ],
    (PlanTime.evening, PlanFor.someoneICare) => const [
      RoutineItem.keepQuiet,
      RoutineItem.lookTogether,
      RoutineItem.dailyMoment,
    ],
  };
}

/// The suggestions of the redesign's "Plan my day". For someone one cares for
/// they are those of [routineFor], with Look together in the place of the
/// Daily moment it now holds, once even where both were suggested; "Me" is
/// the carer, so only what is good for the carer is suggested and nothing
/// opens (product owner Tuấn, 2026-12-22 and 2026-12-25).
List<RoutineItem> carerRoutineFor(PlanTime time, PlanFor who) => switch ((
  time,
  who,
)) {
  (_, PlanFor.someoneICare) => {
    for (final item in routineFor(time, who))
      if (item == RoutineItem.dailyMoment) RoutineItem.lookTogether else item,
  }.toList(),
  (PlanTime.morning, PlanFor.me) => const [
    RoutineItem.drinkWater,
    RoutineItem.stepOutside,
    RoutineItem.callSomeone,
  ],
  (PlanTime.afternoon, PlanFor.me) => const [
    RoutineItem.stepOutside,
    RoutineItem.callSomeone,
    RoutineItem.drinkWater,
  ],
  (PlanTime.evening, PlanFor.me) => const [
    RoutineItem.dimLights,
    RoutineItem.callSomeone,
    RoutineItem.drinkWater,
  ],
};

/// The part of the day it is at [now], as the greeting on Home says it:
/// morning from five until noon, evening from six and through the night.
PlanTime planTimeAt(DateTime now) => switch (now.hour) {
  < 5 => PlanTime.evening,
  < 12 => PlanTime.morning,
  < 18 => PlanTime.afternoon,
  _ => PlanTime.evening,
};
