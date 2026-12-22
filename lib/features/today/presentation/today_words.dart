import 'package:golden_moments/features/today/data/today_notes.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:share_plus/share_plus.dart';

/// Hands the notes to the system share sheet; replaceable in tests.
typedef ShareNotes = Future<void> Function(String text, String subject);

Future<void> shareNotesWithSystem(String text, String subject) async {
  await SharePlus.instance.share(ShareParams(text: text, subject: subject));
}

/// Words for one situation, in the app's language.
typedef SituationWords = ({String label, List<String> tries, String help});

SituationWords situationWords(
  Situation s,
  AppLocalizations l10n,
) => switch (s) {
  Situation.goHome => (
    label: l10n.todayGoHome,
    tries: [l10n.todayGoHomeTry1, l10n.todayGoHomeTry2, l10n.todayGoHomeTry3],
    help: l10n.todayHelpDoctor,
  ),
  Situation.sameQuestion => (
    label: l10n.todaySameQuestion,
    tries: [
      l10n.todaySameQuestionTry1,
      l10n.todaySameQuestionTry2,
      l10n.todaySameQuestionTry3,
    ],
    help: l10n.todayHelpDoctor,
  ),
  Situation.saysNo => (
    label: l10n.todaySaysNo,
    tries: [l10n.todaySaysNoTry1, l10n.todaySaysNoTry2, l10n.todaySaysNoTry3],
    help: l10n.todayHelpDoctor,
  ),
  Situation.lateDay => (
    label: l10n.todayLateDay,
    tries: [
      l10n.todayLateDayTry1,
      l10n.todayLateDayTry2,
      l10n.todayLateDayTry3,
    ],
    help: l10n.todayHelpDoctor,
  ),
  Situation.nothingToDo => (
    label: l10n.todayNothingToDo,
    tries: [
      l10n.todayNothingToDoTry1,
      l10n.todayNothingToDoTry2,
      l10n.todayNothingToDoTry3,
    ],
    help: l10n.todayHelpDoctor,
  ),
  Situation.hardToTalk => (
    label: l10n.todayHardToTalk,
    tries: [
      l10n.todayHardToTalkTry1,
      l10n.todayHardToTalkTry2,
      l10n.todayHardToTalkTry3,
    ],
    help: l10n.todayHelpDoctor,
  ),
  Situation.visit => (
    label: l10n.todayVisit,
    tries: [l10n.todayVisitTry1, l10n.todayVisitTry2, l10n.todayVisitTry3],
    help: l10n.todayHelpVisit,
  ),
  Situation.wornOut => (
    label: l10n.todayWornOut,
    tries: [
      l10n.todayWornOutTry1,
      l10n.todayWornOutTry2,
      l10n.todayWornOutTry3,
    ],
    help: l10n.todayHelpCrisis,
  ),
};

String outcomeLabel(Outcome o, AppLocalizations l10n) => switch (o) {
  Outcome.helped => l10n.todayOutcomeHelped,
  Outcome.notReally => l10n.todayOutcomeNotReally,
  Outcome.notTried => l10n.todayOutcomeNotTried,
};
