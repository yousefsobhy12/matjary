import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';

void main() {
  testWidgets(
    'clearance counts the bar once inside the extendBody shell',
    (tester) async {
      // A phone-like view with a system bottom inset.
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);

      double? clearance;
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
            // The shell's shape: pages scroll behind the bar,
            // and the Scaffold folds the bar's height into the
            // body's MediaQuery padding.
            extendBody: true,
            body: Builder(
              builder: (context) {
                clearance = AppNavBar.clearance(context);
                return const SizedBox.expand();
              },
            ),
            bottomNavigationBar: AppNavBar(
              currentTab: AppNavTab.cart,
              onTabSelected: (_) {},
            ),
          ),
        ),
      );

      // Bar height + outer padding and gap + system inset,
      // with the bar itself counted exactly once.
      expect(clearance, AppNavBar.heightFor(1) + 36 + 24);
    },
  );
}
