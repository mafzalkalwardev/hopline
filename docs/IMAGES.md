# Pictures

A picture is a JPEG, encrypted with the same X25519 and AES-GCM construction as a text note, then split into chunks.

## Limits

- The longest edge is 1024 pixels.
- The JPEG must fit in 96 KB. Hopline lowers the quality, then the size, until it does. If it still does not fit, the send fails and nothing is queued.
- Each chunk is 12 KB of the sealed blob. The envelope stays under the 28 KB Nearby bytes cap, so a relay can forward a chunk the same way it forwards text.
- A 1:1 picture is delivered when every chunk has arrived and the seal opens. The sender then gets one authenticated ack for the picture id.
- A broadcast picture uses the sender's broadcast key. There is no end-to-end ack.
- Relays can see that a picture is in flight, who it is for, and how many chunks it has. They cannot see the JPEG.

## Permissions

The gallery uses the Android photo picker. On Android 13 and newer that picker does not need storage permission. On Android 11 and 12 the app requests the legacy storage permission before opening the picker, because some devices still use the older sheet. The camera asks for the camera permission. Those prompts cover API 30 through 35.
