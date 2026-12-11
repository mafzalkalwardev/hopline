# Agents

## Agent skills

### Issue tracker

GitHub issues in `mafzalkalwardev/hopline`. See `docs/agents/issue-tracker.md`.

### Triage labels

Canonical five: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context. See `docs/agents/domain.md`.

- Read `PROJECT_STATUS.md` and `MEMORY.md` before editing.
- Query graphify before a broad file search, once `.planning/graphs/graph.json` exists.
- Keep the theme in `DESIGN.md`. Change it only when the user asks.
- Prefer the free stack recorded in `MEMORY.md`.
- Docs: `PRD.md`, `docs/RUNBOOK.md`, `docs/ARCHITECTURE.md`, `docs/PROTOCOL.md`, `docs/THREAT_MODEL.md`, `SECURITY.md`.
- Do not invent radio range, hop latency, or throughput numbers. Record a figure only after measuring it.
- Routing changes need an in-memory mesh test. Crypto changes need a round-trip test and a tamper test.
