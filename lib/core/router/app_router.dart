import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/router/route_error_page.dart';
import 'package:matjary/core/router/shell_page.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:matjary/features/auth/presentation/pages/login_page.dart';
import 'package:matjary/features/auth/presentation/pages/register_page.dart';
import 'package:matjary/features/auth/presentation/pages/reset_password_page.dart';
import 'package:matjary/features/auth/presentation/pages/verify_email_page.dart';
import 'package:matjary/features/cart/presentation/pages/cart_page.dart';
import 'package:matjary/features/catalog/presentation/pages/catalog_page.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/checkout/presentation/pages/checkout_page.dart';
import 'package:matjary/features/home/presentation/cubit/home_cubit.dart';
import 'package:matjary/features/home/presentation/pages/home_page.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:matjary/features/orders/presentation/pages/order_details_page.dart';
import 'package:matjary/features/orders/presentation/pages/orders_page.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/pages/product_details_page.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/pages/addresses_page.dart';
import 'package:matjary/features/profile/presentation/pages/profile_page.dart';
import 'package:matjary/features/wishlist/presentation/pages/wishlist_page.dart';

/// The app router. Guest browsing is the default (see the project
/// scope): home, catalog and profile stay open, wishlist and cart
/// redirect guests to sign-in (carrying where to return), and the
/// auth screens sit outside the shell without the bottom nav.
GoRouter createAppRouter(
  AuthCubit authCubit, {
  required HomeCubit Function() createHomeCubit,
  required ProductCubit Function(String productId) createProductCubit,
  required CheckoutCubit Function() createCheckoutCubit,
  required OrdersCubit Function() createOrdersCubit,
  required AddressesCubit Function() createAddressesCubit,
  required OrderDetailsCubit Function(String orderId) createOrderDetailsCubit,
  CurrentLocationService? currentLocationService,
}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: _AuthRefreshListenable(authCubit),
    redirect: (context, state) => _redirect(authCubit.state, state),
    errorBuilder: (context, state) => const RouteErrorPage(),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) =>
            LoginPage(returnTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) =>
            VerifyEmailPage(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.product,
        builder: (context, state) => BlocProvider(
          create: (context) {
            final cubit = createProductCubit(state.pathParameters['id'] ?? '');
            unawaited(cubit.load());
            return cubit;
          },
          child: const ProductDetailsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) => BlocProvider(
          create: (context) => createCheckoutCubit(),
          child: currentLocationService == null
              ? const CheckoutPage()
              : CheckoutPage(locationService: currentLocationService),
        ),
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => BlocProvider(
          create: (context) => createOrdersCubit(),
          child: const OrdersPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.addresses,
        builder: (context, state) => BlocProvider(
          create: (context) => createAddressesCubit(),
          child: currentLocationService == null
              ? const AddressesPage()
              : AddressesPage(locationService: currentLocationService),
        ),
      ),
      GoRoute(
        path: AppRoutes.orderDetails,
        builder: (context, state) => BlocProvider(
          create: (context) =>
              createOrderDetailsCubit(state.pathParameters['id'] ?? ''),
          child: const OrderDetailsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),
      // The tabs. Each one keeps its own pages and state while hidden,
      // and is built on its first visit. The order must match
      // `AppNavTab`.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ShellPage(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                // The home cubit is created (and loaded) with the
                // page; the shell keeps both alive between tabs.
                builder: (context, state) => BlocProvider(
                  create: (context) {
                    final cubit = createHomeCubit();
                    unawaited(cubit.load());
                    return cubit;
                  },
                  child: const HomePage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.catalog,
                builder: (context, state) => const CatalogPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wishlist,
                builder: (context, state) => const WishlistPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cart,
                builder: (context, state) => const CartPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // The cubits live above the whole app, so the account
              // section and settings here need no providers of their own.
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// The route guards, in one place:
///
/// - A password-recovery session goes to set a new password, from
///   wherever the deep link landed.
/// - Guests hitting a protected tab go to sign-in and return after.
/// - Signed-in users hitting an auth screen go to their profile (or
///   back where the guard sent them from).
/// - The reset screen without a recovery session goes to request a
///   link first.
/// - While the session is still restoring ([AuthStatus.unknown])
///   nothing is redirected; the refresh re-runs this as soon as the
///   restored state is known, so a signed-in user is never bounced.
String? _redirect(AuthState auth, GoRouterState state) {
  final path = state.uri.path;

  if (auth.status == AuthStatus.passwordRecovery) {
    return path == AppRoutes.resetPassword ? null : AppRoutes.resetPassword;
  }

  if (path == AppRoutes.resetPassword) {
    return switch (auth.status) {
      AuthStatus.signedIn => AppRoutes.profile,
      AuthStatus.guest => AppRoutes.forgotPassword,
      _ => null,
    };
  }

  if (AppRoutes.isProtectedPath(path) && auth.status == AuthStatus.guest) {
    return AppRoutes.loginLocation(returnTo: path);
  }

  if (AppRoutes.authPaths.contains(path) &&
      auth.status == AuthStatus.signedIn) {
    return AppRoutes.safeReturnTo(state.uri.queryParameters['from']) ??
        AppRoutes.profile;
  }

  return null;
}

/// Re-runs the guards when the session status changes (sign-in,
/// sign-out, recovery deep link, restored session).
class _AuthRefreshListenable extends ChangeNotifier {
  new(AuthCubit cubit) {
    _subscription = cubit.stream
        .map((state) => state.status)
        .distinct()
        .listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthStatus> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
