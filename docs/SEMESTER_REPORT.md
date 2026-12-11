# Hopline — semester report

Mobile Computing, Air University, Islamabad.

Team: Muhammad Afzal and teammate TBD.

## 1. What we built

Hopline is an offline chat application for Android phones. It does not use the internet, a SIM data plan, or a server. Phones discover each other with Android Nearby Connections and pass short text messages. If the recipient is not in direct range, intermediate phones store the packet and forward it.

The course constraint that shaped the design is the lack of infrastructure. A normal messenger assumes an account and an always-on API. Hopline assumes a room, a courtyard, or a dead zone where the only computers available are the phones already in people's pockets.

## 2. Problem

Campus networks fail in ordinary ways: a lab switch is down, a dorm uplink is saturated, or a field exercise has no coverage. Students can still see each other. The useful property is not global delivery. It is delivery across a handful of hops while the apps stay open.

The project asks for that path to be visible. Users should see who is connected directly, who is only reachable through someone else, and whether a 1:1 note was acknowledged.

## 3. Requirements we accepted

- Local display name, device id, and keypair. No account.
- Peer list with connection status.
- 1:1 chat and one broadcast channel.
- Store-and-forward with a TTL, message-id de-duplication, and acknowledgements where the path can carry them.
- Payload encryption with X25519 and AES-GCM.
- Local persistence and an offline queue.
- Material 3 UI: chats, thread, mesh, settings, light and dark.
- Android permissions for Bluetooth, location, and nearby devices, with the version split documented by the Nearby plugin.
- iOS as a best-effort shell that does not pretend to join the Android mesh.
- Automated tests for routing, crypto, storage, and the main screens.
- A clean analyzer, a passing test suite, and a CI-built debug APK.

We did not accept voice, accounts, or a claim about maximum radio range. Pictures are a later addition, capped in `docs/IMAGES.md`.

## 4. Architecture

The app is split so the router can run without Android.

```mermaid
flowchart LR
  ui[Material3UI] --> session[MeshController]
  session --> crypto[HoplineCrypto]
  session --> router[MeshRouter]
  router --> store[MessageStore]
  router --> transport[MeshTransport]
  transport --> nearby[NearbyConnections]
  transport --> memory[InMemoryMesh]
```

`MeshTransport` is an interface. Production Android uses Nearby Connections with strategy `P2P_CLUSTER`, which is the many-to-many profile meant for small payloads. Tests use `SimNetwork`, which links named nodes and copies bytes from one router to another. The router does not know which one it has.

SQLite (`sqflite`) holds identity, peers, messages, the user outbox, the relay queue, seen ids, and wrapped broadcast keys. Tests open the same schema with `sqflite_common_ffi`.

Details are in `docs/ARCHITECTURE.md` and `docs/PROTOCOL.md`.

## 5. How a message hops

Each packet is a versioned JSON envelope. The fields a relay is allowed to change are TTL, hop count, and path. Everything needed to decrypt sits in the payload and is covered by an AES-GCM tag together with the origin, destination, id, and kind.

Rules the implementation actually follows:

- The sender picks a random id and a TTL. The default TTL is 6, which means six links, not six seconds.
- Each receiver decrements TTL, adds one to the hop count, and appends its device id.
- If the packet is for this phone, or is a broadcast, the phone delivers it locally.
- If TTL remains and this phone is not the unicast destination, it forwards to current neighbors, skipping the previous hop and anyone already on the path.
- If there is no eligible neighbor, the updated envelope waits on a relay queue until a neighbor appears.
- Seen ids stop a second copy from being inserted into the chat. A duplicate unicast still triggers a fresh ack so a lost ack can heal.
- The origin of a unicast keeps the original envelope in an outbox and sends it again, with the same id, when a neighbor returns.

A line of five phones needs TTL of at least 4 to go from one end to the other. The contract test builds that line and checks both the successful delivery and the TTL failure.

Broadcasts flood the same way and do not wait for an end-to-end ack from every member. That would require knowing the full membership, which a partial mesh does not have.

## 6. Cryptography

We use the Dart `cryptography` package.

Unicast and key wrapping:

- Ephemeral X25519 shared secret with the recipient's public key.
- Static X25519 shared secret between the sender's long-term key and the recipient's public key.
- HKDF-SHA256 over the concatenation, salted with the message id, info string `hopline-dm-v1`.
- AES-256-GCM.

The static leg is what makes the ciphertext checkable against the sender public key we have stored. The ephemeral leg changes the key for each message, but it does not give forward secrecy against a later copy of the recipient's private key. Both secrets are computed with that private key. We say this in the threat model so the demo does not over-claim.

Broadcast:

- A random 32-byte key is created at onboarding.
- That key is wrapped to each peer we know, using the unicast construction.
- The broadcast text is AES-GCM under the sender's broadcast key.
- A phone that has not received the wrap keeps the ciphertext and tries again when the wrap arrives.

Announces carry the display name and the public key in the clear. They have to, or a phone two hops away would never learn who to encrypt to. There is no certificate behind them.

The private key is stored in the local database. We do not add a separate database passphrase in this version. The boundary is the phone's app storage.

A full write-up of attackers we considered is `docs/THREAT_MODEL.md`.

## 7. Persistence

The outbox is the sender's retry list. The relay queue is everyone else's. Both are rows in SQLite, so leaving the process does not drop a message that has not been handed off. Seen ids are persisted so a replay after restart does not duplicate the thread.

Widget tests use the in-memory store so they do not need a phone. The storage contract test uses real SQLite through FFI and reopens the file.

## 8. Interface

The visual concept is a trail-radio log: field green, signal amber, paper. The chats screen keeps a hop rail of direct stations beside the conversation index, and collapses that rail into one status line on a narrow phone. The mesh screen lists peers with hop counts taken from announce paths. Settings shows the display name, the device id, a fingerprint of the public key, the theme, and a short reminder of what relays can see.

Light and dark themes share the same two brand colors. Reduced motion follows the platform flag and drops the short slides to zero.

Type is Fraunces and Source Sans 3, bundled with the app so a dead zone does not mean missing fonts.

## 9. Android permissions and iOS

Nearby Connections needs different dangerous permissions by SDK level. The manifest follows the `nearby_connections` plugin notes:

- Legacy Bluetooth permissions up through Android 11.
- Fine location on the versions where Nearby still asks for it.
- `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, and `BLUETOOTH_ADVERTISE` from Android 12.
- `NEARBY_WIFI_DEVICES` from Android 13.

The app requests those at runtime before it advertises or discovers. The plugin's own documentation says location services often must be switched on or links drop. The in-app copy says that.

iOS does not implement Google Nearby Connections. The iOS target can build the UI, and the transport reports a clear unsupported state. Apple Multipeer Connectivity would be a different protocol and would not exchange packets with these Android phones. A real iOS radio also needs a paid Apple developer account for the entitlements a device build expects. That is out of scope.

## 10. Testing

We test the decisions that do not need a radio:

- Five-node line delivery, a too-small TTL, broadcast flood, de-duplication, ack repair, and store-and-forward when a link appears late.
- Encrypt and decrypt, tampered ciphertext, tampered associated data, and a relay key that must fail.
- Identity, messages, outbox, and seen ids across a reopened database.
- Widget coverage for onboarding, chats, a thread, the mesh list, settings, theme, and narrow layout.

`flutter analyze` and `flutter test` are the gates. GitHub Actions runs both and uploads a debug APK.

We did not measure Bluetooth range, hop latency, battery, or maximum mesh size. Those numbers are easy to invent and useless in a report. The demo procedure is in `docs/RUNBOOK.md`. After a live run, measurements can be added with the method and the devices named.

## 11. How to demo

Install the debug APK from the CI artifact or from `flutter build apk --debug`. On each phone, pick a name, accept the permission prompts, and wait until the peer list shows the others as direct. Send a 1:1 message and a broadcast. To show a hop, use a third phone and separate the ends until they are no longer direct, while the middle phone still lists both. The mesh screen should show a hop count above 1 for the far phone once an announce has come through.

If discovery fails, check Bluetooth, location services, and that all phones are running this build. The service id has to match, and it does, because it is compiled in.

## 12. Limits

- Both ends and the relays must run the app. A phone with the radio off is not a hop.
- iOS is not on the mesh.
- First contact can be impersonated.
- Broadcast secrecy ends at anyone who received the key.
- No forward secrecy against recipient-key theft.
- Byte payloads stay under the Nearby size cap. This is a text chat.
- Emulators are a poor radio test. The automated mesh is simulated.

## 13. Roadmap

- Safety numbers so two people can compare keys in person.
- Broadcast key rotation.
- A real ratchet, or an explicit decision to stay with static keys.
- iOS via Multipeer, documented as a separate mesh that does not bridge to Android.
- Foreground service so Android keeps relaying when the screen locks, if the course demo needs it.

## 14. Credits and license

Muhammad Afzal, Air University, Islamabad. Teammate: TBD.

The software is MIT licensed. Copyright (c) 2026 Muhammad Afzal Kalwar. See `LICENSE`.

Fonts: Fraunces and Source Sans 3, used under the SIL Open Font License.

Android discovery uses Google's Nearby Connections API through the `nearby_connections` Flutter plugin.

## 15. References

- Google Nearby Connections overview, including `P2P_CLUSTER` and the byte payload limit: https://developers.google.com/nearby/connections/overview
- Flutter `nearby_connections` plugin: https://pub.dev/packages/nearby_connections
- `cryptography` package (X25519, HKDF, AES-GCM): https://pub.dev/packages/cryptography
- `sqflite`: https://pub.dev/packages/sqflite
