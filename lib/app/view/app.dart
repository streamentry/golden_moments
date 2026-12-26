import 'package:golden_moments/app/view/platform_home.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/live_scene/live_scene_pilot.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/l10n/pack_text.dart';
import 'package:golden_moments/l10n/script_typography.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class App extends StatefulWidget {
  const new({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    // The person's own choice in the language picker, or null to follow the
    // device (the default). Read here so every screen changes together.
    final language = context.watch<AppLanguage?>();
    final contrast = context.watch<HighContrastSetting?>();
    return MaterialApp(
      locale: language?.locale,
      // The task-switcher name follows the app language.
      onGenerateTitle: (context) => context.l10n.appTitle,
      // Light only: older eyes read dark ink on warm paper best, and MIUI's
      // forced dark mode turned the app black (#18).
      theme: gmRedesign
          ? gmBuildMomentsTheme(
              highContrast: contrast?.enabled ?? false,
              area: GmMomentsArea.carer,
            )
          : gmBuildTheme(highContrast: contrast?.enabled ?? false),
      themeMode: ThemeMode.light,
      // Picture-pack names and captions follow the app language too.
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        PackTextDelegate(),
        // Flutter's widget text exists for about 115 languages; the app offers
        // a few more, which get English labels on built-in widgets.
        ...fallbackLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveAppLocale,
      // The phone's text size, held between 100% and 200%; then the extra
      // line height some scripts, such as Urdu's Nastaliq, need.
      builder: (context, child) =>
          gmTextScaleBuilder(context, localizedThemeBuilder(context, child)),
      home: gmLiveScenePilot
          ? const LiveScenePilot()
          : gmRedesign && gmGallery
          ? const MomentsGallery()
          : buildPlatformHome(),
    );
  }
}
