# Security policy

## Reporting

Use GitHub private vulnerability reporting on this repository.
Do not open a public issue for a security report.
Do not include exploit details, credentials, or live customer data.

## Supported versions

| Version | Supported |
| --- | --- |
| 0.1.x | yes |

## Secrets

This app has no runtime secrets and no `.env` file. The X25519 private key and the broadcast key are generated on the phone and stored in the local SQLite database. Do not commit a database, a key file, or a filled-in env file.

## Threat model

The honest model is `docs/THREAT_MODEL.md`. Relays can read envelope metadata. They cannot read a unicast payload without the recipient private key. There is no server, no certificate authority, and no forward-secret ratchet.
