import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/pages/addresses_page.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_checkout_repository.dart';
import '../../helpers/fake_current_location_service.dart';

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
      child: FilledButton(
        onPressed: () =>
            onPinMoved(const MapPin(latitude: 30.0511, longitude: 31.3656)),
        child: const Text('Drop pin'),
      ),
    ),
  );
}

void main() {
  const home = DeliveryAddress(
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
  );
  const work = DeliveryAddress(
    id: 'addr-work',
    label: 'Work',
    recipientName: 'Demo Customer',
    phone: '01012345678',
    governorateCode: 'giza',
    city: 'Dokki',
    street: 'Tahrir',
    latitude: 30.0383,
    longitude: 31.2118,
  );

  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeCheckoutRepository checkoutRepository;
  late AddressesCubit addressesCubit;

  Future<void> setUpSignedIn({
    List<DeliveryAddress> addresses = const [home, work],
    Failure? failure,
  }) async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.demoUser.email,
      password: 'demo-password',
    );
    checkoutRepository = FakeCheckoutRepository(
      addresses: List.of(addresses),
      failure: failure,
    );
    addressesCubit = AddressesCubit(checkoutRepository);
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
          BlocProvider.value(value: addressesCubit),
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
              final page = AddressesPage(
                mapPickerBuilder: fakeMap,
                locationService: FakeCurrentLocationService(),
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
                          currentTab: AppNavTab.profile,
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

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists saved addresses with the default badge', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    expect(find.text('My addresses'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.textContaining('Nasr City'), findsOneWidget);
    expect(find.text('Add address'), findsOneWidget);
  });

  testWidgets('empty state offers adding the first address', (tester) async {
    await setUpSignedIn(addresses: const []);
    await pumpPage(tester);

    expect(find.text('No saved addresses yet'), findsOneWidget);
    expect(find.text('Add address'), findsOneWidget);
  });

  testWidgets('load error shows retry and recovers', (tester) async {
    await setUpSignedIn(failure: const NetworkFailure());
    await pumpPage(tester);

    expect(find.text('We could not load your addresses'), findsOneWidget);
    checkoutRepository.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('adding an address saves it as a new row', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    expect(find.text('Add address'), findsWidgets);
    // Name and phone pre-fill from the profile.
    expect(find.text('Demo Customer'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address label (optional)'),
      'Parents',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Smouha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street address'),
      'Victor Emmanuel',
    );
    await scrollTo(tester, find.text('Drop pin'));
    await tester.tap(find.text('Drop pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Parents'), findsOneWidget);
    expect(checkoutRepository.addresses, hasLength(3));
    // The existing default is untouched.
    expect(
      checkoutRepository.addresses.where((a) => a.isDefault).single.id,
      'addr-home',
    );
    expect(find.text('Address saved.'), findsOneWidget);
  });

  testWidgets('set default moves the badge', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Set as default'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Default address updated.'), findsOneWidget);
    expect(
      checkoutRepository.addresses.where((a) => a.isDefault).single.id,
      'addr-work',
    );
  });

  testWidgets('deleting asks first, then promotes another default', (
    tester,
  ) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete this address?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Home'), findsNothing);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Address deleted.'), findsOneWidget);
  });

  testWidgets('leaving the editor with changes asks first', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester, nestedShell: true);

    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit address'), findsOneWidget);

    // Clean back is immediate.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.text('My addresses'), findsWidgets);

    // Change a field: app-bar back asks, "Keep editing"
    // stays, Android back asks again and leaving discards.
    await tester.tap(find.byTooltip('Edit').first);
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
    expect(find.text('Changed City'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Leave without saving'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nasr City'), findsOneWidget);
    expect(find.textContaining('Changed City'), findsNothing);
    expect(
      checkoutRepository.addresses
          .where((a) => a.id == 'addr-home')
          .single
          .city,
      'Nasr City',
    );
  });

  testWidgets('leaving a half-filled new address asks first', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'City / area'),
      'Smouha',
    );
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Leave without saving'));
    await tester.pumpAndSettle();
    expect(find.text('My addresses'), findsWidgets);
    expect(checkoutRepository.addresses, hasLength(2));
  });

  testWidgets('Arabic list with RTL actions', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester, locale: const Locale('ar'));

    expect(find.text('عناويني'), findsWidgets);
    expect(find.text('الافتراضي'), findsOneWidget);
    expect(find.text('إضافة عنوان'), findsOneWidget);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    for (final scale in [1.3, 1.5]) {
      testWidgets('no overflow at text scale $scale (${locale.languageCode}) '
          'inside the shell scaffold', (tester) async {
        await setUpSignedIn();
        await pumpPage(
          tester,
          locale: locale,
          textScale: scale,
          nestedShell: true,
        );

        await scrollTo(
          tester,
          find.text(
            locale.languageCode == 'ar' ? 'إضافة عنوان' : 'Add address',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
