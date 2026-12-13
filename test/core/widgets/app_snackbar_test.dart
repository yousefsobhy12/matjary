import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';

void main() {
  Future<void> pumpHost(
    WidgetTester tester, {
    required void Function(BuildContext context) onShow,
    Locale locale = const Locale('en'),
    double textScale = 1,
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
        home: Builder(
          builder: (context) {
            final data = MediaQuery.of(context);
            return MediaQuery(
              data: data.copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: Scaffold(
                body: Center(
                  child: Builder(
                    builder: (context) => FilledButton(
                      onPressed: () => onShow(context),
                      child: const Text('Show'),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    // Let the entrance animation finish; the countdown is
    // already running, so never settle while it is on screen.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('shows message, progress bar and close, then leaves alone', (
    tester,
  ) async {
    await pumpHost(
      tester,
      onShow: (context) => showAppSnackBar(
        context,
        message: 'Added to cart',
        kind: AppSnackBarKind.success,
      ),
    );

    expect(find.text('Added to cart'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    // A slim card, not a slab: icon top to progress bar bottom
    // stays tight even though the buttons set the row height.
    final iconTop = tester
        .getTopLeft(find.byIcon(Icons.check_circle_outline))
        .dy;
    final barBottom = tester
        .getBottomLeft(find.byType(LinearProgressIndicator))
        .dy;
    expect(barBottom - iconTop, lessThanOrEqualTo(44));

    // Still there just before the 3 seconds are up...
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Added to cart'), findsOneWidget);

    // ...and gone on its own once they pass, exit included.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('the close button dismisses it at once', (tester) async {
    await pumpHost(
      tester,
      onShow: (context) => showAppSnackBar(
        context,
        message: 'Added to cart',
        kind: AppSnackBarKind.success,
      ),
    );

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('the action runs and dismisses it', (tester) async {
    var acted = false;
    await pumpHost(
      tester,
      onShow: (context) => showAppSnackBar(
        context,
        message: 'Added to cart',
        kind: AppSnackBarKind.success,
        actionLabel: 'View cart',
        onAction: () => acted = true,
      ),
    );

    await tester.tap(find.text('View cart'));
    await tester.pumpAndSettle();
    expect(acted, isTrue);
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('holding it pauses the countdown', (tester) async {
    await pumpHost(
      tester,
      onShow: (context) => showAppSnackBar(
        context,
        message: 'Added to cart',
        kind: AppSnackBarKind.success,
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Added to cart')),
    );
    // Well past the 3 seconds: held, so still on screen.
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Added to cart'), findsOneWidget);

    await gesture.up();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('a new snackbar replaces the old one instead of queueing', (
    tester,
  ) async {
    await pumpHost(
      tester,
      onShow: (context) {
        showAppSnackBar(context, message: 'First');
        showAppSnackBar(context, message: 'Second');
      },
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);

    // The first one's countdown finishing must not hide the
    // second one early: it gets its own full span.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Second'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'does not overflow in ${locale.languageCode} at text scale 1.5',
      (tester) async {
        await pumpHost(
          tester,
          locale: locale,
          textScale: 1.5,
          onShow: (context) => showAppSnackBar(
            context,
            message: locale.languageCode == 'ar'
                ? 'اتضاف للسلة بنجاح، تقدر تكمل تسوق أو تعرض السلة'
                : 'Added to cart successfully, keep shopping or view it',
            kind: AppSnackBarKind.success,
            actionLabel: locale.languageCode == 'ar'
                ? 'عرض السلة'
                : 'View cart',
            onAction: () {},
          ),
        );

        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets(
    'sits the same small gap above the nav bar inside the shell',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light(const Locale('en')),
          home: Scaffold(
            // The app's real shape: the shell Scaffold carries
            // the nav bar and lifts snackbars above it, while
            // each tab page has its own inner Scaffold. The
            // margin must be only the gap, or the card is
            // lifted twice with a slab of empty space under it.
            extendBody: true,
            body: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => showAppSnackBar(
                      context,
                      message: 'Added to cart',
                      kind: AppSnackBarKind.success,
                    ),
                    child: const Text('Show'),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: AppNavBar(
              currentTab: AppNavTab.cart,
              onTabSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The progress bar sits on the card's bottom edge; the
      // SnackBar widget's own box includes its margin.
      final snackBarBottom = tester
          .getBottomLeft(find.byType(LinearProgressIndicator))
          .dy;
      final navBarTop = tester.getTopLeft(find.byType(AppNavBar)).dy;
      // A 16 gap to the bar widget — 24 to the pill itself,
      // under its top padding — the same distance the product
      // page shows above its buy bar, not a slab of empty
      // space.
      expect(navBarTop - snackBarBottom, closeTo(16, 2));

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );
}
