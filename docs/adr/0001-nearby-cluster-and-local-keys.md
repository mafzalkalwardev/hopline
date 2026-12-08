# ADR 0001: Nearby cluster, local keys, SQLite

## Status

Accepted

## Decision

Android discovery and transport use Nearby Connections with strategy `P2P_CLUSTER`. The router depends on `MeshTransport`, and tests use an in-memory network. Payload crypto is X25519 plus AES-256-GCM from `package:cryptography`. Chats, keys, the outbox, and seen ids live in one SQLite file. There is no server and no account.

iOS does not implement this radio. The UI can run. The transport reports that it is outside the mesh.

## Consequences

Relays read envelope metadata. They do not read a unicast payload. Broadcasts are readable by anyone who was wrapped the sender's key. Identity is trust-on-first-announce. A later copy of the recipient private key can open old unicasts. Those limits are written in `docs/THREAT_MODEL.md` and are not papered over.
