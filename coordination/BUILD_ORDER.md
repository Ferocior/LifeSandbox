# Build Order (owner: AI 1) — what to build first, and why
Read this after your role file. It tells you what is needed first, what can run in parallel, and the world-ready rules every task must follow.

## 1. Order of work
Work is built in **vertical slices** so there is something playable early. Within a slice, tasks with the same number can run in parallel (separate sessions and branches are fine when files differ).

| Step | Slice | Tasks (agent) | Why this comes now |
|---|---|---|---|
| 1 | **Foundations** (start now, all parallel) | **G-001** ProfileStore + Character + StateSync (AI3) · **W-001** TimeService (AI2) · **U-001** UI foundation (AI4) · **Q-001** test runner (AI5) | G-001 is the critical path: every service reads/writes the profile. W-001 produces the month signals economy and decisions listen to. U-001 unblocks all screens. Q-001 gives everyone a test tier. W-001/U-001 develop against approved mocks until G-001 lands. |
| 2 | **Walking skeleton** | **U-002** menu + slots · **U-003** character creation · **U-004** HUD with Age Up buttons (all AI4) | First human playtest: create a character, see the HUD, press Age Up, watch age change. Proves G-001 + W-001 + UI end to end. |
| 3 | **Persistence early** | **G-002** SaveService (AI3) → **Q-003** save tests (AI5) | Locks the save format before more sections exist, so later systems never fight migrations. Critical path. |
| 4 | **The world** | **W-002** city + WorldService → **W-004** InteractionService (AI2) · **W-003** NPCs (AI2) · **U-005** interaction menu, dialogue, job board (AI4) | Walk the city, enter buildings, talk to family and neighbors. |
| 5 | **Life systems** | **G-003** economy + employment · **G-004** decisions + consequence events (AI3) · **U-006** decision modal (AI4) | Jobs with odds and consequences (D-013), rent, decisions that interrupt Age Up. These need time (step 1), NPCs (step 4) and the profile. |
| 6 | **Harden + ship M1** | **Q-002** security audit · **A-003** integration (AI1) · **Q-004** end-to-end sign-off (AI5) | Only after the systems exist. |

Per-agent order: **AI2** W-001 → W-002 → W-003 → W-004. **AI3** G-001 → G-002 → G-003 → G-004 (G-003 and G-004 can be separate sessions in parallel once G-001 is COMPLETED). **AI4** U-001 → U-002 → U-003 → U-004 → U-005 → U-006. **AI5** Q-001 → Q-003 (after G-002) → Q-002 → Q-004.

A task whose dependency is not yet COMPLETED and merged into `integration` uses the approved mock, or is recorded as a blocker. Do not invent substitutes.

## 2. World-ready rules (D-014)
More worlds and timelines will come later (M6). We do **not** build them now, but from the first line of M1 code every agent follows these rules so that a new world is data, not a rewrite:
1. **No hardcoded world.** Never write `"Hometown"` or a building/NPC/job id in service logic. Services read `Profile.World.worldId`. The only place the default appears is `Constants.DEFAULT_WORLD_ID`, used by `ProfileTemplate` for new games.
2. **World content is keyed by worldId.** Every `server/Data/*` module (`CityData`, `Npcs`, `Jobs`, `Decisions`, `CharacterData`) returns `{ [worldId]: definitions }`, e.g. `CityData.Hometown = {...}`. Services look content up with the profile's `worldId`; an unknown worldId returns a clear error (`NOT_FOUND`), never a crash.
3. **World-specific flags and ids are namespaced** with the lowercase world id when they only make sense in one world (e.g. `hometown_wallet_returned`). Generic life flags (`UnderageWorker`, `BehindOnRent`) stay global.
4. **No scattered magic numbers.** Tunables live in `Constants` or in data, so legal age, rent, currency and similar values can later move into a per-world rules table.
5. **City is built per world** into its own folder (`Workspace.Worlds.<worldId>`) and can be unloaded and rebuilt; never assume one global city.
6. **The client has no city knowledge.** Building lists, names, jobs and NPCs always come from the server; never hardcode "Cafe" or any location in UI.
7. **Saves already carry `World.worldId`;** migrations must keep it. Do not add world selection, travel or a second world before M6.

QA checks rules 1, 2 and 6 in Q-002 and again in the M2 world-readiness audit.

## 3. If you are unsure
Ask AI 1 through `coordination/HANDOFFS.md`. Do not expand scope to "prepare for" future features beyond these rules.
