# Glossary

- **Hopline** — this app. Offline chat where phones pass messages to each other.
- **Envelope** — the routing record: id, origin, destination, TTL, hop count, path, kind, and payload.
- **Hop** — one radio link an envelope traverses. The hop count on delivery is the number of links, not a time.
- **TTL** — remaining links the envelope may still traverse, including the next one.
- **Direct peer** — a phone with a live Nearby connection to this one.
- **Relayed peer** — a phone known from an announce, with no live radio link, and a hop count above 1.
- **Lost peer** — a phone that was direct and is now gone, with no multi-hop announce.
- **Announce** — a cleartext introduction: display name and X25519 public key.
- **Unicast** — a `dm` envelope for one device id.
- **Broadcast** — the single group channel. Payload is AES-GCM under the sender's broadcast key.
- **Key wrap** — a unicast that carries the sender's broadcast key to one peer.
- **Ack** — a cleartext confirmation of a unicast id. Relays can see the id.
- **Outbox** — unicasts this phone originated and has not yet seen acked.
- **Relay queue** — envelopes this phone must forward and could not send yet.
- **Seen id** — a message id already processed. A repeat is not shown again. A repeat unicast still refreshes the ack.
- **Service id** — `com.hopline.mesh`. Nearby Connections uses it to ignore other apps.
