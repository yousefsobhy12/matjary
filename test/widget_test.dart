import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

import 'helpers/fake_auth_repository.dart';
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
    );
    await getIt<PreferencesCubit>().load();
  });

  tearDown(getIt.reset);

  testWidgets('shell shows the showcase and navigates between tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    expect(find.text('Matjary'), findsOneWidget);
    expect(find.text('Design showcase'), findsOneWidget);
    for (final label in ['Home', 'Catalog', 'Wishlist', 'Cart', 'Profile']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('Catalog'));
    await tester.pumpAndSettle();
    expect(find.textContaining('S6 and S7'), findsOneWidget);

    // The cart needs an account: a guest lands on sign-in instead.
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // The demo account signs in with one tap and returns to the cart.
    await tester.tap(find.text('Try the demo account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('S10'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Customer'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Settings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
  });

  testWidgets('language toggle flips the whole app to Arabic RTL', (
    tester,
  ) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    Directionality directionality() =>
        tester.widget(find.byType(Directionality).first);
    expect(directionality().textDirection, TextDirection.ltr);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(directionality().textDirection, TextDirection.rtl);
    expect(find.text('متجري'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(repository.stored.language, AppLanguage.arabic);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(directionality().textDirection, TextDirection.ltr);
    expect(repository.stored.language, AppLanguage.english);
  });

  testWidgets('theme toggle switches and persists', (tester) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
    expect(repository.stored.themeMode, AppThemeMode.dark);

    await tester.tap(find.byIcon(Icons.light_mode));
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

  testWidgets('glass sheet opens and closes', (tester) async {
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Open glass sheet'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Open glass sheet'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSurface), findsWidgets);
    await tester.tap(find.text('Open glass sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Glass sheet'), findsOneWidget);

    await tester.ensureVisible(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Glass sheet'), findsNothing);
  });
}
