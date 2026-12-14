import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/widgets/order_labels.dart';

/// The delivery timeline: five steps from placed to
/// delivered, vertical so Arabic labels and large text
/// scales never squeeze. Done steps carry a check, the
/// current step is emphasized, and upcoming steps stay
/// quiet. A cancelled order never reaches this widget (the
/// details screen shows its banner instead).
class OrderTimeline extends StatelessWidget {
  const new({required this.status, super.key});

  final OrderStatus status;

  static const List<OrderStatus> _steps = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.shipped,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final currentStep = status.timelineStep;

    return Semantics(
      label: orderStatusLabel(status, l10n),
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (final (index, step) in _steps.indexed)
              _TimelineRow(
                label: orderStatusLabel(step, l10n),
                icon: orderStatusIcon(step),
                done: index < currentStep,
                current: index == currentStep,
                isLast: index == _steps.length - 1,
                colors: colors,
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.done,
    required this.current,
    required this.isLast,
    required this.colors,
  });

  final String label;
  final IconData icon;
  final bool done;
  final bool current;
  final bool isLast;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reached = done || current;
    final dotColor = reached ? colors.primary : colors.surfaceMuted;
    final dotForeground = reached ? colors.onPrimary : colors.textSecondary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: current
                      ? Border.all(
                          color: colors.primary.withValues(alpha: 0.35),
                          width: 4,
                        )
                      : null,
                ),
                child: Icon(
                  done ? Icons.check : icon,
                  size: 18,
                  color: dotForeground,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsetsDirectional.symmetric(
                      vertical: AppSpacing.s4,
                    ),
                    color: done ? colors.primary : colors.surfaceMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                top: AppSpacing.s8,
                bottom: isLast ? AppSpacing.s8 : AppSpacing.s20,
              ),
              child: Text(
                label,
                style: textTheme.titleMedium?.copyWith(
                  color: reached ? colors.textPrimary : colors.textSecondary,
                  fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
