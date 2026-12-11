import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';

/// The frame around the tabs: the open tab above, the glass bar under it.
///
/// Pages that must hide the bar (product details buy bar, checkout) are
/// routes outside the shell in their own sessions.
class ShellPage extends StatefulWidget {
  const new({required this.navigationShell, super.key});

  /// The tabs, one `Navigator` each. Its branches follow the order of
  /// [AppNavTab].
  final StatefulNavigationShell navigationShell;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  @override
  void initState() {
    super.initState();
    // The cart badge needs the count before the cart tab ever
    // opens; the cubit itself loads lazily and stays silent on
    // failure, so the badge just stays empty until it lands.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<CartCubit>().ensureLoaded());
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final currentTab = AppNavTab.values[navigationShell.currentIndex];

    // The Android back button: from another tab it returns to Home, and
    // from Home it leaves the app.
    return PopScope(
      canPop: currentTab == AppNavTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(AppNavTab.home.index);
      },
      child: Scaffold(
        // The pages scroll behind the floating bar. The Scaffold reports
        // its height to them as MediaQuery padding, and each page leaves
        // that much room under its last item.
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: BlocSelector<CartCubit, CartState, int>(
          selector: (state) => state.totalQuantity,
          builder: (context, cartCount) => AppNavBar(
            currentTab: currentTab,
            cartCount: cartCount,
            onTabSelected: (tab) => navigationShell.goBranch(
              tab.index,
              // Tapping the open tab goes back to its first page.
              initialLocation: tab == currentTab,
            ),
          ),
        ),
      ),
    );
  }
}
