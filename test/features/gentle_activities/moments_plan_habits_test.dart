import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_habits_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_plan_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> plan(
    WidgetTester tester,
    int hour, {
    Size size = const Size(390, 1400),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) => pumpCarer(
    tester,
    MomentsPlanPage(clock: () => DateTime(2026, 12, 19, hour)),
    size: size,
    textScale: textScale,
    locale: locale,
  );

  List<String> chosen(WidgetTester tester) => [
    for (final row in tester.widgetList<MomentsCarerRow>(
      find.byType(MomentsCarerRow),
    ))
      if (row.selected ?? false) row.title,
  ];

  testWidgets('starts at the part of the day, for someone cared for', (
    tester,
  ) async {
    for (final (hour, part) in [
      (0, 'Evening'),
      (4, 'Evening'),
      (5, 'Morning'),
      (11, 'Morning'),
      (12, 'Afternoon'),
      (17, 'Afternoon'),
      (18, 'Evening'),
      (23, 'Evening'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await plan(tester, hour);
      expect(chosen(tester), [part, 'Someone I care for'], reason: '$hour');
    }
  });

  testWidgets('Look together is one row, also where a plan had the Daily '
      'moment', (tester) async {
    for (final (hour, activities) in [
      (9, ['Look together']),
      (14, ['Picture pairs', 'Look together']),
      (20, ['Look together']),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await plan(tester, hour);
      expect(find.text('Daily moment'), findsNothing, reason: '$hour');
      expect(find.text('Look together'), findsOneWidget, reason: '$hour');
      expect(
        find.text('Picture pairs'),
        activities.length == 2 ? findsOneWidget : findsNothing,
        reason: '$hour',
      );
    }
  });

  testWidgets('for me there is nothing to open', (tester) async {
    await plan(tester, 20);
    expect(find.text('Start an activity'), findsOneWidget);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.text('Start an activity'), findsNothing);
    expect(find.byType(MomentsBulletText), findsNWidgets(3));
  });

  testWidgets('an activity opens and its end returns here', (tester) async {
    await plan(tester, 9);
    await tester.tap(find.text('Look together'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    tester
        .widget<MomentsThemePickerPage>(find.byType(MomentsThemePickerPage))
        .onDone!();
    await tester.pumpAndSettle();
    expect(find.text('Plan my day'), findsOneWidget);
    expect(chosen(tester), ['Morning', 'Someone I care for']);
  });

  testWidgets('habits open with what is not proven and tick nothing off', (
    tester,
  ) async {
    await pumpCarer(
      tester,
      const MomentsHabitsPage(),
      size: const Size(390, 2400),
    );
    expect(
      find.text('No habit, game or diet has been proven to prevent dementia.'),
      findsOneWidget,
    );
    expect(find.byType(MomentsReadingRow), findsNWidgets(6));
    expect(find.byType(MomentsCarerButton), findsNothing);
    expect(find.text('Plan my day'), findsNothing);
  });

  testWidgets('both fit every screen, large text and right to left', (
    tester,
  ) async {
    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        for (final code in ['en', 'de', 'ar']) {
          await tester.pumpWidget(const SizedBox());
          await plan(
            tester,
            9,
            size: size,
            textScale: scale,
            locale: Locale(code),
          );
          expect(tester.takeException(), isNull, reason: '$size $scale $code');
          await tester.pumpWidget(const SizedBox());
          await pumpCarer(
            tester,
            const MomentsHabitsPage(),
            size: size,
            textScale: scale,
            locale: Locale(code),
          );
          expect(tester.takeException(), isNull, reason: '$size $scale $code');
        }
      }
    }
  });
}
