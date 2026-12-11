import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_banner.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_preferences_repository.dart';

void main() {
  Future<void> setUpApp(
    WidgetTester tester, {
    required FakeCatalogRepository catalog,
    AppLanguage language = AppLanguage.english,
  }) async {
    await getIt.reset();
    await configureDependencies(
      preferencesRepository: FakePreferencesRepository(
        AppPreferences(language: language, themeMode: AppThemeMode.light),
      ),
      authRepository: FakeAuthRepository(),
      catalogRepository: catalog,
    );
    await getIt<PreferencesCubit>().load();
    await tester.pumpWidget(const MatjaryApp());
  }

  tearDown(getIt.reset);

  testWidgets('home shows hero, categories, featured and new arrivals', (
    tester,
  ) async {
    await setUpApp(tester, catalog: FakeCatalogRepository.withContent());
    await tester.pumpAndSettle();

    expect(find.text('Welcome to'), findsOneWidget);
    expect(find.text('Matjary'), findsOneWidget);
    expect(
      find.text('Everything you love, in one place'),
      findsOneWidget,
    );
    expect(find.text('Featured offer'), findsWidgets);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Electronics'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Featured products'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Featured products'), findsOneWidget);
    // Bring the featured rail itself into view under the header.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    // The hero product also appears as the first featured card
    // (the banner itself may have scrolled out of the tree).
    expect(find.text('iPhone 13 Pro'), findsWidgets);
    expect(find.text('55,000 EGP'), findsWidgets);
    expect(find.text('60,000 EGP'), findsWidgets);
    expect(find.text('-8%'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('New arrivals'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Classic Sunglasses'), findsOneWidget);
    expect(find.text('1,000 EGP'), findsOneWidget);
  });

  testWidgets('home is Arabic and RTL with Arabic names and prices', (
    tester,
  ) async {
    await setUpApp(
      tester,
      catalog: FakeCatalogRepository.withContent(),
      language: AppLanguage.arabic,
    );
    await tester.pumpAndSettle();

    expect(find.text('أهلاً بيك في'), findsOneWidget);
    expect(find.text('متجري'), findsOneWidget);
    expect(find.text('كل اللي تحبه، في مكان واحد'), findsOneWidget);
    expect(find.text('التصنيفات'), findsOneWidget);
    expect(find.text('إلكترونيات'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('منتجات مميزة'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('منتجات مميزة'), findsOneWidget);
    expect(find.text('55,000 ج.م.'), findsNWidgets(2));
  });

  testWidgets('offer carousel auto-advances to the next product', (
    tester,
  ) async {
    await setUpApp(tester, catalog: FakeCatalogRepository.withContent());
    await tester.pumpAndSettle();

    // The visible slide is the banner whose left edge is on screen.
    String visibleSlideId() {
      final banners = find.byType(HomeHeroBanner);
      var bestId = '';
      var bestLeft = double.infinity;
      for (var i = 0; i < banners.evaluate().length; i++) {
        final rect = tester.getRect(banners.at(i));
        if (rect.left > -50 && rect.left < bestLeft) {
          bestLeft = rect.left;
          bestId = tester.widget<HomeHeroBanner>(banners.at(i)).product.id;
        }
      }
      return bestId;
    }

    expect(visibleSlideId(), 'prod-1');

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(visibleSlideId(), 'prod-3');
  });

  testWidgets('home shows a loading skeleton while the catalog loads', (
    tester,
  ) async {
    final gate = Completer<void>();
    final catalog = FakeCatalogRepository.withContent()..gate = gate.future;
    await setUpApp(tester, catalog: catalog);
    await tester.pump();

    expect(find.bySemanticsLabel('Loading the store'), findsOneWidget);
    expect(find.text('Featured products'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Featured products'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Featured products'), findsOneWidget);
  });

  testWidgets('loading skeleton does not overflow on a narrow screen '
      'at text scale 1.5', (tester) async {
    // Yousef's phone at the largest display size: ~348pt logical
    // width, where the skeleton's four fixed 76pt category
    // circles plus gaps and page padding (380pt) overflowed
    // RIGHT BY 32 PIXELS while the data was loading.
    tester.view.physicalSize = const Size(348, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(
      () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
    );

    final gate = Completer<void>();
    final catalog = FakeCatalogRepository.withContent()..gate = gate.future;
    await setUpApp(tester, catalog: catalog);
    await tester.pump();

    expect(find.bySemanticsLabel('Loading the store'), findsOneWidget);
    expect(tester.takeException(), isNull);

    gate.complete();
    await tester.pumpAndSettle();
    // The categories section is below the fold in a lazy sliver,
    // so scroll it into view before asserting.
    await tester.scrollUntilVisible(
      find.text('Categories'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Categories'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home error explains itself and retry recovers', (tester) async {
    final catalog = FakeCatalogRepository.withContent()
      ..failure = const NetworkFailure();
    await setUpApp(tester, catalog: catalog);
    await tester.pumpAndSettle();

    expect(find.text('We could not load the store'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );

    catalog.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Featured products'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Featured products'), findsOneWidget);
  });

  testWidgets('home without configuration shows the setup message', (
    tester,
  ) async {
    await setUpApp(tester, catalog: FakeCatalogRepository(configured: false));
    await tester.pumpAndSettle();

    expect(find.text('We could not load the store'), findsOneWidget);
    expect(find.textContaining('not connected to the store'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('an empty catalog shows the empty state with retry', (
    tester,
  ) async {
    await setUpApp(tester, catalog: FakeCatalogRepository());
    await tester.pumpAndSettle();

    expect(find.text('The store is getting ready'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
