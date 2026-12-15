import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/router/app_routes.dart';

/// Back behavior for screens outside the shell that can be
/// reached with nothing under them in the stack — a `go`
/// from the checkout success screen, a route-guard return
/// after sign-in, or a deep link. Android back then has
/// nowhere to pop to and would leave the app entirely, so
/// it goes home instead; with a stack under it, back pops
/// normally to wherever the customer came from.
///
/// Screens using this should give their app-bar back button
/// the same fallback ([goBackOrHome]) so the two backs
/// never disagree.
class BackToHomeScope extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Navigator, not GoRouter: the same stack question,
      // and it also answers in plain Navigator compositions.
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.home);
      },
      child: child,
    );
  }
}

/// The app-bar twin of [BackToHomeScope]: pop when there is
/// somewhere to pop to, otherwise go home.
void goBackOrHome(BuildContext context) {
  if (Navigator.of(context).canPop()) {
    Navigator.of(context).pop();
  } else {
    context.go(AppRoutes.home);
  }
}
