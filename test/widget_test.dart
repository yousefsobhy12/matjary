import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_cart_repository.dart';
import 'helpers/fake_catalog_repository.dart';
import 'helpers/fake_preferences_repository.dart';

void main() {
  late FakePreferencesRepository repository;

  setUp(() async {
    await getIt.reset();
    repository = FakePreferencesRepository(
      const AppPreferences(
        language: AppLanguage.english,
        themeMode: AppThemeMode.light,
      ),
    );
    await configureDependencies(
      preferencesRepository: repository,
      authRepository: FakeAuthRepository(),
      catalogRepository: FakeCatalogRepository.withContent(),
      cartRepository: FakeCartRepository(),
    );
    await getIt<PreferencesCubit>().load();
  });

  tearDown(getIt.reset);

  testWidgets('shell shows the home store and navigates between tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Featured products'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Featured products'), findsOneWidget);
    for (final label in ['Home', 'Catalog', 'Wishlist', 'Cart', 'Profile']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('Catalog'));
    await tester.pumpAndSettle();
    // The real catalog: search field, category chips and the grid.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('3 products'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    // The cart needs an account: a guest lands on sign-in instead.
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    expect(find.textContaining('demo account'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'customer@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret1',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Test Customer'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Settings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
  });

  testWidgets('guest back from sign-in returns home, search opens catalog', (
    tester,
  ) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    // The search bar opens the catalog with its field focused;
    // focus lands shortly after the tab is on screen so the
    // keyboard actually opens on a device.
    await tester.tap(find.text('Search products'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('3 products'), findsOneWidget);
    final searchField = tester.widget<TextField>(find.byType(TextField));
    expect(searchField.focusNode?.hasFocus, isTrue);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    // A guest opening the wishlist lands on sign-in; back must
    // return into the app instead of exiting it.
    await tester.tap(find.text('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Search products'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('language setting in profile flips the whole app to Arabic RTL', (
    tester,
  ) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    Directionality directionality() =>
        tester.widget(find.byType(Directionality).first);
    expect(directionality().textDirection, TextDirection.ltr);

    // The home header is greeting-only now; the language
    // control lives in Profile settings.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('العربية'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The orders card pushed settings down; make sure the
    // chip is fully clear of the floating nav before tapping.
    await tester.ensureVisible(find.text('العربية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(directionality().textDirection, TextDirection.rtl);
    expect(repository.stored.language, AppLanguage.arabic);

    // The greeting lives on the home tab, not in Profile.
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('أهلاً بيك'), findsOneWidget);

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(directionality().textDirection, TextDirection.ltr);
    expect(repository.stored.language, AppLanguage.english);
  });

  testWidgets('theme setting in profile switches and persists', (tester) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    // The home header is greeting-only now; the theme control
    // lives in Profile settings.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
    expect(repository.stored.themeMode, AppThemeMode.dark);

    await tester.ensureVisible(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.light);
    expect(repository.stored.themeMode, AppThemeMode.light);
  });

  testWidgets('profile settings switch language and theme', (tester) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    // Guests see the sign-in prompt above the settings.
    expect(find.text('You are browsing as a guest'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(repository.stored.themeMode, AppThemeMode.dark);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(repository.stored.language, AppLanguage.arabic);
    expect(find.text('الإعدادات'), findsOneWidget);
  });
}
