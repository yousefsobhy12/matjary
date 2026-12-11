import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/pages/wishlist_page.dart';
import 'package:matjary/features/wishlist/presentation/widgets/wishlist_heart_button.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeWishlistRepository wishlistRepository;
  late WishlistCubit wishlistCubit;

  Future<void> setUpSignedIn() async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.demoUser.email,
      password: 'demo-password',
    );
    wishlistRepository = FakeWishlistRepository(
      savedProducts: const [
        FakeWishlistRepository.sampleSaved,
        FakeWishlistRepository.sampleSecondSaved,
      ],
    );
    wishlistCubit = WishlistCubit(wishlistRepository, authCubit);
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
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
          darkTheme: AppTheme.dark(locale),
          home: const WishlistPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the saved products and the count', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    expect(find.text('Wishlist'), findsOneWidget);
    expect(find.text('2 saved products'), findsOneWidget);
    expect(find.text('iPhone 13 Pro'), findsOneWidget);
    expect(find.text('Galaxy Phone'), findsOneWidget);
    // Both card hearts are filled: the products are saved.
    // The header has no heart of its own anymore.
    expect(find.byIcon(Icons.favorite), findsNWidgets(2));
  });

  testWidgets('shows the Arabic title and count', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester, locale: const Locale('ar'));

    expect(find.text('المفضلة'), findsOneWidget);
    expect(find.text('منتجان محفوظان'), findsOneWidget);
    expect(find.text('آيفون 13 برو'), findsOneWidget);
  });

  testWidgets('tapping a heart removes the card at once', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Remove from wishlist').first);
    await tester.pumpAndSettle();

    expect(find.text('iPhone 13 Pro'), findsNothing);
    expect(find.text('Galaxy Phone'), findsOneWidget);
    expect(find.text('1 saved product'), findsOneWidget);
    expect(wishlistRepository.removeCalls, 1);
  });

  testWidgets('empty wishlist invites browsing', (tester) async {
    await setUpSignedIn();
    wishlistRepository.savedProducts = const [];
    await pumpPage(tester);

    expect(find.text('Your wishlist is empty'), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
  });

  testWidgets('load failure shows the error state with retry', (
    tester,
  ) async {
    await setUpSignedIn();
    wishlistRepository.failure = const ServerFailure();
    await pumpPage(tester);

    expect(find.text('We could not load your wishlist'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('holds the loading skeleton while the list loads', (
    tester,
  ) async {
    await setUpSignedIn();
    final gate = Completer<void>();
    wishlistRepository.gate = gate.future;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: wishlistCubit),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light(const Locale('en')),
          home: const WishlistPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.bySemanticsLabel('Loading your wishlist'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('iPhone 13 Pro'), findsOneWidget);
  });

  testWidgets('a guest heart tap goes to sign-in', (tester) async {
    // No sign-in: the auth cubit stays a guest.
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    wishlistRepository = FakeWishlistRepository();
    wishlistCubit = WishlistCubit(wishlistRepository, authCubit);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: wishlistCubit),
            ],
            child: const Scaffold(
              body: Center(
                child: WishlistHeartButton(productId: 'prod-1'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) =>
              const Scaffold(body: Text('Sign in page')),
        ),
      ],
    );
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(const Locale('en')),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Save to wishlist'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in page'), findsOneWidget);
    expect(wishlistRepository.addCalls, 0);
  });
}
