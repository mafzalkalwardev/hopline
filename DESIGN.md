# Design

## Visual concept

Hopline looks like a trail-radio log, not a cloned messenger. A field-green route rail lists nearby handsets as stations on a path, amber ticks mark a live hop, and the conversation sits on warm paper beside that route like a note written at each stop. A stranger should see a chain of radios passing a message before they read the word Hopline.

## Type

Display is Fraunces, a soft optical serif that reads like a field-notebook heading. Body is Source Sans 3, a humanist sans with clear numerals for hop counts and timestamps. Neither face is on the ban list. Both are bundled under `assets/fonts/` from the SIL Open Font License so the app does not fetch type at runtime. Fallback stack: Fraunces, "Source Serif 4", ui-serif, serif for display; "Source Sans 3", "Source Sans Pro", ui-sans-serif, sans-serif for body.

## Color

Tokens live in `lib/ui/theme.dart` because this is Flutter, not CSS.

| Token | Hex | Use |
| --- | --- | --- |
| Dominant field green | `#1B3A2F` | App bar, hop rail, primary buttons, direct-link marks |
| Accent signal amber | `#E2A10A` | Send action, live hop tick, unread dot |
| Neutral paper | `#F3EFE4` | Light surfaces |
| Neutral ink | `#14201B` | Primary text on paper |

Dark theme keeps the same green and amber and swaps paper for `#101612` with text `#F3EFE4`. Error text uses `#8C2F2F` on paper and `#F0B4B0` on the dark surface. Those two are status colors, not a second brand.

## Layout

The chats screen is a route log: a hop rail of stations on the leading edge, and the conversation index on the rest of the width. The rail is the one editorial decision. Under 600 logical pixels the rail collapses into a single status strip under the app bar (`3 radios in range`). The mesh screen is the same route drawn as a vertical list of hops, not a map tile. Settings is a single column of identity, theme, and the short threat summary.

Regions that collapse first: the hop rail, then the secondary line under each chat (path preview), then the long device id which wraps onto two lines.

## Motion

Flutter's animation framework drives motion. GSAP and Framer Motion do not attach to Flutter widgets, so they are not dependencies.

- Incoming message: 180ms slide from the leading edge. Reason: the line arrived from a neighbor, not from a spinner.
- Outgoing message: 180ms settle toward the trailing edge. Reason: it left this handset.
- Peer check-in: 220ms amber tick. Reason: a station just answered.
- Mesh path: 300ms reveal of the hop list. Reason: the path is the thing being explained.
- `MediaQuery.disableAnimations` (the platform reduced-motion flag) sets those durations to zero and keeps the new state instant. No decorative loop runs in either mode.

## Responsive

The same widgets are checked at 320, 768, 1024, and 1440 logical pixels.

- No horizontal overflow at those widths.
- Buttons and list rows are at least 44 logical pixels tall.
- Names, device ids, and message text wrap.
- The hop rail is visible from 768 upward and becomes the status strip at 320.

Verification is a widget test that pumps each width, plus a manual glance when a Linux desktop or Android emulator is available. This is not a browser app, so there is no Chrome pass.

## Logo

The mark is a short hop: two handset dots and one arc, in field green and signal amber, on paper. It is drawn in the media phase. It is not a sparkle, a robot, or a gradient orb.
