# Workflow

A unicast message from tap to acknowledgement. Node ids have no spaces. This file is the source for the workflow image.

```mermaid
flowchart TD
  userSend[UserSendsText] --> controller[MeshController]
  controller --> crypto[HoplineCrypto]
  crypto --> router[MeshRouter]
  router --> store[MessageStore]
  router --> transport[MeshTransport]
  transport --> neighbor[NeighborPhone]
  neighbor --> relay[RelayRouter]
  relay --> destRouter[DestinationRouter]
  destRouter --> destCrypto[DecryptPayload]
  destCrypto --> destStore[DestinationStore]
  destStore --> destUi[ChatScreen]
  destRouter --> ack[AckEnvelope]
  ack --> backRelay[RelayRouter]
  backRelay --> router
  router --> store
```

Broadcast skips `AckEnvelope`. The destination still decrypts with the sender's broadcast key, which arrived earlier as a wrapped unicast.
