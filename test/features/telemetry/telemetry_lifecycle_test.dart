import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/presentation/telemetry_lifecycle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'telemetry_test_support.dart';

Widget _host(AppTelemetry telemetry) => TelemetryLifecycle(
  telemetry: telemetry,
  child: const Directionality(
    textDirection: TextDirection.ltr,
    child: Text('body'),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows its child and does nothing when telemetry is off', (
    tester,
  ) async {
    final telemetry = AppTelemetry.unavailable();
    await tester.pumpWidget(_host(telemetry));
    expect(find.text('body'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 5));
    expect(telemetry.isEnabled, isFalse);
  });

  testWidgets('counts a visit when the app goes behind and comes back', (
    tester,
  ) async {
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.pumpWidget(_host(built.telemetry));
    await tester.runAsync(settle);
    expect(built.transport.names, ['first_open', 'session_start']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.runAsync(settle);
    expect(
      built.transport.names,
      hasLength(2),
      reason: 'inactive is not behind',
    );

    built.clock.now = built.clock.now.add(const Duration(seconds: 40));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(settle);
    expect(built.transport.names.last, 'session_end');
    expect(built.transport.events.last['props'], {'duration_seconds': 40});

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.runAsync(settle);
    expect(built.transport.names.last, 'session_start');
  });

  testWidgets('the minute beat notices a new UTC day', (tester) async {
    final built = (await tester.runAsync(
      () => buildTelemetry(now: DateTime.utc(2026, 12, 14, 23, 59)),
    ))!;
    await tester.pumpWidget(_host(built.telemetry));
    await tester.runAsync(settle);

    built.clock.now = DateTime.utc(2026, 12, 15, 0, 0, 30);
    await tester.pump(const Duration(minutes: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(settle);
    expect(built.transport.names.where((n) => n == 'active_day'), hasLength(1));
  });

  testWidgets('no beat runs while the app is behind', (tester) async {
    final built = (await tester.runAsync(
      () => buildTelemetry(now: DateTime.utc(2026, 12, 14, 23, 59)),
    ))!;
    await tester.pumpWidget(_host(built.telemetry));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(settle);
    final before = built.transport.names.length;

    built.clock.now = DateTime.utc(2026, 12, 15, 0, 5);
    await tester.pump(const Duration(minutes: 10));
    await tester.runAsync(settle);
    expect(built.transport.names, hasLength(before));
  });

  testWidgets('does nothing at all once the person has turned it off', (
    tester,
  ) async {
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.runAsync(() => built.telemetry.setConsent(consent: false));
    await tester.pumpWidget(_host(built.telemetry));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 5));
    await tester.runAsync(settle);
    expect(built.transport.batches, isEmpty);
  });

  testWidgets('leaving the tree stops the beat and ends the visit', (
    tester,
  ) async {
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.pumpWidget(_host(built.telemetry));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(settle);
    expect(built.transport.names.last, 'session_end');
  });
}
