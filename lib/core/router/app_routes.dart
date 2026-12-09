/// Every route path in one place. Feature sessions add their own
/// patterns here (product details, checkout, order tracking) so no
/// screen hard-codes a path string.
abstract final class AppRoutes {
  static const home = '/';
  static const catalog = '/catalog';
  static const wishlist = '/wishlist';
  static const cart = '/cart';
  static const profile = '/profile';
}

/// The shell tabs, in bar order. The router branches follow this order.
enum AppNavTab { home, catalog, wishlist, cart, profile }
