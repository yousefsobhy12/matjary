import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/checkout/presentation/pages/checkout_page.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_checkout_repository.dart';
import '../../helpers/fake_current_location_service.dart';
import '../../helpers/fake_payment_gateway.dart';

/// A stand-in map: a button that drops the pin where a drag
/// would, so the form logic is tested without real tiles.
Widget fakeMap(
  BuildContext context, {
  required MapPin? initialPin,
  required ValueChanged<MapPin> onPinMoved,
  required CurrentLocationService locationService,
}) {
  return SizedBox(
    height: 240,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () =>
                onPinMoved(const MapPin(latitude: 30.0511, longitude: 31.3656)),
            child: const Text('Drop pin'),
          ),
          MyLocationButton(
            locationService: locationService,
            onLocated: onPinMoved,
          ),
        ],
      ),
    ),
  );
}

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeCartRepository cartRepository;
  late CartCubit cartCubit;
  late FakeCheckoutRepository checkoutRepository;
  late CheckoutCubit checkoutCubit;
  late FakeCurrentLocationService locationService;
  late FakePaymentGateway paymentGateway;

  Future<void> setUpSignedIn({
    bool emptyCart = false,
    DeliveryAddress? savedAddress,
    List<DeliveryAddress>? addresses,
    Failure? checkoutFailure,
    Failure? placeFailure,
    Future<void>? gate,
    List<OrderPayment?>? paymentStates,
    PaymentGatewayOutcome gatewayOutcome = PaymentGatewayOutcome.success,
    Failure? abandonFailure,
  }) async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.demoUser.email,
      password: 'demo-password',
    );
    cartRepository = FakeCartRepository(
      lines: emptyCart ? const [] : [FakeCartRepository.sampleLine],
    );
    cartCubit = CartCubit(cartRepository, authCubit);
    checkoutRepository = FakeCheckoutRepository(
      savedAddress: savedAddress,
      addresses: addresses,
      failure: checkoutFailure,
      placeFailure: placeFailure,
      gate: gate,
      paymentStates: paymentStates,
      abandonFailure: abandonFailure,
    );
    paymentGateway = FakePaymentGateway(outcome: gatewayOutcome);
    checkoutCubit = CheckoutCubit(
      checkoutRepository,
      cartCubit,
      paymentGateway: paymentGateway,
      pollInterval: Duration.zero,
      pollAttempts: 3,
    );
    locationService = FakeCurrentLocationService();
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool nestedShell = false,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: cartCubit),
          BlocProvider.value(value: checkoutCubit),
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
          home: Builder(
            builder: (context) {
              final data = MediaQuery.of(context);
              final page = CheckoutPage(
                mapPickerBuilder: fakeMap,
                locationService: locationService,
              );
              return MediaQuery(
                data: data.copyWith(textScaler: TextScaler.linear(textScale)),
                // The real app nests each page's Scaffold inside
                // the shell Scaffold with the floating nav bar;
                // layout tests must replicate that composition
                // (the S10 snackbar lesson).
                child: nestedShell
                    ? Scaffold(
                        extendBody: true,
                        bottomNavigationBar: AppNavBar(
                          currentTab: AppNavTab.cart,
                          onTabSelected: (_) {},
                          cartCount: 1,
                        ),
                        body: page,
                      )
                    : page,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The checkout page inside a real router, so leaving the
  /// payment result screen can actually navigate to stub
  /// catalog/home/cart pages (the real composition the leave
  /// rule runs in).
  Future<void> pumpRoutedPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget stub(String label) => Scaffold(body: Center(child: Text(label)));
    final router = GoRouter(
      initialLocation: AppRoutes.checkout,
      routes: [
        GoRoute(
          path: AppRoutes.checkout,
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: cartCubit),
              BlocProvider.value(value: checkoutCubit),
            ],
            child: CheckoutPage(
              mapPickerBuilder: fakeMap,
              locationService: locationService,
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.catalog,
          builder: (context, state) => stub('Catalog page'),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => stub('Home page'),
        ),
        GoRoute(
          path: AppRoutes.cart,
          builder: (context, state) => stub('Cart page'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(locale),
        darkTheme: AppTheme.dark(locale),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Scrolls the form list until [finder] is visible. The
  /// scrollable is named explicitly: the text fields carry
  /// their own inner scrollables, so the default finder is
  /// ambiguous on this screen.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Recipient name'),
      'Demo Customer',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '01012345678',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Nasr City',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street address'),
      'Abbas El Akkad',
    );
    await scrollTo(tester, find.text('Drop pin'));
    await tester.tap(find.text('Drop pin'));
    await tester.pumpAndSettle();
  }

  /// Drives the form to a failed card payment result screen.
  Future<void> reachFailedPayment(WidgetTester tester) async {
    await fillForm(tester);
    await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
    await tester.tap(find.text('Card (Visa / Mastercard)'));
    await tester.pumpAndSettle();
    cartRepository.lines = const [];
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Payment did not go through'), findsOneWidget);
  }

  testWidgets('shows address, map, COD, items and totals', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    expect(find.text('Checkout'), findsWidgets);
    expect(find.text('Delivery address'), findsOneWidget);
    expect(find.text('Pin your location'), findsOneWidget);
    await scrollTo(tester, find.text('Cash on delivery'));
    expect(find.text('Cash on delivery'), findsOneWidget);
    await scrollTo(tester, find.text('Order summary'));
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('Shipping'), findsOneWidget);
    // 55,000 + 50 Cairo shipping, quoted in the pinned bar.
    expect(find.text('Total to pay on delivery'), findsOneWidget);
    expect(find.text('55,050 EGP'), findsWidgets);
    expect(find.text('Place order'), findsOneWidget);
  });

  testWidgets('Arabic form with RTL totals', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester, locale: const Locale('ar'));

    expect(find.text('إتمام الشراء'), findsWidgets);
    expect(find.text('عنوان التوصيل'), findsOneWidget);
    expect(find.text('المحافظة'), findsOneWidget);
    await scrollTo(tester, find.text('الدفع عند الاستلام'));
    expect(find.text('الدفع عند الاستلام'), findsOneWidget);
    expect(find.text('تأكيد الطلب'), findsOneWidget);
  });

  testWidgets('saved address is pre-selected as a card', (tester) async {
    await setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress);
    await pumpPage(tester);

    // The default saved address is the picked card; no form
    // fields show until "add a new address" is chosen.
    expect(find.text('Saved addresses'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.textContaining('Smouha'), findsOneWidget);
    expect(find.textContaining('Victor Emmanuel'), findsOneWidget);
    expect(find.text('Add a new address'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Recipient name'), findsNothing);
    // Alexandria shipping: 55,000 + 65.
    expect(find.text('55,065 EGP'), findsWidgets);
  });

  testWidgets('edited profile name wins over the saved address recipient', (
    tester,
  ) async {
    // The saved address was stored under the old account name;
    // the customer then renamed the account in the profile.
    await setUpSignedIn(
      savedAddress: const DeliveryAddress(
        id: 'addr-1',
        recipientName: 'Matjary Demo',
        phone: '01012345678',
        governorateCode: 'alexandria',
        city: 'Smouha',
        street: 'Victor Emmanuel',
        latitude: 31.2156,
        longitude: 29.9553,
      ),
    );
    await authCubit.updateProfile(
      fullName: 'Yousef Sobhy',
      phone: '01098765432',
    );
    await pumpPage(tester);

    // The card shows the account's current name and phone,
    // not the recipient the address was stored with.
    expect(find.textContaining('Yousef Sobhy'), findsWidgets);
    expect(find.textContaining('Matjary Demo'), findsNothing);
    expect(find.textContaining('01098765432'), findsOneWidget);
    expect(find.textContaining('Smouha'), findsOneWidget);
    expect(find.textContaining('Victor Emmanuel'), findsOneWidget);
  });

  testWidgets('picking another saved address moves the shipping fee', (
    tester,
  ) async {
    await setUpSignedIn(
      addresses: const [
        DeliveryAddress(
          id: 'addr-home',
          label: 'Home',
          isDefault: true,
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'cairo',
          city: 'Nasr City',
          street: 'Abbas El Akkad',
          latitude: 30.0511,
          longitude: 31.3656,
        ),
        DeliveryAddress(
          id: 'addr-alex',
          label: 'Parents',
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'alexandria',
          city: 'Smouha',
          street: 'Victor Emmanuel',
          latitude: 31.2156,
          longitude: 29.9553,
        ),
      ],
    );
    await pumpPage(tester);

    // Default (Cairo) pre-selected: 55,000 + 50.
    expect(find.text('55,050 EGP'), findsWidgets);

    await tester.tap(find.text('Parents'));
    await tester.pumpAndSettle();

    // Alexandria shipping: 55,000 + 65, and no form opened.
    expect(find.text('55,065 EGP'), findsWidgets);
    expect(find.widgetWithText(TextFormField, 'Recipient name'), findsNothing);

    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Order placed'), findsOneWidget);
    expect(checkoutRepository.lastPlacedAddressId, 'addr-alex');
  });

  testWidgets('editing a saved address updates its row and the fee', (
    tester,
  ) async {
    await setUpSignedIn(
      addresses: const [
        DeliveryAddress(
          id: 'addr-home',
          label: 'Home',
          isDefault: true,
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'cairo',
          city: 'Nasr City',
          street: 'Abbas El Akkad',
          latitude: 30.0511,
          longitude: 31.3656,
        ),
        DeliveryAddress(
          id: 'addr-alex',
          label: 'Parents',
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'alexandria',
          city: 'Smouha',
          street: 'Victor Emmanuel',
          latitude: 31.2156,
          longitude: 29.9553,
        ),
      ],
    );
    await pumpPage(tester, nestedShell: true);

    // Every saved card carries its own edit button with a
    // full 48dp target, separate from the select tap.
    expect(find.byTooltip('Edit address'), findsNWidgets(2));
    final editSize = tester.getSize(find.byTooltip('Edit address').first);
    expect(editSize.width, greaterThanOrEqualTo(48));
    expect(editSize.height, greaterThanOrEqualTo(48));
    // The pencil sits under the select mark, centered in the
    // same trailing column — not beside it.
    final markCenter = tester.getCenter(find.byIcon(Icons.check_circle));
    final editCenter = tester.getCenter(
      find.byTooltip('Edit address').first,
    );
    expect(editCenter.dy, greaterThan(markCenter.dy));
    expect(editCenter.dx, closeTo(markCenter.dx, 1));
    // Cairo shipping while Home is the selected default.
    expect(find.text('55,050 EGP'), findsWidgets);

    await tester.tap(find.byTooltip('Edit address').first);
    await tester.pumpAndSettle();

    // The shared form opens pre-filled with the address.
    expect(find.text('Edit address'), findsOneWidget);
    expect(find.text('Nasr City'), findsOneWidget);
    expect(find.text('Abbas El Akkad'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Heliopolis',
    );
    await tester.tap(find.text('Cairo · 50 EGP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alexandria · 65 EGP').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Back at checkout with no unsaved-changes dialog: the
    // same row was updated (still the default, still two
    // addresses), it is the selected one, and the shipping
    // fee followed the new governorate.
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.text('Address saved.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('Heliopolis'), findsOneWidget);
    expect(find.text('55,065 EGP'), findsWidgets);
    expect(checkoutRepository.addresses, hasLength(2));
    final edited = checkoutRepository.addresses
        .where((a) => a.id == 'addr-home')
        .single;
    expect(edited.city, 'Heliopolis');
    expect(edited.governorateCode, 'alexandria');
    expect(edited.isDefault, isTrue);
    expect(checkoutCubit.state.selectedAddressId, 'addr-home');
  });

  testWidgets('backing out of the address editor changes nothing', (
    tester,
  ) async {
    await setUpSignedIn(
      addresses: const [
        DeliveryAddress(
          id: 'addr-home',
          label: 'Home',
          isDefault: true,
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'cairo',
          city: 'Nasr City',
          street: 'Abbas El Akkad',
          latitude: 30.0511,
          longitude: 31.3656,
        ),
        DeliveryAddress(
          id: 'addr-alex',
          label: 'Parents',
          recipientName: 'Demo Customer',
          phone: '01012345678',
          governorateCode: 'alexandria',
          city: 'Smouha',
          street: 'Victor Emmanuel',
          latitude: 31.2156,
          longitude: 29.9553,
        ),
      ],
    );
    await pumpPage(tester, nestedShell: true);

    // Edit the non-selected address and change it: leaving
    // now asks first. "Keep editing" stays with the change
    // intact, then Android back asks again and "Leave
    // without saving" backs out — the selection, fee and
    // row stay put.
    await tester.tap(find.byTooltip('Edit address').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Changed City',
    );
    // Let the dirty flag reach the route before backing out.
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit address'), findsOneWidget);
    expect(find.text('Changed City'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Leave without saving'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Smouha'), findsOneWidget);
    expect(find.textContaining('Changed City'), findsNothing);
    expect(find.text('55,050 EGP'), findsWidgets);
    expect(checkoutCubit.state.selectedAddressId, 'addr-home');
    expect(checkoutRepository.saveCalls, 0);
  });

  testWidgets('leaving the editor clean needs no warning', (tester) async {
    await setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress);
    await pumpPage(tester, nestedShell: true);

    // No change at all: back is immediate, no dialog.
    await tester.tap(find.byTooltip('Edit address'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.byTooltip('Edit address'), findsOneWidget);

    // A field edited back to its initial value is clean
    // again, so back stays immediate.
    await tester.tap(find.byTooltip('Edit address'));
    await tester.pumpAndSettle();
    final city = find.widgetWithText(TextFormField, 'City / area');
    final initialCity = tester.widget<TextFormField>(city).controller!.text;
    await tester.enterText(city, 'Somewhere Else');
    await tester.enterText(city, initialCity);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.byTooltip('Edit address'), findsOneWidget);
    expect(checkoutRepository.saveCalls, 0);
  });

  testWidgets('address edit button in Arabic at large text scale', (
    tester,
  ) async {
    await setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress);
    await pumpPage(tester, locale: const Locale('ar'), textScale: 1.5);

    expect(find.byTooltip('تعديل العنوان'), findsOneWidget);
    // RTL at 1.5: the pencil is under the select mark, in the
    // same column on the card's end edge, with no overflow.
    final markCenter = tester.getCenter(find.byIcon(Icons.check_circle));
    final editCenter = tester.getCenter(find.byTooltip('تعديل العنوان'));
    expect(editCenter.dy, greaterThan(markCenter.dy));
    expect(editCenter.dx, closeTo(markCenter.dx, 1));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('تعديل العنوان'));
    await tester.pumpAndSettle();

    expect(find.text('تعديل العنوان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a new address at checkout keeps the saved ones', (
    tester,
  ) async {
    await setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress);
    await pumpPage(tester);

    await tester.tap(find.text('Add a new address'));
    await tester.pumpAndSettle();
    // The form pre-fills name and phone from the profile.
    expect(find.text('Demo Customer'), findsWidgets);

    await fillForm(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(find.text('Order placed'), findsOneWidget);
    // A new row was inserted; the saved default was not
    // overwritten in place.
    expect(checkoutRepository.addresses, hasLength(2));
    expect(
      checkoutRepository.addresses.where((a) => a.id == 'addr-1').single.city,
      'Smouha',
    );
    expect(checkoutRepository.lastPlacedAddressId, startsWith('addr-new'));
  });

  testWidgets('my location drops the pin at the current coordinates', (
    tester,
  ) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await scrollTo(tester, find.byIcon(Icons.my_location));
    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pumpAndSettle();

    expect(checkoutCubit.state.pinDropped, isTrue);
    expect(checkoutCubit.state.latitude, 30.0511);
    expect(checkoutCubit.state.longitude, 31.3656);
    expect(find.text('30.05110, 31.36560'), findsOneWidget);
  });

  testWidgets('empty cart shows its state, not a form', (tester) async {
    await setUpSignedIn(emptyCart: true);
    await pumpPage(tester);

    expect(find.text('Nothing to check out'), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
    expect(find.text('Place order'), findsNothing);
  });

  testWidgets('load error shows retry and recovers', (tester) async {
    await setUpSignedIn(checkoutFailure: const NetworkFailure());
    await pumpPage(tester);

    expect(find.text('We could not load checkout'), findsOneWidget);
    checkoutRepository.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Delivery address'), findsOneWidget);
  });

  testWidgets('validation stops an empty form and a missing pin', (
    tester,
  ) async {
    await setUpSignedIn();
    await pumpPage(tester);

    // The profile pre-fills name and phone; clear the name so
    // the required-field validation is what stops the order.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Recipient name'),
      '',
    );
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(checkoutRepository.placeCalls, 0);

    // Fill every field but never drop the pin: it is required.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Recipient name'),
      'Demo Customer',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '01012345678',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Nasr City',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street address'),
      'Abbas El Akkad',
    );
    await tester.tap(find.text('Place order'));
    // Not pumpAndSettle: that would wait the snackbar out.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Drop the pin on your delivery location first.'),
      findsOneWidget,
    );
    expect(checkoutRepository.placeCalls, 0);
  });

  testWidgets('placing an order shows the success screen', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);
    await fillForm(tester);

    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(checkoutRepository.saveCalls, 1);
    expect(checkoutRepository.lastSavedAddress?.city, 'Nasr City');
    expect(checkoutRepository.lastSavedAddress?.latitude, 30.0511);
    expect(checkoutRepository.placeCalls, 1);
    expect(find.text('Order placed'), findsOneWidget);
    expect(find.text('Order number: 9F2C1A4B'), findsOneWidget);
    expect(find.textContaining('55,050 EGP'), findsOneWidget);
    // S13: live tracking is the main next step.
    expect(find.text('Track order'), findsOneWidget);
    expect(find.text('Continue shopping'), findsOneWidget);
  });

  testWidgets('a placement failure is explained over the form', (tester) async {
    await setUpSignedIn(placeFailure: const InsufficientStockFailure());
    await pumpPage(tester);
    await fillForm(tester);

    await tester.tap(find.text('Place order'));
    // Not pumpAndSettle: that would wait the snackbar out.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('no longer have enough stock'), findsOneWidget);
    expect(find.text('Place order'), findsOneWidget);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    for (final scale in [1.3, 1.5]) {
      testWidgets('no overflow at text scale $scale (${locale.languageCode}) '
          'inside the shell scaffold', (tester) async {
        await setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress);
        await pumpPage(
          tester,
          locale: locale,
          textScale: scale,
          nestedShell: true,
        );

        // Scroll the whole form so every section lays out at
        // this scale; any overflow throws and fails the test.
        await scrollTo(
          tester,
          find.text(
            locale.languageCode == 'ar' ? 'ملخص الطلب' : 'Order summary',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('online payment', () {
    const paidCard = OrderPayment(
      status: OrderPaymentStatus.paid,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );
    const pendingCard = OrderPayment(
      status: OrderPaymentStatus.pending,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );
    const failedCard = OrderPayment(
      status: OrderPaymentStatus.failed,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );

    testWidgets('picking card or wallet moves the total wording', (
      tester,
    ) async {
      await setUpSignedIn();
      await pumpPage(tester);

      await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
      expect(find.text('Mobile wallet'), findsOneWidget);
      expect(find.text('Total to pay on delivery'), findsOneWidget);

      await tester.tap(find.text('Card (Visa / Mastercard)'));
      await tester.pumpAndSettle();
      expect(checkoutCubit.state.paymentMethod, CheckoutPaymentMethod.card);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Total to pay on delivery'), findsNothing);

      await scrollTo(tester, find.text('Mobile wallet'));
      await tester.tap(find.text('Mobile wallet'));
      await tester.pumpAndSettle();
      expect(checkoutCubit.state.paymentMethod, CheckoutPaymentMethod.wallet);
    });

    testWidgets('Arabic payment methods', (tester) async {
      await setUpSignedIn();
      await pumpPage(tester, locale: const Locale('ar'));

      await scrollTo(tester, find.text('كارت (فيزا / ماستركارد)'));
      expect(find.text('محفظة موبايل'), findsOneWidget);
      await tester.tap(find.text('محفظة موبايل'));
      await tester.pumpAndSettle();
      expect(checkoutCubit.state.paymentMethod, CheckoutPaymentMethod.wallet);
      expect(find.text('الإجمالي'), findsOneWidget);
    });

    testWidgets('paying by card ends on the paid success screen', (
      tester,
    ) async {
      await setUpSignedIn(paymentStates: [pendingCard, paidCard]);
      await pumpPage(tester);
      await fillForm(tester);
      await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
      await tester.tap(find.text('Card (Visa / Mastercard)'));
      await tester.pumpAndSettle();
      cartRepository.lines = const [];

      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(checkoutRepository.lastPlacedMethod, CheckoutPaymentMethod.card);
      expect(paymentGateway.payCalls, 1);
      expect(find.text('Order placed'), findsOneWidget);
      expect(find.textContaining('is confirmed'), findsOneWidget);
      expect(find.textContaining('55,050 EGP'), findsOneWidget);
    });

    testWidgets('a failed payment offers trying again', (tester) async {
      await setUpSignedIn(
        paymentStates: [failedCard, paidCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      await pumpPage(tester);
      await fillForm(tester);
      await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
      await tester.tap(find.text('Card (Visa / Mastercard)'));
      await tester.pumpAndSettle();
      cartRepository.lines = const [];

      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(find.text('Payment did not go through'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Order placed'), findsNothing);

      paymentGateway.outcome = PaymentGatewayOutcome.success;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Order placed'), findsOneWidget);
      expect(checkoutRepository.placeCalls, 1);
      expect(paymentGateway.payCalls, 2);
    });

    testWidgets('leaving a failed payment restores the cart and '
        'navigates', (tester) async {
      await setUpSignedIn(
        paymentStates: [failedCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      await pumpRoutedPage(tester);
      await reachFailedPayment(tester);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('items go back to your cart'), findsOneWidget);
      // The server-side restore puts the line back.
      cartRepository.lines = [FakeCartRepository.sampleLine];

      await tester.tap(find.text('Continue shopping'));
      await tester.pumpAndSettle();

      expect(checkoutRepository.abandonCalls, 1);
      expect(find.text('Catalog page'), findsOneWidget);
      expect(cartCubit.state.lines, isNotEmpty);
    });

    testWidgets('back from the success screen goes home', (tester) async {
      await setUpSignedIn();
      await pumpRoutedPage(tester);
      await fillForm(tester);
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();
      expect(find.text('Order placed'), findsOneWidget);

      // System back: the order is placed and the cart is
      // empty, so back goes home, not back into checkout.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Home page'), findsOneWidget);
    });

    testWidgets('back from a failed payment restores the cart', (tester) async {
      await setUpSignedIn(
        paymentStates: [failedCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      await pumpRoutedPage(tester);
      await reachFailedPayment(tester);

      // System back: PopScope must intercept it and run the
      // same leave rule as the buttons.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(checkoutRepository.abandonCalls, 1);
      expect(find.text('Cart page'), findsOneWidget);
    });

    testWidgets('a restore failure stays with an error', (tester) async {
      await setUpSignedIn(
        paymentStates: [failedCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
        abandonFailure: const ServerFailure(),
      );
      await pumpRoutedPage(tester);
      await reachFailedPayment(tester);

      await tester.tap(find.text('Continue shopping'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(checkoutRepository.abandonCalls, 1);
      expect(find.text('Payment did not go through'), findsOneWidget);
      expect(find.text('Catalog page'), findsNothing);
    });

    testWidgets('leaving while still confirming warns first', (tester) async {
      await setUpSignedIn(paymentStates: [pendingCard]);
      await pumpRoutedPage(tester);
      await fillForm(tester);
      await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
      await tester.tap(find.text('Card (Visa / Mastercard)'));
      await tester.pumpAndSettle();
      cartRepository.lines = const [];
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();
      expect(find.text('Still confirming your payment'), findsOneWidget);

      await tester.tap(find.text('Continue shopping'));
      await tester.pumpAndSettle();

      expect(find.text('Payment still confirming'), findsOneWidget);
      expect(find.textContaining('will not cancel the order'), findsOneWidget);
      expect(checkoutRepository.abandonCalls, 0);

      await tester.tap(find.text('Stay and check'));
      await tester.pumpAndSettle();
      expect(find.text('Still confirming your payment'), findsOneWidget);

      await tester.tap(find.text('Continue shopping'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave anyway'));
      await tester.pumpAndSettle();

      expect(find.text('Catalog page'), findsOneWidget);
      expect(checkoutRepository.abandonCalls, 0);
    });

    testWidgets('Arabic unavailable payment offers trying again', (
      tester,
    ) async {
      await setUpSignedIn(
        paymentStates: [pendingCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      checkoutRepository.paymentFailure = const PaymentUnavailableFailure();
      await pumpRoutedPage(tester, locale: const Locale('ar'));
      // Arabic form: reuse the saved-address prefill path by
      // driving the cubit directly to the result screen.
      await checkoutCubit.load();
      checkoutCubit.selectPaymentMethod(CheckoutPaymentMethod.card);
      cartRepository.lines = const [];
      await checkoutCubit.placeOrder(FakeCheckoutRepository.sampleAddress);
      await tester.pumpAndSettle();

      expect(find.text('الدفع الإلكتروني مش متاح'), findsOneWidget);
      expect(find.text('حاول مرة تانية'), findsOneWidget);
      expect(find.textContaining('هترجع للسلة'), findsOneWidget);
    });

    testWidgets('unconfirmed payment checks again before retrying', (
      tester,
    ) async {
      await setUpSignedIn(
        paymentStates: [pendingCard, pendingCard, pendingCard, paidCard],
      );
      await pumpPage(tester);
      await fillForm(tester);
      await scrollTo(tester, find.text('Card (Visa / Mastercard)'));
      await tester.tap(find.text('Card (Visa / Mastercard)'));
      await tester.pumpAndSettle();
      cartRepository.lines = const [];

      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(find.text('Still confirming your payment'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);

      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();

      expect(find.text('Order placed'), findsOneWidget);
      expect(paymentGateway.payCalls, 1);
    });
  });
}
