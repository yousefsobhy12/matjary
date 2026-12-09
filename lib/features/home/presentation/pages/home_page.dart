import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';
import 'package:matjary/features/home/domain/entities/home_content.dart';
import 'package:matjary/features/home/presentation/cubit/home_cubit.dart';
import 'package:matjary/features/home/presentation/cubit/home_state.dart';
import 'package:matjary/features/home/presentation/widgets/category_tile.dart';
import 'package:matjary/features/home/presentation/widgets/home_hero_banner.dart';

/// The store home: hero offer, categories, featured products and
/// new arrivals, all real catalog data from Supabase (guest
/// browsing included), with loading, empty and error states.
///
/// Product and category taps arrive with the catalog (S7) and
/// product details (S8); until then the cards are display only, so
/// nothing on this screen is a dead button.
class HomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferences = context.watch<PreferencesCubit>().state;
    final preferencesCubit = context.read<PreferencesCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          // Glass pill toggles, like Evolo's onboarding top row: the
          // language one flips the whole direction live.
          GlassSurface(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: TextButton(
              onPressed: () => unawaited(preferencesCubit.toggleLanguage()),
              child: Text(
                preferences.language == AppLanguage.arabic ? 'EN' : 'العربية',
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.s12),
            child: GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: IconButton(
                tooltip: l10n.themeToggleTooltip,
                icon: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode_outlined,
                ),
                onPressed: () => unawaited(
                  preferencesCubit.setThemeMode(
                    isDark ? AppThemeMode.light : AppThemeMode.dark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: BlocConsumer<HomeCubit, HomeState>(
        listenWhen: (previous, current) =>
            current.failure != null &&
            previous.failure != current.failure &&
            current.content != null,
        listener: (context, state) {
          // A failed refresh keeps the loaded store on screen; the
          // failure is announced once instead of replacing it.
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.failure!.localized(l10n))),
          );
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
            HomeStatus.loaded => _HomeContentView(content: state.content!),
          };
        },
      ),
    );
  }
}

class _HomeContentView extends StatelessWidget {
  const new({required this.content});

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomPadding = AppSpacing.s32 + MediaQuery.paddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: () => context.read<HomeCubit>().load(refresh: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (content.featuredProducts.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.s8,
                AppSpacing.screen,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: HomeHeroBanner(product: content.featuredProducts.first),
              ),
            ),
          if (content.categories.isNotEmpty) ...[
            _SectionHeader(title: l10n.homeCategories),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 126,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.screen,
                  ),
                  itemCount: content.categories.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: AppSpacing.s12),
                  itemBuilder: (context, index) =>
                      CategoryTile(category: content.categories[index]),
                ),
              ),
            ),
          ],
          if (content.featuredProducts.isNotEmpty) ...[
            _SectionHeader(title: l10n.homeFeatured),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 368,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.screen,
                  ),
                  itemCount: content.featuredProducts.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: AppSpacing.cardGap),
                  itemBuilder: (context, index) => SizedBox(
                    width: 208,
                    child: ProductCard(
                      product: content.featuredProducts[index],
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (content.newArrivals.isNotEmpty) ...[
            _SectionHeader(title: l10n.homeNewArrivals),
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                0,
                AppSpacing.screen,
                bottomPadding,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 210,
                  mainAxisExtent: 336,
                  crossAxisSpacing: AppSpacing.cardGap,
                  mainAxisSpacing: AppSpacing.cardGap,
                ),
                itemCount: content.newArrivals.length,
                itemBuilder: (context, index) =>
                    ProductCard(product: content.newArrivals[index]),
              ),
            ),
          ] else
            SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const new({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.s24,
        AppSpacing.screen,
        AppSpacing.s12,
      ),
      sliver: SliverToBoxAdapter(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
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
      label: context.l10n.homeLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s8,
            AppSpacing.screen,
            AppSpacing.s32,
          ),
          children: [
            block(height: 168),
            const SizedBox(height: AppSpacing.s24),
            block(height: 24, width: 140),
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                for (var i = 0; i < 4; i++) ...[
                  block(height: 72, width: 72),
                  const SizedBox(width: AppSpacing.s12),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            block(height: 24, width: 160),
            const SizedBox(height: AppSpacing.s12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: block(height: 300)),
                const SizedBox(width: AppSpacing.cardGap),
                Expanded(child: block(height: 300)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The empty and error states: one clear message and a retry.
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
          Icon(icon, size: 56, color: colors.textSecondary),
          const SizedBox(height: AppSpacing.s16),
          Text(
            title,
            style: textTheme.headlineMedium,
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
