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
    this.showPlaceholder = true,
    super.key,
  });

  final String? imagePath;
  final double width;
  final double height;
  final double borderRadius;
  final BoxFit fit;
  final IconData placeholderIcon;
  final String? semanticLabel;
  final bool showPlaceholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget placeholder = !showPlaceholder
        ? SizedBox(width: width, height: height)
        : _ProductImagePlaceholder(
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
    // Contain the image in a loose box before clipping so the rounded corners
    // follow the painted photograph, not the surrounding letterbox space.
    final contain = fit == BoxFit.contain;
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image(
            image: ResizeImage(
              FileImage(file),
              width: _cacheEdge(width, pixelRatio),
              height: _cacheEdge(height, pixelRatio),
              policy: ResizeImagePolicy.fit,
            ),
            width: contain ? null : width,
            height: contain ? null : height,
            fit: fit,
            filterQuality: FilterQuality.low,
            gaplessPlayback: false,
            semanticLabel: semanticLabel,
            excludeFromSemantics: semanticLabel == null,
            errorBuilder: (context, error, stackTrace) => placeholder,
          ),
        ),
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
