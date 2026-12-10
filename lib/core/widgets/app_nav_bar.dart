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
  const new({super.key, required this.currentTab, required this.onTabSelected});

  final AppNavTab currentTab;
  final ValueChanged<AppNavTab> onTabSelected;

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
            height: 64,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / tabs.length;
                return Stack(
                  children: [
                    // The selection capsule slides to the tapped
                    // tab instead of jumping.
                    AnimatedPositionedDirectional(
                      duration: const Duration(milliseconds: 350),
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
                          borderRadius: BorderRadius.circular(
                            AppRadius.pill,
                          ),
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
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Like the reference: near-black on the capsule, muted
    // outside it; the capsule carries the selection, not color.
    final color = selected ? colors.textPrimary : colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.15 : 1,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
