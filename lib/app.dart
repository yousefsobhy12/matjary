import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/matjary_logo.dart';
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
            builder: (context, child) =>
                _SplashOverlay(child: child ?? const SizedBox.shrink()),
            themeMode: state.themeMode,
            theme: AppTheme.light(state.locale),
            darkTheme: AppTheme.dark(state.locale),
          );
        },
      ),
    );
  }
}

/// The launch splash: the brand on indigo for a brief moment
/// while the first screen settles underneath. It never blocks
/// startup or auth routing — the router builds normally below it
/// and the overlay only fades away. With reduce-motion on, there
/// is no scale animation and it leaves sooner.
class _SplashOverlay extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<_SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      _controller.duration = Duration(milliseconds: reduceMotion ? 500 : 1100);
      unawaited(_controller.forward().whenComplete(() {
        if (mounted) setState(() => _gone = true);
      }));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return widget.child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                // Hold, then fade out over the last stretch.
                final opacity = t < 0.65 ? 1.0 : 1 - (t - 0.65) / 0.35;
                final scale = reduceMotion
                    ? 1.0
                    : 0.92 +
                          0.08 *
                              Curves.easeOut.transform(t.clamp(0, 0.65) / 0.65);
                return Opacity(
                  opacity: opacity.clamp(0, 1),
                  child: ColoredBox(
                    color: MatjaryLogo.indigo,
                    child: Center(
                      child: Transform.scale(
                        scale: scale,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const MatjaryLogo(size: 120),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'متجري'
                                  : 'Matjary',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
