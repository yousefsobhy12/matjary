import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/router/app_routes.dart';

void main() {
  group('isProtectedPath', () {
    test('account screens need a signed-in user', () {
      for (final path in [
        AppRoutes.wishlist,
        AppRoutes.cart,
        AppRoutes.checkout,
        AppRoutes.orders,
        AppRoutes.addresses,
        '/orders/3f9c1e2a-0000-4000-8000-000000000000',
      ]) {
        expect(AppRoutes.isProtectedPath(path), isTrue, reason: path);
      }
    });

    test('browsing and auth screens stay open to guests', () {
      for (final path in [
        AppRoutes.home,
        AppRoutes.catalog,
        AppRoutes.profile,
        '/product/3f9c1e2a-0000-4000-8000-000000000000',
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
        AppRoutes.resetPassword,
        '/ordersx',
      ]) {
        expect(AppRoutes.isProtectedPath(path), isFalse, reason: path);
      }
    });
  });

  group('safeReturnTo', () {
    test('honors internal paths outside the auth screens', () {
      expect(AppRoutes.safeReturnTo('/cart'), '/cart');
      expect(AppRoutes.safeReturnTo('/orders/abc'), '/orders/abc');
      expect(AppRoutes.safeReturnTo('/?from=home'), '/?from=home');
    });

    test('rejects external and crafted locations', () {
      for (final location in [
        null,
        '',
        'https://evil.example/phish',
        '//evil.example/phish',
        'cart',
        'javascript:alert(1)',
      ]) {
        expect(AppRoutes.safeReturnTo(location), isNull, reason: '$location');
      }
    });

    test('rejects bouncing back into the auth screens', () {
      for (final location in [
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
        AppRoutes.resetPassword,
        '/login?from=/cart',
      ]) {
        expect(AppRoutes.safeReturnTo(location), isNull, reason: location);
      }
    });
  });

  group('loginLocation', () {
    test('carries the return path, encoded', () {
      expect(AppRoutes.loginLocation(), AppRoutes.login);
      expect(AppRoutes.loginLocation(returnTo: ''), AppRoutes.login);
      expect(
        AppRoutes.loginLocation(returnTo: '/orders/abc'),
        '/login?from=%2Forders%2Fabc',
      );
    });
  });

  group('detail locations', () {
    test('encode the id as one path segment', () {
      expect(AppRoutes.orderLocation('a/b'), '/orders/a%2Fb');
      expect(AppRoutes.productLocation('a b'), '/product/a%20b');
    });
  });
}
