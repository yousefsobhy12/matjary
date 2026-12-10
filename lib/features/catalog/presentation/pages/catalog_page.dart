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
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_state.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_sheets.dart';
import 'package:matjary/features/catalog/presentation/widgets/product_card.dart';

/// The catalog tab: search, category chips, filters, sorting and
/// an endlessly scrolling product grid over the real catalog,
/// open to guests.
///
/// The state lives in the app-wide [CatalogCubit], so the home
/// search bar and category tiles drive this same screen. Tapping
/// a product opens its details.
class CatalogPage extends StatefulWidget {
  const new({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;
  Timer? _focusTimer;
  bool _hasSearchText = false;
  int _handledFocusRequests = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<CatalogCubit>();
      unawaited(cubit.ensureLoaded());
      // Arriving from the home search bar: keyboard up, ready to
      // type. A plain tab visit later does not refocus.
      if (cubit.state.searchFocusRequests > _handledFocusRequests) {
        _handledFocusRequests = cubit.state.searchFocusRequests;
        _focusSearchSoon();
      }
    });
  }

  /// Focuses the search field once the catalog tab is actually
  /// on screen. Focusing while the tab is still hidden (the home
  /// search bar asks before navigating) leaves the field focused
  /// but the keyboard closed, so the user had to tap again.
  void _focusSearchSoon() {
    _focusTimer?.cancel();
    _focusTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _focusTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 600) {
      unawaited(context.read<CatalogCubit>().loadMore());
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _hasSearchText = value.isNotEmpty);
    // Debounced: one request for the finished word, not one per
    // keystroke against the backend.
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) unawaited(context.read<CatalogCubit>().search(value));
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _hasSearchText = false);
    unawaited(context.read<CatalogCubit>().search(''));
  }

  Future<void> _openSortSheet(CatalogState state) async {
    final cubit = context.read<CatalogCubit>();
    final sort = await showCatalogSortSheet(context, current: state.query.sort);
    if (sort != null) await cubit.setSort(sort);
  }

  Future<void> _openFilterSheet(CatalogState state) async {
    final cubit = context.read<CatalogCubit>();
    final selection = await showCatalogFilterSheet(context, query: state.query);
    if (selection == null) return;
    await cubit.applyFilters(
      minPrice: selection.minPrice,
      maxPrice: selection.maxPrice,
      inStockOnly: selection.inStockOnly,
      minRating: selection.minRating,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.catalogTitle)),
      body: BlocConsumer<CatalogCubit, CatalogState>(
        listenWhen: (previous, current) =>
            current.searchFocusRequests != previous.searchFocusRequests ||
            (current.failure != null &&
                current.failure != previous.failure &&
                current.status != CatalogStatus.error) ||
            (current.query.searchText.isEmpty &&
                previous.query.searchText.isNotEmpty),
        listener: (context, state) {
          if (state.query.searchText.isEmpty &&
              _searchController.text.isNotEmpty) {
            // Cleared from the empty state: the field follows.
            _searchController.clear();
            setState(() => _hasSearchText = false);
          }
          if (state.failure != null && state.status != CatalogStatus.error) {
            // A failed reload keeps the results on screen; the
            // failure is announced once instead of replacing them.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.failure!.localized(l10n))),
            );
          }
          if (state.searchFocusRequests > _handledFocusRequests) {
            _handledFocusRequests = state.searchFocusRequests;
            _focusSearchSoon();
          }
        },
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _searchField(context),
              _categoryChips(context, state),
              _toolbar(context, state),
              // Reserved height: a reload over visible results
              // shows progress without shifting the grid.
              SizedBox(
                height: 2,
                child: state.isRefreshing
                    ? const LinearProgressIndicator(minHeight: 2)
                    : null,
              ),
              Expanded(child: _body(context, state)),
            ],
          );
        },
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.s4,
        AppSpacing.screen,
        AppSpacing.s12,
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: (value) {
          _searchDebounce?.cancel();
          unawaited(context.read<CatalogCubit>().search(value));
        },
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _hasSearchText
              ? IconButton(
                  tooltip: l10n.catalogClearSearch,
                  icon: const Icon(Icons.close),
                  onPressed: _clearSearch,
                )
              : null,
          border: border(colors.surfaceMuted),
          enabledBorder: border(colors.surfaceMuted),
          focusedBorder: border(colors.textAccent, 2),
        ),
      ),
    );
  }

  Widget _categoryChips(BuildContext context, CatalogState state) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    // Fixed height even before the categories arrive, so the grid
    // does not jump when they do.
    return SizedBox(
      height: 44,
      child: state.categories.isEmpty
          ? const SizedBox.shrink()
          : ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              children: [
                ChoiceChip(
                  label: Text(l10n.catalogAllCategories),
                  selected: state.query.categoryId == null,
                  onSelected: (_) => unawaited(
                    context.read<CatalogCubit>().selectCategory(null),
                  ),
                ),
                for (final category in state.categories) ...[
                  const SizedBox(width: AppSpacing.s8),
                  ChoiceChip(
                    label: Text(category.nameFor(isArabic: isArabic)),
                    selected: state.query.categoryId == category.id,
                    onSelected: (_) => unawaited(
                      context.read<CatalogCubit>().selectCategory(category.id),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _toolbar(BuildContext context, CatalogState state) {
    final l10n = context.l10n;
    final colors = context.colors;
    final showCount =
        state.status == CatalogStatus.loaded ||
        state.status == CatalogStatus.empty;
    final filterCount = state.query.activeFilterCount;

    final toolbarStyle = OutlinedButton.styleFrom(
      backgroundColor: colors.surface,
      foregroundColor: colors.textPrimary,
      minimumSize: const Size(0, 36),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s8),
      side: BorderSide(color: colors.surfaceMuted),
      shape: const StadiumBorder(),
      textStyle: Theme.of(context).textTheme.labelMedium,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s12,
      ),
      // A stack, not a row: the count pins to the start edge and
      // the buttons pin to the end edge in both languages, and a
      // long sort label grows back toward the count instead of
      // leaving a gap at the edge.
      child: SizedBox(
        height: 36,
        child: Stack(
          children: [
            if (showCount)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.4),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    l10n.catalogResultsCount(state.totalCount),
                    key: ValueKey(state.totalCount),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.42,
                    ),
                    child: OutlinedButton.icon(
                      style: toolbarStyle,
                      onPressed: () => unawaited(_openSortSheet(state)),
                      icon: const Icon(Icons.swap_vert, size: 16),
                      label: Text(
                        sortLabel(l10n, state.query.sort),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  OutlinedButton.icon(
                    style: toolbarStyle,
                    onPressed: () => unawaited(_openFilterSheet(state)),
                    icon: const Icon(Icons.tune, size: 16),
                    label: Text(
                      filterCount == 0
                          ? l10n.catalogFilters
                          : '${l10n.catalogFilters} ($filterCount)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, CatalogState state) {
    final l10n = context.l10n;
    return switch (state.status) {
      CatalogStatus.loading => const _CatalogLoading(),
      CatalogStatus.error => _CatalogMessage(
        icon: Icons.cloud_off_outlined,
        title: l10n.catalogLoadErrorTitle,
        body: state.failure?.localized(l10n) ?? l10n.failureUnexpected,
        actionLabel: l10n.retry,
        onAction: () => unawaited(context.read<CatalogCubit>().retry()),
      ),
      CatalogStatus.empty => _CatalogMessage(
        icon: Icons.search_off_outlined,
        title: l10n.catalogEmptyTitle,
        body: l10n.catalogEmptyBody,
        actionLabel: state.query.isDefault ? null : l10n.catalogClearFilters,
        onAction: state.query.isDefault
            ? null
            : () => unawaited(context.read<CatalogCubit>().clearAll()),
      ),
      CatalogStatus.loaded => _grid(context, state),
    };
  }

  Widget _grid(BuildContext context, CatalogState state) {
    final l10n = context.l10n;
    final bottomPadding = AppSpacing.s32 + MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator(
      onRefresh: () => context.read<CatalogCubit>().refresh(),
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.screen,
            ),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisExtent: productGridCardHeight(
                  MediaQuery.sizeOf(context).width - AppSpacing.screen * 2,
                  textScale: MediaQuery.textScalerOf(context).scale(1),
                ),
                crossAxisSpacing: AppSpacing.cardGap,
                mainAxisSpacing: AppSpacing.cardGap,
              ),
              itemCount: state.products.length,
              itemBuilder: (context, index) => EntranceAnimation(
                // Keyed by product so appended pages cascade in
                // without replaying the cards already on screen.
                key: ValueKey(state.products[index].id),
                index: index % 10,
                child: ProductCard(
                  product: state.products[index],
                  onTap: () => unawaited(
                    context.push(
                      AppRoutes.productLocation(state.products[index].id),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.s16,
                AppSpacing.screen,
                bottomPadding,
              ),
              child: _gridFooter(context, state, l10n),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridFooter(
    BuildContext context,
    CatalogState state,
    AppLocalizations l10n,
  ) {
    if (state.isLoadingMore) {
      return Semantics(
        label: l10n.catalogLoadingMore,
        liveRegion: true,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (state.loadMoreFailed) {
      return Center(
        child: OutlinedButton(
          onPressed: () => unawaited(context.read<CatalogCubit>().loadMore()),
          child: Text(l10n.retry),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Skeleton cards in the shape of the real grid, so the layout
/// does not jump when the products arrive.
class _CatalogLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: context.l10n.catalogLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.screen,
          ),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 210,
            mainAxisExtent: productGridCardHeight(
              MediaQuery.sizeOf(context).width - AppSpacing.screen * 2,
              textScale: MediaQuery.textScalerOf(context).scale(1),
            ),
            crossAxisSpacing: AppSpacing.cardGap,
            mainAxisSpacing: AppSpacing.cardGap,
          ),
          itemCount: 6,
          itemBuilder: (context, index) => Container(
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
        ),
      ),
    );
  }
}

/// The empty and error states: one clear message and, when there
/// is something useful to do, one action.
class _CatalogMessage extends StatelessWidget {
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
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.s24),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
