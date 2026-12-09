import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/widgets/shell_placeholder_page.dart';

/// Temporary shell page; the real feature replaces it in its session.
class CartPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShellPlaceholderPage(
      icon: Icons.shopping_bag_outlined,
      title: l10n.cartPlaceholderTitle,
      body: l10n.cartPlaceholderBody,
    );
  }
}
