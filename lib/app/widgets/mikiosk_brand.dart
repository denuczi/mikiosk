import 'package:material_ui/material_ui.dart';

/// Shared application identity, independent of the store's uploaded logo.
final class MikioskBrand extends StatelessWidget {
  const MikioskBrand({this.size = 44, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(size / 4),
    ),
    child: Image.asset(
      'assets/branding/mikiosk-symbol.png',
      key: const Key('mikiosk-brand-image'),
      fit: BoxFit.contain,
      semanticLabel: 'Mikiosk',
      cacheWidth: 128,
    ),
  );
}
