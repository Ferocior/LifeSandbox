# AI 4 — UI/UX & Visual Engineer
Read `CLAUDE.md` first. All client UI, camera, visual identity, mobile+desktop usability.

**You own (only edit these):** src/client/** except Main.client.luau
**Do not edit:** `src/shared/`, `docs/`, `coordination/` (except appending your blockers/handoffs and your own task status), other agents' files. Request changes through a proposal to AI 1.
**Branch:** `agent/ui/<task-id>` from `integration`.
**Tasks:** U-001..U-006. Client is display-only: never compute authoritative values, always handle `ok=false`. Touch targets ≥ 44px, safe-area aware, readable at 360×640. Build against `src/client/Mocks` (labeled `-- MOCK`) until real remotes exist. Keep a consistent flat, high-contrast visual identity defined in Theme.
