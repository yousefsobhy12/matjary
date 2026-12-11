import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/pages/cart_page.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/catalog/presentation/pages/catalog_page.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/home/presentation/widgets/category_tile.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

/// Large-text regressions from Yousef's phone: with the font
/// and display size enlarged, category tiles overflowed by
/// 14pt, product names were clipped under their rating pill,
/// the catalog count was painted over by the sort/filter
/// buttons, prices broke apart, and nav labels bled into each
/// other. Every case here pumps the real widget at text scale
/// 1.3 and 1.5 and fails on any overflow exception.
void main() {
  // A long name and a large price pair: the exact shape that
  // clipped on Yousef's phone.
  const longProduct = ProductSummary(
    id: 'p-long',
    categoryId: 'cat-1',
    slug: 'classic-sunglasses',
    nameAr: 'نظارة شمسية كلاسيكية بإطار معدني ذهبي وعدسات مستقطبة',
    nameEn: 'Classic Sunglasses With Gold Metal Frame And Polarized Lenses',
    price: 75000,
    compareAtPrice: 89000,
    stock: 4,
    rating: 4.4,
    ratingCount: 101,
    isFeatured: true,
  );

  const longCategory = CatalogCategory(
    id: 'cat-1',
    slug: 'accessories',
    nameAr: 'العناية بالجمال والبشرة',
    nameEn: 'Beauty & Personal Care',
    sortOrder: 1,
  );

  Future<void> pumpScaled(
    WidgetTester tester,
    Widget child, {
    required Locale locale,
    required double textScale,
    Size size = const Size(400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(locale),
        // Copy the ambient MediaQuery and only change the text
        // scaler: a fresh MediaQueryData would wipe the screen
        // size to zero and the grids would measure against it.
        home: Builder(
          builder: (context) {
            final data = MediaQuery.of(context);
            return MediaQuery(
              data: data.copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: Scaffold(body: child),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    for (final textScale in [1.3, 1.5]) {
      final isArabic = locale.languageCode == 'ar';
      final name = longProduct.nameFor(isArabic: isArabic);

      testWidgets(
        'category tile does not overflow in ${locale.languageCode} '
        'at text scale $textScale',
        (tester) async {
          await pumpScaled(
            tester,
            Center(
              child: SizedBox(
                width: 88,
                height: categoryTileHeight(textScale: textScale),
                child: CategoryTile(
                  category: longCategory,
                  onTap: () {},
                ),
              ),
            ),
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          // The name stays inside the tile instead of painting
          // past its bottom edge.
          final tile = tester.getRect(find.byType(CategoryTile));
          final categoryName = longCategory.nameFor(
            isArabic: isArabic,
          );
          final label = tester.getRect(
            find.textContaining(categoryName.split(' ').first),
          );
          expect(label.bottom, lessThanOrEqualTo(tile.bottom + 1));
        },
      );

      testWidgets(
        'product card keeps name, rating and price apart in '
        '${locale.languageCode} at text scale $textScale',
        (tester) async {
          await pumpScaled(
            tester,
            Center(
              child: SizedBox(
                width: 176,
                height: productCardHeight(
                  176,
                  textScale: textScale,
                  isArabic: isArabic,
                ),
                child: const ProductCard(product: longProduct),
              ),
            ),
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          // The second name line is not painted over by the
          // rating pill, and the price pair stays on one line.
          final nameRect = tester.getRect(find.textContaining(name));
          final ratingRect = tester.getRect(find.text('4.4'));
          expect(nameRect.bottom, lessThanOrEqualTo(ratingRect.top + 1));
          expect(
            find.text('75,000 ${isArabic ? 'ج.م.' : 'EGP'}'),
            findsOneWidget,
          );
          expect(
            find.text('89,000 ${isArabic ? 'ج.م.' : 'EGP'}'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'bottom nav labels do not overlap in ${locale.languageCode} '
        'at text scale $textScale',
        (tester) async {
          await pumpScaled(
            tester,
            const AppNavBar(
              currentTab: AppNavTab.home,
              onTabSelected: _noopTab,
            ),
            locale: locale,
            textScale: textScale,
            size: const Size(400, 800),
          );

          expect(tester.takeException(), isNull);
          final labels = isArabic
              ? const [
                  'الرئيسية',
                  'المنتجات',
                  'المفضلة',
                  'السلة',
                  'حسابي',
                ]
              : const ['Home', 'Catalog', 'Wishlist', 'Cart', 'Profile'];
          final rects = [
            for (final label in labels)
              tester.getRect(find.text(label)),
          ];
          for (var i = 0; i < rects.length; i++) {
            for (var j = i + 1; j < rects.length; j++) {
              expect(rects[i].overlaps(rects[j]), isFalse);
            }
          }
        },
      );
    }
  }

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'catalog toolbar keeps count and buttons apart in '
      '${locale.languageCode} at text scale 1.5',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final cubit = CatalogCubit(
          FakeCatalogRepository(
            categories: const [
              CatalogCategory(
                id: 'cat-1',
                slug: 'fashion',
                nameAr: 'أزياء',
                nameEn: 'Fashion',
                sortOrder: 1,
              ),
            ],
            products: const [longProduct],
          ),
        );
        addTearDown(cubit.close);
        // The hearts on the cards need the auth and wishlist
        // cubits, like the real app provides them.
        final authCubit = AuthCubit(FakeAuthRepository());
        final wishlistCubit = WishlistCubit(
          FakeWishlistRepository(),
          authCubit,
        );
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: cubit),
              BlocProvider.value(value: authCubit),
              BlocProvider.value(
                value: wishlistCubit,
              ),
            ],
            child: MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              theme: AppTheme.light(locale),
              home: Builder(
                builder: (context) {
                  final data = MediaQuery.of(context);
                  return MediaQuery(
                    data: data.copyWith(
                      textScaler: const TextScaler.linear(1.5),
                    ),
                    child: const CatalogPage(),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final isArabic = locale.languageCode == 'ar';
        final countFinder = find.text(
          isArabic ? 'منتج واحد' : '1 product',
        );
        expect(countFinder, findsOneWidget);
        // At this text scale the toolbar falls to two lines,
        // with the count and the buttons both end-aligned — the
        // right edge in English, the left edge in Arabic RTL —
        // and the count no longer hides under the sort button.
        final filtersButton = find.ancestor(
          of: find.text(isArabic ? 'الفلاتر' : 'Filters'),
          matching: find.byType(OutlinedButton),
        );
        final filtersRect = tester.getRect(filtersButton);
        final countRect = tester.getRect(countFinder);
        if (isArabic) {
          expect(filtersRect.left, closeTo(16, 1));
          expect(countRect.left, closeTo(16, 1));
        } else {
          expect(filtersRect.right, closeTo(384, 1));
          expect(countRect.right, closeTo(384, 1));
        }
        final sortButton = find.ancestor(
          of: find.text(isArabic ? 'الأحدث' : 'Newest first'),
          matching: find.byType(OutlinedButton),
        );
        expect(
          tester.getRect(countFinder).overlaps(
            tester.getRect(sortButton),
          ),
          isFalse,
        );
      },
    );
  }

  // The cart page and its nav badge at large text: the line rows
  // carry long names, variant labels, prices and a stepper, and
  // the summary carries the promo field and the totals — all of
  // it must fit without overflow, and the badge must not crowd
  // the cart label.
  for (final locale in [const Locale('ar'), const Locale('en')]) {
    for (final textScale in [1.3, 1.5]) {
      testWidgets(
        'cart page does not overflow in ${locale.languageCode} '
        'at text scale $textScale',
        (tester) async {
          final authRepository = FakeAuthRepository();
          final authCubit = AuthCubit(authRepository);
          await authRepository.signIn(
            email: FakeAuthRepository.demoUser.email,
            password: 'demo',
          );
          final cartCubit = CartCubit(
            FakeCartRepository(
              lines: [
                FakeCartRepository.sampleLine,
                FakeCartRepository.sampleSecondLine,
              ],
            ),
            authCubit,
          );
          await pumpScaled(
            tester,
            MultiBlocProvider(
              providers: [
                BlocProvider.value(value: authCubit),
                BlocProvider.value(value: cartCubit),
              ],
              child: const CartPage(),
            ),
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(
            find.text(
              locale.languageCode == 'ar'
                  ? '119,000 ج.م.'
                  : '119,000 EGP',
            ),
            findsWidgets,
          );
        },
      );

      testWidgets(
        'cart nav badge does not overflow in ${locale.languageCode} '
        'at text scale $textScale',
        (tester) async {
          await pumpScaled(
            tester,
            const AppNavBar(
              currentTab: AppNavTab.cart,
              onTabSelected: _noopTab,
              cartCount: 128,
            ),
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(find.text('99+'), findsOneWidget);
        },
      );
    }
  }
}

void _noopTab(AppNavTab _) {}
