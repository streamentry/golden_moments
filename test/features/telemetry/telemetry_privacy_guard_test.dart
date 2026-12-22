import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the promise that anonymous usage statistics carry no content: the
/// telemetry code reaches into no feature that holds activities, photos, notes
/// or names, and no other code can add an event. These tests are part of the
/// default-on policy (docs/specs/telemetry.md): do not loosen them to ship a
/// new event.
void main() {
  final telemetryFiles = Directory('lib/features/telemetry')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('there is telemetry code to check', () {
    expect(telemetryFiles, isNotEmpty);
  });

  test('telemetry code imports nothing that holds user content', () {
    final allowed = <Pattern>[
      RegExp(r'^dart:(async|math)$'),
      RegExp(r'^package:flutter/(foundation|services|widgets|material)\.dart$'),
      // Flutter's Material widgets, moved to their own package in Flutter 3.50.
      RegExp(r'^package:material_ui/material_ui\.dart$'),
      RegExp('^package:(provider|shared_preferences|runlumi_telemetry)/'),
      RegExp('^package:golden_moments/features/telemetry/'),
      RegExp(r'^package:golden_moments/shared/utils/support_info\.dart$'),
      // Only the words and the look of the settings switch.
      RegExp(r'^package:golden_moments/(design_system|l10n/l10n)\.dart$'),
    ];
    for (final file in telemetryFiles) {
      final imports = RegExp(
        "^import '([^']+)'",
        multiLine: true,
      ).allMatches(file.readAsStringSync()).map((m) => m.group(1)!);
      for (final import in imports) {
        expect(
          allowed.any(
            (p) => import.contains(p) || p.allMatches(import).isNotEmpty,
          ),
          isTrue,
          reason: '${file.path} imports $import',
        );
      }
    }
  });

  test('no code outside the telemetry package adds an event', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.startsWith('lib/features/telemetry/'))
        .where(
          (f) =>
              RegExp(r'\.track\(|Telemetry\(').hasMatch(f.readAsStringSync()),
        )
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });

  test('the app declares no network package of its own', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final direct = pubspec.split('dev_dependencies:').first;
    expect(direct, isNot(contains('\n  http:')));
    expect(direct, isNot(contains('\n  dio:')));
    expect(direct, isNot(contains('firebase')));
  });
}
