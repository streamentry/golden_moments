import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('Higher contrast theme', () {
    final scheme = gmBuildTheme(highContrast: true).colorScheme;

    test(
      'text, secondary text and edges reach the high-contrast thresholds',
      () {
        expect(_contrast(scheme.onSurface, scheme.surface), greaterThan(7));
        expect(
          _contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThan(7),
        );
        expect(_contrast(scheme.outline, scheme.surface), greaterThan(3));
      },
    );

    test('the paper is white and the page background matches the tokens', () {
      expect(
        gmBuildTheme(highContrast: true).scaffoldBackgroundColor,
        gmHighContrastSurface,
      );
    });

    test('the default theme is unchanged', () {
      final normal = gmBuildTheme().colorScheme;
      expect(normal.onSurfaceVariant, gmWalnut600);
      expect(normal.outline, gmDriftwood500);
      expect(gmBuildTheme().scaffoldBackgroundColor, gmSurf50);
    });
  });

  group('Moments HC — player area', () {
    test('primary text on HC sheet reaches AAA 7:1', () {
      expect(_contrast(gmMPlayerTextPrimary, gmMPlayerSheetHc), greaterThan(7));
    });

    test('secondary text on HC sheet is at least 4.5:1', () {
      expect(
        _contrast(gmMPlayerTextSecondaryHc, gmMPlayerSheetHc),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('HC action label on HC button fill is at least 4.5:1', () {
      expect(
        _contrast(gmMPlayerActionLabel, gmMPlayerActionPrimaryHc),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('the standard player theme is unchanged by HC call', () {
      final std = gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ).colorScheme;
      expect(std.surface, gmMPlayerSheet);
      expect(std.primary, gmMPlayerActionPrimary);
    });
  });

  group('Moments HC — carer area', () {
    test('HC carer text on HC background reaches AAA 7:1', () {
      expect(_contrast(gmMCarerTextHc, gmMCarerBgHc), greaterThan(7));
    });

    test('HC carer text on white surface reaches AAA 7:1', () {
      // gmMCarerBgHc = gmMCarerSurface = #FFFFFF in HC; both pairs tested.
      expect(_contrast(gmMCarerTextHc, gmMCarerSurface), greaterThan(7));
    });

    test('HC carer secondary text on background is at least 4.5:1', () {
      expect(
        _contrast(gmMCarerTextSecondaryHc, gmMCarerBgHc),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('HC carer border outline on HC background is at least 3:1', () {
      expect(
        _contrast(gmMCarerBorderHc, gmMCarerBgHc),
        greaterThanOrEqualTo(3),
      );
    });

    test('HC action label on HC green button is at least 4.5:1', () {
      expect(
        _contrast(gmMCarerActionLabel, gmMCarerActionHc),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('the standard carer theme is unchanged by HC call', () {
      final std = gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.carer,
      );
      expect(std.scaffoldBackgroundColor, gmMCarerBg);
      expect(std.colorScheme.primary, gmMCarerAction);
    });
  });
}
