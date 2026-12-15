import 'dart:async';
import 'dart:math' as math;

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
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/back_to_home_scope.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/cubit/product_state.dart';
import 'package:matjary/features/wishlist/presentation/widgets/wishlist_heart_button.dart';

/// The product details screen, redesigned as an immersive stage:
/// an ambient indigo/amber hero gallery under a floating glass
/// bar, with the content rising over it as a rounded sheet —
/// bold name and price, bento info tiles, capsule variants,
/// description and similar products. All real catalog data,
/// open to guests.
///
/// It lives outside the shell (no bottom nav), like the auth
/// screens. The heart in the floating bar saves the product to
/// the account wishlist (S9); the floating glass buy bar at the
/// bottom adds the selected variant to the account cart (S10),
/// with a guest tap going to sign-in and returning here.
class ProductDetailsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductCubit, ProductState>(
      builder: (context, state) {
        // The buy bar only once the product is loaded: before
        // that there is no price or variant to buy. It is the
        // Scaffold's bottom bar (with the body extending behind
        // it) so snackbars lift above it the same way they lift
        // above the shell's nav bar.
        final loaded =
            state.status == ProductStatus.loaded && state.details != null;
        // A deep link can land here with no stack under it:
        // Android back then goes home, like the floating
        // back button, instead of leaving the app.
        return BackToHomeScope(
          child: Scaffold(
            extendBody: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: switch (state.status) {
                    ProductStatus.loading => const _ProductLoading(),
                    ProductStatus.error => _ProductError(state: state),
                    ProductStatus.loaded => _ProductContent(state: state),
                  },
                ),
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  end: 0,
                  child: _FloatingTopBar(state: state),
                ),
              ],
            ),
            bottomNavigationBar: loaded ? _BuyBar(state: state) : null,
          ),
        );
      },
    );
  }
}

/// The floating glass bar over the hero: back, the category (or
/// the screen title while loading), and the discount when the
/// product is on offer. It stays put while the sheet scrolls
/// underneath, like a modern store app.
class _FloatingTopBar extends StatelessWidget {
  const new({required this.state});

  final ProductState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final details = state.details;
    final category = details?.categoryNameFor(isArabic: isArabic);
    final title = (category != null && category.isNotEmpty)
        ? category
        : l10n.productDetailsTitle;
    final discount = details?.discountPercentFor(state.selectedVariant);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.s12,
          AppSpacing.screen,
          0,
        ),
        child: Row(
          children: [
            GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              blurSigma: 20,
              tintAlpha: 0.72,
              child: IconButton(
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
            ),
            const SizedBox(width: AppSpacing.s12),
            Flexible(
              child: GlassSurface(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                blurSigma: 20,
                tintAlpha: 0.72,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (discount != null) ...[
              const SizedBox(width: AppSpacing.s12),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: [
                    BoxShadow(
                      color: colors.accent.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  l10n.discountBadge(discount),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.onAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            // The heart only once the product is loaded: before
            // that there is no product id to save.
            if (details != null) ...[
              const SizedBox(width: AppSpacing.s12),
              WishlistHeartButton(productId: details.id),
            ],
          ],
        ),
      ),
    );
  }
}

/// The floating glass buy bar over the bottom of the product
/// page: the selected variant's price and one Add to cart
/// button. Glass, like the top bar, because it floats over the
/// scrolling content rather than belonging to a card.
///
/// A guest tap goes to sign-in and returns here afterwards
/// (the same guard as the heart). A signed-in tap adds one
/// unit and offers View cart; a failure says so where the tap
/// happened. The button stays inert while the add is in flight.
/// When the selected variant is out of stock the button is
/// disabled and says so, instead of failing on tap.
class _BuyBar extends StatefulWidget {
  const new({required this.state});

  final ProductState state;

  @override
  State<_BuyBar> createState() => _BuyBarState();
}

class _BuyBarState extends State<_BuyBar> {
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final details = widget.state.details!;
    final variant = widget.state.selectedVariant;
    final price = details.priceFor(variant);
    final compareAt = details.compareAtPriceFor(variant);
    // No variant selected only happens when every variant is out
    // of stock; a plain product reads its own stock.
    final available = variant != null
        ? variant.isAvailable
        : !details.hasVariants && details.stock > 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          AppSpacing.s16,
        ),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(AppRadius.card + 4),
          blurSigma: 20,
          tintAlpha: 0.72,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatEgpPrice(price, l10n),
                        softWrap: false,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (compareAt != null)
                      Text(
                        formatEgpPrice(compareAt, l10n),
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              FilledButton.icon(
                onPressed: !available || _adding
                    ? null
                    : () => unawaited(_onAdd(context)),
                icon: _adding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.shopping_bag_outlined, size: 18),
                label: Text(available ? l10n.cartAddToCart : l10n.outOfStock),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAdd(BuildContext context) async {
    final details = widget.state.details!;
    final variant = widget.state.selectedVariant;
    if (!context.read<AuthCubit>().state.isSignedIn) {
      context.go(
        AppRoutes.loginLocation(returnTo: GoRouterState.of(context).uri.path),
      );
      return;
    }
    setState(() => _adding = true);
    final failure = await context.read<CartCubit>().add(
      details.id,
      variantId: variant?.id,
    );
    if (!mounted) return;
    setState(() => _adding = false);
    if (!context.mounted) return;
    final l10n = context.l10n;
    if (failure != null) {
      showAppSnackBar(
        context,
        message: failure.localized(l10n),
        kind: AppSnackBarKind.error,
      );
      return;
    }
    showAppSnackBar(
      context,
      message: l10n.cartAdded,
      kind: AppSnackBarKind.success,
      actionLabel: l10n.cartViewCart,
      onAction: () => context.go(AppRoutes.cart),
    );
  }
}

class _ProductContent extends StatefulWidget {
  const new({required this.state});

  final ProductState state;

  @override
  State<_ProductContent> createState() => _ProductContentState();
}

class _ProductContentState extends State<_ProductContent> {
  final ScrollController _scrollController = ScrollController();

  /// Scroll offset for the hero parallax, kept in a notifier so
  /// scrolling rebuilds only the hero transform, not the sheet.
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final state = widget.state;
    final details = state.details!;
    final variant = state.selectedVariant;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return ListView(
      controller: _scrollController,
      padding: EdgeInsets.zero,
      children: [
        EntranceAnimation(
          child: _Gallery(details: details, scrollOffset: _scrollOffset),
        ),
        // The content sheet rises over the hero's lower edge.
        Transform.translate(
          offset: const Offset(0, -36),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(36),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 32,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s20,
              AppSpacing.screen,
              // Room for the floating buy bar above the sheet's
              // own bottom padding, so the last section scrolls
              // fully clear of it.
              AppSpacing.s32 + bottomPadding + 104,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.accent],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                EntranceAnimation(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.s12,
                              vertical: AppSpacing.s4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star,
                                  size: 16,
                                  color: colors.accentText,
                                ),
                                const SizedBox(width: AppSpacing.s4),
                                Text(
                                  formatRating(details.rating),
                                  style: textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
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
                      const SizedBox(height: AppSpacing.s12),
                      Text(
                        details.nameFor(isArabic: isArabic),
                        style: textTheme.headlineLarge?.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                EntranceAnimation(
                  index: 2,
                  child: _PricePanel(details: details, variant: variant),
                ),
                const SizedBox(height: AppSpacing.s12),
                EntranceAnimation(
                  index: 3,
                  child: _BentoTiles(
                    details: details,
                    variant: variant,
                    isArabic: isArabic,
                  ),
                ),
                if (details.hasVariants) ...[
                  const SizedBox(height: AppSpacing.s20),
                  EntranceAnimation(
                    index: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(title: l10n.productOptions),
                        const SizedBox(height: AppSpacing.s16),
                        Wrap(
                          spacing: AppSpacing.s12,
                          runSpacing: AppSpacing.s12,
                          children: [
                            for (final option in details.variants)
                              _VariantPill(
                                variant: option,
                                selected: option == variant,
                                isArabic: isArabic,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s20),
                EntranceAnimation(
                  index: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeading(title: l10n.productDescription),
                      const SizedBox(height: AppSpacing.s12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsetsDirectional.all(
                          AppSpacing.s16,
                        ),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(
                            color: colors.outline.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Text(
                          details.descriptionFor(isArabic: isArabic),
                          style: textTheme.bodyLarge?.copyWith(
                            color: colors.textSecondary,
                            height: 1.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.similarProducts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s24),
                  EntranceAnimation(
                    index: 6,
                    child: Row(
                      children: [
                        Expanded(
                          child: _SectionHeading(title: l10n.productSimilar),
                        ),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: AppSpacing.s4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${state.similarProducts.length}',
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.textAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  SizedBox(
                    height: productCardHeight(
                      176,
                      textScale: MediaQuery.textScalerOf(context).scale(1),
                      isArabic: isArabic,
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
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
                              saveButton: WishlistHeartButton(
                                productId: product.id,
                              ),
                              onTap: () => unawaited(
                                context.push(
                                  AppRoutes.productLocation(product.id),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A section title with a short indigo-to-amber accent bar.
class _SectionHeading extends StatelessWidget {
  const new({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 5,
          height: 24,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.primary, colors.accent],
            ),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Flexible(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// The ambient hero stage: an indigo/amber gradient with soft
/// glows and rings behind a big arched photo card. Swipe moves
/// between photos; thumbnails and a counter pill float over the
/// stage; the photo parallaxes gently as the sheet scrolls up.
class _Gallery extends StatefulWidget {
  const new({required this.details, required this.scrollOffset});

  final ProductDetails details;
  final ValueNotifier<double> scrollOffset;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final PageController _pageController = PageController();
  final ValueNotifier<double> _page = ValueNotifier(0);
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_onPageScroll);
  }

  void _onPageScroll() {
    if (_pageController.hasClients) {
      _page.value = _pageController.page ?? 0;
    }
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_onPageScroll)
      ..dispose();
    _page.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final images = widget.details.imageUrls;
    final size = MediaQuery.sizeOf(context);
    final heroHeight = (size.height * 0.6).clamp(480.0, 600.0);
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: heroHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: dark
                      ? const [
                          Color(0xFF241A5E),
                          Color(0xFF0A1628),
                          Color(0xFF12233C),
                        ]
                      : const [
                          Color(0xFFE3DEFF),
                          Color(0xFFF2F5FA),
                          Color(0xFFFFE9C4),
                        ],
                ),
              ),
            ),
          ),
          // Ambient glows in the brand colors.
          PositionedDirectional(
            top: -80,
            end: -60,
            child: _Glow(color: colors.accent, size: 260),
          ),
          PositionedDirectional(
            bottom: -40,
            start: -80,
            child: _Glow(color: colors.primary, size: 300),
          ),
          // Decorative rings, clipped by the stage edges.
          PositionedDirectional(
            top: 96,
            start: -110,
            child: _Ring(size: 230, dark: dark),
          ),
          PositionedDirectional(
            bottom: 70,
            end: -70,
            child: _Ring(size: 170, dark: dark),
          ),
          Positioned.fill(
            child: ValueListenableBuilder<double>(
              valueListenable: widget.scrollOffset,
              builder: (context, offset, child) {
                if (reduceMotion) return child!;
                final shift = math.min(offset, 320) * 0.16;
                final scale = 1 + math.min(offset, 320) / 4000;
                return Transform.translate(
                  offset: Offset(0, shift),
                  child: Transform.scale(scale: scale, child: child),
                );
              },
              child: images.isEmpty
                  ? Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.screen,
                        topInset + 84,
                        AppSpacing.screen,
                        72,
                      ),
                      child: const _PhotoCard(imageUrl: null),
                    )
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
                        itemBuilder: (context, index) {
                          return ValueListenableBuilder<double>(
                            valueListenable: _page,
                            builder: (context, page, child) {
                              if (reduceMotion) return child!;
                              final distance = (page - index).abs();
                              final scale = 1 - math.min(distance, 1) * 0.045;
                              return Transform.translate(
                                offset: Offset(0, math.min(distance, 1) * 14),
                                child: Transform.scale(
                                  scale: scale,
                                  child: Opacity(
                                    opacity: 1 - math.min(distance, 1) * 0.25,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                AppSpacing.screen,
                                topInset + 84,
                                AppSpacing.screen,
                                72,
                              ),
                              child: _PhotoCard(imageUrl: images[index]),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
          if (images.length > 1) ...[
            PositionedDirectional(
              bottom: 56,
              start: AppSpacing.screen,
              child: GlassSurface(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                blurSigma: 20,
                tintAlpha: 0.72,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    '${_currentPage + 1} / ${images.length}',
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: 48,
              end: AppSpacing.screen,
              child: GlassSurface(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                blurSigma: 20,
                tintAlpha: 0.72,
                padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 196),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < images.length; i++)
                          _Thumbnail(
                            imageUrl: images[i],
                            selected: i == _currentPage,
                            semanticsLabel: l10n.productGallerySemantics(
                              i + 1,
                              images.length,
                            ),
                            onTap: () => _goToPage(i),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A soft radial glow in a brand color.
class _Glow extends StatelessWidget {
  const new({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.38), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// A thin decorative ring over the hero gradient.
class _Ring extends StatelessWidget {
  const new({required this.size, required this.dark});

  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.14),
          ),
        ),
      ),
    );
  }
}

/// The product photo as a big arched card floating on the stage.
class _PhotoCard extends StatelessWidget {
  const new({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(
      top: Radius.circular(150),
      bottom: Radius.circular(36),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CatalogImage(imageUrl: imageUrl, memCacheWidth: 1080),
      ),
    );
  }
}

/// One gallery thumbnail in the floating glass rail.
class _Thumbnail extends StatelessWidget {
  const new({
    required this.imageUrl,
    required this.selected,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String imageUrl;
  final bool selected;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 240),
            curve: Curves.easeOut,
            width: 48,
            height: 48,
            margin: const EdgeInsetsDirectional.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? colors.primary : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Opacity(
                opacity: selected ? 1 : 0.65,
                child: CatalogImage(imageUrl: imageUrl, memCacheWidth: 160),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The price as a tinted panel: big animated price following the
/// selected variant, crossed-out compare-at price, the amount
/// saved, and the discount badge.
class _PricePanel extends StatelessWidget {
  const new({required this.details, required this.variant});

  final ProductDetails details;
  final ProductVariant? variant;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final price = details.priceFor(variant);
    final compareAt = details.compareAtPriceFor(variant);
    final discount = details.discountPercentFor(variant);

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            colors.primary.withValues(alpha: 0.14),
            colors.accent.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card + 4),
        border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.22),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [...previousChildren, ?currentChild],
                );
              },
              child: Column(
                key: ValueKey('${variant?.id}-$price'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      formatEgpPrice(price, l10n),
                      softWrap: false,
                      style: textTheme.headlineLarge?.copyWith(
                        fontSize: 26,
                        color: colors.textAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (compareAt != null) ...[
                    const SizedBox(height: AppSpacing.s4),
                    Wrap(
                      spacing: AppSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatEgpPrice(compareAt, l10n),
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textSecondary,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        Text(
                          l10n.productYouSave(
                            formatEgpPrice(compareAt - price, l10n),
                          ),
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.accentText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (discount != null) ...[
            const SizedBox(width: AppSpacing.s16),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s8,
              ),
              decoration: BoxDecoration(
                color: colors.accent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                l10n.discountBadge(discount),
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bento-style info tiles with real data only: rating, stock
/// with a live pulse dot, category, and how many options exist.
/// Nothing invented — no shipping or returns claims.
class _BentoTiles extends StatelessWidget {
  const new({
    required this.details,
    required this.variant,
    required this.isArabic,
  });

  final ProductDetails details;
  final ProductVariant? variant;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final category = details.categoryNameFor(isArabic: isArabic);

    final tiles = <Widget>[
      _InfoTile(
        icon: Icons.star,
        iconColor: colors.accentText,
        value: formatRating(details.rating),
        label: l10n.productRatingCount(details.ratingCount),
      ),
      _StockTile(details: details, variant: variant),
      if (category != null && category.isNotEmpty)
        _InfoTile(
          icon: Icons.category_outlined,
          iconColor: colors.textAccent,
          value: category,
          label: l10n.productCategory,
        ),
      if (details.hasVariants)
        _InfoTile(
          icon: Icons.tune_outlined,
          iconColor: colors.textAccent,
          value: '${details.variants.length}',
          label: l10n.productOptions,
        ),
    ];

    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[i]),
                if (i + 1 < tiles.length) ...[
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(child: tiles[i + 1]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One bento tile: icon chip, bold value, quiet label.
class _InfoTile extends StatelessWidget {
  const new({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.leading,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  /// Replaces the icon chip when set (the stock pulse dot).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outline.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          leading ??
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Stock for the selected variant (or the product) as a bento
/// tile with a pulsing availability dot: in stock with its
/// count, a low-stock nudge, or out of stock.
class _StockTile extends StatelessWidget {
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

    final (label, color) = switch ((available, stock)) {
      (false, _) => (l10n.outOfStock, colors.error),
      (true, <= _lowStockThreshold) => (
        l10n.productLowStock(stock),
        colors.accentText,
      ),
      (true, _) => (l10n.productInStock(stock), colors.textAccent),
    };

    return _InfoTile(
      icon: Icons.inventory_2_outlined,
      iconColor: color,
      value: label,
      label: l10n.productAvailability,
      leading: _PulseDot(color: color, pulsing: available),
    );
  }
}

/// A small availability dot with a soft expanding ring. Static
/// when the product is out of stock or motion is reduced.
class _PulseDot extends StatefulWidget {
  const new({required this.color, required this.pulsing});

  final Color color;
  final bool pulsing;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..addStatusListener(_onStatus);

  /// The pulse runs a few cycles and rests: a forever-repeating
  /// ticker would keep the frame scheduler busy for a dot.
  int _cycles = 0;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _cycles++;
    if (_cycles < 4 &&
        widget.pulsing &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(_PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldPulse =
        widget.pulsing && !MediaQuery.disableAnimationsOf(context);
    if (shouldPulse && !_controller.isAnimating) {
      _cycles = 0;
      _controller.forward(from: 0);
    } else if (!shouldPulse && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 14 + 18 * t,
                height: 14 + 18 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.22 * (1 - t)),
                ),
              ),
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                  border: Border.all(color: context.colors.surface, width: 2),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One variant option as a big capsule. The selected one fills
/// with an indigo gradient and a check; a price delta shows as
/// a small suffix. A zero-stock variant stays visible but
/// muted, struck through and unselectable, so the user sees
/// the option exists and is gone.
class _VariantPill extends StatelessWidget {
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
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final label = variant.labelFor(isArabic: isArabic);
    final available = variant.isAvailable;
    final delta = variant.priceDelta;

    void select() => context.read<ProductCubit>().selectVariant(variant);

    final foreground = selected ? colors.onPrimary : colors.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      label: available ? label : l10n.variantOutOfStockSemantics(label),
      onTap: available ? select : null,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: available ? 1 : 0.55,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: available ? select : null,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s20,
                  vertical: AppSpacing.s12,
                ),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [colors.primary, colors.textAccent],
                        )
                      : null,
                  color: selected ? null : colors.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected
                        ? Colors.transparent
                        : colors.outline.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: colors.primary.withValues(alpha: 0.4),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[
                      Icon(Icons.check, size: 18, color: foreground),
                      const SizedBox(width: AppSpacing.s8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: available ? foreground : colors.textSecondary,
                          fontWeight: FontWeight.w600,
                          decoration: available
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                    if (delta != 0) ...[
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        '${delta > 0 ? '+' : '-'}'
                        '${formatEgpPrice(delta.abs(), l10n)}',
                        softWrap: false,
                        style: textTheme.bodySmall?.copyWith(
                          color: selected
                              ? foreground.withValues(alpha: 0.85)
                              : colors.textAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton in the shape of the redesigned screen — hero stage,
/// arched photo, overlapping sheet — so the layout does not
/// jump when the product arrives.
class _ProductLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final heroHeight = (size.height * 0.6).clamp(480.0, 600.0);
    final topInset = MediaQuery.paddingOf(context).top;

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
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: heroHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: dark
                              ? const [Color(0xFF241A5E), Color(0xFF0A1628)]
                              : const [Color(0xFFE3DEFF), Color(0xFFFFE9C4)],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.screen,
                        topInset + 84,
                        AppSpacing.screen,
                        72,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted.withValues(alpha: 0.7),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(150),
                            bottom: Radius.circular(36),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -36),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                ),
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSpacing.s32,
                  AppSpacing.screen,
                  AppSpacing.s32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    block(height: 30, width: 240),
                    const SizedBox(height: AppSpacing.s12),
                    block(height: 18, width: 140),
                    const SizedBox(height: AppSpacing.s24),
                    block(height: 96),
                    const SizedBox(height: AppSpacing.s16),
                    Row(
                      children: [
                        Expanded(child: block(height: 96)),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(child: block(height: 96)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    block(height: 54, width: 200),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The error state on the same ambient stage: what happened, in
/// the user's language, with a retry. Without the store
/// configuration this is the localized configuration message,
/// not a crash.
class _ProductError extends StatelessWidget {
  const new({required this.state});

  final ProductState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: dark
              ? const [Color(0xFF241A5E), Color(0xFF0A1628)]
              : const [Color(0xFFE3DEFF), Color(0xFFFFE9C4)],
        ),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + 96,
          AppSpacing.screen,
          AppSpacing.s32,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s32),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colors.primary.withValues(alpha: 0.16),
                        colors.accent.withValues(alpha: 0.2),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.cloud_off_outlined,
                    size: 36,
                    color: colors.textAccent,
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),
                Text(
                  l10n.productLoadErrorTitle,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  state.failure?.localized(l10n) ?? l10n.failureUnexpected,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.s24),
                FilledButton(
                  onPressed: () =>
                      unawaited(context.read<ProductCubit>().load()),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
