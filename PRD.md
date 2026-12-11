# PRD — Hopline

## Problem

Students and anyone else in a dead zone still need to pass a short message when mobile data, Wi-Fi uplinks, and a SIM are unavailable. Hopline is a two-person mobile computing project at Air University, Islamabad: an offline chat app where phones talk directly and messages hop through intermediate phones until they reach someone out of radio range.

## Users

- A student on campus who can see classmates' phones but has no working uplink.
- A second phone owner who is willing to carry a message a few hops without reading it.
- The course pair (Muhammad Afzal and teammate TBD) who have to demo the path on real Android phones.

## Stories

- As a new user, I want to pick a display name and keep a device id plus keypair on this phone, so that I can be recognized without creating an account.
- As a user, I want to see nearby peers and whether each one is connected, relayed, or gone, so that I know who can carry a message.
- As a user, I want a 1:1 chat with a peer, so that a note reaches that person and not the whole crowd.
- As a user, I want a broadcast channel, so that one note can reach everyone currently in the mesh.
- As a sender, I want my message stored and forwarded with a hop limit, a stable id, and a delivery acknowledgement when the path allows it, so that loops die and I can see that a direct message arrived.
- As a sender, I want the message text encrypted so that a relay phone cannot read it.
- As a user, I want chats kept on the phone and unsent messages retried when a peer comes back, so that a short outage does not erase the conversation.
- As a user, I want a Material 3 chats list, a chat screen, a mesh view of hops, and settings in light and dark themes, so that the demo is understandable at a glance.
- As an Android user, I want the app to ask for Bluetooth, location, and nearby-device permissions in the way that Android version requires, so that discovery can start.
- As an iOS user, I want the interface to open and the limits of the radio stack written in the product, so that I do not expect Android Nearby to work on iOS.

## Non-goals

- No internet server, account system, SIM, or cloud sync.
- No voice, video, file transfer, or large attachments.
- No interoperable mesh with iOS Multipeer Connectivity in this release.
- No public-key infrastructure, safety-number ceremony, or post-compromise ratchet.
- No measured radio-range or throughput claims. Nothing is benchmarked until it is measured on devices.
- No Play Store listing and no paid Apple Developer build.

## Success

A reviewer can onboard two or three Android phones, see them in the peer list, exchange a 1:1 message, post to the broadcast channel, and explain from the docs how a fourth phone would relay. `flutter analyze` is clean and `flutter test` passes, including a simulated mesh of four to five nodes. CI builds a debug APK.

## Constraints

Free tools only unless a paid tool is listed under Paid later.

The implementation stack is Flutter and Dart, as named for the course. Android Nearby Connections (`P2P_CLUSTER`) is the radio. The `cryptography` package supplies X25519 and AES-GCM. Local chats use SQLite through `sqflite`. Routing is tested against an in-memory transport, not against a live radio.

## Acceptance criteria

- [x] Onboarding stores a display name, a device id, an X25519 keypair, and a broadcast key only on the device.
- [x] Peer list shows direct, relayed, and lost peers.
- [x] 1:1 chat and a broadcast channel both deliver on the in-memory mesh.
- [x] A line of five nodes delivers a unicast message end to end when TTL is enough, and does not deliver it when TTL is short.
- [x] Replayed message ids do not create a second visible copy. A duplicate unicast still refreshes the acknowledgement if the first ack was lost.
- [x] Unicast and broadcast payloads are ciphertext on the wire. A relay that is not the destination cannot decrypt a unicast payload.
- [x] Threat model states what relays can see, what a first-contact impostor can do, and that this is not a Signal-style ratchet.
- [x] Chats, the outbox, and seen ids survive a new store instance. A queued unicast is retried when a neighbor appears.
- [x] Widget tests cover onboarding, the chats list, a chat thread, the mesh view, and settings, including light and dark theme and a 320-wide layout.
- [x] Android manifest and runtime requests cover Bluetooth, location, and nearby Wi-Fi devices across the SDK ranges the Nearby plugin documents. iOS builds a stub transport and the docs say it does not join the Android mesh.
- [x] `flutter analyze` reports no issues and `flutter test` passes.
- [x] GitHub Actions runs analyze and test and uploads a debug APK.
- [x] README can be quoted on its own: what it is, features, architecture, routing, setup, a two- or three-phone test, limitations, roadmap, credits, MIT license.
