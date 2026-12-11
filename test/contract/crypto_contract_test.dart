import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopline/crypto/hopline_crypto.dart';
import 'package:hopline/crypto/identity.dart';

void main() {
  final crypto = HoplineCrypto();

  test('unicast round trip and a relay key fails', () async {
    final alice = await LocalIdentity.generate('Alice');
    final bob = await LocalIdentity.generate('Bob');
    final relay = await LocalIdentity.generate('Relay');
    final sealed = await crypto.sealUnicast(
      sender: await alice.keyPair(),
      recipient: bob.public,
      messageId: 'm1',
      kind: 'dm',
      originId: alice.deviceId,
      destinationId: bob.deviceId,
      plaintext: utf8.encode('meet at the lab'),
    );
    final clear = await crypto.openUnicast(
      recipient: await bob.keyPair(),
      sender: alice.public,
      messageId: 'm1',
      kind: 'dm',
      originId: alice.deviceId,
      destinationId: bob.deviceId,
      sealed: sealed,
    );
    expect(utf8.decode(clear), 'meet at the lab');

    final relayKey = await relay.keyPair();
    await expectLater(
      crypto.openUnicast(
        recipient: relayKey,
        sender: alice.public,
        messageId: 'm1',
        kind: 'dm',
        originId: alice.deviceId,
        destinationId: bob.deviceId,
        sealed: sealed,
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test('tampered ciphertext or associated data fails', () async {
    final alice = await LocalIdentity.generate('Alice');
    final bob = await LocalIdentity.generate('Bob');
    final sealed = await crypto.sealUnicast(
      sender: await alice.keyPair(),
      recipient: bob.public,
      messageId: 'm2',
      kind: 'dm',
      originId: alice.deviceId,
      destinationId: bob.deviceId,
      plaintext: utf8.encode('ok'),
    );
    final flipped = Uint8List.fromList(sealed.cipherText);
    flipped[0] ^= 0x01;
    final bobKey = await bob.keyPair();
    await expectLater(
      crypto.openUnicast(
        recipient: bobKey,
        sender: alice.public,
        messageId: 'm2',
        kind: 'dm',
        originId: alice.deviceId,
        destinationId: bob.deviceId,
        sealed: SealedPayload(
          ephemeralPublicKey: sealed.ephemeralPublicKey,
          nonce: sealed.nonce,
          cipherText: flipped,
          mac: sealed.mac,
        ),
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
    await expectLater(
      crypto.openUnicast(
        recipient: bobKey,
        sender: alice.public,
        messageId: 'm2',
        kind: 'dm',
        originId: 'someone-else',
        destinationId: bob.deviceId,
        sealed: sealed,
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test('broadcast opens with the sender key and not a different one', () async {
    final alice = await LocalIdentity.generate('Alice');
    final sealed = await crypto.sealBroadcast(
      broadcastKey: alice.broadcastSecret,
      messageId: 'b1',
      originId: alice.deviceId,
      plaintext: utf8.encode('lab is open'),
    );
    final clear = await crypto.openBroadcast(
      broadcastKey: alice.broadcastSecret,
      messageId: 'b1',
      originId: alice.deviceId,
      sealed: sealed,
    );
    expect(utf8.decode(clear), 'lab is open');
    final other = await LocalIdentity.generate('Other');
    await expectLater(
      crypto.openBroadcast(
        broadcastKey: other.broadcastSecret,
        messageId: 'b1',
        originId: alice.deviceId,
        sealed: sealed,
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test(
    'restored private bytes open a message sealed by the original pair',
    () async {
      final alice = await LocalIdentity.generate('Alice');
      final bob = await LocalIdentity.generate('Bob');
      final sealed = await crypto.sealUnicast(
        sender: await alice.keyPair(),
        recipient: bob.public,
        messageId: 'm3',
        kind: 'dm',
        originId: alice.deviceId,
        destinationId: bob.deviceId,
        plaintext: utf8.encode('again'),
      );
      final restored = LocalIdentity(
        deviceId: bob.deviceId,
        displayName: bob.displayName,
        publicKey: bob.publicKey,
        privateKey: bob.privateKey,
        broadcastKey: bob.broadcastKey,
        themeMode: 'dark',
      );
      final clear = await crypto.openUnicast(
        recipient: await restored.keyPair(),
        sender: alice.public,
        messageId: 'm3',
        kind: 'dm',
        originId: alice.deviceId,
        destinationId: bob.deviceId,
        sealed: sealed,
      );
      expect(utf8.decode(clear), 'again');
      final again = await restored.keyPair();
      final pub = await again.extractPublicKey();
      expect(pub.bytes, bob.publicKey);
    },
  );

  test(
    'a safety number matches on both sides and changes when a key changes',
    () async {
      final alice = await LocalIdentity.generate('Alice');
      final bob = await LocalIdentity.generate('Bob');
      final other = await LocalIdentity.generate('Other');
      final forward = await safetyNumber(alice.publicKey, bob.publicKey);
      final reverse = await safetyNumber(bob.publicKey, alice.publicKey);
      expect(forward, reverse);
      expect(
        forward,
        isNot(await safetyNumber(alice.publicKey, other.publicKey)),
      );
    },
  );

  test(
    'a rotated broadcast key does not open the previous ciphertext',
    () async {
      final alice = await LocalIdentity.generate('Alice');
      final sealed = await crypto.sealBroadcast(
        broadcastKey: alice.broadcastSecret,
        messageId: 'b1',
        originId: alice.deviceId,
        plaintext: utf8.encode('old channel'),
      );
      final next = await AesGcm.with256bits().newSecretKey();
      final rotated = alice.withBroadcastKey(
        Uint8List.fromList(await next.extractBytes()),
      );
      await expectLater(
        crypto.openBroadcast(
          broadcastKey: rotated.broadcastSecret,
          messageId: 'b1',
          originId: alice.deviceId,
          sealed: sealed,
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
      final opened = await crypto.openBroadcast(
        broadcastKey: alice.broadcastSecret,
        messageId: 'b1',
        originId: alice.deviceId,
        sealed: sealed,
      );
      expect(utf8.decode(opened), 'old channel');
    },
  );
}
