import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

/// "Saturday, December 19" in the app's language, without the year (the month
/// heading has it). A language without date names gets its Material full date.
String momentsDayText(BuildContext context, DateTime day) {
  final locale = Localizations.localeOf(context);
  for (final name in [locale.toString(), locale.languageCode]) {
    if (DateFormat.localeExists(name)) {
      return DateFormat.MMMMEEEEd(name).format(day);
    }
  }
  return MaterialLocalizations.of(context).formatFullDate(day);
}

/// The name an activity has everywhere else in the app; days saved while it was
/// called Daily moment keep that name.
String momentsActivityName(AppLocalizations l10n, MomentActivity activity) =>
    switch (activity) {
      MomentActivity.todaysSession => l10n.momentsTodaysSession,
      MomentActivity.dailyMoment => l10n.wellbeingHomeDailyMoment,
      MomentActivity.todaysPictures => l10n.momentsTodaysPictures,
      MomentActivity.picturePairs => l10n.momentsPicturePairs,
      MomentActivity.lookTogether => l10n.commonLookTogether,
      MomentActivity.familyPhotos => l10n.momentsFamilyPhotos,
    };

/// "History" (`GM_REDESIGN`): the days an activity was finished together,
/// newest first, by month, each with the activities' names. No time, count,
/// streak or missed day; clearing asks first, and a record that cannot be
/// read is left alone until the carer clears it.
class MomentsHistoryPage extends StatefulWidget {
  const new({super.key, this.store = const MomentHistoryStore()});

  final MomentHistoryStore store;

  @override
  State<MomentsHistoryPage> createState() => _MomentsHistoryPageState();
}

/// What clearing did, said until the page is left.
enum _Cleared { done, failed }

class _MomentsHistoryPageState extends State<MomentsHistoryPage> {
  /// Null while it is read: the page then says nothing rather than "no days".
  MomentHistory? _history;
  _Cleared? _cleared;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final history = await widget.store.load();
    if (mounted) setState(() => _history = history);
  }

  Future<void> _clear(MomentHistory history) async {
    if (_busy) return;
    _busy = true;
    final l10n = context.l10n;
    final sure = await momentsAsk(
      context,
      title: l10n.wellbeingProgressClearTitle,
      body: history.readable
          ? l10n.momentsHistoryClearBody
          : l10n.momentsHistoryClearUnreadableBody,
      cancel: l10n.commonCancel,
      action: l10n.wellbeingProgressClear,
    );
    final cleared = sure && await widget.store.clear();
    _busy = false;
    if (!mounted || !sure) return;
    setState(() {
      _cleared = cleared ? _Cleared.done : _Cleared.failed;
      if (cleared) _history = const MomentHistory.empty();
    });
  }

  /// The days under their month, both newest first.
  List<Widget> _months(BuildContext context, MomentHistory history) {
    final l10n = context.l10n;
    final dates = MaterialLocalizations.of(context);
    final months = <String, List<Widget>>{};
    for (final (:day, :activities) in history.entries) {
      months
          .putIfAbsent(dates.formatMonthYear(day), () => [])
          .add(
            MomentsCarerRow(
              title: momentsDayText(context, day),
              subtitle: activities.isEmpty
                  ? null
                  : [
                      for (final activity in activities)
                        momentsActivityName(l10n, activity),
                    ].join(' · '),
            ),
          );
    }
    return [
      for (final MapEntry(key: month, value: rows) in months.entries)
        MomentsCarerGroup(label: month, rows: rows),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final history = _history;
    final unreadable = history != null && !history.readable;
    final empty =
        history != null && history.readable && history.entries.isEmpty;
    final notice = switch (_cleared) {
      _Cleared.failed => MomentsNotice(
        l10n.momentsHistoryClearFailed,
        kind: MomentsNoticeKind.problem,
      ),
      _Cleared.done => MomentsNotice(
        l10n.wellbeingProgressCleared,
        kind: MomentsNoticeKind.done,
      ),
      null when unreadable => MomentsNotice(
        l10n.momentsHistoryUnreadable,
        kind: MomentsNoticeKind.problem,
      ),
      null => null,
    };
    return MomentsCarerScaffold(
      title: l10n.momentsHistory,
      intro: history == null || unreadable
          ? null
          : empty
          ? l10n.momentsHistoryEmpty
          : l10n.momentsHistoryIntro,
      back: true,
      children: [
        if (notice != null) ...[
          Semantics(liveRegion: true, child: notice),
          const SizedBox(height: gmMSheetInset),
        ],
        if (history != null) ...[
          ..._months(context, history),
          if (!empty)
            MomentsCarerButton(
              label: l10n.wellbeingProgressClear,
              danger: true,
              onTap: () => unawaited(_clear(history)),
            ),
        ],
      ],
    );
  }
}
