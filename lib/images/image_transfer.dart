import 'dart:typed_data';

import 'package:hopline/crypto/hopline_crypto.dart';
import 'package:hopline/protocol/limits.dart';
import 'package:image/image.dart' as img;

/// JPEG shrink and chunking for mesh pictures.
///
/// A picture is encrypted as one blob, then split so each envelope stays
/// under the Nearby bytes cap. Relays forward the chunks. They never see
/// the JPEG.
class ImageTransfer {
  static Uint8List? compress(
    Uint8List raw, {
    int maxEdge = ProtocolLimits.maxImageEdge,
    int maxBytes = ProtocolLimits.maxImageBytes,
  }) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) {
      return null;
    }
    var working = _fit(decoded, maxEdge);
    var quality = 70;
    var out = Uint8List.fromList(img.encodeJpg(working, quality: quality));
    while (out.length > maxBytes && quality > 30) {
      quality -= 10;
      out = Uint8List.fromList(img.encodeJpg(working, quality: quality));
    }
    var edge = maxEdge;
    while (out.length > maxBytes && edge > 160) {
      edge = (edge * 0.7).round();
      working = _fit(decoded, edge);
      out = Uint8List.fromList(img.encodeJpg(working, quality: 35));
    }
    if (out.length > maxBytes) {
      return null;
    }
    return out;
  }

  static img.Image _fit(img.Image source, int maxEdge) {
    if (source.width <= maxEdge && source.height <= maxEdge) {
      return source;
    }
    if (source.width >= source.height) {
      return img.copyResize(source, width: maxEdge);
    }
    return img.copyResize(source, height: maxEdge);
  }

  static Uint8List pack(SealedPayload sealed) {
    final ephemeral = sealed.ephemeralPublicKey ?? Uint8List(0);
    final bytes = BytesBuilder(copy: false);
    bytes.addByte(ephemeral.length);
    bytes.add(ephemeral);
    bytes.addByte(sealed.nonce.length);
    bytes.add(sealed.nonce);
    bytes.addByte(sealed.mac.length);
    bytes.add(sealed.mac);
    bytes.add(_u32(sealed.cipherText.length));
    bytes.add(sealed.cipherText);
    return bytes.takeBytes();
  }

  static SealedPayload unpack(Uint8List blob) {
    var offset = 0;
    int readCount() {
      final count = blob[offset];
      offset += 1;
      return count;
    }

    Uint8List take(int length) {
      final slice = Uint8List.sublistView(blob, offset, offset + length);
      offset += length;
      return Uint8List.fromList(slice);
    }

    final ephemeral = take(readCount());
    final nonce = take(readCount());
    final mac = take(readCount());
    final cipherLength = _readU32(blob, offset);
    offset += 4;
    final cipher = take(cipherLength);
    return SealedPayload(
      ephemeralPublicKey: ephemeral.isEmpty ? null : ephemeral,
      nonce: nonce,
      mac: mac,
      cipherText: cipher,
    );
  }

  static List<Uint8List> split(
    Uint8List data, {
    int chunkSize = ProtocolLimits.imageChunkBytes,
  }) {
    if (data.isEmpty) {
      return [Uint8List(0)];
    }
    final parts = <Uint8List>[];
    for (var start = 0; start < data.length; start += chunkSize) {
      final end = start + chunkSize > data.length
          ? data.length
          : start + chunkSize;
      parts.add(Uint8List.sublistView(data, start, end));
    }
    return parts;
  }

  static Uint8List join(List<Uint8List> parts) {
    final bytes = BytesBuilder(copy: false);
    for (final part in parts) {
      bytes.add(part);
    }
    return bytes.takeBytes();
  }
}

Uint8List _u32(int value) {
  return Uint8List(4)
    ..[0] = (value >> 24) & 0xff
    ..[1] = (value >> 16) & 0xff
    ..[2] = (value >> 8) & 0xff
    ..[3] = value & 0xff;
}

int _readU32(Uint8List bytes, int offset) {
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}
