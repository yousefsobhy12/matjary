import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';

/// The root widget of Matjary.
///
/// Language and theme come from the [PreferencesCubit] above the whole
/// app, so switching either rebuilds every screen — including the
/// text direction, which Flutter derives from the locale (Arabic is
/// RTL, English is LTR). The [AuthCubit] sits beside it: the session
/// is app-wide, and the router guards read the same instance. The
/// [CatalogCubit] is app-wide too, so the home search bar and
/// category tiles drive the same catalog the tab shows. The
/// [WishlistCubit] is app-wide as well, so the hearts on every
/// product card read the same saved ids the wishlist tab shows.
/// The [CartCubit] is app-wide too, so the buy bar, the cart tab
/// and the nav badge read the same lines.
class MatjaryApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<PreferencesCubit>()),
        BlocProvider.value(value: getIt<AuthCubit>()),
        BlocProvider.value(value: getIt<CatalogCubit>()),
        BlocProvider.value(value: getIt<WishlistCubit>()),
        BlocProvider.value(value: getIt<CartCubit>()),
      ],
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
