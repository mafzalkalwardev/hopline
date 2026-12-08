# iOS

This build does not put an iPhone on the Hopline mesh.

Google Nearby Connections is an Android API. The `nearby_connections` plugin is Android-only. Apple's Multipeer Connectivity is a different protocol and would not exchange envelopes with these Android phones. A device build that used Multipeer would also need the paid Apple Developer Program for the entitlements a real install expects.

What iOS can do in this repo:

- Open the Flutter UI.
- Keep a local display name and the SQLite chat file.
- Show the radio message that this phone is not on the mesh.

`NSBluetoothAlwaysUsageDescription` and `NSLocalNetworkUsageDescription` are in the Info.plist so a later radio experiment has honest strings. Nothing in this version opens Bluetooth or the local network on iOS.
