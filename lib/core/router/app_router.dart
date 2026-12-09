import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/router/route_error_page.dart';
import 'package:matjary/core/router/shell_page.dart';
import 'package:matjary/features/cart/presentation/pages/cart_page.dart';
import 'package:matjary/features/catalog/presentation/pages/catalog_page.dart';
import 'package:matjary/features/home/presentation/pages/start_page.dart';
import 'package:matjary/features/profile/presentation/pages/profile_page.dart';
import 'package:matjary/features/wishlist/presentation/pages/wishlist_page.dart';

/// The app router. Guest browsing is the default (see the project
/// scope); routes that need sign-in get a redirect guard in S5, when
/// auth exists to guard with.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) => const RouteErrorPage(),
    routes: [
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
                builder: (context, state) => const StartPage(),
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
              // The preferences cubit lives above the whole app, so the
              // settings here need no provider of their own.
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
