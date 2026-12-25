import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

const _phone = Size(390, 844);
const _small = Size(375, 667);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  Size size = _phone,
  TextDirection direction = TextDirection.ltr,
  bool scroll = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.carer,
      ),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: direction, child: app!),
      ),
      home: Scaffold(
        body: scroll
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(gmMBoxInset),
                child: child,
              )
            : child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _icon(GmMIcon icon) =>
    find.byWidgetPredicate((w) => w is MomentsIcon && w.icon == icon);

void main() {
  group('notice', () {
    testWidgets('leads with an icon only when something happened', (
      tester,
    ) async {
      await _pump(tester, const MomentsNotice('Read this.'));
      expect(find.byType(MomentsIcon), findsNothing);
      await _pump(
        tester,
        const MomentsNotice('Cleared.', kind: MomentsNoticeKind.done),
      );
      expect(_icon(GmMIcon.done), findsOneWidget);
      await _pump(
        tester,
        const MomentsNotice('Not saved.', kind: MomentsNoticeKind.problem),
      );
      expect(_icon(GmMIcon.alert), findsOneWidget);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('the icon is level with the first line at $scale', (
        tester,
      ) async {
        await _pump(
          tester,
          const MomentsNotice(
            'These notes could not be saved on this device. '
            'You can still share them now.',
            kind: MomentsNoticeKind.problem,
          ),
          textScale: scale,
        );
        final text = tester.getRect(find.byType(RichText).first);
        final icon = tester.getRect(_icon(GmMIcon.alert));
        expect(icon.center.dy, closeTo(text.top + 17 * 1.3 * scale / 2, 2));
      });
    }
  });

  group('switch row', () {
    testWidgets('the whole row turns it, and it reads as one switch', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await _pump(
        tester,
        MomentsCarerSwitchRow(
          title: 'Favorite',
          subtitle: 'Comes first.',
          value: false,
          onChanged: changes.add,
        ),
      );
      await tester.tapAt(
        tester.getTopLeft(find.byType(MomentsCarerSwitchRow)) +
            const Offset(20, 20),
      );
      await tester.tap(find.byType(Switch));
      expect(changes, [true, true]);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Favorite, Comes first.'),
      );
      expect(node.flagsCollection.isToggled, Tristate.isFalse);
      expect(node.flagsCollection.isButton, isFalse);
      handle.dispose();
    });

    testWidgets('locked: it cannot be changed and says so', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        const MomentsCarerSwitchRow(
          title: 'Hide',
          value: false,
          onChanged: null,
        ),
      );
      await tester.tap(find.byType(MomentsCarerSwitchRow));
      final node = tester.getSemantics(find.bySemanticsLabel('Hide'));
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      expect(
        tester.getSize(find.byType(MomentsCarerSwitchRow)).height,
        greaterThanOrEqualTo(gmMCarerSwitchRowHeight),
      );
      handle.dispose();
    });
  });

  group('fields', () {
    testWidgets('a text field is named by its label and stops at its limit', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        MomentsTextField(
          label: 'Name',
          help: 'Shown under the photo.',
          controller: controller,
          maxLength: 5,
        ),
      );
      final before = tester.getSize(find.byType(MomentsTextField));
      await tester.enterText(find.byType(TextField), 'Grandma');
      await tester.pumpAndSettle();
      expect(controller.text, 'Grand');
      expect(tester.getSize(find.byType(MomentsTextField)), before);
      expect(
        tester.getSize(find.byType(TextField)).height,
        greaterThanOrEqualTo(gmTargetPrimary),
      );
      expect(find.bySemanticsLabel('Name'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('search clears with one 56 button that is there only when '
        'something is typed', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        MomentsSearchField(
          hint: 'Search languages',
          clearLabel: 'Clear',
          controller: controller,
          onChanged: seen.add,
        ),
      );
      final before = tester.getSize(find.byType(TextField));
      expect(find.byTooltip('Clear'), findsNothing);
      await tester.enterText(find.byType(TextField), 'viet');
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(TextField)), before);
      expect(
        tester.getSize(find.byType(IconButton)),
        const Size.square(gmTargetPrimary),
      );
      await tester.tap(find.byTooltip('Clear'));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(seen, ['viet', '']);
    });
  });

  group('picture card', () {
    Widget card({
      bool favorite = false,
      String? hidden,
      VoidCallback? onTap,
      VoidCallback? onFavorite,
    }) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 179,
        child: MomentsPictureCard(
          name: 'Pond',
          image: null,
          favorite: favorite,
          favoriteLabel: 'Favorite, Pond',
          hiddenLabel: hidden,
          onFavorite: onFavorite,
          onTap: onTap ?? () {},
        ),
      ),
    );

    testWidgets('is the same size in every state', (tester) async {
      final sizes = <Size>{};
      for (final widget in [
        card(),
        card(onFavorite: () {}),
        card(favorite: true, onFavorite: () {}),
        card(hidden: 'Hidden', onFavorite: () {}),
      ]) {
        await _pump(tester, widget);
        sizes.add(tester.getSize(find.byType(MomentsPictureCard)));
      }
      expect(sizes, hasLength(1));
    });

    testWidgets('the heart is its own switch, apart from the card', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var opened = 0;
      var hearts = 0;
      await _pump(
        tester,
        card(favorite: true, onTap: () => opened++, onFavorite: () => hearts++),
      );
      final heart = find.bySemanticsLabel('Favorite, Pond');
      expect(
        tester.getSemantics(heart).flagsCollection.isToggled,
        Tristate.isTrue,
      );
      final target = tester.getSize(heart);
      expect(target.width, greaterThanOrEqualTo(gmTargetPrimary));
      expect(target.height, greaterThanOrEqualTo(gmTargetPrimary));
      await tester.tap(heart);
      expect((opened, hearts), (0, 1));
      await tester.tap(find.text('Pond'));
      expect((opened, hearts), (1, 1));
      await tester.pumpAndSettle();
      handle.dispose();
    });

    testWidgets('hidden says so in words and has no heart', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, card(hidden: 'Hidden', onFavorite: () {}));
      expect(find.text('Hidden'), findsOneWidget);
      expect(_icon(GmMIcon.eyeOff), findsOneWidget);
      expect(_icon(GmMIcon.heart), findsNothing);
      expect(find.bySemanticsLabel('Pond, Hidden'), findsOneWidget);
      handle.dispose();
    });
  });

  group('question', () {
    Future<List<bool>> ask(
      WidgetTester tester, {
      double textScale = 1,
      Size size = _phone,
    }) async {
      final answers = <bool>[];
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(
              await momentsAsk(
                context,
                title: 'Clear this history?',
                body:
                    'The days listed here are removed from this device. This '
                    'cannot be undone. Your pictures and other activities are '
                    'not changed.',
                cancel: 'Cancel',
                action: 'Clear this history',
              ),
            ),
            child: const Text('Open'),
          ),
        ),
        textScale: textScale,
        size: size,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return answers;
    }

    testWidgets('only the removing button answers yes; Cancel comes first', (
      tester,
    ) async {
      final answers = await ask(tester);
      expect(
        tester.getTopLeft(find.text('Cancel')).dy,
        lessThan(tester.getTopLeft(find.text('Clear this history')).dy),
      );
      await tester.tap(find.text('Clear this history'));
      await tester.pumpAndSettle();
      expect(answers, [true]);
    });

    testWidgets('Cancel and a tap outside leave things as they are', (
      tester,
    ) async {
      final answers = await ask(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
      expect(answers, [false, false]);
    });

    testWidgets('at 200% on a small phone both buttons stay on screen', (
      tester,
    ) async {
      await ask(tester, textScale: 2, size: _small);
      expect(tester.takeException(), isNull);
      for (final label in ['Cancel', 'Clear this history']) {
        final rect = tester.getRect(find.text(label));
        expect(rect.top, greaterThan(0));
        expect(rect.bottom, lessThan(_small.height));
      }
    });

    testWidgets('on a phone on its side everything can be reached', (
      tester,
    ) async {
      final answers = await ask(
        tester,
        textScale: 2,
        size: const Size(667, 375),
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Clear this history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear this history'));
      await tester.pumpAndSettle();
      expect(answers, [true]);
    });
  });

  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('nothing overflows at $scale, $direction', (tester) async {
        final controller = TextEditingController(text: 'Tea');
        addTearDown(controller.dispose);
        await _pump(
          tester,
          Column(
            children: [
              MomentsTextField(
                label: 'A few words for yourself (optional)',
                help: 'It is saved in Your notes.',
                controller: controller,
              ),
              MomentsSearchField(
                hint: 'Search languages',
                clearLabel: 'Clear',
                controller: controller,
              ),
              MomentsNotice(
                'These notes could not be saved on this device.',
                kind: MomentsNoticeKind.problem,
                actions: [MomentsCarerButton(label: 'Try again', onTap: () {})],
              ),
              MomentsCarerSwitchRow(
                title: 'Hide from this person',
                subtitle: 'At least 4 pictures stay visible.',
                value: true,
                onChanged: (_) {},
              ),
              MomentsCarerButton(
                label: 'Remove this photo',
                danger: true,
                onTap: () {},
              ),
              SizedBox(
                width: 165,
                child: MomentsPictureCard(
                  name: 'Lawn and pond',
                  image: null,
                  hiddenLabel: 'Hidden',
                  onTap: () {},
                ),
              ),
            ],
          ),
          size: const Size(320, 568),
          textScale: scale,
          direction: direction,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
