import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_area_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

late Directory _photoDir;

/// Opens the page from a Home, as the carer area is reached in the app.
class _Home extends StatelessWidget {
  const new({required this.area});

  final Widget area;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => area)),
      child: const Text('home'),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget area,
  Size size,
  double scale,
) async {
  await pumpCarer(
    tester,
    _Home(area: area),
    size: size,
    textScale: scale,
    wrap: (app) => ChangeNotifierProvider(
      create: (_) => AppLanguage(initial: const Locale('en')),
      child: app,
    ),
  );
  await tester.tap(find.text('home'));
  await tester.pumpAndSettle();
}

/// The words that a line break falls inside, in every paragraph on screen.
/// Each paragraph is laid out again with the same text, scaler and width,
/// then every line start is checked.
List<String> _brokenWords(WidgetTester tester) {
  final broken = <String>[];
  final separator = RegExp(r'[\s\-\u2011\u00B7]');
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      textAlign: paragraph.textAlign,
      maxLines: paragraph.maxLines,
    )..layout(maxWidth: paragraph.size.width);
    final lines = painter.computeLineMetrics();
    for (var i = 1; i < lines.length; i++) {
      final start = painter
          .getPositionForOffset(
            Offset(
              lines[i].left + 0.5,
              lines[i].baseline - lines[i].ascent / 2,
            ),
          )
          .offset;
      if (start <= 0 || start >= text.length) continue;
      if (!separator.hasMatch(text[start - 1]) &&
          !separator.hasMatch(text[start])) {
        broken.add(text);
      }
    }
    painter.dispose();
  }
  return broken;
}

/// The size a Text is drawn at, after its own scaling.
double _drawnSize(WidgetTester tester, Finder finder) {
  final text = tester.widget<Text>(finder);
  final size = text.style!.fontSize!;
  return text.textScaler!.scale(size);
}

Widget _area() => MomentsCarerAreaPage(
  showReminder: true,
  onOtherActivities: () {},
  countPhotos: () async => 12,
  photoDirectory: () async => _photoDir,
  sharer: (_) async => true,
);

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _photoDir = Directory.systemTemp.createTempSync('gm_carer_large');
    addTearDown(() => _photoDir.deleteSync(recursive: true));
  });

  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final scale in [2.0, 3.1]) {
      group(
        '${size.width.toInt()}x${size.height.toInt()} at ${scale * 100}%',
        () {
          testWidgets('carer area: no word is split and nothing overflows', (
            tester,
          ) async {
            await _pump(tester, _area(), size, scale);
            expect(tester.takeException(), isNull);
            expect(_brokenWords(tester), isEmpty);
          });

          testWidgets('the page title is not smaller than the row text', (
            tester,
          ) async {
            await _pump(tester, _area(), size, scale);
            final title = _drawnSize(tester, find.text('Carer area').first);
            final row = _drawnSize(tester, find.text('Support level'));
            expect(title, greaterThanOrEqualTo(row));
          });

          testWidgets('a row with a value stacks it under the title', (
            tester,
          ) async {
            await _pump(tester, _area(), size, scale);
            final title = tester.getRect(find.text('Support level'));
            final value = tester.getRect(find.textContaining('face up').first);
            expect(value.top, greaterThanOrEqualTo(title.bottom - 1));
            expect(value.left, lessThan(title.right));
          });

          testWidgets('support level page: no word is split', (tester) async {
            await _pump(tester, const MomentsSupportLevelPage(), size, scale);
            expect(tester.takeException(), isNull);
            expect(_brokenWords(tester), isEmpty);
          });

          testWidgets('conversation ideas page: no word is split', (
            tester,
          ) async {
            await _pump(
              tester,
              const MomentsConversationIdeasPage(),
              size,
              scale,
            );
            expect(tester.takeException(), isNull);
            expect(_brokenWords(tester), isEmpty);
          });
        },
      );
    }
  }

  testWidgets('at 100% a row keeps its value beside the title', (tester) async {
    await _pump(tester, _area(), const Size(390, 844), 1);
    final title = tester.getRect(find.text('Support level'));
    final value = tester.getRect(find.textContaining('face up').first);
    expect(value.left, greaterThan(title.right));
  });

  test('the carer scale policy matches the body cap', () {
    expect(gmMCarerTextScaleMax, closeTo(59 / 19, 0.001));
  });
}
