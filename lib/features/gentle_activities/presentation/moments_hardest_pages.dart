import 'dart:async';
import 'dart:io';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_history_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/today/data/today_notes.dart';
import 'package:golden_moments/features/today/presentation/today_words.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The words of [situation]; the two United States numbers say so.
SituationWords _wordsOf(Situation situation, AppLocalizations l10n) {
  final words = situationWords(situation, l10n);
  if (situation != Situation.wornOut) return words;
  return (
    label: words.label,
    tries: [
      words.tries.first,
      l10n.momentsWornOutTry2,
      l10n.momentsWornOutTry3,
    ],
    help: words.help,
  );
}

/// "Saturday, December 19"; with its year when that is not this year's.
String _dayText(BuildContext context, String day, DateTime now) {
  final date = DateTime.tryParse(day);
  if (date == null) return day;
  return date.year == now.year
      ? momentsDayText(context, date)
      : MaterialLocalizations.of(context).formatFullDate(date);
}

/// The notes as plain text to bring to an appointment.
String _asText(BuildContext context, List<TodayNote> notes) {
  final l10n = context.l10n;
  final text = StringBuffer()
    ..writeln(l10n.todayShareTitle)
    ..writeln(l10n.todayShareDisclaimer);
  for (final (:day, notes: ofDay) in TodayNotes.byDay(notes)) {
    final date = DateTime.tryParse(day);
    text
      ..writeln()
      ..writeln(
        date == null
            ? day
            : MaterialLocalizations.of(context).formatFullDate(date),
      );
    for (final note in ofDay) {
      final line =
          '- ${_wordsOf(note.situation, l10n).label}: '
          '${outcomeLabel(note.outcome, l10n)}';
      text.writeln(note.text.isEmpty ? line : '$line. ${note.text}');
    }
  }
  return text.toString().trimRight();
}

Future<void> _shareNotes(
  BuildContext context,
  ShareNotes share,
  List<TodayNote> notes,
) async {
  try {
    await share(_asText(context, notes), context.l10n.todayShareTitle);
  } on Object {
    // The share sheet did not open; the notes are untouched.
  }
}

/// "What is hardest today?" (`GM_REDESIGN`): the hard moments to choose from
/// and the way to the notes. What a moment opens is general information.
class MomentsHardestPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const TodayNotesStore(),
    this.photoDirectory = appFamilyPhotoDirectory,
    this.onPhotosChanged,
    this.share = shareNotesWithSystem,
    this.clock = DateTime.now,
  });

  final TodayNotesStore store;
  final Future<Directory> Function() photoDirectory;

  /// Family photos were added or removed from a page opened here.
  final VoidCallback? onPhotosChanged;
  final ShareNotes share;
  final DateTime Function() clock;

  @override
  State<MomentsHardestPage> createState() => _MomentsHardestPageState();
}

class _MomentsHardestPageState extends State<MomentsHardestPage> {
  /// How many notes there are; no number while there are none to count.
  int _notes = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.read();
    if (mounted) setState(() => _notes = saved.notes.length);
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MomentsCarerScaffold(
      title: l10n.todayTitle,
      intro: l10n.todayIntro,
      back: true,
      children: [
        MomentsCarerGroup(
          rows: [
            for (final situation in Situation.values)
              MomentsCarerRow(
                title: _wordsOf(situation, l10n).label,
                onTap: () => unawaited(
                  _open(
                    MomentsSituationPage(
                      situation: situation,
                      store: widget.store,
                      photoDirectory: widget.photoDirectory,
                      onPhotosChanged: widget.onPhotosChanged,
                      share: widget.share,
                      clock: widget.clock,
                    ),
                  ),
                ),
              ),
          ],
        ),
        MomentsCarerGroup(
          rows: [
            MomentsCarerRow(
              title: l10n.todayNotesHeading,
              value: _notes == 0 ? null : '$_notes',
              onTap: () => unawaited(
                _open(
                  MomentsNotesPage(
                    store: widget.store,
                    share: widget.share,
                    clock: widget.clock,
                  ),
                ),
              ),
            ),
          ],
        ),
        MomentsCarerNote(l10n.todayDisclaimer),
      ],
    );
  }
}

/// One hard moment: three things to try, when to get help, one gentle
/// activity, and how it went.
///
/// Opening the page once is one note. It is saved when an outcome is tapped;
/// another outcome, or words written after it, change that same note. Nothing
/// is written while the saved notes cannot be read.
class MomentsSituationPage extends StatefulWidget {
  const new({
    required this.situation,
    super.key,
    this.store = const TodayNotesStore(),
    this.photoDirectory = appFamilyPhotoDirectory,
    this.onPhotosChanged,
    this.share = shareNotesWithSystem,
    this.clock = DateTime.now,
  });

  final Situation situation;
  final TodayNotesStore store;
  final Future<Directory> Function() photoDirectory;
  final VoidCallback? onPhotosChanged;
  final ShareNotes share;
  final DateTime Function() clock;

  @override
  State<MomentsSituationPage> createState() => _MomentsSituationPageState();
}

class _MomentsSituationPageState extends State<MomentsSituationPage>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final GlobalKey _result = GlobalKey();

  /// Null until read.
  bool? _readable;
  FamilyPhotoState? _photos;

  /// The note of this visit, from the first outcome on.
  TodayNote? _note;

  /// Whether [_note], as it is, is on the device; null before the first try.
  bool? _saved;

  /// The words that were last handed to the store.
  String _written = '';

  /// The page is going; what is still written is not shown any more.
  bool _left = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(_saveWords);
    unawaited(_read());
    unawaited(_readPhotos());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(_putWords());
  }

  @override
  void dispose() {
    // Words written after the outcome are kept when the page is left.
    _focus.removeListener(_saveWords);
    _left = true;
    unawaited(_putWords());
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final saved = await widget.store.read();
    if (mounted) setState(() => _readable = saved.readable);
  }

  Future<void> _readPhotos() async {
    if (widget.situation != Situation.visit) return;
    FamilyPhotoState state;
    try {
      state = await familyPhotoState(await widget.photoDirectory());
    } on Object {
      state = FamilyPhotoState.unreadable;
    }
    if (mounted) setState(() => _photos = state);
  }

  void _saveWords() {
    if (!_focus.hasFocus) unawaited(_putWords());
  }

  /// Saves what was written since the outcome was tapped.
  Future<void> _putWords() async {
    final note = _note;
    if (note == null || _text.text == _written) return;
    await _put(note.outcome);
  }

  Future<void> _choose(Outcome outcome) async {
    await _put(outcome);
    if (!mounted) return;
    if (_saved == false) await _read();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final result = _result.currentContext;
      if (result == null || !result.mounted) return;
      Scrollable.ensureVisible(
        result,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(result)
            ? Duration.zero
            : const Duration(milliseconds: gmMDurationTransition),
      );
    });
  }

  Future<void> _put(Outcome outcome) async {
    final now = widget.clock();
    final note = _note = TodayNote(
      id: _note?.id ?? '${now.microsecondsSinceEpoch}',
      day: _note?.day ?? TodayNotes.localDay(now),
      situation: widget.situation,
      outcome: outcome,
      text: _text.text.trim(),
    );
    _written = _text.text;
    if (!_left) setState(() {});
    final saved = await widget.store.put(note);
    // A later change of the note has its own answer.
    if (!_left && identical(note, _note)) setState(() => _saved = saved);
  }

  /// The saved notes and the one that could not be saved.
  Future<void> _shareAll() async {
    final saved = await widget.store.read();
    if (!mounted) return;
    await _shareNotes(context, widget.share, saved.put(_note!).notes);
  }

  void _lookAtScenes(MomentsThemeActivity activity) => unawaited(
    openActivityFromCarer(
      context,
      (_, done) => MomentsThemePickerPage(
        activity: activity,
        photoDirectory: widget.photoDirectory,
        onDone: done,
      ),
    ),
  );

  Future<void> _lookAtPhotos() async {
    await openActivityFromCarer(
      context,
      (context, done) => MomentsFamilyPhotosView(
        directory: widget.photoDirectory,
        onDone: done,
        onChooseScene: () => Navigator.of(context).push(
          MomentsPlayerRoute<void>(
            builder: (_) => MomentsThemePickerPage(
              activity: MomentsThemeActivity.lookTogether,
              photoDirectory: widget.photoDirectory,
              onDone: done,
            ),
          ),
        ),
      ),
    );
    // Some may have been hidden there.
    await _readPhotos();
  }

  Future<void> _openPhotosPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => MomentsPhotosPage(
          directory: widget.photoDirectory,
          backLabel: _wordsOf(widget.situation, context.l10n).label,
          onChanged: widget.onPhotosChanged,
        ),
      ),
    );
    await _readPhotos();
  }

  /// One activity with the name it has on Home, or none when the moment is
  /// the carer's own.
  Widget? _activity(AppLocalizations l10n) {
    MomentsCarerButton button(String label, GmMIcon icon, VoidCallback onTap) =>
        MomentsCarerButton(
          label: label,
          icon: icon,
          outlined: true,
          onTap: onTap,
        );
    return switch (widget.situation) {
      Situation.goHome || Situation.lateDay || Situation.hardToTalk => button(
        l10n.commonLookTogether,
        GmMIcon.eye,
        () => _lookAtScenes(MomentsThemeActivity.lookTogether),
      ),
      Situation.sameQuestion ||
      Situation.saysNo ||
      Situation.nothingToDo => button(
        l10n.momentsPicturePairs,
        GmMIcon.play,
        () => _lookAtScenes(MomentsThemeActivity.picturePairs),
      ),
      Situation.visit => switch (_photos) {
        null || FamilyPhotoState.some => button(
          l10n.momentsFamilyPhotos,
          GmMIcon.photo,
          () => unawaited(_lookAtPhotos()),
        ),
        FamilyPhotoState.unreadable => button(
          l10n.momentsFamilyPhotos,
          GmMIcon.photo,
          () => unawaited(_openPhotosPage()),
        ),
        FamilyPhotoState.none => _noted(
          l10n.momentsVisitNoPhotos,
          button(
            l10n.momentsAddFamilyPhotos,
            GmMIcon.photo,
            () => unawaited(_openPhotosPage()),
          ),
        ),
        FamilyPhotoState.allHidden => _noted(
          l10n.momentsVisitPhotosHidden,
          button(
            l10n.momentsVisitChoosePhotos,
            GmMIcon.photo,
            () => unawaited(_openPhotosPage()),
          ),
        ),
      },
      Situation.wornOut => null,
    };
  }

  static Widget _noted(String note, Widget button) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gmMStackTight,
    children: [MomentsCarerNote(note), button],
  );

  /// A heading and what belongs to it.
  static Widget _group(String label, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: gmMSheetInset),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [MomentsCarerGroupLabel(label), ...children],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final words = _wordsOf(widget.situation, l10n);
    final activity = _activity(l10n);
    return MomentsCarerScaffold(
      title: words.label,
      back: true,
      backLabel: l10n.todayTitle,
      children: [
        MomentsCarerGroup(
          label: l10n.todayTryHeading,
          rows: [
            for (final (index, text) in words.tries.indexed)
              MomentsNumberedRow(number: index + 1, text: text),
          ],
        ),
        _group(l10n.todayGetHelp, [MomentsNotice(words.help)]),
        if (activity != null) _group(l10n.todayActivityHeading, [activity]),
        _group(l10n.todayHowHeading, _howItWent(l10n)),
        MomentsCarerNote(l10n.todayDisclaimer),
      ],
    );
  }

  List<Widget> _howItWent(AppLocalizations l10n) {
    final locked = _readable == false;
    final ready = _readable ?? false;
    final saved = _saved;
    return [
      if (locked) ...[
        Semantics(
          liveRegion: true,
          child: MomentsNotice(
            l10n.momentsNotesUnreadableBody,
            title: l10n.momentsNotesUnreadable,
            kind: MomentsNoticeKind.problem,
            actions: [
              MomentsCarerButton(
                label: l10n.commonTryAgain,
                icon: GmMIcon.refresh,
                onTap: () => unawaited(_read()),
              ),
            ],
          ),
        ),
        const SizedBox(height: gmMSheetInset),
      ],
      Opacity(
        opacity: locked ? gmMDimmedOpacity : 1,
        child: MomentsTextField(
          label: l10n.todayNoteLabel,
          controller: _text,
          focusNode: _focus,
          help: l10n.momentsNoteHelp,
          enabled: ready,
          maxLines: 4,
          maxLength: TodayNotes.maxText,
          textInputAction: TextInputAction.done,
        ),
      ),
      const SizedBox(height: gmMStackTight),
      MomentsCarerCard(
        rows: [
          for (final outcome in Outcome.values)
            MomentsCarerRow(
              title: outcomeLabel(outcome, l10n),
              selected: _note?.outcome == outcome,
              disabled: locked,
              onTap: ready ? () => unawaited(_choose(outcome)) : null,
            ),
        ],
      ),
      if (saved != null && !locked) ...[
        const SizedBox(height: gmMStackTight),
        Semantics(
          key: _result,
          liveRegion: true,
          child: saved
              ? MomentsNotice(
                  l10n.momentsNoteSaved,
                  kind: MomentsNoticeKind.done,
                )
              : MomentsNotice(
                  l10n.todayCouldNotSave,
                  kind: MomentsNoticeKind.problem,
                  actions: [
                    MomentsCarerButton(
                      label: l10n.commonTryAgain,
                      icon: GmMIcon.refresh,
                      onTap: () => unawaited(_choose(_note!.outcome)),
                    ),
                    MomentsCarerButton(
                      label: l10n.todayShare,
                      icon: GmMIcon.share,
                      outlined: true,
                      onTap: () => unawaited(_shareAll()),
                    ),
                  ],
                ),
        ),
      ],
    ];
  }
}

/// "Your notes" (`GM_REDESIGN`): what was tapped and written, by day, newest
/// first. A note is removed one at a time, after a question; all of them can
/// be shared as text. Notes that cannot be read are left alone until the
/// carer clears them.
class MomentsNotesPage extends StatefulWidget {
  const new({
    super.key,
    this.store = const TodayNotesStore(),
    this.share = shareNotesWithSystem,
    this.clock = DateTime.now,
  });

  final TodayNotesStore store;
  final ShareNotes share;
  final DateTime Function() clock;

  @override
  State<MomentsNotesPage> createState() => _MomentsNotesPageState();
}

/// What did not work.
enum _NotesProblem { remove, clear }

class _MomentsNotesPageState extends State<MomentsNotesPage> {
  /// Null while it is read: the page then says nothing rather than "nothing
  /// yet".
  SavedNotes? _saved;
  _NotesProblem? _problem;
  bool _busy = false;
  final GlobalKey _notice = GlobalKey();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.read();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _problem = null;
    });
  }

  Future<void> _remove(TodayNote note) async {
    final l10n = context.l10n;
    await _change(
      _NotesProblem.remove,
      momentsAsk(
        context,
        title: l10n.momentsNoteRemoveTitle,
        body: l10n.momentsNoteRemoveBody,
        cancel: l10n.commonCancel,
        action: l10n.momentsNoteRemove,
      ),
      () => widget.store.remove(note.id),
    );
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    await _change(
      _NotesProblem.clear,
      momentsAsk(
        context,
        title: l10n.momentsNotesClearTitle,
        body: l10n.momentsNotesClearBody,
        cancel: l10n.commonCancel,
        action: l10n.momentsNotesClear,
      ),
      widget.store.clear,
    );
  }

  Future<void> _change(
    _NotesProblem problem,
    Future<bool> question,
    Future<bool> Function() change,
  ) async {
    if (_busy) return;
    _busy = true;
    final sure = await question;
    final done = sure && await change();
    _busy = false;
    if (!sure || !mounted) return;
    await _load();
    if (done || !mounted) return;
    setState(() => _problem = problem);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = _notice.currentContext;
      if (notice != null && notice.mounted) {
        Scrollable.ensureVisible(
          notice,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = _saved;
    final problem = _problem;
    return MomentsCarerScaffold(
      title: l10n.todayNotesHeading,
      intro: l10n.todayNotesPrivacy,
      back: true,
      backLabel: l10n.todayTitle,
      children: [
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: gmMSheetInset),
            child: Semantics(
              key: _notice,
              liveRegion: true,
              child: MomentsNotice(switch (problem) {
                _NotesProblem.remove => l10n.momentsNoteRemoveFailed,
                _NotesProblem.clear => l10n.momentsNotesClearFailed,
              }, kind: MomentsNoticeKind.problem),
            ),
          ),
        if (saved != null)
          if (!saved.readable)
            ..._unreadable(l10n)
          else if (saved.notes.isEmpty)
            MomentsNotice(l10n.todayNotesEmpty)
          else
            ..._days(l10n, saved.notes),
      ],
    );
  }

  List<Widget> _unreadable(AppLocalizations l10n) => [
    MomentsNotice(
      '${l10n.momentsNotesUnreadableBody} ${l10n.momentsNotesUnreadableClear}',
      title: l10n.momentsNotesUnreadable,
      kind: MomentsNoticeKind.problem,
      actions: [
        MomentsCarerButton(
          label: l10n.commonTryAgain,
          icon: GmMIcon.refresh,
          onTap: () => unawaited(_load()),
        ),
      ],
    ),
    const SizedBox(height: gmMSheetInset),
    MomentsCarerButton(
      label: l10n.momentsNotesClear,
      danger: true,
      onTap: () => unawaited(_clear()),
    ),
  ];

  List<Widget> _days(AppLocalizations l10n, List<TodayNote> notes) => [
    for (final (:day, notes: ofDay) in TodayNotes.byDay(notes))
      MomentsCarerGroup(
        label: _dayText(context, day, widget.clock()),
        rows: [
          for (final note in ofDay)
            MomentsNoteRow(
              key: ValueKey(note.id),
              title: _wordsOf(note.situation, l10n).label,
              detail: [
                outcomeLabel(note.outcome, l10n),
                if (note.text.isNotEmpty) note.text,
              ].join(' · '),
              removeLabel: l10n.todayRemove,
              removeSpoken: l10n.momentsNoteRemoveLabel(
                _wordsOf(note.situation, l10n).label,
              ),
              onRemove: () => unawaited(_remove(note)),
            ),
        ],
      ),
    MomentsCarerButton(
      label: l10n.todayShare,
      icon: GmMIcon.share,
      onTap: () => unawaited(_shareNotes(context, widget.share, notes)),
    ),
    const SizedBox(height: gmMStackTight),
    MomentsCarerNote(l10n.momentsNotesShareNote(l10n.todayShareDisclaimer)),
  ];
}
