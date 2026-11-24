import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

/// Displays an application-managed product image at a bounded decode size.
///
/// The original file is never decoded at full resolution for a catalog card or
/// list row. [ResizeImage] with [ResizeImagePolicy.fit] bounds both decoded
/// dimensions while preserving the source aspect ratio, and Flutter's image
/// cache reuses the result for repeated builds of the same slot.
final class ProductImageView extends ConsumerWidget {
  const ProductImageView({
    required this.imagePath,
    required this.width,
    required this.height,
    this.borderRadius = 10,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.image_outlined,
    this.semanticLabel,
    super.key,
  });

  final String? imagePath;
  final double width;
  final double height;
  final double borderRadius;
  final BoxFit fit;
  final IconData placeholderIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = _ProductImagePlaceholder(
      width: width,
      height: height,
      borderRadius: borderRadius,
      icon: placeholderIcon,
    );
    final path = imagePath;
    if (path == null) return placeholder;
    final store = ref.watch(productImageStoreProvider).value;
    final file = store?.fileFor(path);
    if (file == null) return placeholder;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final edge = _cacheEdge(width > height ? width : height, pixelRatio);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image(
        image: ResizeImage(
          FileImage(file),
          width: edge,
          height: edge,
          policy: ResizeImagePolicy.fit,
        ),
        width: width,
        height: height,
        fit: fit,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
        errorBuilder: (context, error, stackTrace) => placeholder,
      ),
    );
  }
}

int _cacheEdge(double logicalEdge, double pixelRatio) {
  final pixels = (logicalEdge * pixelRatio).round();
  if (pixels < 1) return 1;
  if (pixels > 1024) return 1024;
  return pixels;
}

final class _ProductImagePlaceholder extends StatelessWidget {
  const _ProductImagePlaceholder({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.icon,
  });

  final double width;
  final double height;
  final double borderRadius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shortest = width < height ? width : height;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: shortest * 0.36,
        color: colors.onSurfaceVariant.withValues(alpha: 0.55),
      ),
    );
  }
}
