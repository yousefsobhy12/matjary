import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/widgets/order_labels.dart';

/// Builds the tracking map for one order. The details page
/// takes a builder so tests stand a fake in for the real
/// tiles, the same seam the checkout pin picker uses.
typedef OrderTrackingMapBuilder = Widget Function(
  BuildContext context, {
  required OrderDetails details,
});

/// The default tracking map the details page builds.
Widget buildOsmOrderTrackingMap(
  BuildContext context, {
  required OrderDetails details,
}) {
  return OsmOrderTrackingMap(details: details);
}

/// The live tracking map: the delivery pin from the address
/// snapshot, the courier pin from `delivery_tracking`
/// (updated by Realtime), a dotted line between them, and a
/// glass card over the tiles with the courier and the
/// estimate — glass on the floating surface only, per the
/// design language.
///
/// The camera fits both pins on open and then stays where
/// the customer left it; the courier marker moves under it
/// as updates land instead of the map yanking around.
class OsmOrderTrackingMap extends StatelessWidget {
  const new({required this.details, super.key});

  final OrderDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final address = details.address;
    final tracking = details.tracking;
    final destination = address.hasPin
        ? LatLng(address.latitude!, address.longitude!)
        : null;
    final courier = tracking != null && tracking.hasCourierPosition
        ? LatLng(tracking.latitude!, tracking.longitude!)
        : null;
    if (destination == null && courier == null) {
      return const SizedBox.shrink();
    }
    final points = [?destination, ?courier];

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: 300,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: points.first,
                initialZoom: 14,
                initialCameraFit: points.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(points),
                        padding: const EdgeInsets.all(56),
                        maxZoom: 16,
                      )
                    : null,
                minZoom: 5,
                maxZoom: 18,
                backgroundColor: colors.surfaceMuted,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'app.matjary.matjary',
                ),
                if (destination != null && courier != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [courier, destination],
                        strokeWidth: 3,
                        color: colors.primary,
                        pattern: const StrokePattern.dotted(),
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (destination != null)
                      Marker(
                        point: destination,
                        width: 44,
                        height: 44,
                        child: Semantics(
                          label: l10n.orderDeliveryPin,
                          child: const Icon(
                            Icons.location_pin,
                            size: 40,
                            color: Color(0xFFD64541),
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (courier != null)
                      Marker(
                        point: courier,
                        width: 44,
                        height: 44,
                        child: Semantics(
                          label: l10n.orderCourierPin,
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surface,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.delivery_dining,
                              size: 24,
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            // The attribution OpenStreetMap requires, always
            // visible over the tiles.
            PositionedDirectional(
              start: AppSpacing.s8,
              top: AppSpacing.s8,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  l10n.checkoutMapAttribution,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: colors.textSecondary),
                ),
              ),
            ),
            if (tracking?.courierName != null ||
                tracking?.estimatedDeliveryAt != null)
              PositionedDirectional(
                start: AppSpacing.s12,
                end: AppSpacing.s12,
                bottom: AppSpacing.s12,
                child: GlassSurface(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: AppSpacing.s12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tracking?.courierName != null)
                        Text(
                          l10n.orderCourierName(tracking!.courierName!),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (tracking?.courierPhone != null)
                        Text(
                          l10n.orderCourierPhone(tracking!.courierPhone!),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (tracking?.estimatedDeliveryAt != null)
                        Text(
                          l10n.orderEta(
                            formatOrderTime(
                              tracking!.estimatedDeliveryAt!,
                              l10n,
                            ),
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
