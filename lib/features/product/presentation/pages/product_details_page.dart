import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/cubit/product_state.dart';

/// The product details screen: image gallery, name, rating, price
/// with its discount, variant picker, stock, description and
/// similar products — all real catalog data, open to guests.
///
/// It lives outside the shell (no bottom nav), like the auth
/// screens. There is deliberately no add-to-cart or wishlist
/// button yet: those land in S10/S9, and a button that does
/// nothing would be a dead end. The buy bar arrives with the cart.
class ProductDetailsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(l10n.productDetailsTitle),
      ),
      body: BlocBuilder<ProductCubit, ProductState>(
        builder: (context, state) {
          return switch (state.status) {
            ProductStatus.loading => const _ProductLoading(),
            ProductStatus.error => _ProductError(state: state),
            ProductStatus.loaded => _ProductContent(state: state),
          };
        },
      ),
    );
  }
}

class _ProductContent extends StatelessWidget {
  const new({required this.state});

  final ProductState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final details = state.details!;
    final variant = state.selectedVariant;
    final categoryName = details.categoryNameFor(isArabic: isArabic);
    final bottomPadding = AppSpacing.s32 + MediaQuery.paddingOf(context).bottom;

    return ListView(
      padding: EdgeInsetsDirectional.only(bottom: bottomPadding),
      children: [
        EntranceAnimation(
          child: _Gallery(details: details, variant: variant),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s20,
            AppSpacing.screen,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (categoryName != null && categoryName.isNotEmpty) ...[
                Text(
                  categoryName,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
              ],
              Text(
                details.nameFor(isArabic: isArabic),
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Row(
                children: [
                  Icon(Icons.star, size: 18, color: colors.accentText),
                  const SizedBox(width: AppSpacing.s4),
                  Text(
                    formatRating(details.rating),
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Flexible(
                    child: Text(
                      l10n.productRatingCount(details.ratingCount),
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              _PriceRow(details: details, variant: variant),
              const SizedBox(height: AppSpacing.s8),
              _StockLine(details: details, variant: variant),
              if (details.hasVariants) ...[
                const SizedBox(height: AppSpacing.s24),
                Text(
                  l10n.productOptions,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final option in details.variants)
                      _VariantChip(
                        variant: option,
                        selected: option == variant,
                        isArabic: isArabic,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              Text(
                l10n.productDescription,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                details.descriptionFor(isArabic: isArabic),
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        if (state.similarProducts.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s32,
              AppSpacing.screen,
              AppSpacing.s12,
            ),
            child: Text(l10n.productSimilar, style: textTheme.titleLarge),
          ),
          SizedBox(
            height: productCardHeight(
              176,
              textScale: MediaQuery.textScalerOf(context).scale(1),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              itemCount: state.similarProducts.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.cardGap),
              itemBuilder: (context, index) {
                final product = state.similarProducts[index];
                return SizedBox(
                  width: 176,
                  child: EntranceAnimation(
                    index: index,
                    child: ProductCard(
                      product: product,
                      onTap: () => unawaited(
                        context.push(AppRoutes.productLocation(product.id)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// The image gallery: one big photo at a time, swipe to move,
/// dots in a floating glass pill, discount badge on the photo.
class _Gallery extends StatefulWidget {
  const new({required this.details, required this.variant});

  final ProductDetails details;
  final ProductVariant? variant;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final images = widget.details.imageUrls;
    final discount = widget.details.discountPercentFor(widget.variant);

    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        children: [
          Positioned.fill(
            child: images.isEmpty
                ? const CatalogImage(imageUrl: null)
                : Semantics(
                    label: l10n.productGallerySemantics(
                      _currentPage + 1,
                      images.length,
                    ),
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (page) =>
                          setState(() => _currentPage = page),
                      itemCount: images.length,
                      itemBuilder: (context, index) => CatalogImage(
                        imageUrl: images[index],
                        memCacheWidth: 1080,
                      ),
                    ),
                  ),
          ),
          if (discount != null)
            PositionedDirectional(
              top: AppSpacing.s16,
              start: AppSpacing.screen,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  l10n.discountBadge(discount),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.onAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (images.length > 1)
            PositionedDirectional(
              bottom: AppSpacing.s16,
              start: 0,
              end: 0,
              child: Center(
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s8,
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < images.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                            margin: const EdgeInsetsDirectional.symmetric(
                              horizontal: 3,
                            ),
                            width: i == _currentPage ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _currentPage
                                  ? colors.textAccent
                                  : colors.textSecondary.withValues(
                                      alpha: 0.45,
                                    ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Price, crossed-out compare-at price and discount, following the
/// selected variant.
class _PriceRow extends StatelessWidget {
  const new({required this.details, required this.variant});

  final ProductDetails details;
  final ProductVariant? variant;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final price = details.priceFor(variant);
    final compareAt = details.compareAtPriceFor(variant);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Row(
        key: ValueKey('${variant?.id}-$price'),
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatEgpPrice(price, l10n),
                    style: textTheme.headlineMedium?.copyWith(
                      color: colors.textAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (compareAt != null) ...[
                    const SizedBox(width: AppSpacing.s12),
                    Text(
                      formatEgpPrice(compareAt, l10n),
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stock for the selected variant (or the product): in stock with
/// its count, a low-stock nudge, or out of stock.
class _StockLine extends StatelessWidget {
  const new({required this.details, required this.variant});

  final ProductDetails details;
  final ProductVariant? variant;

  static const int _lowStockThreshold = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final available = details.isAvailableFor(variant);
    final stock = details.stockFor(variant);

    final (icon, label, color) = switch ((available, stock)) {
      (false, _) => (Icons.cancel_outlined, l10n.outOfStock, colors.error),
      (true, <= _lowStockThreshold) => (
        Icons.schedule_outlined,
        l10n.productLowStock(stock),
        colors.accentText,
      ),
      (true, _) => (
        Icons.check_circle_outline,
        l10n.productInStock(stock),
        colors.textAccent,
      ),
    };

    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.s8),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// One variant option. A zero-stock variant stays visible but
/// muted, struck through and unselectable, so the user sees the
/// option exists and is gone instead of wondering where it went.
class _VariantChip extends StatelessWidget {
  const new({
    required this.variant,
    required this.selected,
    required this.isArabic,
  });

  final ProductVariant variant;
  final bool selected;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final label = variant.labelFor(isArabic: isArabic);

    return Semantics(
      button: true,
      selected: selected,
      enabled: variant.isAvailable,
      label: variant.isAvailable ? label : '$label، ${l10n.outOfStock}',
      child: ChoiceChip(
        label: Text(
          label,
          style: variant.isAvailable
              ? null
              : TextStyle(
                  color: colors.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
        ),
        selected: selected,
        onSelected: variant.isAvailable
            ? (_) => context.read<ProductCubit>().selectVariant(variant)
            : null,
      ),
    );
  }
}

/// Skeleton in the shape of the real screen, so the layout does
/// not jump when the product arrives.
class _ProductLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget block({required double height, double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      );
    }

    return Semantics(
      label: context.l10n.productLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ColoredBox(color: colors.surfaceMuted),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  block(height: 28, width: 220),
                  const SizedBox(height: AppSpacing.s12),
                  block(height: 18, width: 140),
                  const SizedBox(height: AppSpacing.s20),
                  block(height: 32, width: 160),
                  const SizedBox(height: AppSpacing.s24),
                  block(height: 44),
                  const SizedBox(height: AppSpacing.s24),
                  block(height: 18),
                  const SizedBox(height: AppSpacing.s8),
                  block(height: 18, width: 260),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The error state: what happened, in the user's language, with a
/// retry. Without the store configuration this is the localized
/// configuration message, not a crash.
class _ProductError extends StatelessWidget {
  const new({required this.state});

  final ProductState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.cloud_off_outlined, size: 56, color: colors.textSecondary),
          const SizedBox(height: AppSpacing.s16),
          Text(
            l10n.productLoadErrorTitle,
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            state.failure?.localized(l10n) ?? l10n.failureUnexpected,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s24),
          FilledButton(
            onPressed: () => unawaited(context.read<ProductCubit>().load()),
            child: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}
