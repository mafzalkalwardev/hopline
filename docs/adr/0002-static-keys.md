# ADR 0002: Static keys, no ratchet

## Status

Accepted

## Decision

Hopline stays with a long-term X25519 keypair and a rotatable broadcast AES key. It does not add a Double Ratchet. The course threat model already says a later copy of the recipient private key can open old unicasts, and the PRD lists a post-compromise ratchet as a non-goal.

iOS stays a local shell. It does not join the Android Nearby mesh. Multipeer Connectivity would be a different network and needs a paid Apple Developer build. That limit is written in `docs/IOS.md`.

## Consequences

Safety numbers let two people compare keys in person. They do not block a message. Broadcast rotation replaces the channel key and wraps the new key to known peers. Old chat rows already stored as text stay readable on the phone that decrypted them.
