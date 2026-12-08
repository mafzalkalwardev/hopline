# Protocol

Hopline speaks one envelope format over whatever transport is plugged in. The contract tests lock this behavior.

## Envelope

Version 1 JSON, UTF-8.

| Field | Meaning |
| --- | --- |
| `v` | Always `1` |
| `id` | Unique id, stable across retries |
| `origin` | Sender device id |
| `dest` | Recipient device id, or JSON `null` for broadcast |
| `ttl` | Remaining link traversals allowed, including the next one |
| `hops` | Links already traversed |
| `path` | Device ids that have held the envelope, origin first |
| `kind` | `dm`, `broadcast`, `ack`, `announce`, `keywrap`, `image` |
| `ackFor` | Present on `ack`. The unicast id being confirmed |
| `payload` | Base64. Ciphertext, or cleartext JSON for `announce` and `ack` |
| `senderPub` | Base64 X25519 public key on `dm` and `keywrap`. First key seen for an origin wins |
| `ephPub` | Base64 ephemeral X25519 public key for `dm` and `keywrap` |
| `nonce` | Base64 AES-GCM nonce |
| `mac` | Base64 AES-GCM tag |

Anything over 28 KB is refused before send. Nearby Connections byte payloads are documented by Google at about 32 KB, and the extra room is for plugin framing.

Display names are 1 to 24 characters after trim, with no line breaks. Chat text is 1 to 2000 characters.

## Routing

Default initial TTL is 6.

On receive:

1. Drop `v` other than 1, a negative TTL, or a path longer than 16.
2. If `id` was seen: do not deliver again. A unicast this phone has already decrypted may refresh its authenticated ack. A unicast this phone has not decrypted is not marked seen, so a later copy can still be opened. Otherwise, if TTL is still above 1, forward the decremented copy so a retry of the same id can cross relays. Path members are skipped, which keeps the extra copies bounded by TTL.
3. Mark `id` seen.
4. Set `hops = hops + 1`, append this device id to `path`, set `ttl = ttl - 1`.
5. If `dest` is null or this device, deliver upward.
6. If `kind` is `dm` and `dest` is this device, the session decrypts the payload. Only after that plaintext is stored does the phone originate an `ack`. The ack is itself a sealed unicast to the original sender. Its plaintext is the original message id. A cleartext ack, or a seal that does not open, leaves the sender's outbox in place.
7. If `dest` is some other device, or `dest` is null, and the TTL after the decrement is still greater than 0, forward the updated envelope to every current neighbor who is not the previous hop and not already on the path.
8. If a forward has nowhere to go, put that updated envelope on the relay queue. When any neighbor appears, flush the queue once.

Originate:

- Mark the new id seen so a loop does not deliver the sender's own flood back into the thread.
- Unicast user messages also sit in the outbox until a matching `ack` arrives. A retry sends the original id and the original TTL again.
- Acks and announces are not user-outbox items. They use the relay queue if the radio is idle.

Hop count shown in the UI is the `hops` value after step 4. A direct neighbor shows 1. A five-node line A–B–C–D–E shows 4 at E.

Initial TTL must be at least the link distance. TTL 4 on a four-link line arrives. TTL 3 stops at D.

Broadcast is delivered at every node on the flood, including relays, and is also forwarded while TTL remains. The origin shows the outgoing row immediately and does not append a second row when the flood returns.

## Crypto

Unicast (`dm` and `keywrap`), using `cryptography`:

1. Generate an ephemeral X25519 key pair.
2. `dhE = X25519(ephemeral private, recipient public)`.
3. `dhS = X25519(sender static private, recipient public)`.
4. IKM is `dhE || dhS`.
5. HKDF-SHA256 with salt = UTF-8 message id, info = `hopline-dm-v1`, length 32. In the `cryptography` package the HKDF salt is the `nonce` argument of `deriveKey`.
6. AES-256-GCM with a random 12-byte nonce. Associated data is the UTF-8 string `v1|kind|id|origin|dest|` where `dest` is empty when null.

The recipient swaps in its private key and the advertised sender public key. A wrong key or a flipped associated-data field fails the tag check.

This binds the ciphertext to the claimed sender only if the recipient uses that sender's stored public key. It is not a ratchet. A later copy of the recipient private key can open old messages, because both Diffie-Hellman results use that static key.

Broadcast:

- Each identity generates a random 32-byte AES key at onboarding.
- The node wraps that key to each known peer as a `keywrap` unicast.
- A `broadcast` payload is AES-256-GCM under the sender's broadcast key. Associated data is `v1|broadcast|id|origin|`.
- Receivers keep every wrapped key by owner id. The owner is the envelope origin.
- If the key has not arrived yet, the ciphertext is kept and opened when the wrap shows up.

`image` is a JPEG encrypted like a text note, then split into 12 KB chunks. The envelope fields `imageId`, `chunk`, and `chunks` reassemble it. The cap and the permission rules are in `docs/IMAGES.md`.

`announce` is cleartext JSON: `displayName` and base64 `publicKey`. It is how a node learns someone it cannot see directly. Public keys are public. Announces are not authenticated beyond "the radio delivered this JSON".

`ack` carries `ackFor` in the clear so a relay can see which message id was named, and a sealed body that only the original sender can open. The sender ignores the ack unless the seal opens under the recipient's stored public key and the plaintext is that same message id. A damaged unicast is not acknowledged, and its id is not marked seen, so the sender's retry of the same id can still be read.

## Directory

A neighbor event means a direct radio link. An announce updates display name, public key, and the path's hop distance for peers who may only be reachable through someone else. The peer list marks a peer `direct`, `relayed`, or `lost`.
