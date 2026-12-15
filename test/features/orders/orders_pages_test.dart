import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:matjary/features/orders/presentation/pages/order_details_page.dart';
import 'package:matjary/features/orders/presentation/pages/orders_page.dart';
import 'package:matjary/features/profile/presentation/pages/profile_page.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_orders_repository.dart';
import '../../helpers/fake_preferences_repository.dart';

Widget _fakeMap(BuildContext context, {required OrderDetails details}) {
  return Container(
    key: const Key('fake-tracking-map'),
    height: 300,
    color: Colors.blueGrey,
    alignment: Alignment.center,
    child: Text('map:${details.status.name}'),
  );
}

void main() {
  late FakeOrdersRepository repository;

  setUp(() {
    repository = FakeOrdersRepository();
  });

  tearDown(() async {
    await repository.changes.close();
  });

  OrdersCubit ordersCubit() {
    final cubit = OrdersCubit(repository);
    addTearDown(cubit.close);
    return cubit;
  }

  OrderDetailsCubit detailsCubit(String orderId) {
    final cubit = OrderDetailsCubit(
      repository,
      orderId,
      pollInterval: const Duration(hours: 1),
      simulationInterval: const Duration(milliseconds: 10),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> pumpApp(
    WidgetTester tester,
    Widget home, {
    Locale locale = const Locale('en'),
    double textScale = 1,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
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
        darkTheme: AppTheme.dark(locale),
        themeMode: themeMode,
        home: Builder(
          builder: (context) {
            final data = MediaQuery.of(context);
            return MediaQuery(
              data: data.copyWith(textScaler: TextScaler.linear(textScale)),
              child: home,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpOrders(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return pumpApp(
      tester,
      BlocProvider.value(value: ordersCubit(), child: const OrdersPage()),
      locale: locale,
      textScale: textScale,
      themeMode: themeMode,
    );
  }

  Future<void> pumpDetails(
    WidgetTester tester, {
    String orderId = 'order-1',
    Locale locale = const Locale('en'),
    double textScale = 1,
    ThemeMode themeMode = ThemeMode.light,
    bool nestedScaffold = false,
  }) {
    final page = BlocProvider.value(
      value: detailsCubit(orderId),
      child: const OrderDetailsPage(mapBuilder: _fakeMap),
    );
    return pumpApp(
      tester,
      nestedScaffold
          ? Scaffold(
              // The real app composition: the shell scaffold
              // with its floating nav under the page scaffold
              // (the S10 snackbar lesson).
              bottomNavigationBar: const SizedBox(
                key: Key('shell-nav'),
                height: 80,
              ),
              body: page,
            )
          : page,
      locale: locale,
      textScale: textScale,
      themeMode: themeMode,
    );
  }

  group('OrdersPage', () {
    testWidgets('lists orders with status, payment and total', (tester) async {
      await pumpOrders(tester);

      expect(find.text('My orders'), findsOneWidget);
      // No stack to pop (arrived via go): back falls back
      // home instead of leaving the app.
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.textContaining('ORDER-1'), findsNothing);
      expect(find.text('Awaiting confirmation'), findsOneWidget);
      expect(find.text('Delivered'), findsOneWidget);
      expect(find.textContaining('950 EGP'), findsOneWidget);
      expect(find.textContaining('1,500 EGP'), findsOneWidget);
      expect(
        find.textContaining('Cash on delivery · Payment pending'),
        findsOneWidget,
      );
      expect(find.textContaining('Card · Paid'), findsOneWidget);
    });

    testWidgets('Arabic list is RTL with translated status', (tester) async {
      await pumpOrders(tester, locale: const Locale('ar'));

      expect(find.text('طلباتي'), findsOneWidget);
      expect(find.text('بانتظار التأكيد'), findsOneWidget);
      expect(find.text('اتسلّم'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('طلباتي'))),
        TextDirection.rtl,
      );
    });

    testWidgets('empty history invites browsing', (tester) async {
      repository.orders = const [];
      await pumpOrders(tester);

      expect(find.text('No orders yet'), findsOneWidget);
      expect(find.text('Browse products'), findsOneWidget);
    });

    testWidgets('load error explains and retry recovers', (tester) async {
      repository.failure = const NetworkFailure();
      await pumpOrders(tester);

      expect(find.text('We could not load your orders'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      repository.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Awaiting confirmation'), findsOneWidget);
    });

    testWidgets('tapping an order opens its details and tracking', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: AppRoutes.orders,
        routes: [
          GoRoute(
            path: AppRoutes.orders,
            builder: (context, state) => BlocProvider.value(
              value: ordersCubit(),
              child: const OrdersPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.orderDetails,
            builder: (context, state) => BlocProvider.value(
              value: detailsCubit(state.pathParameters['id'] ?? ''),
              child: const OrderDetailsPage(mapBuilder: _fakeMap),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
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

      await tester.tap(find.text('Awaiting confirmation'));
      await tester.pumpAndSettle();

      expect(find.text('Order details'), findsOneWidget);
      expect(find.byKey(const Key('fake-tracking-map')), findsOneWidget);
    });

    // The real router composition for back behavior: home
    // stub, orders list, and order details/tracking.
    Future<void> pumpRouted(WidgetTester tester, String initial) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: initial,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('Home page'))),
          ),
          GoRoute(
            path: AppRoutes.orders,
            builder: (context, state) => BlocProvider.value(
              value: ordersCubit(),
              child: const OrdersPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.orderDetails,
            builder: (context, state) => BlocProvider.value(
              value: detailsCubit(state.pathParameters['id'] ?? ''),
              child: const OrderDetailsPage(mapBuilder: _fakeMap),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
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
    }

    testWidgets('system back from tracking with no stack goes home', (
      tester,
    ) async {
      // Arriving from the checkout success screen replaces
      // the stack (`go`), so this is the whole stack.
      await pumpRouted(tester, AppRoutes.orderLocation('order-1'));
      expect(find.text('Order details'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Home page'), findsOneWidget);
    });

    testWidgets('app-bar back from tracking with no stack goes home', (
      tester,
    ) async {
      await pumpRouted(tester, AppRoutes.orderLocation('order-1'));

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.text('Home page'), findsOneWidget);
    });

    testWidgets('system back from tracking returns to my orders', (
      tester,
    ) async {
      await pumpRouted(tester, AppRoutes.orders);
      await tester.tap(find.text('Awaiting confirmation'));
      await tester.pumpAndSettle();
      expect(find.text('Order details'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('My orders'), findsOneWidget);
      expect(find.text('Home page'), findsNothing);
    });

    testWidgets('system back from my orders with no stack goes home', (
      tester,
    ) async {
      await pumpRouted(tester, AppRoutes.orders);
      expect(find.text('My orders'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Home page'), findsOneWidget);
    });

    testWidgets('no overflow at text scale 1.5 in Arabic dark', (tester) async {
      await pumpOrders(
        tester,
        locale: const Locale('ar'),
        textScale: 1.5,
        themeMode: ThemeMode.dark,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('طلباتي'), findsOneWidget);
    });
  });

  group('OrderDetailsPage', () {
    testWidgets('shows timeline, items, summary, address, simulation', (
      tester,
    ) async {
      await pumpDetails(tester);

      expect(find.text('Order details'), findsOneWidget);
      expect(find.text('Order status'), findsOneWidget);
      expect(find.text('Awaiting confirmation'), findsWidgets);
      expect(find.byKey(const Key('fake-tracking-map')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('order-simulation-button')),
        200,
      );
      await tester.pumpAndSettle();
      expect(find.text('Try the delivery simulation'), findsWidgets);

      await tester.scrollUntilVisible(find.text('Running shoes'), 200);
      await tester.pumpAndSettle();
      expect(find.text('42 / Black'), findsOneWidget);
      expect(find.textContaining('WELCOME10'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Test Customer'), 200);
      await tester.pumpAndSettle();
      expect(find.textContaining('Abbas El Akkad'), findsOneWidget);
      expect(find.text('Cancel order'), findsOneWidget);
    });

    testWidgets('simulation moves the order to delivered', (tester) async {
      repository = FakeOrdersRepository(
        simulationSteps: const [
          OrderStatus.confirmed,
          OrderStatus.preparing,
          OrderStatus.shipped,
          OrderStatus.delivered,
        ],
      );
      await pumpDetails(tester);

      await tester.scrollUntilVisible(
        find.byKey(const Key('order-simulation-button')),
        200,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('order-simulation-button')));
      // Steps land every 10ms of fake time.
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();

      expect(repository.simulationCalls, 4);
      // Back to the top, where the delivered banner lives.
      await tester.drag(find.byType(ListView), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(
        find.text('Your order arrived. Enjoy your purchase!'),
        findsOneWidget,
      );
      expect(find.text('Try the delivery simulation'), findsNothing);
      expect(find.text('Cancel order'), findsNothing);
    });

    testWidgets('cancel asks first, then confirms with a snackbar '
        'above the shell nav', (tester) async {
      await pumpDetails(tester, nestedScaffold: true);

      await tester.scrollUntilVisible(find.text('Cancel order'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel this order?'), findsOneWidget);
      await tester.tap(find.text('Cancel order').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(repository.cancelCalls, 1);
      final snackbar = find.text('Your order was cancelled.');
      expect(snackbar, findsOneWidget);
      // The snackbar clears the shell's bottom bar instead of
      // hiding behind it or floating with a gap.
      final navTop = tester.getTopLeft(find.byKey(const Key('shell-nav'))).dy;
      expect(tester.getBottomLeft(snackbar).dy, lessThanOrEqualTo(navTop));
    });

    testWidgets('keeping the order closes the dialog untouched', (
      tester,
    ) async {
      await pumpDetails(tester);

      await tester.scrollUntilVisible(find.text('Cancel order'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep order'));
      await tester.pumpAndSettle();

      expect(repository.cancelCalls, 0);
      expect(find.text('Cancel this order?'), findsNothing);
    });

    testWidgets('a missing order explains itself', (tester) async {
      await pumpDetails(tester, orderId: 'someone-elses');

      expect(find.text('This order was not found'), findsOneWidget);
      expect(find.text('My orders'), findsOneWidget);
    });

    testWidgets('Arabic details at text scale 1.5 do not overflow', (
      tester,
    ) async {
      await pumpDetails(
        tester,
        locale: const Locale('ar'),
        textScale: 1.5,
        themeMode: ThemeMode.dark,
      );

      expect(find.text('تفاصيل الطلب'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('حذاء رياضي'), 300);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('إلغاء الطلب'), 300);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('Arabic delivered banner is product-neutral', (tester) async {
      await pumpDetails(tester, orderId: 'order-2', locale: const Locale('ar'));

      expect(find.text('طلبك وصل. استمتع بمشترياتك!'), findsOneWidget);
      expect(find.textContaining('بالهنا'), findsNothing);
    });

    testWidgets('Arabic payment row reads RTL under its label and '
        'money values sit at the far edge', (tester) async {
      await pumpDetails(tester, locale: const Locale('ar'));

      const paymentValue = 'الدفع عند الاستلام · الدفع قيد الانتظار';
      await tester.scrollUntilVisible(find.text(paymentValue), 200);
      await tester.pumpAndSettle();

      final value = tester.widget<Text>(find.text(paymentValue));
      expect(value.textAlign, TextAlign.start);
      // Stacked under the «الدفع» label, sharing its start
      // (right, in RTL) edge instead of a half-width end box.
      final labelRect = tester.getRect(find.text('الدفع'));
      final valueRect = tester.getRect(find.text(paymentValue));
      expect(valueRect.top, greaterThanOrEqualTo(labelRect.bottom));
      expect(valueRect.right, closeTo(labelRect.right, 1));

      // The total hugs the card's far (left, in RTL) edge:
      // screen padding + card padding, not mid-card.
      final totalRect = tester.getRect(find.textContaining('950'));
      expect(totalRect.left, closeTo(36, 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('order date wraps in full instead of truncating '
        'at text scale 1.3', (tester) async {
      await pumpDetails(
        tester,
        locale: const Locale('ar'),
        textScale: 1.3,
        nestedScaffold: true,
      );

      final dateFinder = find.textContaining('طلبته');
      expect(dateFinder, findsOneWidget);
      expect(find.textContaining('ديسمبر 2026'), findsOneWidget);
      final date = tester.widget<Text>(dateFinder);
      expect(date.maxLines, isNull);
      expect(date.overflow, isNull);
      // Two lines tall at this scale, so nothing is cut off
      // next to the status chip.
      expect(tester.getSize(dateFinder).height, greaterThan(30));
      expect(tester.takeException(), isNull);
    });

    testWidgets('English details at text scale 1.3 do not overflow', (
      tester,
    ) async {
      await pumpDetails(tester, textScale: 1.3);

      await tester.scrollUntilVisible(find.text('Cancel order'), 300);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('ProfilePage orders entry', () {
    testWidgets('signed-in profile leads to my orders', (tester) async {
      final authRepository = FakeAuthRepository();
      final authCubit = AuthCubit(authRepository);
      await authRepository.signIn(
        email: FakeAuthRepository.testUser.email,
        password: 'demo-password',
      );
      final preferencesCubit = PreferencesCubit(
        FakePreferencesRepository(),
        deviceLocale: const Locale('en'),
      );

      await pumpApp(
        tester,
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: authCubit),
            BlocProvider.value(value: preferencesCubit),
          ],
          child: const ProfilePage(),
        ),
      );

      expect(find.text('My orders'), findsOneWidget);
      expect(find.text('Track your orders and delivery live'), findsOneWidget);
    });
  });
}
