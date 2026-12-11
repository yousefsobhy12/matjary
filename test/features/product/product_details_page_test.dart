import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/pages/product_details_page.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_preferences_repository.dart';
import '../../helpers/fake_product_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeProductRepository productRepository,
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
    bool signedIn = false,
  }) async {
    // A phone-sized surface, so the square gallery does not push
    // the whole product below the fold.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = ProductCubit(
      productRepository,
      FakeCatalogRepository.withContent(),
      'prod-1',
    );
    addTearDown(cubit.close);
    // The hearts in the floating bar and the similar rail need
    // the auth and wishlist cubits, like the real app provides.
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
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(locale),
        darkTheme: AppTheme.dark(locale),
        themeMode: themeMode,
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider.value(value: authCubit),
            BlocProvider.value(value: wishlistCubit),
          ],
          child: const ProductDetailsPage(),
        ),
      ),
    );
    unawaited(cubit.load());
  }

  testWidgets('shows gallery, name, rating, price, stock and similar', (
    tester,
  ) async {
    await pumpPage(tester, productRepository: FakeProductRepository());
    await tester.pumpAndSettle();

    // The floating bar carries the category; the stage counter
    // and bento tiles show real data only.
    expect(find.text('Electronics'), findsNWidgets(2));
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('You save 250 EGP'), findsOneWidget);
    expect(find.text('Men Plaid Shirt'), findsOneWidget);
    expect(find.text('4.4'), findsWidgets);
    expect(find.text('132 ratings'), findsWidgets);
    // Default variant M: base price, compare-at, discount badge
    // (in the floating bar and the price panel). The price and
    // the compare-at appear twice: once in the price panel and
    // once in the floating buy bar.
    expect(find.text('850 EGP'), findsNWidgets(2));
    expect(find.text('1,100 EGP'), findsNWidgets(2));
    expect(find.text('-23%'), findsNWidgets(2));
    expect(find.text('In stock: 10'), findsOneWidget);
    expect(
      find.text('A casual plaid shirt with a comfortable fit.'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Similar products'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Similar products'), findsOneWidget);
    expect(find.text('Galaxy Phone'), findsOneWidget);
  });

  testWidgets('picking XL moves price and stock; sold-out S is disabled', (
    tester,
  ) async {
    await pumpPage(tester, productRepository: FakeProductRepository());
    await tester.pumpAndSettle();

    // The sold-out capsule is inert: tapping it changes nothing.
    await tester.ensureVisible(find.text('S · Multicolor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S · Multicolor'));
    await tester.pumpAndSettle();
    expect(find.text('850 EGP'), findsNWidgets(2));
    expect(find.text('In stock: 10'), findsOneWidget);

    await tester.ensureVisible(find.text('XL · Multicolor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('XL · Multicolor'));
    await tester.pumpAndSettle();

    expect(find.text('900 EGP'), findsNWidgets(2));
    expect(find.text('1,150 EGP'), findsNWidgets(2));
    expect(find.text('Only 4 left'), findsOneWidget);
  });

  testWidgets('gallery swipes to the next image', (tester) async {
    await pumpPage(tester, productRepository: FakeProductRepository());
    await tester.pumpAndSettle();

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 800);
    await tester.pumpAndSettle();

    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.controller?.page, 1);
  });

  testWidgets('tapping a thumbnail jumps the gallery', (tester) async {
    await pumpPage(tester, productRepository: FakeProductRepository());
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Image 3 of 3'));
    await tester.pumpAndSettle();

    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.controller?.page, 2);
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('Arabic RTL shows Arabic name, price and stock', (tester) async {
    await pumpPage(
      tester,
      productRepository: FakeProductRepository(),
      locale: const Locale('ar'),
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();

    expect(find.text('إلكترونيات'), findsNWidgets(2));
    expect(find.text('التوفر'), findsOneWidget);
    expect(find.text('التصنيف'), findsOneWidget);
    expect(find.text('هتوفر 250 ج.م.'), findsOneWidget);
    expect(find.text('قميص رجالي كاروهات'), findsOneWidget);
    expect(find.text('850 ج.م.'), findsNWidgets(2));
    expect(find.text('متوفر: 10'), findsOneWidget);
    expect(find.text('الخيارات'), findsNWidgets(2));
    expect(
      Directionality.of(tester.element(find.text('قميص رجالي كاروهات'))),
      TextDirection.rtl,
    );
  });

  testWidgets('loading skeleton, then error with retry', (tester) async {
    final gate = Completer<void>();
    final repository = FakeProductRepository()
      ..gate = gate.future
      ..failure = const NetworkFailure();
    await pumpPage(tester, productRepository: repository);
    await tester.pump();

    expect(find.bySemanticsLabel('Loading the product'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('We could not load this product'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('without configuration shows the localized message', (
    tester,
  ) async {
    await pumpPage(
      tester,
      productRepository: FakeProductRepository(configured: false),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('not connected to the store yet'),
      findsOneWidget,
    );
  });

  group('card taps open the details', () {
    tearDown(getIt.reset);

    Future<void> setUpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await getIt.reset();
      await configureDependencies(
        preferencesRepository: FakePreferencesRepository(
          const AppPreferences(
            language: AppLanguage.english,
            themeMode: AppThemeMode.light,
          ),
        ),
        authRepository: FakeAuthRepository(),
        catalogRepository: FakeCatalogRepository.withContent(),
        productRepository: FakeProductRepository(),
      );
      await getIt<PreferencesCubit>().load();
      await tester.pumpWidget(const MatjaryApp());
      await tester.pumpAndSettle();
    }

    testWidgets('from a home featured card, and back returns home', (
      tester,
    ) async {
      await setUpApp(tester);

      await tester.scrollUntilVisible(
        find.text('Featured products'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      // The hero also carries the name; tap the featured card copy.
      await tester.tap(find.text('iPhone 13 Pro').last);
      await tester.pumpAndSettle();

      expect(find.text('Men Plaid Shirt'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Featured products'), findsOneWidget);
    });
  });

  testWidgets('the floating-bar heart fills on a signed-in tap', (
    tester,
  ) async {
    await pumpPage(
      tester,
      productRepository: FakeProductRepository(),
      signedIn: true,
    );
    await tester.pumpAndSettle();

    // One heart in the floating bar, one on each similar card.
    expect(find.byTooltip('Save to wishlist'), findsWidgets);
    expect(find.byIcon(Icons.favorite), findsNothing);

    // `.last` is the floating-bar heart: the bar is painted
    // after the scrollable content in the Stack, and the similar
    // hearts below the fold would miss the tap.
    await tester.tap(find.byTooltip('Save to wishlist').last);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    // The product itself is still on screen: the heart tap did
    // not navigate away.
    expect(find.text('Men Plaid Shirt'), findsOneWidget);
  });
}
