import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:hopline/protocol/limits.dart';

class SealedPayload {
  const SealedPayload({
    required this.nonce,
    required this.cipherText,
    required this.mac,
    this.ephemeralPublicKey,
  });

  final Uint8List? ephemeralPublicKey;
  final Uint8List nonce;
  final Uint8List cipherText;
  final Uint8List mac;
}

/// X25519 and AES-256-GCM.
///
/// The HKDF salt is passed as `nonce` because that is the parameter name
/// `package:cryptography` uses for the salt.
class HoplineCrypto {
  HoplineCrypto({X25519? exchange, AesGcm? cipher, Hkdf? hkdf})
    : exchange = exchange ?? X25519(),
      cipher = cipher ?? AesGcm.with256bits(),
      hkdf =
          hkdf ??
          Hkdf(
            hmac: Hmac.sha256(),
            outputLength: 32,
          );

  final X25519 exchange;
  final AesGcm cipher;
  final Hkdf hkdf;

  Future<SealedPayload> sealUnicast({
    required SimpleKeyPair sender,
    required SimplePublicKey recipient,
    required String messageId,
    required String kind,
    required String originId,
    required String? destinationId,
    required List<int> plaintext,
  }) async {
    final ephemeral = await exchange.newKeyPair();
    final ephemeralPublic = await ephemeral.extractPublicKey();
    final key = await _unicastKey(
      ephemeral: ephemeral,
      senderStatic: sender,
      recipientPublic: recipient,
      messageId: messageId,
    );
    final box = await cipher.encrypt(
      plaintext,
      secretKey: key,
      aad: _aad(
        kind: kind,
        id: messageId,
        origin: originId,
        dest: destinationId,
      ),
    );
    return SealedPayload(
      ephemeralPublicKey: Uint8List.fromList(ephemeralPublic.bytes),
      nonce: Uint8List.fromList(box.nonce),
      cipherText: Uint8List.fromList(box.cipherText),
      mac: Uint8List.fromList(box.mac.bytes),
    );
  }

  Future<Uint8List> openUnicast({
    required SimpleKeyPair recipient,
    required SimplePublicKey sender,
    required String messageId,
    required String kind,
    required String originId,
    required String? destinationId,
    required SealedPayload sealed,
  }) async {
    final ephemeralPublic = sealed.ephemeralPublicKey;
    if (ephemeralPublic == null) {
      throw SecretBoxAuthenticationError();
    }
    final key = await _unicastKey(
      ephemeralPrivateOfRecipientSide: recipient,
      ephemeralPublic: SimplePublicKey(
        ephemeralPublic,
        type: KeyPairType.x25519,
      ),
      senderStaticPublic: sender,
      messageId: messageId,
    );
    final clear = await cipher.decrypt(
      SecretBox(
        sealed.cipherText,
        nonce: sealed.nonce,
        mac: Mac(sealed.mac),
      ),
      secretKey: key,
      aad: _aad(
        kind: kind,
        id: messageId,
        origin: originId,
        dest: destinationId,
      ),
    );
    return Uint8List.fromList(clear);
  }

  Future<SealedPayload> sealBroadcast({
    required SecretKey broadcastKey,
    required String messageId,
    required String originId,
    required List<int> plaintext,
  }) async {
    final box = await cipher.encrypt(
      plaintext,
      secretKey: broadcastKey,
      aad: _aad(kind: 'broadcast', id: messageId, origin: originId, dest: null),
    );
    return SealedPayload(
      nonce: Uint8List.fromList(box.nonce),
      cipherText: Uint8List.fromList(box.cipherText),
      mac: Uint8List.fromList(box.mac.bytes),
    );
  }

  Future<Uint8List> openBroadcast({
    required SecretKey broadcastKey,
    required String messageId,
    required String originId,
    required SealedPayload sealed,
  }) async {
    final clear = await cipher.decrypt(
      SecretBox(
        sealed.cipherText,
        nonce: sealed.nonce,
        mac: Mac(sealed.mac),
      ),
      secretKey: broadcastKey,
      aad: _aad(kind: 'broadcast', id: messageId, origin: originId, dest: null),
    );
    return Uint8List.fromList(clear);
  }

  Future<SecretKey> _unicastKey({
    SimpleKeyPair? ephemeral,
    SimpleKeyPair? ephemeralPrivateOfRecipientSide,
    SimplePublicKey? recipientPublic,
    SimplePublicKey? ephemeralPublic,
    SimpleKeyPair? senderStatic,
    SimplePublicKey? senderStaticPublic,
    required String messageId,
  }) async {
    final SecretKey dhE;
    final SecretKey dhS;
    if (ephemeral != null && recipientPublic != null && senderStatic != null) {
      dhE = await exchange.sharedSecretKey(
        keyPair: ephemeral,
        remotePublicKey: recipientPublic,
      );
      dhS = await exchange.sharedSecretKey(
        keyPair: senderStatic,
        remotePublicKey: recipientPublic,
      );
    } else if (ephemeralPrivateOfRecipientSide != null &&
        ephemeralPublic != null &&
        senderStaticPublic != null) {
      dhE = await exchange.sharedSecretKey(
        keyPair: ephemeralPrivateOfRecipientSide,
        remotePublicKey: ephemeralPublic,
      );
      dhS = await exchange.sharedSecretKey(
        keyPair: ephemeralPrivateOfRecipientSide,
        remotePublicKey: senderStaticPublic,
      );
    } else {
      throw ArgumentError('Incomplete X25519 inputs');
    }
    final ikm = <int>[
      ...await dhE.extractBytes(),
      ...await dhS.extractBytes(),
    ];
    return hkdf.deriveKey(
      secretKey: SecretKey(ikm),
      nonce: utf8.encode(messageId),
      info: utf8.encode(ProtocolLimits.dmInfo),
    );
  }

  List<int> _aad({
    required String kind,
    required String id,
    required String origin,
    required String? dest,
  }) {
    if (kind == 'broadcast') {
      return utf8.encode('v1|broadcast|$id|$origin|');
    }
    return utf8.encode('v1|$kind|$id|$origin|${dest ?? ''}|');
  }
}
