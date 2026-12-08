import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:hopline/protocol/ids.dart';

class LocalIdentity {
  const LocalIdentity({
    required this.deviceId,
    required this.displayName,
    required this.publicKey,
    required this.privateKey,
    required this.broadcastKey,
    required this.themeMode,
  });

  final String deviceId;
  final String displayName;
  final Uint8List publicKey;
  final Uint8List privateKey;
  final Uint8List broadcastKey;
  final String themeMode;

  static Future<LocalIdentity> generate(String displayName) async {
    final algorithm = X25519();
    final pair = await algorithm.newKeyPair();
    final pub = await pair.extractPublicKey();
    final priv = await pair.extractPrivateKeyBytes();
    final broadcast = await AesGcm.with256bits().newSecretKey();
    return LocalIdentity(
      deviceId: newId(),
      displayName: displayName,
      publicKey: Uint8List.fromList(pub.bytes),
      privateKey: Uint8List.fromList(priv),
      broadcastKey: Uint8List.fromList(await broadcast.extractBytes()),
      themeMode: 'system',
    );
  }

  LocalIdentity renamed(String displayName) {
    return LocalIdentity(
      deviceId: deviceId,
      displayName: displayName,
      publicKey: publicKey,
      privateKey: privateKey,
      broadcastKey: broadcastKey,
      themeMode: themeMode,
    );
  }

  LocalIdentity withTheme(String themeMode) {
    return LocalIdentity(
      deviceId: deviceId,
      displayName: displayName,
      publicKey: publicKey,
      privateKey: privateKey,
      broadcastKey: broadcastKey,
      themeMode: themeMode,
    );
  }

  Future<SimpleKeyPair> keyPair() {
    return X25519().newKeyPairFromSeed(privateKey);
  }

  SimplePublicKey get public =>
      SimplePublicKey(publicKey, type: KeyPairType.x25519);

  SecretKey get broadcastSecret => SecretKey(broadcastKey);
}

Future<String> publicKeyFingerprint(List<int> publicKey) async {
  final digest = await Sha256().hash(publicKey);
  final hex = digest.bytes
      .take(8)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  final groups = <String>[];
  for (var i = 0; i < hex.length; i += 4) {
    groups.add(hex.substring(i, i + 4));
  }
  return groups.join(' ');
}
