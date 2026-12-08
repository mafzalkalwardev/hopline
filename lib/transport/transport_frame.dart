import 'dart:convert';
import 'dart:typed_data';

/// Wrapper on the Android radio so the direct sender is not confused
/// with the envelope origin, which may be several hops away.
class TransportFrame {
  const TransportFrame({required this.from, this.body});

  final String from;
  final Uint8List? body;

  Uint8List encode() {
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'from': from,
          'body': body == null ? null : base64Encode(body!),
        }),
      ),
    );
  }

  static TransportFrame decode(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) {
      throw const FormatException('Frame is not an object');
    }
    final from = decoded['from'];
    if (from is! String || from.isEmpty) {
      throw const FormatException('Frame has no sender');
    }
    final rawBody = decoded['body'];
    return TransportFrame(
      from: from,
      body: rawBody is String && rawBody.isNotEmpty
          ? Uint8List.fromList(base64Decode(rawBody))
          : null,
    );
  }
}
