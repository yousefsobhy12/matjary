import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

/// The floating glass bottom bar: a translucent pill the page
/// scrolls behind, with the selected tab sitting in a soft
/// capsule that slides between tabs.
///
/// The look follows the liquid-glass tab bars on pub.dev
/// (liquid_glass_bottom_navigator's spring capsule,
/// crystal_navigation_bar's frosted blur), hand-rolled on
/// [GlassSurface]: the shader packages are pre-release or
/// Impeller-only, and a strong [BackdropFilter] blur under a
/// light tint reads as glass without a dependency. Glass
/// belongs on floating surfaces only, and this is the main one.
class AppNavBar extends StatelessWidget {
  const new({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    this.cartCount = 0,
  });

  final AppNavTab currentTab;
  final ValueChanged<AppNavTab> onTabSelected;

  /// Units in the cart, from the app-wide cart cubit. Zero hides
  /// the badge; 99+ caps the label so it never overflows the tab.
  final int cartCount;

  /// The bar height at a text scale: the icon, one label line
  /// and the vertical padding, growing with the system font so
  /// the labels never overflow the pill.
  static double heightFor(double textScale) {
    final scale = textScale < 1 ? 1.0 : textScale;
    return 48 + 16 * scale;
  }

  /// Bottom clearance pages must leave under their last row so
  /// it clears the floating bar (bar + its outer padding + a
  /// gap + the system bottom inset).
  ///
  /// The inset is read from the view, not MediaQuery: inside
  /// the shell the Scaffold's extendBody folds this bar's whole
  /// height into the body's MediaQuery padding (and zeroes its
  /// viewPadding), so either MediaQuery value counts the bar
  /// wrong — padding counted it twice and left a slab of empty
  /// space under pinned content like the cart summary.
  static double clearance(BuildContext context) {
    final view = View.of(context);
    return heightFor(MediaQuery.textScalerOf(context).scale(1)) +
        36 +
        view.viewPadding.bottom / view.devicePixelRatio;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tabs = <(AppNavTab, IconData, IconData, String)>[
      (AppNavTab.home, Icons.home_outlined, Icons.home, l10n.navHome),
      (
        AppNavTab.catalog,
        Icons.grid_view_outlined,
        Icons.grid_view,
        l10n.navCatalog,
      ),
      (
        AppNavTab.wishlist,
        Icons.favorite_border,
        Icons.favorite,
        l10n.navWishlist,
      ),
      (
        AppNavTab.cart,
        Icons.shopping_bag_outlined,
        Icons.shopping_bag,
        l10n.navCart,
      ),
      (AppNavTab.profile, Icons.person_outline, Icons.person, l10n.navProfile),
    ];
    final selectedIndex = tabs.indexWhere((tab) => tab.$1 == currentTab);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          AppSpacing.s12,
        ),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          // Stronger glass than modal surfaces: a deeper blur
          // under a lighter tint, so the page shows through.
          blurSigma: 24,
          tintAlpha: dark ? 0.55 : 0.45,
          child: SizedBox(
            height: heightFor(MediaQuery.textScalerOf(context).scale(1)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / tabs.length;
                return Stack(
                  children: [
                    // The selection capsule slides to the tapped
                    // tab instead of jumping.
                    AnimatedPositionedDirectional(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      start: selectedIndex * itemWidth + 4,
                      top: 4,
                      bottom: 4,
                      width: itemWidth - 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (tab, icon, selectedIcon, label) in tabs)
                          Expanded(
                            child: _NavItem(
                              icon: tab == currentTab ? selectedIcon : icon,
                              label: label,
                              selected: tab == currentTab,
                              badgeCount: tab == AppNavTab.cart ? cartCount : 0,
                              badgeLabel: tab == AppNavTab.cart && cartCount > 0
                                  ? l10n.navTabWithCount(label, cartCount)
                                  : null,
                              onTap: () => onTabSelected(tab),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeLabel,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// A count badge over the icon (the cart units). Zero hides it.
  final int badgeCount;

  /// Screen-reader label including the badge count, localized
  /// by the caller; null when there is no badge.
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Like the reference: near-black on the capsule, muted
    // outside it; the capsule carries the selection, not color.
    final color = selected ? colors.textPrimary : colors.textSecondary;

    // One clean semantics node per tab: without the container
    // and exclusion, the visible label and badge count merge
    // into the node and the tab reads as fragments.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: badgeLabel ?? label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.15 : 1,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: Icon(icon, color: color, size: 24),
                  ),
                  if (badgeCount > 0)
                    PositionedDirectional(
                      top: -6,
                      end: -10,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: colors.error,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.surface, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: colors.surface,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                                height: 1,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              // The label shrinks to its tab instead of ellipsizing
              // mid-word or bleeding into the next tab at large
              // text scales: "المفضلة" stays whole, just smaller.
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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
