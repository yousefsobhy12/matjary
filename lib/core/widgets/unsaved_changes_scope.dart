import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';

/// Guards a form page against losing unsaved edits: while
/// [isDirty], leaving — Android back or the app-bar back,
/// which both go through the route's pop — first asks with
/// the shared glass confirm dialog, where staying ("Keep
/// editing") is the filled, safe choice. With nothing
/// changed, back is immediate. While [blockPop] (a save is
/// in flight), back does nothing at all, so the save cannot
/// be stranded halfway.
///
/// The page reports [isDirty] from its form's change
/// callback and flips [blockPop] on while saving; after a
/// successful save it reports itself clean again (saved)
/// and pops itself without the dialog.
class UnsavedChangesScope extends StatefulWidget {
  const new({
    required this.isDirty,
    required this.child,
    this.blockPop = false,
    super.key,
  });

  /// Whether the form differs from its initial values.
  final bool isDirty;

  /// True while saving: back is held, with no dialog.
  final bool blockPop;

  final Widget child;

  @override
  State<UnsavedChangesScope> createState() => _UnsavedChangesScopeState();
}

class _UnsavedChangesScopeState extends State<UnsavedChangesScope> {
  bool _asking = false;
  bool _leaving = false;

  Future<void> _confirmLeave() async {
    if (_asking) return;
    _asking = true;
    final l10n = context.l10n;
    final leave = await showGlassConfirmDialog(
      context,
      title: l10n.addressDiscardTitle,
      body: l10n.addressDiscardBody,
      confirmLabel: l10n.addressDiscardConfirm,
      dismissLabel: l10n.addressDiscardStay,
      // Staying is the safe choice, so it is the filled one.
      confirmIsPrimary: false,
    );
    _asking = false;
    if (!leave || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _leaving || (!widget.isDirty && !widget.blockPop),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.isDirty && !widget.blockPop) {
          unawaited(_confirmLeave());
        }
      },
      child: widget.child,
    );
  }
}
