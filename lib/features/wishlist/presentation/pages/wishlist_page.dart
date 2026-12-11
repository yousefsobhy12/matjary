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
import 'package:matjary/core/widgets/ambient_stage.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_state.dart';
import 'package:matjary/features/wishlist/presentation/widgets/wishlist_heart_button.dart';

/// The wishlist tab: the account's saved products, newest saved
/// first, as the same bold product cards the store uses
/// everywhere. Tapping a card opens its details; the heart on a
/// card removes it at once.
///
/// Guests never reach this tab — the router sends them to
/// sign-in with a return location — so there is no guest state
/// here, only loading, empty, error, and the list itself.
class WishlistPage extends StatefulWidget {
  const new({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<WishlistCubit>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Column(
        children: [
          const _WishlistHeader(),
          Expanded(
            child: BlocBuilder<WishlistCubit, WishlistState>(
              builder: (context, state) {
                return switch (state.status) {
                  WishlistStatus.loading => const _WishlistLoading(),
                  WishlistStatus.error => _WishlistMessage(
                    icon: Icons.cloud_off_outlined,
                    title: l10n.wishlistLoadErrorTitle,
                    body:
                        state.failure?.localized(l10n) ??
                        l10n.failureUnexpected,
                    actionLabel: l10n.retry,
                    onAction: () =>
                        unawaited(context.read<WishlistCubit>().load()),
                  ),
                  WishlistStatus.empty => _WishlistMessage(
                    icon: Icons.favorite_border,
                    title: l10n.wishlistEmptyTitle,
                    body: l10n.wishlistEmptyBody,
                    actionLabel: l10n.wishlistBrowseProducts,
                    onAction: () => context.go(AppRoutes.catalog),
                  ),
                  WishlistStatus.loaded => _WishlistGrid(state: state),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The calm stage header: the title and a real count pill, in
/// the same ambient language as the home header.
class _WishlistHeader extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return AmbientStage(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s12,
            AppSpacing.screen,
            AppSpacing.s20,
          ),
          child: EntranceAnimation(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.primary, colors.accent],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite,
                    color: colors.onPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    l10n.wishlistTitle,
                    style: Theme.of(context).textTheme.headlineLarge
                        ?.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                BlocSelector<WishlistCubit, WishlistState, int>(
                  selector: (state) => state.products.length,
                  builder: (context, count) {
                    if (count == 0) return const SizedBox.shrink();
                    return Container(
                      padding:
                          const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: AppSpacing.s8,
                          ),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        l10n.wishlistCount(count),
                        softWrap: false,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WishlistGrid extends StatelessWidget {
  const new({required this.state});

  final WishlistState state;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // The floating nav bar overlays the page, so the last row
    // needs its full height plus a gap below it.
    final bottomPadding = AppNavBar.clearance(context);
    return RefreshIndicator(
      onRefresh: () => context.read<WishlistCubit>().refresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (state.isRefreshing)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(minHeight: 2),
            ),
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s16,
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
              itemCount: state.products.length,
              itemBuilder: (context, index) {
                final product = state.products[index];
                return EntranceAnimation(
                  key: ValueKey(product.id),
                  index: index % 10,
                  child: ProductCard(
                    product: product,
                    saveButton: WishlistHeartButton(productId: product.id),
                    onTap: () => unawaited(
                      context.push(AppRoutes.productLocation(product.id)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton grid in the same card language, so the list does not
/// jump when the saved products arrive.
class _WishlistLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget block({required double height, double? width, double radius = 18}) {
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
      label: context.l10n.wishlistLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s16,
            AppSpacing.screen,
            AppSpacing.s32,
          ),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 210,
            mainAxisExtent: 300,
            crossAxisSpacing: AppSpacing.cardGap,
            mainAxisSpacing: AppSpacing.cardGap,
          ),
          itemCount: 6,
          itemBuilder: (context, index) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(aspectRatio: 1, child: block(height: 180)),
                const SizedBox(height: AppSpacing.s12),
                block(height: 16, radius: AppRadius.pill),
                const SizedBox(height: AppSpacing.s8),
                block(height: 16, width: 90, radius: AppRadius.pill),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One centered message for the empty and error states: a
/// gradient orb icon, a title, a body, and the action that
/// fixes it.
class _WishlistMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final actionLabel = this.actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.primary.withValues(alpha: 0.16),
                    colors.accent.withValues(alpha: 0.16),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: colors.textAccent),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.s20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
