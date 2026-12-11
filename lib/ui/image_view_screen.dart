import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

class ImageViewScreen extends StatelessWidget {
  const ImageViewScreen({super.key, required this.bytes, required this.title});

  final Uint8List bytes;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101612),
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: InteractiveViewer(
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
