import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_state.dart';

/// The heart that saves a product to the account wishlist (or
/// removes it), shown over product photos and in the product
/// top bar.
///
/// A guest tap goes to sign-in and returns here afterwards
/// (the same guard the wishlist tab uses). A signed-in tap
/// fills the heart at once; a failed write rolls it back and
/// says so where the tap happened.
class WishlistHeartButton extends StatelessWidget {
  const new({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return BlocSelector<WishlistCubit, WishlistState, ({bool saved, bool busy})>(
      selector: (state) => (
        saved: state.isSaved(productId),
        busy: state.isToggling(productId),
      ),
      builder: (context, selection) {
        final saved = selection.saved;
        return Semantics(
          button: true,
          label: saved ? l10n.wishlistRemove : l10n.wishlistSave,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.85),
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.outline.withValues(alpha: 0.25),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              tooltip: saved ? l10n.wishlistRemove : l10n.wishlistSave,
              padding: EdgeInsets.zero,
              iconSize: 22,
              icon: selection.busy
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.textSecondary,
                      ),
                    )
                  : Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: saved ? colors.error : colors.textSecondary,
                    ),
              onPressed: selection.busy
                  ? null
                  : () => unawaited(_onPressed(context)),
            ),
          ),
        );
      },
    );
  }

  Future<void> _onPressed(BuildContext context) async {
    final authCubit = context.read<AuthCubit>();
    if (!authCubit.state.isSignedIn) {
      context.go(
        AppRoutes.loginLocation(
          returnTo: GoRouterState.of(context).uri.path,
        ),
      );
      return;
    }
    final failure = await context.read<WishlistCubit>().toggle(productId);
    if (failure != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.localized(context.l10n))),
      );
    }
  }
}
