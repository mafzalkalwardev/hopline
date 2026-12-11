# Architecture

Hopline is a Flutter app. One process on the phone owns identity, crypto, routing, storage, and the Material 3 UI. There is no server. Android phones move bytes through Nearby Connections. Tests move the same bytes through an in-memory transport.

## Runtime

`lib/main.dart` starts `MeshController`. The controller loads `SqliteMessageStore`, and if an identity row exists it builds `MeshRouter` on `NearbyMeshTransport` (Android) or `UnsupportedMeshTransport` (any other OS). The UI is a `MaterialApp` with onboarding, then a shell for chats, mesh, and settings.

Modules:

| Module | Path | Role |
| --- | --- | --- |
| Envelope | `lib/domain/envelope.dart` | Versioned routing record |
| Crypto | `lib/crypto/hopline_crypto.dart` | X25519, HKDF, AES-GCM |
| Transport interface | `lib/transport/mesh_transport.dart` | Neighbors and byte sends |
| In-memory transport | `lib/transport/sim_network.dart` | Linked nodes for tests |
| Nearby transport | `lib/transport/nearby_transport.dart` | Android Nearby `P2P_CLUSTER` |
| Router | `lib/routing/mesh_router.dart` | Flood, TTL, dedupe, acks, queues |
| Store | `lib/storage/message_store.dart` | SQLite and an in-memory fake |
| Permissions | `lib/permissions/mesh_permissions.dart` | Android permission gateway |
| Session | `lib/session/mesh_controller.dart` | Glue and the list the UI reads |
| UI | `lib/ui/` | Onboarding, chats, thread, mesh, settings, theme |

## Request path

1. The user types text. The controller encrypts it (`HoplineCrypto`) and asks the router to originate an envelope.
2. The router writes the plaintext to the store, marks the id seen, and hands bytes to every direct neighbor except ids already on the path.
3. A neighbor's router decrements TTL, increments the hop count, appends itself to the path, and either delivers, forwards, or both.
4. The destination decrypts, stores the plaintext, and originates an ack for unicast.
5. The ack takes the same flood path. The sender marks the chat row delivered.

Broadcast uses a local AES key that has been wrapped to each known peer with the unicast construction. The routing path is the same flood.

## Data store

One SQLite file, `hopline.db`, via `sqflite`. Tables: `identity`, `peers`, `messages`, `outbox`, `relay_queue`, `seen`, `broadcast_keys`. The in-memory store implements the same methods for widget tests.

## Tests

| Contract | Path |
| --- | --- |
| Routing, five-node line, TTL, dedupe, ack | `test/contract/routing_contract_test.dart` |
| Crypto round trip, tamper, relay blindness | `test/contract/crypto_contract_test.dart` |
| SQLite identity, chats, outbox | `test/contract/storage_contract_test.dart` |
| Screens and widths | `test/widget/` |

`flutter analyze` covers the lint pass. Platform channels are not required for the contract tests.
