# Project status

type: mobile
repo: https://github.com/mafzalkalwardev/hopline
live:

- [x] 0 intake done
- [x] 1 docs done
- [x] 2 github done
- [x] 3 issues done
- [x] 4 backend done
- [ ] 5 frontend
- [ ] 6 review
- [ ] 7 media
- [ ] 8 readme
- [ ] 9 ship
- [ ] 10 closeout

## Notes

- 2026-12-07 — Name: Hopline. Idea: phones chat with no internet by hopping messages across nearby phones. Type is `mobile`. The PRD names Flutter, so the web/api/cli/library skip table does not drop the interface. GitHub Pages is not a fit; delivery is the Android debug APK.
- Intake used the existing public repository at this workspace root. A second `~/Projects/hopline` tree was not created.
- Copyright holder is Muhammad Afzal Kalwar, matching `LICENSE`. `git config user.name` is the agent identity, not the author.
- Phase 2 — the public repo already existed. Description was already set. `gh repo edit` for topics returned HTTP 403. Topics to add when a write token is available: `flutter`, `dart`, `mesh-network`, `offline-chat`, `bluetooth`, `wifi-direct`, `android`, `nearby-connections`.
- Phase 3 — tracker is GitHub, triage labels are the canonical five, domain docs are single-context. The PRD was the slice approval. Publishing issues was blocked by the same 403, and this run's GitHub CLI cannot create issues. Slices, in order, all `ready-for-agent` except the on-device radio check which is `ready-for-human`:
  1. Onboarding stores a name, device id, and keypair, and settings can show them.
  2. Two simulated phones exchange a 1:1 chat. Blocked by 1.
  3. Broadcast channel. Blocked by 2.
  4. Five-node TTL, dedupe, and ack. Blocked by 2.
  5. Encrypted payloads a relay cannot read. Blocked by 2.
  6. Offline queue retries when a peer returns. Blocked by 2.
  7. Android Nearby transport and permission copy. Blocked by 1. Human confirms on hardware.
  8. Mesh list, light and dark themes, narrow width. Blocked by 2.
- Phase 4 — in-memory transport, router, crypto, SQLite, and session tests are green. UI is still the placeholder.
