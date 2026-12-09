import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/home/presentation/pages/start_page.dart';

/// The root widget of Matjary.
///
/// Theme mode is held here temporarily for the S2 showcase toggle.
/// Persistence and the settings UI land with localization (S3) and the
/// profile/settings session (S14).
class MatjaryApp extends StatefulWidget {
  const new({super.key});

  @override
  State<MatjaryApp> createState() => _MatjaryAppState();
}

class _MatjaryAppState extends State<MatjaryApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Fixed locale until S3 wires real localization; Arabic text already
    // renders through the Readex Pro fallback.
    const locale = Locale('en');
    return MaterialApp(
      title: 'Matjary',
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      themeMode: _themeMode,
      home: StartPage(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
