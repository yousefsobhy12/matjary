import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_banner.dart';

/// The home banner carousel: featured offers sliding like the big
/// store apps. It auto-advances every few seconds, pauses while
/// the user is interacting with it, loops back to the start, and
/// shows animated dots for position. Auto-play is off when the
/// system asks for reduced motion.
class HomeHeroCarousel extends StatefulWidget {
  const new({required this.products, super.key, this.onProductTap});

  final List<ProductSummary> products;

  /// Opens the tapped offer's product details.
  final void Function(ProductSummary product)? onProductTap;

  @override
  State<HomeHeroCarousel> createState() => _HomeHeroCarouselState();
}

class _HomeHeroCarouselState extends State<HomeHeroCarousel> {
  // Start far into an endless page range so swiping or auto-play
  // past the last offer lands on the first one again, seamlessly,
  // in both directions.
  static const _initialPage = 10000;

  late final _pageController = PageController(
    viewportFraction: 0.93,
    initialPage: _initialPage,
  );
  Timer? _autoPlayTimer;
  int _currentPage = _initialPage;

  /// Fractional page for the slide scale/fade while swiping.
  final ValueNotifier<double> _page = ValueNotifier(_initialPage.toDouble());

  void _onPageScroll() {
    if (_pageController.hasClients) {
      _page.value = _pageController.page ?? _initialPage.toDouble();
    }
  }

  bool get _canAutoPlay =>
      widget.products.length > 1 && !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_onPageScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartAutoPlay();
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController
      ..removeListener(_onPageScroll)
      ..dispose();
    _page.dispose();
    super.dispose();
  }

  void _restartAutoPlay() {
    _autoPlayTimer?.cancel();
    if (!_canAutoPlay) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final products = widget.products.take(5).toList();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Column(
      children: [
        SizedBox(
          height: homeHeroBannerHeight(
            MediaQuery.textScalerOf(context).scale(1),
            isArabic: isArabic,
          ),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              // Pause while the user swipes; resume afterwards so
              // the banner never fights their finger.
              if (notification is ScrollStartNotification &&
                  notification.dragDetails != null) {
                _autoPlayTimer?.cancel();
              } else if (notification is ScrollEndNotification) {
                _restartAutoPlay();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (page) => setState(() => _currentPage = page),
              itemBuilder: (context, index) {
                final reduceMotion = MediaQuery.disableAnimationsOf(context);
                return ValueListenableBuilder<double>(
                  valueListenable: _page,
                  builder: (context, page, child) {
                    if (reduceMotion) return child!;
                    final distance = (page - index).abs().clamp(0.0, 1.0);
                    return Transform.scale(
                      scale: 1 - distance * 0.04,
                      child: Opacity(opacity: 1 - distance * 0.3, child: child),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.s12,
                    ),
                    child: Semantics(
                      button: widget.onProductTap != null,
                      label: context.l10n.productCardSemantics(
                        products[index % products.length].nameFor(
                          isArabic: isArabic,
                        ),
                        formatEgpPrice(
                          products[index % products.length].price,
                          context.l10n,
                        ),
                      ),
                      onTap: widget.onProductTap == null
                          ? null
                          : () => widget.onProductTap!(
                              products[index % products.length],
                            ),
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          onTap: widget.onProductTap == null
                              ? null
                              : () => widget.onProductTap!(
                                  products[index % products.length],
                                ),
                          child: HomeHeroBanner(
                            product: products[index % products.length],
                            colorIndex: index % products.length,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (products.length > 1) ...[
          const SizedBox(height: AppSpacing.s12),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < products.length; i++)
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    margin: const EdgeInsetsDirectional.symmetric(
                      horizontal: 3,
                    ),
                    width: i == _currentPage % products.length ? 26 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      // Solid primary for the active dot: the
                      // gradient looked busy next to the banner.
                      color: i == _currentPage % products.length
                          ? colors.primary
                          : colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
