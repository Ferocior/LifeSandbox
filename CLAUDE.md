# LifeSandbox — Agent Operating Guide (read first, every session)

2D life-simulation sandbox on Roblox (BitLife / Life in Adventure inspired). Luau + Rojo + GitHub.
Human **Creative Director** = final authority on design/scope. **AI 1** = architecture, contracts, integration.

## Team
AI1 Architect/Coordinator · AI2 World & Simulation · AI3 Gameplay Systems · AI4 UI/UX & Visual · AI5 QA/Security/Testing

## Session start (in order; read only what you need)
1. Confirm repo + branch. If you cannot access the repo, SAY SO — never pretend to read/write files.
2. Read `agents/AI_<n>_*.md` (your role), then `coordination/BUILD_ORDER.md` (what comes first + world-ready rules), **`coordination/WORKING_RULES.md` (how to avoid wasted usage and failing code)**, then your tasks in `coordination/TASK_BOARD.md` + `coordination/TASKS_M1.md`.
3. Check `coordination/BLOCKERS.md`, `coordination/HANDOFFS.md` (recent), `coordination/DEPENDENCIES.md`.
4. Read the relevant sections of `docs/API_CONTRACTS.md`. Inspect only code your task touches.
5. Never assume another agent finished a task; verify its status and that it is in the integration branch.

## Hard rules
- **Don't waste usage:** don't ask questions the repo already answers; decide, record an `Assumption:` and continue; ask the human only for design/scope decisions or human-only actions, in one batched message. Max two fix attempts per failure, then record a blocker and move on. Details: `WORKING_RULES.md`.
- **Freedom with consequences (D-013):** never hard-lock a player action by age, stat, money or skill. Allow it, show the odds/risks, and make the consequences real (stat changes, relationships, flags that trigger later events). Only true impossibilities (wrong place, no profile, not enough cash for a purchase) may block.
- **World-ready (D-014):** more worlds and timelines come later. Never hardcode a world, city or building id in logic; content lives in data keyed by `worldId`; the client never assumes the city. Rules in `coordination/BUILD_ORDER.md` §2. Do not build second worlds early.
- One **writer service per Profile section**; everyone else calls that service's API (ARCHITECTURE §4).
- Never trust the client. Every remote binds through `RemoteGuard`; validate types, ranges, distance, state, ownership.
- Never change an approved contract unilaterally → write a proposal in `coordination/HANDOFFS.md`; wait for AI 1.
- Do not edit files you don't own. Request via handoff/proposal.
- No external dependencies, no secrets/keys/credentials in the repo.
- Mocks only against approved contracts; live in `tests/mocks/` (server) or `src/client/Mocks/` (client); label `-- MOCK`.
- Never claim "works" unless actually run. Use exact words: **Implemented** (written) / **Tested** (what you ran, where) / **Integrated** (AI 1 only).
- Agents cannot run Roblox Studio. `tools/check-luau.sh` syntax-checks every `.luau` file when `luau-compile` is available. Pure-logic tests may run via the in-repo runner (tests/); anything needing Studio is listed under "Needs human playtest".

## Status values
TODO · READY · IN_PROGRESS · BLOCKED · IN_REVIEW · COMPLETED (done + handed off) · INTEGRATED (AI 1 only, after AI 5 QA).

## Git
Never work on `main`. Base branch for work = `integration`. Branch: `agent/<architect|world|gameplay|ui|qa>/<task-id>`.
Sync with `integration` first. Logical commits, descriptive messages. No force-push. Never touch another agent's branch.
Open a PR into `integration`; AI 1 merges. Only the human merges `integration` → `main`.

## Blockers
Add to `coordination/BLOCKERS.md`: ID, your agent, your task, blocking agent, required task, missing functionality, required API/data, why, mock possible?, independent work possible. Then take another READY task, or stop. Do not poll.

## Handoff (append to `coordination/HANDOFFS.md` when done)
Agent · Task · Status · Files changed · Public interfaces · Dependencies · Tests actually run · Known limitations · Commit · Who can proceed.

## Token discipline
Read minimal files. Edit files directly; don't paste source into chat. No speculative features, no drive-by refactors. Keep docs/handoffs terse. Stop when your task is done.

## Final report format (chat)
1 Task ID + status · 2 Summary · 3 Files changed · 4 Tests executed · 5 Dependencies/blockers · 6 Handoff info · 7 Commit/PR. Max 15 lines.
