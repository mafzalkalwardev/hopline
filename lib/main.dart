import 'package:material_ui/material_ui.dart';

/// Replaced by the Material 3 shell in the interface pass.
void main() {
  runApp(const HoplinePlaceholder());
}

class HoplinePlaceholder extends StatelessWidget {
  const HoplinePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Hopline')),
      ),
    );
  }
}
