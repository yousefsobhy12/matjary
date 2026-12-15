import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/profile/presentation/pages/profile_page.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_preferences_repository.dart';

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakePreferencesRepository preferencesRepository;
  late PreferencesCubit preferencesCubit;

  Future<void> setUpSignedIn() async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.testUser.email,
      password: 'demo-password',
    );
    preferencesRepository = FakePreferencesRepository();
    preferencesCubit = PreferencesCubit(
      preferencesRepository,
      deviceLocale: const Locale('en'),
    );
    await preferencesCubit.load();
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authCubit),
          BlocProvider.value(value: preferencesCubit),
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
              return MediaQuery(
                data: data.copyWith(textScaler: TextScaler.linear(textScale)),
                // The real composition: the profile tab's
                // Scaffold nested in the shell Scaffold with
                // the floating nav bar (the S10 lesson).
                child: Scaffold(
                  extendBody: true,
                  bottomNavigationBar: AppNavBar(
                    currentTab: AppNavTab.profile,
                    onTabSelected: (_) {},
                    cartCount: 1,
                  ),
                  body: const ProfilePage(),
                ),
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

  testWidgets('account details show a read-only email', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    expect(find.text('Edit profile'), findsOneWidget);
    await scrollTo(tester, find.text('Your email cannot be changed here.'));
    final emailField = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Email'),
    );
    expect(emailField.enabled, isFalse);
    expect(find.text('customer@example.com'), findsWidgets);
  });

  testWidgets('an invalid phone is rejected before saving', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone (optional)'),
      '12345',
    );
    await scrollTo(tester, find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid Egyptian mobile number, e.g. 01012345678.'), findsOneWidget);
  });

  testWidgets('saving name and phone persists to the profile', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Yousef Sobhy',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone (optional)'),
      '01098765432',
    );
    await scrollTo(tester, find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Profile saved.'), findsOneWidget);
    expect(authCubit.state.profile?.fullName, 'Yousef Sobhy');
    expect(authCubit.state.profile?.phone, '01098765432');
  });

  testWidgets('address book and orders entries are present', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await scrollTo(tester, find.text('My addresses'));
    expect(find.text('My addresses'), findsOneWidget);
    expect(find.text('Your saved delivery addresses'), findsOneWidget);
    await scrollTo(tester, find.text('My orders'));
    expect(find.text('My orders'), findsOneWidget);
  });

  testWidgets('language and theme settings save to the device', (tester) async {
    await setUpSignedIn();
    await pumpPage(tester);

    await scrollTo(tester, find.text('Settings'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(preferencesRepository.stored.themeMode, AppThemeMode.dark);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(preferencesRepository.stored.language, AppLanguage.arabic);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    for (final scale in [1.3, 1.5]) {
      testWidgets('no overflow at text scale $scale (${locale.languageCode}) '
          'inside the shell scaffold', (tester) async {
        await setUpSignedIn();
        await pumpPage(tester, locale: locale, textScale: scale);

        await scrollTo(
          tester,
          find.text(locale.languageCode == 'ar' ? 'الإعدادات' : 'Settings'),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
