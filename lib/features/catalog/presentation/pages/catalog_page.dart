import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/widgets/shell_placeholder_page.dart';

/// Temporary shell page; the real feature replaces it in its session.
class CatalogPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShellPlaceholderPage(
      icon: Icons.grid_view_outlined,
      title: l10n.catalogPlaceholderTitle,
      body: l10n.catalogPlaceholderBody,
    );
  }
}
