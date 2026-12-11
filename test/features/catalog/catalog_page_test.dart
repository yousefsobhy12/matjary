import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/catalog/presentation/pages/catalog_page.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

void main() {
  late CatalogCubit cubit;

  FakeCatalogRepository repository() {
    return FakeCatalogRepository(
      categories: const [
        CatalogCategory(
          id: 'cat-1',
          slug: 'fashion',
          nameAr: 'أزياء',
          nameEn: 'Fashion',
          sortOrder: 1,
        ),
        CatalogCategory(
          id: 'cat-2',
          slug: 'accessories',
          nameAr: 'إكسسوارات',
          nameEn: 'Accessories',
          sortOrder: 2,
        ),
      ],
      products: [
        ProductSummary(
          id: 'p1',
          categoryId: 'cat-1',
          slug: 'red-shoes',
          nameAr: 'حذاء رياضي أحمر بشاشة كبيرة وبطارية قوية جدا للجري اليومي',
          nameEn: 'Red Shoes',
          price: 300,
          stock: 5,
          rating: 4.8,
          ratingCount: 40,
          isFeatured: false,
          createdAt: DateTime(2026, 1, 3),
        ),
        ProductSummary(
          id: 'p2',
          categoryId: 'cat-2',
          slug: 'blue-hat',
          nameAr: 'قبعة زرقاء',
          nameEn: 'Blue Hat',
          price: 100,
          stock: 0,
          rating: 4.2,
          ratingCount: 12,
          isFeatured: false,
          createdAt: DateTime(2026, 1, 2),
        ),
        ProductSummary(
          id: 'p3',
          categoryId: 'cat-1',
          slug: 'green-bag',
          nameAr: 'شنطة خضراء',
          nameEn: 'Green Bag',
          price: 2000,
          stock: 3,
          rating: 4.6,
          ratingCount: 25,
          isFeatured: false,
          createdAt: DateTime(2026),
        ),
      ],
    );
  }

  Future<void> pumpCatalog(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool signedIn = false,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    cubit = CatalogCubit(repository());
    addTearDown(cubit.close);
    // The hearts on the cards need the auth and wishlist cubits,
    // like the real app provides them above the shell.
    final authRepository = FakeAuthRepository();
    final authCubit = AuthCubit(authRepository);
    if (signedIn) {
      await authRepository.signIn(
        email: FakeAuthRepository.demoUser.email,
        password: 'demo-password',
      );
    }
    final wishlistCubit = WishlistCubit(
      FakeWishlistRepository(),
      authCubit,
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: wishlistCubit),
        ],
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light(locale),
          home: const CatalogPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the grid, count and category chips', (tester) async {
    await pumpCatalog(tester);

    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('3 products'), findsOneWidget);
    // The sort/filter buttons sit at the end edge of the screen.
    final filtersButton = find.ancestor(
      of: find.text('Filters'),
      matching: find.byType(OutlinedButton),
    );
    final screenWidth =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(
      tester.getRect(filtersButton).right,
      closeTo(screenWidth - 16, 1),
    );
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Fashion'), findsOneWidget);
    expect(find.text('Red Shoes'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);

    await tester.tap(find.text('Accessories'));
    await tester.pumpAndSettle();
    expect(find.text('1 product'), findsOneWidget);
    expect(find.text('Blue Hat'), findsOneWidget);
    expect(find.text('Red Shoes'), findsNothing);
  });

  testWidgets('search debounces and filters by name', (tester) async {
    await pumpCatalog(tester);

    await tester.enterText(find.byType(TextField), 'hat');
    // Still debouncing: the grid has not narrowed yet.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Red Shoes'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('1 product'), findsOneWidget);
    expect(find.text('Blue Hat'), findsOneWidget);
    expect(find.text('Red Shoes'), findsNothing);
  });

  testWidgets('sort sheet reorders the grid by price', (tester) async {
    await pumpCatalog(tester);

    await tester.tap(find.text('Newest first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Price: low to high'));
    await tester.pumpAndSettle();

    final hat = tester.getTopLeft(find.text('Blue Hat'));
    final shoes = tester.getTopLeft(find.text('Red Shoes'));
    // Cheapest first: the hat leads the grid, shoes follow.
    expect(hat.dy, shoes.dy);
    expect(hat.dx, lessThan(shoes.dx));
    expect(find.text('Price: low to high'), findsOneWidget);
  });

  testWidgets('filter sheet applies a price range', (tester) async {
    await pumpCatalog(tester);

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Up to 500 EGP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();

    expect(find.text('2 products'), findsOneWidget);
    expect(find.text('Green Bag'), findsNothing);
    expect(find.text('Filters (1)'), findsOneWidget);
  });

  testWidgets('empty state offers clearing the search', (tester) async {
    await pumpCatalog(tester);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('No matching products'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('3 products'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('Arabic catalog is RTL with Arabic names', (tester) async {
    await pumpCatalog(tester, locale: const Locale('ar'));

    expect(find.text('المنتجات'), findsOneWidget);
    expect(find.text('الكل'), findsOneWidget);
    expect(find.text('أزياء'), findsOneWidget);
    expect(find.textContaining('حذاء رياضي'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
    // The long Arabic name must not overflow its card.
    expect(tester.takeException(), isNull);
  });

  testWidgets('every card has a heart; a signed-in tap fills it', (
    tester,
  ) async {
    await pumpCatalog(tester, signedIn: true);

    expect(find.byIcon(Icons.favorite_border), findsNWidgets(3));
    expect(find.byIcon(Icons.favorite), findsNothing);

    await tester.tap(find.byTooltip('Save to wishlist').first);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNWidgets(2));
    // Tapping the heart must not open the product details.
    expect(find.text('Red Shoes'), findsOneWidget);
  });
}
