import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_together_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/picture_puzzle_page.dart';
import 'package:golden_moments/features/legal/presentation/legal_info_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/home_menu.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Reads `colors:` from the DESIGN.md front matter (the normative tokens).
/// [momentsOnly] = false (default): legacy tokens only (non-`moments-` prefix).
/// [momentsOnly] = true: Moments redesign tokens only (`moments-` prefix).
Map<String, Color> _designColors({bool momentsOnly = false}) {
  final text = File('DESIGN.md').readAsStringSync();
  final front = text.split(RegExp(r'^---\s*$', multiLine: true))[1];
  final block = RegExp(
    r'^colors:\n((?:  .+\n)+)',
    multiLine: true,
  ).firstMatch(front)!.group(1)!;
  return {
    for (final m in RegExp(
      '^  ([a-z-]+): "#([0-9A-Fa-f]{6})"',
      multiLine: true,
    ).allMatches(block))
      if (momentsOnly == m.group(1)!.startsWith('moments-'))
        m.group(1)!: Color(int.parse('FF${m.group(2)}', radix: 16)),
  };
}

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: gmBuildTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home,
);

void main() {
  // No saved board or comfort choice may leak into a layout check.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final theme = gmBuildTheme();
  final scheme = theme.colorScheme;

  group('DESIGN.md tokens', () {
    test('match the Flutter implementation', () {
      final tokens = _designColors();
      final expected = <String, Color>{
        'primary': gmGold800,
        'primary-deep': gmGold700,
        'on-primary': Colors.white,
        'primary-container': gmGold300,
        'on-primary-container': gmCharcoal900,
        'accent': gmGold600,
        'accent-pale': gmGold200,
        'accent-deep': gmGold400,
        'secondary': gmSapphire500,
        'on-secondary': Colors.white,
        'on-success': Colors.white,
        'on-warning': Colors.white,
        'on-error': Colors.white,
        'secondary-container': gmSapphire50,
        'secondary-outline': gmSapphire100,
        'background': gmSurf50,
        'surface': gmSurf100,
        'surface-raised': gmSurfRaised,
        'surface-sunken': gmSurf200,
        'on-surface': gmCharcoal900,
        'on-surface-variant': gmWalnut600,
        'outline': gmDriftwood500,
        'high-contrast-surface': gmHighContrastSurface,
        'high-contrast-on-surface': gmHighContrastOnSurface,
        'on-ink': gmOnInk,
        'on-ink-variant': gmOnInkVariant,
        'on-ink-link': gmOnInkLink,
        'shadow-ink': gmUmber900,
        'success': gmGreen600,
        'warning': gmOrange600,
        'error': gmBrick500,
      };
      for (final entry in expected.entries) {
        expect(
          tokens[entry.key]?.toARGB32(),
          entry.value.toARGB32(),
          reason: 'colors.${entry.key} drifted from lib/design_system.dart',
        );
      }
      // Every token in DESIGN.md has a Dart constant, and the other way round.
      expect(tokens.keys.toSet(), expected.keys.toSet());
      expect(scheme.primary, gmGold800);
      expect(scheme.outline, gmDriftwood500);
      expect(theme.scaffoldBackgroundColor, gmSurf50);
    });

    test('headlines are Fraunces and reading text is Roboto', () {
      final styles = theme.textTheme;
      for (final style in [
        styles.displayLarge,
        styles.headlineLarge,
        styles.headlineMedium,
        styles.headlineSmall,
        styles.titleLarge,
      ]) {
        expect(style?.fontFamily, gmDisplayFontFamily);
        expect(style?.fontFamilyFallback, contains(gmFontFamily));
        // Fraunces is never smaller than 24 (DESIGN.md › Typography).
        expect(style?.fontSize, greaterThanOrEqualTo(24));
        expect(style?.letterSpacing, 0);
      }
      for (final style in [
        styles.titleMedium,
        styles.titleSmall,
        styles.bodyLarge,
        styles.bodyMedium,
        styles.bodySmall,
        styles.labelLarge,
        styles.labelMedium,
        styles.labelSmall,
      ]) {
        expect(style?.fontFamily, gmFontFamily);
      }
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, gmDisplayFontFamily);
      expect(theme.dialogTheme.titleTextStyle?.fontFamily, gmDisplayFontFamily);
      // Buttons and chips are read, so they stay in Roboto.
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
        gmFontFamily,
      );
      expect(theme.chipTheme.labelStyle?.fontFamily, gmFontFamily);
    });

    test('reading text is set at 1.5 line height or more (WCAG 1.4.12)', () {
      // WCAG 1.4.12 asks that users can set line height to 1.5 without loss;
      // the authored reading text should already sit at that level.
      final styles = theme.textTheme;
      for (final style in [
        styles.bodyLarge,
        styles.bodyMedium,
        styles.bodySmall,
      ]) {
        expect(style?.height, greaterThanOrEqualTo(1.5));
      }
    });

    test('both bundled families are declared with their licenses', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('family: $gmFontFamily'));
      expect(pubspec, contains('family: $gmDisplayFontFamily'));
      expect(pubspec, contains('assets/fonts/Fraunces_LICENSE.txt'));
      expect(File('assets/fonts/Fraunces-Bold.ttf').existsSync(), isTrue);
      expect(File('assets/fonts/Fraunces_LICENSE.txt').existsSync(), isTrue);
    });

    test('shadows are warm umber, never grey', () {
      expect(theme.dialogTheme.shadowColor, gmUmber900);
      expect(theme.bottomSheetTheme.shadowColor, gmUmber900);
      expect(theme.cardTheme.shadowColor, gmUmber900);
    });
  });

  group('contrast (WCAG 2.2)', () {
    final text = <String, (Color, Color)>{
      'button label on primary': (scheme.onPrimary, scheme.primary),
      'primary text on background': (scheme.primary, gmSurf50),
      'primary text on surface': (scheme.primary, scheme.surface),
      'ink on background': (scheme.onSurface, gmSurf50),
      'secondary text on surface': (scheme.onSurfaceVariant, scheme.surface),
      'selected chip text': (
        scheme.onPrimaryContainer,
        scheme.primaryContainer,
      ),
      'error text on background': (scheme.error, gmSurf50),
      'white on success': (Colors.white, gmGreen600),
      'white on warning': (Colors.white, gmOrange600),
      'white on error': (scheme.onError, scheme.error),
      'snackbar': (scheme.onInverseSurface, scheme.inverseSurface),
      'white on pressed primary': (Colors.white, gmGold700),
      'ink on print white': (scheme.onSurface, gmSurfRaised),
      'primary on print white': (scheme.primary, gmSurfRaised),
      'secondary text on print white': (scheme.onSurfaceVariant, gmSurfRaised),
      'secondary on notice fill': (gmSapphire500, gmSapphire50),
      'ink on notice fill': (scheme.onSurface, gmSapphire50),
      'parchment on ink': (gmOnInk, gmCharcoal900),
      'fine print on ink': (gmOnInkVariant, gmCharcoal900),
      'links on ink': (gmOnInkLink, gmCharcoal900),
    };
    for (final entry in text.entries) {
      test('${entry.key} is at least 4.5:1', () {
        final (fg, bg) = entry.value;
        expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
      });
    }

    test('body text reaches AAA 7:1', () {
      expect(_contrast(scheme.onSurface, scheme.surface), greaterThan(7));
    });

    test('tile and selection outlines are at least 3:1', () {
      expect(_contrast(scheme.outline, scheme.surface), greaterThan(3));
      expect(_contrast(scheme.outline, gmSurf50), greaterThan(3));
      expect(_contrast(scheme.primary, scheme.surface), greaterThan(3));
    });

    test('bright gold stays decorative', () {
      // The reason accent may never carry text or be the only outline.
      expect(_contrast(gmGold600, gmSurf50), lessThan(3));
      expect(_contrast(gmGold200, gmSurf50), lessThan(3));
      expect(_contrast(gmGold400, gmSurf50), lessThan(3));
      expect(scheme.primary, isNot(gmGold600));
    });

    test('the print mat keeps its hairline and picture readable', () {
      // The mat is the one step up from the page: its hairline must still
      // read against it, and a resting tile border against the mat.
      expect(_contrast(scheme.outline, gmSurfRaised), greaterThan(3));
      expect(_contrast(gmSurfRaised, gmSurf100), lessThan(1.2));
    });
  });

  test('no text role is smaller than 16', () {
    final styles = theme.textTheme;
    for (final style in [
      styles.displayLarge,
      styles.displayMedium,
      styles.displaySmall,
      styles.headlineLarge,
      styles.headlineMedium,
      styles.headlineSmall,
      styles.titleLarge,
      styles.titleMedium,
      styles.titleSmall,
      styles.bodyLarge,
      styles.bodyMedium,
      styles.bodySmall,
      styles.labelLarge,
      styles.labelMedium,
      styles.labelSmall,
    ]) {
      expect(style?.fontSize, greaterThanOrEqualTo(16));
    }
    expect(styles.bodyLarge?.fontSize, 20);
    expect(styles.labelLarge?.fontSize, 20);
  });

  test('buttons are at least 56 tall', () {
    final states = <WidgetState>{};
    for (final style in [
      theme.filledButtonTheme.style,
      theme.outlinedButtonTheme.style,
      theme.textButtonTheme.style,
    ]) {
      expect(
        style?.minimumSize?.resolve(states)?.height,
        greaterThanOrEqualTo(gmTargetPrimary),
      );
    }
  });

  group('screens meet accessibility guidelines', () {
    final screens = <String, Widget>{
      'home': const GentleHomePage(),
      'gentle game': const GentleGamePage(pictures: ActivityPicture.samples),
      'look together': const PhotoTogetherPage(
        pictures: ActivityPicture.samples,
      ),
      'help and privacy': const HelpPrivacyPage(),
      'privacy and information': const LegalInfoPage(),
      'picture puzzle': const PicturePuzzlePage(
        pictures: ActivityPicture.samples,
      ),
    };

    // Where choices are made: the comfort sheet and a confirmation.
    Future<void> expectGuidelines(WidgetTester tester) async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    // Long pages, tall enough that the copyable address and links at the end
    // are on screen and checked too.
    for (final (name, page) in [
      ('help and privacy', const HelpPrivacyPage()),
      ('privacy and information', const LegalInfoPage()),
    ]) {
      testWidgets('$name, whole page: every target is big enough', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        // The guideline skips anything outside the view's physical size, so
        // size the view itself (a test surface size would not count).
        tester.view
          ..devicePixelRatio = 3
          ..physicalSize = const Size(1024, 3000) * 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(page));
        await tester.pumpAndSettle();
        expect(find.byType(SelectableText).hitTestable(), findsWidgets);
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        handle.dispose();
        // On iOS copyable text answers a long press, so it is a target too.
      }, variant: TargetPlatformVariant.mobile());
    }

    testWidgets('comfort sheet: tap targets, labels and contrast', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(const GentleHomePage()));
      await tester.pumpAndSettle();
      await tapHomeMenuItem(tester, 'Comfort settings');
      await tester.pumpAndSettle();
      await expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('Start again confirmation: tap targets, labels and contrast', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(const GentleGamePage(pictures: ActivityPicture.samples)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp(r', tile 1$')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Start again'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await expectGuidelines(tester);
      handle.dispose();
    });
    for (final entry in screens.entries) {
      testWidgets('${entry.key}: tap targets, labels and contrast', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_app(entry.value));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });

      for (final size in const [Size(320, 568), Size(844, 390)]) {
        testWidgets('${entry.key}: 200% text at $size', (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(_app(entry.value, textScale: 2));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('light only (no dark mode)', () {
    test('the only theme is light', () {
      expect(theme.brightness, Brightness.light);
      expect(scheme.brightness, Brightness.light);
    });

    testWidgets('a device in dark mode still gets the light app', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      late Brightness seen;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: gmBuildTheme(),
          themeMode: ThemeMode.light,
          home: Builder(
            builder: (context) {
              seen = Theme.of(context).brightness;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, Brightness.light);
    });

    test('native shells cannot switch to dark', () {
      final res = Directory('android/app/src/main/res');
      expect(
        res
            .listSync()
            .map((entry) => entry.path)
            .where((path) => path.contains('-night')),
        isEmpty,
        reason: 'night resources let Android (and MIUI) draw dark windows',
      );
      for (final styles in [
        'android/app/src/main/res/values/styles.xml',
        'android/app/src/main/res/values-v31/styles.xml',
      ]) {
        expect(
          RegExp('forceDarkAllowed">false')
              .allMatches(File(styles).readAsStringSync())
              .length,
          2,
          reason: '$styles must block forced dark on both themes',
        );
      }
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        matches(RegExp(r'UIUserInterfaceStyle</key>\s*<string>Light')),
      );
      expect(
        File('web/index.html').readAsStringSync(),
        contains('content="only light"'),
      );
    });
  });

  group('gmBoardColumns', () {
    test('uses the largest tiles that fit the whole board', () {
      // 12 tiles on a phone board: 3 columns of ~111px fit without scrolling.
      expect(
        gmBoardColumns(
          tileCount: 12,
          maxColumns: 3,
          size: const Size(358, 680),
        ),
        3,
      );
      // 16 tiles need 4 columns to fit, still above the 64px floor.
      expect(
        gmBoardColumns(
          tileCount: 16,
          maxColumns: 4,
          size: const Size(358, 680),
        ),
        4,
      );
      // A tablet fits a 4-tile board in 2 large columns.
      expect(
        gmBoardColumns(tileCount: 4, maxColumns: 3, size: const Size(700, 900)),
        2,
      );
    });

    test('full rows win when their tiles are at least as large', () {
      // A small phone at 200% text: 3 columns of 83-point tiles fit, but
      // 2 x 2 gives 94-point tiles there, and 3 + 1 would leave a tile
      // alone on a row.
      expect(
        gmBoardColumns(tileCount: 4, maxColumns: 4, size: const Size(272, 200)),
        2,
      );
      // Too short for either: both give the same tiles, so 2 x 2.
      expect(
        gmBoardColumns(tileCount: 4, maxColumns: 4, size: const Size(272, 168)),
        2,
      );
      // Full rows with smaller tiles do not win: 16 tiles stay in 4 columns.
      expect(
        gmBoardColumns(
          tileCount: 16,
          maxColumns: 4,
          size: const Size(358, 680),
        ),
        4,
      );
    });

    test('never shrinks tiles below the minimum; scrolls instead', () {
      final columns = gmBoardColumns(
        tileCount: 40,
        maxColumns: 5,
        size: const Size(358, 680),
      );
      final tile = (358 - (columns - 1) * gmTileGap) / columns;
      expect(tile, greaterThanOrEqualTo(gmTileMin));
    });
  });

  testWidgets('a matched tile shows a check badge, not color alone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(const GentleGamePage(pictures: ActivityPicture.samples)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GmMatchBadge), findsNothing);

    // Tap every pair of tiles until two match; visible mode shows labels.
    final tiles = find.bySemanticsLabel(RegExp(r', tile \d+$'));
    final labels = <String, int>{};
    for (var i = 0; i < tester.widgetList(tiles).length; i++) {
      final label = tester
          .getSemantics(tiles.at(i))
          .label
          .split(', tile')
          .first;
      final first = labels[label];
      if (first != null) {
        for (final index in [first, i]) {
          await tester.ensureVisible(tiles.at(index));
          await tester.tap(tiles.at(index));
          await tester.pump();
        }
        break;
      }
      labels[label] = i;
    }
    await tester.pumpAndSettle();
    expect(find.byType(GmMatchBadge), findsNWidgets(2));
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Moments redesign (GM_REDESIGN) — token drift, contrast, floor, layout
  // ─────────────────────────────────────────────────────────────────────────

  group('Moments redesign tokens', () {
    test('DESIGN.md colors match lib/design_system.dart (both ways)', () {
      final tokens = _designColors(momentsOnly: true);
      final expected = <String, Color>{
        // Player standard
        'moments-player-scene-fade': gmMPlayerSceneFade,
        'moments-player-sheet': gmMPlayerSheet,
        'moments-player-sheet-texture': gmMPlayerSheetTexture,
        'moments-player-raised': gmMPlayerRaised,
        'moments-player-tile': gmMPlayerTile,
        'moments-player-tile-edge': gmMPlayerTileEdge,
        'moments-player-selected': gmMPlayerSelected,
        'moments-player-text-primary': gmMPlayerTextPrimary,
        'moments-player-text-secondary': gmMPlayerTextSecondary,
        'moments-player-text-on-light': gmMPlayerTextOnLight,
        'moments-player-action-primary': gmMPlayerActionPrimary,
        'moments-player-action-texture': gmMPlayerActionTexture,
        'moments-player-action-edge': gmMPlayerActionEdge,
        'moments-player-action-pressed': gmMPlayerActionPressed,
        'moments-player-action-label': gmMPlayerActionLabel,
        'moments-player-secondary-line': gmMPlayerSecondaryLine,
        'moments-player-chip': gmMPlayerChip,
        'moments-player-chip-edge': gmMPlayerChipEdge,
        'moments-player-matched-badge': gmMPlayerMatchedBadge,
        'moments-player-focus': gmMPlayerFocus,
        'moments-player-card-back': gmMPlayerCardBack,
        // Player HC overrides
        'moments-player-sheet-hc': gmMPlayerSheetHc,
        'moments-player-sheet-texture-hc': gmMPlayerSheetTextureHc,
        'moments-player-raised-hc': gmMPlayerRaisedHc,
        'moments-player-text-secondary-hc': gmMPlayerTextSecondaryHc,
        'moments-player-action-primary-hc': gmMPlayerActionPrimaryHc,
        'moments-player-action-texture-hc': gmMPlayerActionTextureHc,
        'moments-player-action-pressed-hc': gmMPlayerActionPressedHc,
        'moments-player-secondary-line-hc': gmMPlayerSecondaryLineHc,
        'moments-player-chip-hc': gmMPlayerChipHc,
        'moments-player-chip-edge-hc': gmMPlayerChipEdgeHc,
        // Carer standard
        'moments-carer-bg': gmMCarerBg,
        'moments-carer-surface': gmMCarerSurface,
        'moments-carer-text': gmMCarerText,
        'moments-carer-text-secondary': gmMCarerTextSecondary,
        'moments-carer-border': gmMCarerBorder,
        'moments-carer-divider': gmMCarerDivider,
        'moments-carer-action': gmMCarerAction,
        'moments-carer-action-label': gmMCarerActionLabel,
        'moments-carer-focus': gmMCarerFocus,
        'moments-carer-selected-bg': gmMCarerSelectedBg,
        'moments-carer-error': gmMCarerError,
        'moments-carer-choice': gmMCarerChoice,
        'moments-carer-choice-pressed': gmMCarerChoicePressed,
        'moments-carer-choice-edge': gmMCarerChoiceEdge,
        // Carer HC overrides
        'moments-carer-bg-hc': gmMCarerBgHc,
        'moments-carer-text-hc': gmMCarerTextHc,
        'moments-carer-text-secondary-hc': gmMCarerTextSecondaryHc,
        'moments-carer-border-hc': gmMCarerBorderHc,
        'moments-carer-divider-hc': gmMCarerDividerHc,
        'moments-carer-action-hc': gmMCarerActionHc,
        'moments-carer-focus-hc': gmMCarerFocusHc,
        'moments-carer-selected-bg-hc': gmMCarerSelectedBgHc,
        'moments-carer-error-hc': gmMCarerErrorHc,
        'moments-carer-choice-edge-hc': gmMCarerChoiceEdgeHc,
        // Feedback
        'moments-fb-error-text': gmMFbErrorText,
        'moments-fb-error-bg': gmMFbErrorBg,
        'moments-fb-warning-text': gmMFbWarningText,
        'moments-fb-warning-bg': gmMFbWarningBg,
        'moments-fb-info-text': gmMFbInfoText,
        'moments-fb-info-bg': gmMFbInfoBg,
        // Home activity marks
        'moments-mark-mat': gmMMarkMat,
        'moments-mark-sky': gmMMarkSky,
        'moments-mark-sun': gmMMarkSun,
        'moments-mark-hill-back': gmMMarkHillBack,
        'moments-mark-hill-front': gmMMarkHillFront,
        // Foil
        'moments-foil-lilac': gmMFoilLilac,
        'moments-foil-pink': gmMFoilPink,
        'moments-foil-cream': gmMFoilCream,
        'moments-foil-mint': gmMFoilMint,
        'moments-foil-sky': gmMFoilSky,
        'moments-foil-sheen': gmMFoilSheen,
        'moments-foil-rim-white': gmMFoilRimWhite,
        'moments-foil-wash-violet': gmMFoilWashViolet,
        'moments-foil-wash-pink': gmMFoilWashPink,
        'moments-foil-wash-yellow': gmMFoilWashYellow,
        'moments-foil-wash-green': gmMFoilWashGreen,
        'moments-foil-wash-blue': gmMFoilWashBlue,
      };
      for (final entry in expected.entries) {
        expect(
          tokens[entry.key]?.toARGB32(),
          entry.value.toARGB32(),
          reason: 'colors.${entry.key} drifted from lib/design_system.dart',
        );
      }
      expect(tokens.keys.toSet(), expected.keys.toSet());
    });

    test('font families are Atkinson Hyperlegible Next and Charis SIL', () {
      for (final area in GmMomentsArea.values) {
        final t = gmBuildMomentsTheme(highContrast: false, area: area);
        final styles = t.textTheme;
        // Charis SIL: display roles only
        for (final style in [
          styles.displayLarge,
          styles.displayMedium,
          styles.displaySmall,
        ]) {
          expect(
            style?.fontFamily,
            gmMDisplayFontFamily,
            reason: 'display roles must use Charis SIL',
          );
          expect(style?.fontFamilyFallback, contains(gmMFontFamily));
        }
        // Atkinson: everything that is read or labelled
        for (final style in [
          styles.headlineLarge,
          styles.headlineMedium,
          styles.headlineSmall,
          styles.titleLarge,
          styles.titleMedium,
          styles.titleSmall,
          styles.bodyLarge,
          styles.bodyMedium,
          styles.bodySmall,
          styles.labelLarge,
          styles.labelMedium,
          styles.labelSmall,
        ]) {
          expect(
            style?.fontFamily,
            gmMFontFamily,
            reason: 'reading/label roles must use Atkinson Hyperlegible Next',
          );
        }
      }
    });

    test('no Moments text role is smaller than 17', () {
      for (final area in GmMomentsArea.values) {
        final styles = gmBuildMomentsTheme(
          highContrast: false,
          area: area,
        ).textTheme;
        for (final style in [
          styles.displayLarge,
          styles.displayMedium,
          styles.displaySmall,
          styles.headlineLarge,
          styles.headlineMedium,
          styles.headlineSmall,
          styles.titleLarge,
          styles.titleMedium,
          styles.titleSmall,
          styles.bodyLarge,
          styles.bodyMedium,
          styles.bodySmall,
          styles.labelLarge,
          styles.labelMedium,
          styles.labelSmall,
        ]) {
          expect(
            style?.fontSize,
            greaterThanOrEqualTo(17),
            reason: 'Moments text floor is 17px',
          );
        }
      }
    });

    test('carer buttons are at least 56 tall', () {
      final states = <WidgetState>{};
      final carer = gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.carer,
      );
      for (final style in [
        carer.filledButtonTheme.style,
        carer.outlinedButtonTheme.style,
        carer.textButtonTheme.style,
      ]) {
        expect(
          style?.minimumSize?.resolve(states)?.height,
          greaterThanOrEqualTo(56),
          reason: 'carer controls must be at least 56 tall',
        );
      }
    });

    test('player primary button is at least 64 tall', () {
      final player = gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      );
      expect(
        player.filledButtonTheme.style?.minimumSize
            ?.resolve(<WidgetState>{})
            ?.height,
        greaterThanOrEqualTo(64),
        reason: 'player primary (FilledButton) must be at least 64 tall',
      );
    });

    test('both Moments families declared with licences', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('family: $gmMFontFamily'));
      expect(pubspec, contains('family: $gmMDisplayFontFamily'));
      expect(
        pubspec,
        contains('assets/fonts/AtkinsonHyperlegibleNext_LICENSE.txt'),
      );
      expect(pubspec, contains('assets/fonts/Charis_LICENSE.txt'));
      expect(
        File('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf').existsSync(),
        isTrue,
      );
      expect(File('assets/fonts/Charis-Bold.ttf').existsSync(), isTrue);
      expect(
        File('assets/fonts/AtkinsonHyperlegibleNext_LICENSE.txt').existsSync(),
        isTrue,
      );
      expect(File('assets/fonts/Charis_LICENSE.txt').existsSync(), isTrue);
    });

    group('contrast — player area (WCAG 2.2)', () {
      test('primary text on sheet is at least 7:1 (AAA body)', () {
        expect(_contrast(gmMPlayerTextPrimary, gmMPlayerSheet), greaterThan(7));
      });
      test('secondary text on sheet is at least 4.5:1 (AA)', () {
        expect(
          _contrast(gmMPlayerTextSecondary, gmMPlayerSheet),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('action label on gold button is at least 4.5:1', () {
        expect(
          _contrast(gmMPlayerActionLabel, gmMPlayerActionPrimary),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('secondary-line outline on tile is at least 3:1', () {
        expect(
          _contrast(gmMPlayerSecondaryLine, gmMPlayerTile),
          greaterThan(3),
        );
      });
      test('gold #FFD86C is decorative: below 3:1 on carer background', () {
        // Confirms gold must never carry text in the carer UI.
        expect(_contrast(gmMPlayerActionPrimary, gmMCarerBg), lessThan(3));
      });
    });

    group('contrast — player HC area (WCAG 2.2)', () {
      test('primary text on HC sheet is at least 7:1', () {
        expect(
          _contrast(gmMPlayerTextPrimary, gmMPlayerSheetHc),
          greaterThan(7),
        );
      });
      test('action label on HC gold button is at least 4.5:1', () {
        expect(
          _contrast(gmMPlayerActionLabel, gmMPlayerActionPrimaryHc),
          greaterThanOrEqualTo(4.5),
        );
      });
    });

    group('contrast — carer area (WCAG 2.2)', () {
      test('text on carer background is at least 7:1 (AAA body)', () {
        expect(_contrast(gmMCarerText, gmMCarerBg), greaterThan(7));
      });
      test('text on carer surface is at least 7:1', () {
        expect(_contrast(gmMCarerText, gmMCarerSurface), greaterThan(7));
      });
      test('action label on green button is at least 4.5:1', () {
        expect(
          _contrast(gmMCarerActionLabel, gmMCarerAction),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('border outline on surface is at least 3:1', () {
        expect(_contrast(gmMCarerBorder, gmMCarerSurface), greaterThan(3));
      });
      test('border outline on background is at least 3:1', () {
        expect(_contrast(gmMCarerBorder, gmMCarerBg), greaterThan(3));
      });
      test('error text on error fill is at least 4.5:1', () {
        expect(
          _contrast(gmMFbErrorText, gmMFbErrorBg),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('warning text on warning fill is at least 4.5:1', () {
        expect(
          _contrast(gmMFbWarningText, gmMFbWarningBg),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('info text on info fill is at least 4.5:1', () {
        expect(
          _contrast(gmMFbInfoText, gmMFbInfoBg),
          greaterThanOrEqualTo(4.5),
        );
      });
    });

    group('contrast — carer HC area (WCAG 2.2)', () {
      test('HC text on HC background is at least 7:1', () {
        expect(_contrast(gmMCarerTextHc, gmMCarerBgHc), greaterThan(7));
      });
      test('action label on HC green button is at least 4.5:1', () {
        expect(
          _contrast(gmMCarerActionLabel, gmMCarerActionHc),
          greaterThanOrEqualTo(4.5),
        );
      });
      test('HC border outline on HC surface is at least 3:1', () {
        expect(_contrast(gmMCarerBorderHc, gmMCarerBgHc), greaterThan(3));
      });
    });

    testWidgets(
      'carer theme: no layout overflow at 200% text scale on iPhone',
      (tester) async {
        tester.view
          ..devicePixelRatio = 3
          ..physicalSize = const Size(390 * 3, 844 * 3);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: gmBuildMomentsTheme(
              highContrast: false,
              area: GmMomentsArea.carer,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Activity title',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Body text for the activity description.',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {},
                          child: const Text('Start activity'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () {},
                          child: const Text('Done for now'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'player theme: no layout overflow at 200% text scale on iPhone',
      (tester) async {
        tester.view
          ..devicePixelRatio = 3
          ..physicalSize = const Size(390 * 3, 844 * 3);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: gmBuildMomentsTheme(
              highContrast: false,
              area: GmMomentsArea.player,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Scene title',
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'What do you notice?',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {},
                          child: const Text('Start'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'spacing tokens match DESIGN.md (moments-ledge, moments-button-gap)',
      () {
        // Read spacing: block from DESIGN.md front matter.
        final text = File('DESIGN.md').readAsStringSync();
        final front = text.split(RegExp(r'^---\s*$', multiLine: true))[1];
        final block = RegExp(
          r'^spacing:\n((?:  .+\n)+)',
          multiLine: true,
        ).firstMatch(front)!.group(1)!;
        double? sp(String key) {
          final m = RegExp(
            '^  $key: (\\d+(?:\\.\\d+)?)px',
            multiLine: true,
          ).firstMatch(block);
          return m == null ? null : double.parse(m.group(1)!);
        }

        expect(
          sp('moments-ledge'),
          gmMLedge,
          reason: 'spacing.moments-ledge drifted from gmMLedge',
        );
        expect(
          sp('moments-button-gap'),
          gmMButtonGap,
          reason: 'spacing.moments-button-gap drifted from gmMButtonGap',
        );
      },
    );

    test('iPad layout tokens match DESIGN.md', () {
      final text = File('DESIGN.md').readAsStringSync();
      final front = text.split(RegExp(r'^---\s*$', multiLine: true))[1];
      double? sp(String key) {
        final m = RegExp(
          '^  $key: (\\d+(?:\\.\\d+)?)px',
          multiLine: true,
        ).firstMatch(front);
        return m == null ? null : double.parse(m.group(1)!);
      }

      final expected = {
        'moments-tablet-min': gmMTabletShortestSide,
        'moments-split-min': gmMSplitMinWidth,
        'moments-tablet-sheet-width': gmMTabletSheetWidth,
        'moments-tablet-side-column': gmMTabletSideColumn,
        'moments-form-max-width': gmMFormMaxWidth,
        'moments-idea-column': gmMIdeaColumn,
        'moments-tablet-tile-max-portrait': gmMTabletTileMaxPortrait,
        'moments-tablet-tile-max-landscape': gmMTabletTileMaxLandscape,
        'moments-carer-list-width': gmMCarerListWidth,
        'moments-theme-picture-min': gmMThemePictureMin,
        'moments-theme-picture-target': gmMThemePictureTarget,
        'moments-theme-name-min': gmMThemeNameMin,
        'moments-carer-nav-height': gmMCarerNavHeight,
        'moments-choice-min-height': gmMChoiceMinHeight,
        'moments-choice-figure': gmMChoiceFigure,
        'moments-interest-photo': gmMInterestPhoto,
        'moments-style-photo': gmMStylePhoto,
        'moments-loading-mark-phone': gmMLoadingMarkPhone,
        'moments-loading-mark-tablet-portrait': gmMLoadingMarkTabletPortrait,
        'moments-loading-mark-tablet-landscape': gmMLoadingMarkTabletLandscape,
        'moments-loading-name-bottom-phone': gmMLoadingNameBottomPhone,
        'moments-loading-name-bottom-tablet-portrait':
            gmMLoadingNameBottomTabletPortrait,
        'moments-loading-name-bottom-tablet-landscape':
            gmMLoadingNameBottomTabletLandscape,
        'moments-pulse-dot': gmMPulseDotSize,
        'moments-home-bar-room': gmMHomeBarRoom,
        'moments-heart': gmMHeartSize,
        'moments-board-tile-inset': gmMBoardTileInset,
        'moments-board-gap-dense': gmMBoardGapDense,
        'moments-board-tile-min': gmMBoardTileMin,
        'moments-board-badge': gmMBoardBadgeSize,
        'moments-board-tile': gmMRadiusBoardTile,
        'moments-board-tile-small': gmMRadiusBoardTileSmall,
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(sp(key), value, reason: '$key drifted from its Dart constant');
      }
    });
  });

  test('choice card words read on its cream-gold fill (WCAG AA)', () {
    for (final fill in [gmMCarerChoice, gmMCarerChoicePressed]) {
      for (final fg in [
        gmMCarerText,
        gmMCarerTextSecondary,
        gmMCarerTextHc,
        gmMCarerTextSecondaryHc,
      ]) {
        expect(_contrast(fg, fill), greaterThanOrEqualTo(4.5));
      }
    }
    // High contrast draws the card's line at 3:1 against the page.
    expect(_contrast(gmMCarerChoiceEdgeHc, gmMCarerBgHc), greaterThan(3));
  });
}
