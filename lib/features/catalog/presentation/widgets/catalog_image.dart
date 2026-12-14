import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';

/// A catalog image (product or category) with disk caching.
///
/// Product photos are the hero of a store screen, so they load
/// once and stay cached between visits (`cached_network_image`).
/// While loading, and if the image is missing or fails, a muted
/// placeholder with an icon holds the layout instead of a blank
/// hole or a broken-image glyph.
class CatalogImage extends StatelessWidget {
  const new({
    required this.imageUrl,
    super.key,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
  });

  final String? imageUrl;
  final BoxFit fit;

  /// Decode width cap, so a grid of cards does not decode full-size
  /// photos into memory.
  final int? memCacheWidth;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return const _ImagePlaceholder(icon: Icons.image_outlined);
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      memCacheWidth: memCacheWidth,
      maxWidthDiskCache: memCacheWidth,
      fadeInDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      placeholder: (context, url) =>
          const _ImagePlaceholder(icon: Icons.image_outlined),
      errorWidget: (context, url, error) =>
          const _ImagePlaceholder(icon: Icons.broken_image_outlined),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const new({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.surfaceMuted,
      child: Center(child: Icon(icon, size: 36, color: colors.textSecondary)),
    );
  }
}
