import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/pages/product_details_page.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_product_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

void main() {
  late FakeCartRepository cartRepository;

  Future<void> pumpBar(
    WidgetTester tester, {
    bool signedIn = false,
    ProductDetails? details,
  }) async {
    // A phone-sized surface, so the square gallery does not push
    // the whole product below the fold.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepository = FakeAuthRepository();
    final authCubit = AuthCubit(authRepository);
    if (signedIn) {
      await authRepository.signIn(
        email: FakeAuthRepository.demoUser.email,
        password: 'demo',
      );
    }
    cartRepository = FakeCartRepository();
    final cartCubit = CartCubit(cartRepository, authCubit);
    final productCubit = ProductCubit(
      FakeProductRepository(
        details: details ?? FakeProductRepository.sampleDetails,
      ),
      FakeCatalogRepository.withContent(),
      'prod-1',
    );
    addTearDown(productCubit.close);
    final wishlistCubit = WishlistCubit(FakeWishlistRepository(), authCubit);
    // A real router, because a guest add goes to sign-in with a
    // return location and a successful add offers the cart tab.
    final router = GoRouter(
      initialLocation: '/product/prod-1',
      routes: [
        GoRoute(
          path: '/product/:id',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: productCubit),
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: cartCubit),
              BlocProvider.value(value: wishlistCubit),
            ],
            child: const ProductDetailsPage(),
          ),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Login'))),
        ),
        GoRoute(
          path: '/cart',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Cart'))),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(const Locale('en')),
        darkTheme: AppTheme.dark(const Locale('en')),
        routerConfig: router,
      ),
    );
    unawaited(productCubit.load());
    await tester.pumpAndSettle();
  }

  testWidgets('shows the default variant price and adds it', (tester) async {
    await pumpBar(tester, signedIn: true);

    // Default variant is M at the base price.
    expect(find.text('850 EGP'), findsWidgets);
    await tester.tap(find.text('Add to cart'));
    // The snackbar counts down and leaves on its own, so pump
    // a bounded span instead of settling past its lifetime.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(cartRepository.addCalls, 1);
    expect(cartRepository.lastAddedProductId, 'prod-1');
    expect(cartRepository.lastAddedVariantId, 'var-m');
    expect(find.text('Added to cart'), findsOneWidget);
    expect(find.text('View cart'), findsOneWidget);
  });

  testWidgets('adding with another variant selected uses that variant', (
    tester,
  ) async {
    await pumpBar(tester, signedIn: true);

    await tester.ensureVisible(find.textContaining('XL'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('XL'));
    await tester.pumpAndSettle();
    // XL costs 50 more than the base price.
    expect(find.text('900 EGP'), findsWidgets);
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();

    expect(cartRepository.lastAddedVariantId, 'var-xl');
  });

  testWidgets('a guest add goes to sign-in instead of adding', (
    tester,
  ) async {
    await pumpBar(tester);

    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();

    expect(cartRepository.addCalls, 0);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('an add failure says so where the tap happened', (
    tester,
  ) async {
    await pumpBar(tester, signedIn: true);
    cartRepository.failure = const ServerFailure();

    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(cartRepository.addCalls, 1);
    expect(find.text('Added to cart'), findsNothing);
    expect(
      find.text('The store server could not complete this. Try again shortly.'),
      findsOneWidget,
    );
  });

  testWidgets('an out-of-stock product shows a disabled bar', (tester) async {
    const outOfStock = ProductDetails(
      id: 'prod-1',
      categoryId: 'cat-1',
      slug: 'man-plaid-shirt',
      nameAr: 'قميص رجالي كاروهات',
      nameEn: 'Men Plaid Shirt',
      descriptionAr: 'قميص كاروهات كاجوال بقصّة مريحة.',
      descriptionEn: 'A casual plaid shirt with a comfortable fit.',
      price: 850,
      compareAtPrice: 1100,
      stock: 0,
      rating: 4.4,
      ratingCount: 132,
      isFeatured: false,
      categoryNameAr: 'إلكترونيات',
      categoryNameEn: 'Electronics',
      imageUrls: ['https://example.com/shirt-1.webp'],
    );
    await pumpBar(tester, signedIn: true, details: outOfStock);

    // Once in the stock tile, once on the disabled buy button.
    expect(find.text('Out of stock'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(FilledButton, 'Out of stock'));
    await tester.pumpAndSettle();
    expect(cartRepository.addCalls, 0);
  });
}
