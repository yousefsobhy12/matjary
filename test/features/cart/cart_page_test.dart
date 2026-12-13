import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/pages/cart_page.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeCartRepository cartRepository;
  late CartCubit cartCubit;

  Future<void> setUpSignedIn({
    List<CartLine>? lines,
    Failure? failure,
    Future<void>? gate,
  }) async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.demoUser.email,
      password: 'demo',
    );
    cartRepository = FakeCartRepository(
      lines: lines ??
          [
            FakeCartRepository.sampleLine,
            FakeCartRepository.sampleSecondLine,
          ],
      // Set before the cubit is created: its constructor kicks off
      // a lazy load for the signed-in session, and that load must
      // see the same failure/gate the test wants to exercise.
      failure: failure,
      gate: gate,
    );
    cartCubit = CartCubit(cartRepository, authCubit);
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
          BlocProvider.value(value: cartCubit),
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
          home: const CartPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the lines, totals and count', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('3 items'), findsOneWidget);
    expect(find.text('iPhone 13 Pro'), findsOneWidget);
    expect(find.text('Galaxy Phone'), findsOneWidget);
    // 55,000 x 1 + 32,000 x 2 = 119,000.
    expect(find.text('119,000 EGP'), findsWidgets);
    expect(find.text('Total'), findsOneWidget);
    // S11: the summary carries the checkout button.
    expect(find.text('Checkout'), findsOneWidget);
  });

  testWidgets('shows the Arabic title, names and totals', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester, locale: const Locale('ar'));

    expect(find.text('السلة'), findsOneWidget);
    expect(find.text('آيفون 13 برو'), findsOneWidget);
    expect(find.text('المجموع الفرعي'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
  });

  testWidgets('plus raises the quantity and the totals', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Increase quantity').first);
    await tester.pumpAndSettle();

    expect(cartRepository.updateCalls, 1);
    expect(cartRepository.lastUpdatedQuantity, 2);
    // 55,000 x 2 + 32,000 x 2 = 174,000.
    expect(find.text('174,000 EGP'), findsWidgets);
  });

  testWidgets('minus at one removes the line', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Decrease quantity').first);
    await tester.pumpAndSettle();

    expect(find.text('iPhone 13 Pro'), findsNothing);
    expect(find.text('Galaxy Phone'), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(cartRepository.removeCalls, 1);
  });

  testWidgets('applying a valid promo shows the discount row',
      (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'welcome10');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text('WELCOME10'), findsOneWidget);
    // 10% of 119,000 is 11,900, capped at 200.
    expect(find.text('- 200 EGP'), findsOneWidget);
    expect(find.text('118,800 EGP'), findsOneWidget);
  });

  testWidgets('applying an invalid promo shows the error', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'NOPE');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text('This code is not valid for this cart.'), findsOneWidget);
    expect(find.text('Discount'), findsNothing);
  });

  testWidgets('empty cart invites browsing', (tester) async {
    await setUpSignedIn(lines: const []);
    await pumpPage(tester);

    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
  });

  testWidgets('load failure shows the error state with retry', (
    tester,
  ) async {
    await setUpSignedIn(failure: const ServerFailure());
    await pumpPage(tester);

    expect(find.text('We could not load your cart'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('holds the loading skeleton while the list loads', (
    tester,
  ) async {
    final gate = Completer<void>();
    await setUpSignedIn(gate: gate.future);
    await pumpPage(tester);

    // The page is still loading: the skeleton is up and no line
    // or total is visible yet.
    expect(find.text('iPhone 13 Pro'), findsNothing);
    expect(find.text('Total'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('iPhone 13 Pro'), findsOneWidget);
  });

  testWidgets('trash removal offers undo and undo restores the quantity', (
    tester,
  ) async {
    await setUpSignedIn();
    await pumpPage(tester);

    // The Galaxy line holds 2 units; removing it must offer an
    // undo that brings both back, not just one.
    await tester.tap(find.byTooltip('Remove').last);
    // The snackbar counts down and leaves on its own, so pump
    // a bounded span instead of settling past its lifetime.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Galaxy Phone'), findsNothing);
    expect(find.text('Removed from cart'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Galaxy Phone'), findsOneWidget);
    expect(find.text('3 items'), findsOneWidget);
    expect(find.text('119,000 EGP'), findsWidgets);
  });

  testWidgets('minus at one removes the line and offers undo', (
    tester,
  ) async {
    await setUpSignedIn();
    await pumpPage(tester);

    // The iPhone line holds 1 unit, so minus removes it — with
    // the same removed snackbar as the trash button.
    await tester.tap(find.byTooltip('Decrease quantity').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('iPhone 13 Pro'), findsNothing);
    expect(find.text('Removed from cart'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 13 Pro'), findsOneWidget);
  });
}
