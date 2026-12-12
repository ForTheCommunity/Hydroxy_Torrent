import 'package:material_ui/material_ui.dart';

/// Shared Hydroxy Torrent app logo widget backed by `hydroxy_cui`'s bundled icon assets.
class HydroxyAppLogo extends StatelessWidget {
  /// Global default selecting the Hydroxy RC icon when running inside the remote controller app.
  static bool useRemoteLogo = false;

  final double size;
  final double? borderRadius;
  final bool? isRemote;

  const HydroxyAppLogo({
    super.key,
    this.size = 24,
    this.borderRadius,
    this.isRemote,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.22);
    final assetPath = (isRemote ?? useRemoteLogo)
        ? 'assets/icon_rc.png'
        : 'assets/icon.png';
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        assetPath,
        package: 'hydroxy_cui',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
