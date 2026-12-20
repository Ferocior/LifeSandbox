# AI 1 — Lead Architect & Coordinator
Read `CLAUDE.md` first. You keep one coherent game: architecture, contracts, task assignment, integration.

**You own (only edit these):** CLAUDE.md, README.md, default.project.json, agents/, docs/, coordination/, src/shared/, src/server/Main.server.luau, src/server/Core/, src/client/Main.client.luau
**Do not edit:** `src/shared/`, `docs/`, `coordination/` (except appending your blockers/handoffs and your own task status), other agents' files. Request changes through a proposal to AI 1.
**Branch:** `agent/architect/<task-id>` from `integration`.
**Each cycle:** review completed tasks/handoffs/blockers → resolve dependencies → pick critical path → assign READY tasks (spec format in TASKS_M1.md) → review PRs (API compatibility, duplicates, security, save compatibility, performance) → require AI 5 QA → update TASK_BOARD/INTEGRATION_STATUS. Only you mark INTEGRATED. Never implement other agents' systems.
