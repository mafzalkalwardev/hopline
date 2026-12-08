/// Constants the contract tests and the radio share.
abstract final class ProtocolLimits {
  static const int version = 1;
  static const int defaultTtl = 6;
  static const int maxPath = 16;
  static const int maxEnvelopeBytes = 28 * 1024;
  static const int maxNameLength = 24;
  static const int maxTextLength = 2000;
  static const int maxImageEdge = 1024;
  static const int maxImageBytes = 96 * 1024;
  static const int imageChunkBytes = 12 * 1024;
  static const int nearbyWifiSdk = 33;
  static const String serviceId = 'com.hopline.mesh';
  static const String broadcastChat = 'broadcast';
  static const String dmInfo = 'hopline-dm-v1';

  static String dmChat(String deviceId) => 'dm:$deviceId';
}

String? validateDisplayName(String raw) {
  final name = raw.trim();
  if (name.isEmpty) {
    return 'Enter a display name.';
  }
  if (name.length > ProtocolLimits.maxNameLength) {
    return 'Use ${ProtocolLimits.maxNameLength} characters or fewer.';
  }
  if (name.contains('\n') || name.contains('\r')) {
    return 'Keep the name on one line.';
  }
  return null;
}

String? validateChatText(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return 'Write a message first.';
  }
  if (text.length > ProtocolLimits.maxTextLength) {
    return 'Keep it under ${ProtocolLimits.maxTextLength} characters.';
  }
  return null;
}
