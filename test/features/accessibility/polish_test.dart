import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_carousel.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/pages/addresses_page.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/widgets/wishlist_heart_button.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_checkout_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

/// S15 polish regressions: screen-reader labels, 48dp touch
/// targets, reduce-motion behaviour, the shared glass confirm
/// dialog, and skeleton loading where a spinner used to be.
void main() {
  const product = ProductSummary(
    id: 'prod-1',
    categoryId: 'cat-1',
    slug: 'iphone-13-pro',
    nameAr: 'آيفون 13 برو',
    nameEn: 'iPhone 13 Pro',
    price: 45000,
    compareAtPrice: 50000,
    stock: 5,
    rating: 4.8,
    ratingCount: 120,
    isFeatured: true,
  );

  Future<void> pumpHost(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
    bool disableAnimations = false,
    Widget Function(Widget child)? wrapProviders,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      home: Builder(
        builder: (context) {
          final data = MediaQuery.of(context);
          return MediaQuery(
            data: data.copyWith(disableAnimations: disableAnimations),
            child: Scaffold(body: child),
          );
        },
      ),
    );
    await tester.pumpWidget(wrapProviders?.call(app) ?? app);
  }

  testWidgets('the wishlist heart on a product card is reachable by '
      'screen readers with a 48dp target', (tester) async {
    final semantics = tester.ensureSemantics();
    final authCubit = AuthCubit(FakeAuthRepository());
    final wishlistCubit = WishlistCubit(FakeWishlistRepository(), authCubit);
    await pumpHost(
      tester,
      Center(
        child: SizedBox(
          width: 176,
          height: productCardHeight(176),
          child: ProductCard(
            product: product,
            onTap: () {},
            saveButton: const WishlistHeartButton(productId: 'prod-1'),
          ),
        ),
      ),
      wrapProviders: (child) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: wishlistCubit),
        ],
        child: child,
      ),
    );
    await tester.pumpAndSettle();

    // The heart used to sit inside the card's ExcludeSemantics,
    // so it never existed for a screen reader.
    expect(find.bySemanticsLabel('Save to wishlist'), findsOneWidget);
    expect(find.bySemanticsLabel('iPhone 13 Pro, 45,000 EGP'), findsOneWidget);
    final heart = tester.getSize(find.byType(WishlistHeartButton));
    expect(heart.width, greaterThanOrEqualTo(48));
    expect(heart.height, greaterThanOrEqualTo(48));
    semantics.dispose();
  });

  for (final (locale, label) in [
    (const Locale('en'), 'Cart, 3'),
    (const Locale('ar'), 'السلة، 3'),
  ]) {
    testWidgets('nav cart badge reads localized in ${locale.languageCode}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(
        tester,
        const Align(
          alignment: Alignment.bottomCenter,
          child: AppNavBar(
            currentTab: AppNavTab.home,
            onTabSelected: _noopTab,
            cartCount: 3,
          ),
        ),
        locale: locale,
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(label), findsOneWidget);
      semantics.dispose();
    });
  }

  testWidgets('hero banner is a labelled button and still taps', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    ProductSummary? tapped;
    await pumpHost(
      tester,
      HomeHeroCarousel(
        products: const [product],
        onProductTap: (p) => tapped = p,
      ),
    );
    await tester.pumpAndSettle();

    // The endless page view keeps neighbouring copies of the
    // same offer in the tree, so the label repeats.
    expect(find.bySemanticsLabel('iPhone 13 Pro, 45,000 EGP'), findsWidgets);
    await tester.tap(find.text('iPhone 13 Pro').at(1));
    await tester.pumpAndSettle();
    expect(tapped?.id, 'prod-1');
    semantics.dispose();
  });

  testWidgets('snackbar close and action targets are at least 48dp', (
    tester,
  ) async {
    await pumpHost(
      tester,
      Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () => showAppSnackBar(
              context,
              message: 'Added to cart',
              kind: AppSnackBarKind.success,
              actionLabel: 'View cart',
              onAction: () {},
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final close = tester.getSize(find.byTooltip('Close'));
    expect(close.width, greaterThanOrEqualTo(48));
    expect(close.height, greaterThanOrEqualTo(48));
    final action = tester.getSize(
      find.ancestor(
        of: find.text('View cart'),
        matching: find.byType(TextButton),
      ),
    );
    expect(action.height, greaterThanOrEqualTo(48));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('reduce motion zeroes nav and badge animation durations', (
    tester,
  ) async {
    await pumpHost(
      tester,
      const Column(
        children: [
          AppNavBar(
            currentTab: AppNavTab.cart,
            onTabSelected: _noopTab,
            cartCount: 1,
          ),
          SizedBox(
            width: 176,
            height: 300,
            child: ProductCard(product: product),
          ),
        ],
      ),
      disableAnimations: true,
    );
    await tester.pump();

    final capsule = tester.widget<AnimatedPositionedDirectional>(
      find.byType(AnimatedPositionedDirectional),
    );
    expect(capsule.duration, Duration.zero);
    for (final scale in tester.widgetList<AnimatedScale>(
      find.byType(AnimatedScale),
    )) {
      expect(scale.duration, Duration.zero);
    }
    final badge = tester.widget<TweenAnimationBuilder<double>>(
      find.byType(TweenAnimationBuilder<double>),
    );
    expect(badge.duration, Duration.zero);
  });

  testWidgets('glass confirm dialog resolves confirm and dismiss', (
    tester,
  ) async {
    bool? result;
    await pumpHost(
      tester,
      Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async {
              result = await showGlassConfirmDialog(
                context,
                title: 'Delete address?',
                body: 'This cannot be undone.',
                confirmLabel: 'Delete',
                dismissLabel: 'Cancel',
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('inverted confirm keeps the safe action filled and false', (
    tester,
  ) async {
    bool? result;
    await pumpHost(
      tester,
      Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async {
              result = await showGlassConfirmDialog(
                context,
                title: 'Leave payment?',
                body: 'It may still confirm.',
                confirmLabel: 'Leave anyway',
                dismissLabel: 'Stay',
                confirmIsPrimary: false,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    // "Stay" is the filled primary; choosing it is not a
    // confirmation.
    expect(
      find.ancestor(of: find.text('Stay'), matching: find.byType(FilledButton)),
      findsOneWidget,
    );
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('addresses loading is a labelled skeleton, not a spinner', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final gate = Completer<void>();
    final checkoutRepository = FakeCheckoutRepository(gate: gate.future);
    final addressesCubit = AddressesCubit(checkoutRepository);
    await pumpHost(
      tester,
      const AddressesPage(),
      wrapProviders: (child) =>
          BlocProvider.value(value: addressesCubit, child: child),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.bySemanticsLabel('Loading your addresses'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    semantics.dispose();
  });
}

void _noopTab(AppNavTab tab) {}
