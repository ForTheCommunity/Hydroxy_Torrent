import 'package:material_ui/material_ui.dart';

/// Shared Hydroxy Torrent app logo widget backed by `hydroxy_cui`'s bundled icon asset.
class HydroxyAppLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;

  const HydroxyAppLogo({super.key, this.size = 24, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.22);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/icon.png',
        package: 'hydroxy_cui',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
