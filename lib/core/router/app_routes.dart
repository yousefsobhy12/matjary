/// Every route path in one place. Feature sessions add their own
/// patterns here (product details, checkout, order tracking) so no
/// screen hard-codes a path string.
abstract final class AppRoutes {
  static const home = '/';
  static const catalog = '/catalog';
  static const wishlist = '/wishlist';
  static const cart = '/cart';
  static const profile = '/profile';

  // Product details live outside the shell (no bottom nav), so a
  // card tap from any tab pushes the same screen and back returns
  // to that tab.
  static const product = '/product/:id';

  // Checkout also lives outside the shell: it is a focused
  // form pushed from the cart, and back returns to the cart.
  static const checkout = '/checkout';

  // Orders and live tracking also live outside the shell:
  // pushed from the profile tab or the checkout success
  // screen, with back returning to wherever they came from.
  static const orders = '/orders';

  // The address book lives outside the shell like orders,
  // pushed from the profile tab.
  static const addresses = '/profile/addresses';
  static const orderDetails = '/orders/:id';

  /// The details (and live tracking) location for one order.
  static String orderLocation(String orderId) =>
      '/orders/${Uri.encodeComponent(orderId)}';

  /// The details location for one product.
  static String productLocation(String productId) =>
      '/product/${Uri.encodeComponent(productId)}';

  // Auth screens live outside the shell (no bottom nav).
  static const login = '/login';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  /// Paths that need a signed-in account. Home, catalog and profile
  /// stay open to guests (profile shows the sign-in prompt there).
  /// Checkout is protected like the cart it orders from, and so
  /// are orders and tracking.
  static const Set<String> protectedPaths = {
    wishlist,
    cart,
    checkout,
    orders,
    addresses,
  };

  /// Whether [path] needs a signed-in account, including the
  /// order details pattern under [orders].
  static bool isProtectedPath(String path) {
    return protectedPaths.contains(path) || path.startsWith('$orders/');
  }

  static const Set<String> authPaths = {
    login,
    register,
    verifyEmail,
    forgotPassword,
    resetPassword,
  };

  /// The reset-password location carrying the email the recovery
  /// code was sent to.
  static String resetPasswordLocation(String email) =>
      Uri(path: resetPassword, queryParameters: {'email': email}).toString();

  /// The OTP location for a just-created account.
  static String verifyEmailLocation(String email) =>
      Uri(path: verifyEmail, queryParameters: {'email': email}).toString();

  /// The login location carrying where to return after sign-in.
  static String loginLocation({String? returnTo}) {
    if (returnTo == null || returnTo.isEmpty) return login;
    return Uri(path: login, queryParameters: {'from': returnTo}).toString();
  }

  /// A return location is honored only when it is an internal path
  /// outside the auth screens, so a crafted link cannot bounce the
  /// user somewhere unexpected after sign-in.
  static String? safeReturnTo(String? location) {
    if (location == null) return null;
    if (!location.startsWith('/') || location.startsWith('//')) return null;
    final path = Uri.tryParse(location)?.path;
    if (path == null || authPaths.contains(path)) return null;
    return location;
  }
}

/// The shell tabs, in bar order. The router branches follow this order.
enum AppNavTab { home, catalog, wishlist, cart, profile }
