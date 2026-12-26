import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_gate.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import 'moments_carer_harness.dart';

bool? _result;

/// A page with one button that opens the gate and records how it closed.
class _Opener extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async => _result = await showMomentsCarerGate(context),
        child: const Text('open gate'),
      ),
    ),
  );
}

Future<void> _openGate(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await pumpCarer(tester, const _Opener(), size: size, textScale: textScale);
  await tester.tap(find.text('open gate'));
  await tester.pumpAndSettle();
}

Finder get _hold => find.bySemanticsLabel('Open carer area');

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => _result = null);

  testWidgets('shows the title, the instruction, Hold and Cancel', (
    tester,
  ) async {
    await _openGate(tester);
    expect(find.text('For carers'), findsOneWidget);
    expect(find.text('Press and hold for 2 seconds'), findsOneWidget);
    expect(find.text('Hold'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    // No number, no countdown.
    expect(find.textContaining(RegExp(r'^\d+$')), findsNothing);
  });

  testWidgets('the Hold button is at least 96 across', (tester) async {
    final handle = tester.ensureSemantics();
    await _openGate(tester);
    final size = tester.getSemantics(_hold).rect.size;
    expect(size.shortestSide, greaterThanOrEqualTo(96));
    handle.dispose();
  });

  testWidgets('a short press does not open the carer area', (tester) async {
    await _openGate(tester);
    await tester.tap(find.text('Hold'));
    await tester.pumpAndSettle();
    expect(find.text('Press and hold for 2 seconds'), findsOneWidget);
    expect(_result, isNull);
  });

  testWidgets('holding for 2 seconds opens it', (tester) async {
    await _openGate(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Hold')),
    );
    await tester.pump(const Duration(milliseconds: 1900));
    expect(_result, isNull, reason: 'not yet 2 seconds');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(_result, isTrue);
    expect(find.text('Press and hold for 2 seconds'), findsNothing);
    await gesture.up();
  });

  testWidgets('releasing early empties the ring and opens nothing', (
    tester,
  ) async {
    await _openGate(tester);
    final state = tester.state<State>(find.byType(MomentsCarerGateSheet));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Hold')),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    // Emptying takes under a second; then holding again starts from empty.
    await tester.pump(const Duration(seconds: 1));
    final again = await tester.startGesture(
      tester.getCenter(find.text('Hold')),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    expect(_result, isNull, reason: 'the first second was not kept');
    await again.up();
    await tester.pumpAndSettle();
    expect(state.mounted, isTrue);
    expect(_result, isNull);
  });

  testWidgets('with reduced motion the ring still fills', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _openGate(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Hold')),
    );
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    expect(_result, isTrue);
    await gesture.up();
  });

  testWidgets('assistive technology has one tap action that opens it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _openGate(tester);
    final node = tester.getSemantics(_hold);
    // A button named "Open carer area" with a tap action; the visual word
    // stays "Hold".
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.tap(find.semantics.byLabel('Open carer area'));
    await tester.pumpAndSettle();
    expect(_result, isTrue);
    handle.dispose();
  });

  testWidgets('Cancel closes the gate', (tester) async {
    await _openGate(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(_result, isFalse);
    expect(find.text('Press and hold for 2 seconds'), findsNothing);
  });

  group('on an iPad', () {
    for (final size in const [Size(820, 1180), Size(1180, 820)]) {
      testWidgets('is a centred card, not a bottom sheet at $size', (
        tester,
      ) async {
        await _openGate(tester, size: size);
        expect(find.byType(BottomSheet), findsNothing);
        final card = tester.getRect(find.byType(MomentsCarerGateSheet));
        expect(card.center.dx, closeTo(size.width / 2, 1));
        expect(card.center.dy, closeTo(size.height / 2, 1));
        expect(card.width, lessThanOrEqualTo(gmMTabletSideColumn));
        // The same contents as on a phone.
        expect(find.text('For carers'), findsOneWidget);
        expect(find.text('Press and hold for 2 seconds'), findsOneWidget);
        expect(find.text('Hold'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final size in const [Size(820, 1180), Size(1180, 820)]) {
      testWidgets('one strong barrier covers the whole screen at $size', (
        tester,
      ) async {
        await _openGate(tester, size: size);
        final barrier = tester
            .widgetList<ModalBarrier>(find.byType(ModalBarrier))
            .singleWhere((b) => b.color != null);
        expect(tester.getRect(find.byWidget(barrier)), Offset.zero & size);
        expect(barrier.color!.a, closeTo(gmMScrimOpacity, 0.01));
      });
    }

    testWidgets('holding opens it and Cancel closes it', (tester) async {
      await _openGate(tester, size: const Size(820, 1180));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Hold')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_result, isTrue);
      expect(find.byType(Dialog), findsNothing);

      await _openGate(tester, size: const Size(820, 1180));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(_result, isFalse);
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('no overflow at $size and ${scale * 100}% text', (
          tester,
        ) async {
          await _openGate(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expectNoAllCapsText(tester);
        });
      }
    }

    testWidgets('a phone keeps the bottom sheet', (tester) async {
      await _openGate(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    });
  });

  testWidgets('Vietnamese copy is used', (tester) async {
    await pumpCarer(tester, const _Opener(), locale: const Locale('vi'));
    await tester.tap(find.text('open gate'));
    await tester.pumpAndSettle();
    expect(find.text('Nhấn giữ trong 2 giây'), findsOneWidget);
    expect(find.text('Giữ'), findsOneWidget);
  });

  for (final size in carerSizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
        tester,
      ) async {
        await _openGate(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.byType(MomentsOutlineButton), findsOneWidget);
      });
    }
  }

  for (final language in ['en', 'ar', 'es', 'fil', 'fi', 'ml', 'ta']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('the words stay inside the Hold circle: $language ×$scale', (
        tester,
      ) async {
        final locale = Locale(language);
        await pumpCarer(
          tester,
          const _Opener(),
          size: const Size(320, 568),
          textScale: scale,
          locale: locale,
        );
        await tester.tap(find.text('open gate'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final label = find.text(lookupAppLocalizations(locale).momentsHold);
        final words = tester.getRect(label);
        final circle = tester.getRect(
          find.ancestor(of: label, matching: find.byType(DecoratedBox)).first,
        );
        for (final corner in [words.bottomLeft, words.bottomRight]) {
          expect(
            (corner - circle.center).distance,
            lessThanOrEqualTo(circle.width / 2 + 1),
          );
        }
        expect(words.center.dx, moreOrLessEquals(circle.center.dx, epsilon: 1));
      });
    }
  }
}
