import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: gmBuildMomentsTheme(area: GmMomentsArea.player, highContrast: false),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('GmMIcon', () {
    test('has 41 values', () {
      expect(GmMIcon.values.length, 41);
    });

    test('all expected icon names are present', () {
      final names = GmMIcon.values.map((e) => e.name).toSet();
      for (final expected in [
        'carer',
        'pause',
        'check',
        'chat',
        'soundOn',
        'soundOff',
        'home',
        'restart',
        'refresh',
        'eye',
        'arrowLeft',
        'chevronLeft',
        'arrowRight',
        'chevronRight',
        'close',
        'plus',
        'sliders',
        'photo',
        'bell',
        'clock',
        'textSize',
        'globe',
        'lock',
        'help',
        'share',
        'trash',
        'pencil',
        'library',
        'calendar',
        'idea',
        'leaf',
        'heart',
        'heartFilled',
        'eyeOff',
        'search',
        'alert',
        'done',
        'expand',
        'pictures',
      ]) {
        expect(names, contains(expected), reason: 'Missing icon: $expected');
      }
    });
  });

  group('MomentsIcon', () {
    for (final icon in GmMIcon.values) {
      testWidgets('${icon.name} renders without exception', (tester) async {
        await tester.pumpWidget(
          _wrap(MomentsIcon(icon, color: const Color(0xFF000000), size: 24)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(MomentsIcon), findsOneWidget);
      });
    }

    testWidgets(
      'decorative icon (no semanticLabel) is excluded from semantics',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _wrap(
            const MomentsIcon(
              GmMIcon.check,
              color: Color(0xFF000000),
              size: 24,
              // No semanticLabel → ExcludeSemantics wraps the painter
            ),
          ),
        );
        await tester.pumpAndSettle();
        // The icon itself should be excluded from semantic tree
        expect(tester.getSemantics(find.byType(MomentsIcon)).label, isEmpty);
        handle.dispose();
      },
    );

    testWidgets('icon with semanticLabel is announced', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(
          const MomentsIcon(
            GmMIcon.check,
            color: Color(0xFF000000),
            size: 24,
            semanticLabel: 'Check mark',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Check mark'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('renders at the requested size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MomentsIcon(GmMIcon.home, color: Color(0xFF000000), size: 48),
        ),
      );
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byType(MomentsIcon));
      expect(size, equals(const Size(48, 48)));
    });

    testWidgets('accent color renders without exception', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MomentsIcon(
            GmMIcon.carer,
            color: Color(0xFF1B4332),
            accentColor: Color(0xFFFFD86C),
            size: 28,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('no overflow in a 320×568 screen at scale 1.0', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          Wrap(
            children: [
              for (final icon in GmMIcon.values)
                MomentsIcon(icon, color: const Color(0xFF000000), size: 24),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('back and forward point the other way when reading from the '
      'right; other icons stay', (tester) async {
    Future<bool> flipped(GmMIcon icon, TextDirection direction) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: MomentsIcon(icon, color: gmMCarerText),
        ),
      );
      final flip = tester.widget<Transform>(
        find.descendant(
          of: find.byType(MomentsIcon),
          matching: find.byType(Transform),
        ),
      );
      return flip.transform.storage.first < 0;
    }

    for (final icon in GmMIcon.values) {
      final directional = const {
        GmMIcon.arrowLeft,
        GmMIcon.arrowRight,
        GmMIcon.chevronLeft,
        GmMIcon.chevronRight,
      }.contains(icon);
      expect(await flipped(icon, TextDirection.ltr), isFalse, reason: '$icon');
      expect(
        await flipped(icon, TextDirection.rtl),
        directional,
        reason: '$icon',
      );
    }
  });
}
