import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/ambient_stage.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/home/domain/entities/home_content.dart';
import 'package:matjary/features/home/presentation/cubit/home_cubit.dart';
import 'package:matjary/features/home/presentation/cubit/home_state.dart';
import 'package:matjary/features/home/presentation/widgets/category_tile.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_carousel.dart';
import 'package:matjary/features/wishlist/presentation/widgets/wishlist_heart_button.dart';

/// The store home, in the immersive language of the product
/// details page: an ambient indigo/amber stage header with a
/// floating glass search bar, an offer carousel, category orbs,
/// featured and new arrivals — all real catalog data from
/// Supabase (guest browsing included), with loading, empty and
/// error states.
///
/// The search bar and category tiles open the catalog (focused,
/// or filtered to the category). Product cards and offer banners
/// open the product details.
class HomePage extends StatefulWidget {
  const new({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();

  /// Scroll offset for the header stage parallax, kept in a
  /// notifier so scrolling rebuilds only the stage decoration.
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

    return Scaffold(
      body: Column(
        children: [
          _HomeHeader(scrollOffset: _scrollOffset),
          Expanded(child: _homeBody(context, l10n)),
        ],
      ),
    );
  }

  Widget _homeBody(BuildContext context, AppLocalizations l10n) {
    return BlocConsumer<HomeCubit, HomeState>(
      listenWhen: (previous, current) =>
          current.failure != null &&
          previous.failure != current.failure &&
          current.content != null,
      listener: (context, state) {
        // A failed refresh keeps the loaded store on screen; the
        // failure is announced once instead of replacing it.
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.failure!.localized(l10n))));
      },
      builder: (context, state) {
        return switch (state.status) {
          HomeStatus.loading => const _HomeLoading(),
          HomeStatus.error => _HomeMessage(
            icon: Icons.cloud_off_outlined,
            title: l10n.homeLoadErrorTitle,
            body: state.failure?.localized(l10n) ?? l10n.failureUnexpected,
            onRetry: () => unawaited(context.read<HomeCubit>().load()),
          ),
          HomeStatus.empty => _HomeMessage(
            icon: Icons.storefront_outlined,
            title: l10n.homeEmptyTitle,
            body: l10n.homeEmptyBody,
            onRetry: () => unawaited(context.read<HomeCubit>().load()),
          ),
          HomeStatus.loaded => _HomeContentView(
            content: state.content!,
            scrollController: _scrollController,
          ),
        };
      },
    );
  }
}

/// The calm stage header: greeting and store name, the tagline
/// at full width, language/theme glass toggles, and the glass
/// search bar.
class _HomeHeader extends StatelessWidget {
  const new({required this.scrollOffset});

  final ValueNotifier<double> scrollOffset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final preferences = context.watch<PreferencesCubit>().state;
    final preferencesCubit = context.read<PreferencesCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AmbientStage(
      scrollOffset: scrollOffset,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s12,
            AppSpacing.screen,
            AppSpacing.s20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EntranceAnimation(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.homeWelcome,
                                style: textTheme.labelLarge?.copyWith(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n.appTitle,
                                style: textTheme.headlineLarge?.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Glass pill toggles, like Evolo's onboarding
                        // top row: the language one flips the whole
                        // direction live.
                        GlassSurface(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          blurSigma: 20,
                          tintAlpha: 0.72,
                          child: TextButton(
                            onPressed: () =>
                                unawaited(preferencesCubit.toggleLanguage()),
                            child: Text(
                              preferences.language == AppLanguage.arabic
                                  ? 'EN'
                                  : 'العربية',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        GlassSurface(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          blurSigma: 20,
                          tintAlpha: 0.72,
                          child: IconButton(
                            tooltip: l10n.themeToggleTooltip,
                            icon: Icon(
                              isDark
                                  ? Icons.light_mode
                                  : Icons.dark_mode_outlined,
                            ),
                            onPressed: () => unawaited(
                              preferencesCubit.setThemeMode(
                                isDark ? AppThemeMode.light : AppThemeMode.dark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    // Full width under the title row, so the tagline
                    // is never squeezed into an ellipsis by the
                    // toggles.
                    Text(
                      l10n.homeTagline,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              const EntranceAnimation(index: 1, child: _HomeSearchBar()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The search entry point: a floating glass pill over the stage.
/// Tapping it opens the catalog tab with its search field
/// focused.
class _HomeSearchBar extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Semantics(
      button: true,
      label: l10n.searchHint,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        blurSigma: 20,
        tintAlpha: 0.82,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: InkWell(
            onTap: () {
              context.read<CatalogCubit>().requestSearchFocus();
              context.go(AppRoutes.catalog);
            },
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s8,
                vertical: 6,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.search,
                      color: colors.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      l10n.searchHint,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeContentView extends StatelessWidget {
  const new({required this.content, required this.scrollController});

  final HomeContent content;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // The floating nav bar overlays the page, so the last row
    // needs its full height plus a gap below it — a small
    // padding used to leave the last cards half-hidden behind
    // the bar at large text scales.
    final bottomPadding = AppNavBar.clearance(context);

    return RefreshIndicator(
      onRefresh: () => context.read<HomeCubit>().load(refresh: true),
      child: CustomScrollView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (content.featuredProducts.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.s20,
                0,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  child: HomeHeroCarousel(
                    products: content.featuredProducts,
                    onProductTap: (product) => unawaited(
                      context.push(AppRoutes.productLocation(product.id)),
                    ),
                  ),
                ),
              ),
            ),
          if (content.categories.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.homeCategories,
              count: content.categories.length,
            ),
            SliverToBoxAdapter(
              child: EntranceAnimation(
                child: SizedBox(
                  height: categoryTileHeight(textScale: textScale),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    itemCount: content.categories.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.s12),
                    itemBuilder: (context, index) {
                      final category = content.categories[index];
                      return EntranceAnimation(
                        index: index,
                        child: CategoryTile(
                          category: category,
                          onTap: () {
                            unawaited(
                              context.read<CatalogCubit>().selectCategory(
                                category.id,
                              ),
                            );
                            context.go(AppRoutes.catalog);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
          if (content.featuredProducts.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.homeFeatured,
              count: content.featuredProducts.length,
            ),
            SliverToBoxAdapter(
              child: EntranceAnimation(
                child: SizedBox(
                  height: productCardHeight(
                    184,
                    textScale: textScale,
                    isArabic: isArabic,
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    itemCount: content.featuredProducts.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.cardGap),
                    itemBuilder: (context, index) => SizedBox(
                      width: 184,
                      child: EntranceAnimation(
                        index: index,
                        child: ProductCard(
                          product: content.featuredProducts[index],
                          saveButton: WishlistHeartButton(
                            productId: content.featuredProducts[index].id,
                          ),
                          onTap: () => unawaited(
                            context.push(
                              AppRoutes.productLocation(
                                content.featuredProducts[index].id,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (content.newArrivals.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.homeNewArrivals,
              count: content.newArrivals.length,
            ),
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                0,
                AppSpacing.screen,
                bottomPadding,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 210,
                  mainAxisExtent: productGridCardHeight(
                    MediaQuery.sizeOf(context).width - AppSpacing.screen * 2,
                    textScale: textScale,
                    isArabic: isArabic,
                  ),
                  crossAxisSpacing: AppSpacing.cardGap,
                  mainAxisSpacing: AppSpacing.cardGap,
                ),
                itemCount: content.newArrivals.length,
                itemBuilder: (context, index) => EntranceAnimation(
                  index: index,
                  child: ProductCard(
                    product: content.newArrivals[index],
                    saveButton: WishlistHeartButton(
                      productId: content.newArrivals[index].id,
                    ),
                    onTap: () => unawaited(
                      context.push(
                        AppRoutes.productLocation(
                          content.newArrivals[index].id,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ] else
            SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
        ],
      ),
    );
  }
}

/// A section title with a short indigo-to-amber accent bar and a
/// real count pill, as on the product details page.
class _SectionHeader extends StatelessWidget {
  const new({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.s24,
        AppSpacing.screen,
        AppSpacing.s12,
      ),
      sliver: SliverToBoxAdapter(
        child: EntranceAnimation(
          child: Row(
            children: [
              Container(
                width: 5,
                height: 26,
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
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 22, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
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
                  '$count',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.textAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton placeholders in the shape of the real sections, so the
/// layout does not jump when the catalog arrives.
class _HomeLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget block({required double height, double? width, double radius = 28}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return Semantics(
      label: context.l10n.homeLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s20,
            AppSpacing.screen,
            AppSpacing.s32,
          ),
          children: [
            block(height: 188),
            const SizedBox(height: AppSpacing.s28),
            block(height: 26, width: 160, radius: AppRadius.pill),
            const SizedBox(height: AppSpacing.s16),
            // A horizontally scrollable strip, like the loaded
            // category row: four fixed 76pt circles plus gaps
            // inside the page padding are 380pt wide, so a plain
            // Row overflowed by 32pt on a ~348pt logical width
            // (largest display size). Scrolling clips the last
            // circle instead of reporting an overflow.
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: AppSpacing.s12),
                itemBuilder: (context, index) =>
                    block(height: 76, width: 76, radius: AppRadius.pill),
              ),
            ),
            const SizedBox(height: AppSpacing.s28),
            block(height: 26, width: 180, radius: AppRadius.pill),
            const SizedBox(height: AppSpacing.s16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: block(height: 300, radius: 24)),
                const SizedBox(width: AppSpacing.cardGap),
                Expanded(child: block(height: 300, radius: 24)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The empty and error states: a gradient icon orb over one clear
/// message and a retry, in the stage language.
class _HomeMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [colors.primary, colors.accent],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(icon, size: 44, color: colors.onPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Text(
            title,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s24),
          FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    );
  }
}
