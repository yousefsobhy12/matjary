import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_state.dart';

/// The heart that saves a product to the account wishlist (or
/// removes it), shown over product photos and in the product
/// top bar.
///
/// A guest tap goes to sign-in and returns here afterwards
/// (the same guard the wishlist tab uses). A signed-in tap
/// fills the heart at once — the write follows in the
/// background, and a failed write rolls it back and says so
/// where the tap happened.
///
/// There is deliberately no spinner while the write is in
/// flight: the heart is already filled optimistically, and a
/// spinner in place of the icon reads as broken. Instead the
/// heart pops once when it is added, which is the feedback.
/// A tap while a write is still running is ignored.
class WishlistHeartButton extends StatelessWidget {
  const new({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return BlocSelector<
      WishlistCubit,
      WishlistState,
      ({bool saved, bool busy})
    >(
      selector: (state) =>
          (saved: state.isSaved(productId), busy: state.isToggling(productId)),
      builder: (context, selection) {
        final saved = selection.saved;
        return Semantics(
          button: true,
          label: saved ? l10n.wishlistRemove : l10n.wishlistSave,
          // The visual circle stays 34dp; the button around it
          // is a full 48dp touch target.
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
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
                ),
                IconButton(
                  tooltip: saved ? l10n.wishlistRemove : l10n.wishlistSave,
                  padding: EdgeInsets.zero,
                  iconSize: 19,
                  icon: _PoppingHeart(
                    saved: saved,
                    color: saved ? colors.error : colors.textSecondary,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: selection.busy
                      ? null
                      : () => unawaited(_onPressed(context)),
                ),
              ],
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
        AppRoutes.loginLocation(returnTo: GoRouterState.of(context).uri.path),
      );
      return;
    }
    final failure = await context.read<WishlistCubit>().toggle(productId);
    if (failure != null && context.mounted) {
      showAppSnackBar(
        context,
        message: failure.localized(context.l10n),
        kind: AppSnackBarKind.error,
      );
    }
  }
}

/// The heart icon, with a single quick pop when it is added to
/// the wishlist. The pop runs only on the saved → true change,
/// never on first build, so scrolling a grid does not replay
/// it on every card. Disabled entirely when the system asks
/// for reduced motion.
class _PoppingHeart extends StatefulWidget {
  const new({required this.saved, required this.color});

  final bool saved;
  final Color color;

  @override
  State<_PoppingHeart> createState() => _PoppingHeartState();
}

class _PoppingHeartState extends State<_PoppingHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: 1.4,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.4,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 60,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(_PoppingHeart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.saved &&
        widget.saved &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(
        widget.saved ? Icons.favorite : Icons.favorite_border,
        color: widget.color,
      ),
    );
  }
}
