import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:matjary/core/preferences/data/preferences_repository_impl.dart';
import 'package:matjary/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_router.dart';
import 'package:matjary/features/auth/data/datasources/supabase_auth_data_source.dart';
import 'package:matjary/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/data/datasources/supabase_cart_data_source.dart';
import 'package:matjary/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:matjary/features/cart/domain/repositories/cart_repository.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/catalog/data/datasources/supabase_catalog_data_source.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/checkout/data/datasources/supabase_checkout_data_source.dart';
import 'package:matjary/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:matjary/features/checkout/data/services/geolocator_current_location_service.dart';
import 'package:matjary/features/checkout/data/services/paymob_payment_gateway.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/home/domain/usecases/get_home_content.dart';
import 'package:matjary/features/home/presentation/cubit/home_cubit.dart';
import 'package:matjary/features/orders/data/datasources/supabase_orders_data_source.dart';
import 'package:matjary/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:matjary/features/orders/domain/repositories/orders_repository.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:matjary/features/product/data/datasources/supabase_product_data_source.dart';
import 'package:matjary/features/product/data/repositories/product_repository_impl.dart';
import 'package:matjary/features/product/domain/repositories/product_repository.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/wishlist/data/datasources/supabase_wishlist_data_source.dart';
import 'package:matjary/features/wishlist/data/repositories/wishlist_repository_impl.dart';
import 'package:matjary/features/wishlist/domain/repositories/wishlist_repository.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The app-wide service locator.
final GetIt getIt = GetIt.instance;

/// Registers the app's dependencies. Manual registration (no
/// injectable, see project decisions); each feature adds its own
/// registrations here as it lands.
///
/// The repositories are injectable so tests can drive the real app
/// with in-memory fakes. [supabaseInitialized] is set by `main` only
/// after a successful `Supabase.initialize` with the `--dart-define`
/// values; without it the auth and catalog repositories report a
/// configuration failure and the app still opens.
Future<void> configureDependencies({
  PreferencesRepository? preferencesRepository,
  AuthRepository? authRepository,
  CatalogRepository? catalogRepository,
  ProductRepository? productRepository,
  WishlistRepository? wishlistRepository,
  CartRepository? cartRepository,
  CheckoutRepository? checkoutRepository,
  OrdersRepository? ordersRepository,
  CurrentLocationService? currentLocationService,
  PaymentGateway? paymentGateway,
  bool supabaseInitialized = false,
}) async {
  getIt
    ..registerLazySingleton<PreferencesRepository>(
      () =>
          preferencesRepository ??
          PreferencesRepositoryImpl(SharedPreferencesAsync()),
    )
    ..registerLazySingleton<PreferencesCubit>(
      () => PreferencesCubit(
        getIt<PreferencesRepository>(),
        deviceLocale: WidgetsBinding.instance.platformDispatcher.locale,
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () =>
          authRepository ??
          AuthRepositoryImpl(
            supabaseInitialized
                ? SupabaseAuthDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt<AuthRepository>()))
    ..registerLazySingleton<CatalogRepository>(
      () =>
          catalogRepository ??
          CatalogRepositoryImpl(
            supabaseInitialized
                ? SupabaseCatalogDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<ProductRepository>(
      () =>
          productRepository ??
          ProductRepositoryImpl(
            supabaseInitialized
                ? SupabaseProductDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<WishlistRepository>(
      () =>
          wishlistRepository ??
          WishlistRepositoryImpl(
            supabaseInitialized
                ? SupabaseWishlistDataSource(Supabase.instance.client)
                : null,
          ),
    )
    // App-wide like the auth cubit: the buy bar, the cart tab
    // and the nav badge read the same lines the tab shows.
    // It loads lazily on first use, not at startup.
    ..registerLazySingleton<CartRepository>(
      () =>
          cartRepository ??
          CartRepositoryImpl(
            supabaseInitialized
                ? SupabaseCartDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<CartCubit>(
      () => CartCubit(getIt<CartRepository>(), getIt<AuthCubit>()),
    )
    // App-wide like the auth cubit: the hearts on home, catalog
    // and product cards read the same saved ids the tab shows.
    // It loads lazily on first use, not at startup.
    ..registerLazySingleton<WishlistCubit>(
      () => WishlistCubit(getIt<WishlistRepository>(), getIt<AuthCubit>()),
    )
    // App-wide like the auth cubit: the home search bar and
    // category tiles drive the same catalog the tab shows. It
    // loads lazily on first use, not at startup.
    ..registerLazySingleton<CatalogCubit>(
      () => CatalogCubit(getIt<CatalogRepository>()),
    )
    ..registerLazySingleton<GetHomeContent>(
      () => GetHomeContent(getIt<CatalogRepository>()),
    )
    // A factory: each home page owns its cubit and its load.
    ..registerFactory<HomeCubit>(() => HomeCubit(getIt<GetHomeContent>()))
    ..registerLazySingleton<CheckoutRepository>(
      () =>
          checkoutRepository ??
          CheckoutRepositoryImpl(
            supabaseInitialized
                ? SupabaseCheckoutDataSource(Supabase.instance.client)
                : null,
          ),
    )
    ..registerLazySingleton<CurrentLocationService>(
      () => currentLocationService ?? const GeolocatorCurrentLocationService(),
    )
    ..registerLazySingleton<PaymentGateway>(
      () => paymentGateway ?? PaymobPaymentGateway(),
    )
    // A factory per checkout visit, so a half-filled form
    // never leaks into the next one. It reads the app-wide
    // cart cubit for lines, totals and the applied promo.
    ..registerFactory<CheckoutCubit>(
      () => CheckoutCubit(
        getIt<CheckoutRepository>(),
        getIt<CartCubit>(),
        paymentGateway: getIt<PaymentGateway>(),
      ),
    )
    ..registerLazySingleton<OrdersRepository>(
      () =>
          ordersRepository ??
          OrdersRepositoryImpl(
            supabaseInitialized
                ? SupabaseOrdersDataSource(Supabase.instance.client)
                : null,
          ),
    )
    // Factories per visit: leaving orders or tracking closes
    // the cubit and cancels its realtime subscription.
    ..registerFactory<OrdersCubit>(() => OrdersCubit(getIt<OrdersRepository>()))
    ..registerFactoryParam<OrderDetailsCubit, String, void>(
      (orderId, _) => OrderDetailsCubit(getIt<OrdersRepository>(), orderId),
    )
    // A factory per address-book visit, over the same
    // repository checkout picks addresses from.
    ..registerFactory<AddressesCubit>(
      () => AddressesCubit(getIt<CheckoutRepository>()),
    )
    // A factory per product visit, so variant selection never
    // leaks between products.
    ..registerFactoryParam<ProductCubit, String, void>(
      (productId, _) => ProductCubit(
        getIt<ProductRepository>(),
        getIt<CatalogRepository>(),
        productId,
      ),
    )
    ..registerLazySingleton<GoRouter>(
      () => createAppRouter(
        getIt<AuthCubit>(),
        createHomeCubit: getIt.call,
        createProductCubit: (productId) =>
            getIt<ProductCubit>(param1: productId),
        createCheckoutCubit: getIt.call,
        createOrdersCubit: getIt.call,
        createAddressesCubit: getIt.call,
        createOrderDetailsCubit: (orderId) =>
            getIt<OrderDetailsCubit>(param1: orderId),
        currentLocationService: getIt<CurrentLocationService>(),
      ),
    );
}
