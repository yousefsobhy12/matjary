import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:matjary/core/theme/app_theme.dart';

/// The root widget of Matjary.
///
/// Language and theme come from the [PreferencesCubit] above the whole
/// app, so switching either rebuilds every screen — including the
/// text direction, which Flutter derives from the locale (Arabic is
/// RTL, English is LTR).
class MatjaryApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<PreferencesCubit>(),
      child: BlocBuilder<PreferencesCubit, PreferencesState>(
        // A save error must not rebuild the whole app.
        buildWhen: (previous, current) =>
            previous.locale != current.locale ||
            previous.preferences != current.preferences,
        builder: (context, state) {
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) => context.l10n.appTitle,
            routerConfig: getIt<GoRouter>(),
            locale: state.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            themeMode: state.themeMode,
            theme: AppTheme.light(state.locale),
            darkTheme: AppTheme.dark(state.locale),
          );
        },
      ),
    );
  }
}
