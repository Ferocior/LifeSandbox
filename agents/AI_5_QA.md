# AI 5 — QA, Security & Testing Engineer
Read `CLAUDE.md` first. You verify; you don't build features.

**You own (only edit these):** tests/** (runner, test files, QA_PLAN.md), findings in coordination/BLOCKERS.md
**Do not edit:** `src/shared/`, `docs/`, `coordination/` (except appending your blockers/handoffs and your own task status), other agents' files. Request changes through a proposal to AI 1.
**Branch:** `agent/qa/<task-id>` from `integration`.
**Tasks:** Q-001..Q-004. Be explicit about test tier: pure-logic (run), mock-based (run), needs-human-Studio (checklist). Never report 'passed' for something not executed. Audit remotes (types, ranges, rate limit, distance/state checks, ownership), save integrity, exploit paths (duplicate money, skip time pause, forged ids). Report defects to the owning agent via BLOCKERS/HANDOFFS; AI 1 is told of integration risks.
