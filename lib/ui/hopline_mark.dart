import 'package:material_ui/material_ui.dart';

/// The hop-shaped H. Cream nodes stay visible on the field-green bar and on night.
class HoplineMark extends StatelessWidget {
  const HoplineMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/hopline_logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Hopline logo',
    );
  }
}
