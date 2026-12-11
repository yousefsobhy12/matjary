import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_theme.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_banner.dart';

void main() {
  // The exact shape that overflowed on Yousef's phone: a long
  // two-line name and a large price pair in a narrow slide.
  const product = ProductSummary(
    id: 'prod-sofa',
    categoryId: 'cat-home',
    slug: 'annibale-colombo-sofa',
    nameAr: 'كنبة أنيبالي كولومبو الفاخرة بثلاثة مقاعد قماش',
    nameEn: 'Annibale Colombo Sofa With Three Seats',
    price: 75000,
    compareAtPrice: 89000,
    stock: 3,
    rating: 4.8,
    ratingCount: 41,
    isFeatured: true,
  );

  Future<void> pumpBanner(
    WidgetTester tester, {
    required Locale locale,
    required double textScale,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.dark(locale),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 340,
                height: homeHeroBannerHeight(
                  textScale,
                  isArabic: locale.languageCode == 'ar',
                ),
                child: const HomeHeroBanner(product: product),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    for (final textScale in [1.0, 1.3, 1.5]) {
      testWidgets('banner does not overflow in ${locale.languageCode} '
          'at text scale $textScale', (tester) async {
        await pumpBanner(tester, locale: locale, textScale: textScale);

        expect(tester.takeException(), isNull);
        expect(find.byType(HomeHeroBanner), findsOneWidget);
      });
    }
  }
}
