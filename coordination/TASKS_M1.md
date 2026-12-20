# M1 Task Specifications (owner: AI 1) — contracts v0.3
Common handoff requirements: use CLAUDE.md handoff format. Common required tests: state tier (pure/mock/needs-human). Branch: `agent/<role>/<task-id>`. Base: `integration`.
**Time is manual (D-004, D-010):** no real-time ticks anywhere; time moves only via `TimeService.Advance` (player picks +1 month or +1 year). Characters start at age 1 (D-003).
**Freedom with consequences (D-013):** never lock a player action by age/stat/skill. Show odds and warnings, then apply real consequences.

### G-001 — ProfileStore + CharacterService + StateSyncService
Agent AI3 · P0 · READY. Objective: authoritative profile container, character creation, client state sync.
Owned: `src/server/Services/{ProfileStore,CharacterService,StateSyncService}.luau`, `src/server/Data/CharacterData.luau`.
Deps: none (NpcService.SeedForNewProfile optional-call: `TryGet`). Interfaces: Contracts §1, CharacterService, StateSync, `Slots_Create`, events.
Acceptance: section-writer enforcement; Create validates all inputs & filters names; character starts age 1 with $0; stats clamped; Snapshot on load, Delta on change; PlayerView matches Types.
Tests: pure tests for validation/clamp/writer-enforcement (ask AI5 runner); document Studio checks.

### G-002 — SaveService
AI3 · P0 · TODO (needs G-001 Attach/Detach). Owned: `Services/SaveService.luau`.
Objective: slots, UpdateAsync, retries, session lock, size guard, migrations table, autosave (on `YearAdvanced` + after decisions, throttled, own thread), BindToClose.
Interfaces: Contracts SaveService, `Slots_List/Load/Delete`, `Save_Now`. Acceptance: round-trip equals original profile; lock prevents dual-load; failure never corrupts existing slot; Studio-without-API-access degrades gracefully (in-memory fallback flagged).
Tests: serialize/migrate pure tests; DataStore calls via injectable store interface.

### G-003 — EconomyService + EmploymentService
AI3 · P1 · READY (mock TimeService signals, ProfileStore). Owned: `Services/{EconomyService,EmploymentService}.luau`, `Data/Jobs.luau`.
Acceptance: salary paid on **every** `MonthAdvanced` (a +1 Year press fires 12); rent charged each month only while flag `LivesIndependently` is set (auto-set at `RENT_START_AGE`, or by `MoveOut` at any age; `MoveOut` registered as a Home option); **no age or stat locks on any job**: `Apply` works at any age, hire odds = `hireChance` × age factor × stat factor, floored at `HIRE_CHANCE_FLOOR_PCT`; `GetListings` returns `hireChancePct` + `warnings`; underage employment (age < job `legalAge`) each month sets flag `UnderageWorker`, applies happiness/smarts/health penalties and lowers `parent_1`/`parent_2` relationship (values in `Data/Jobs.luau`); `MoveOut` below `LEGAL_WORK_AGE` sets `MovedOutTooYoung`; ledger cap 50; money floors at 0 and sets `BehindOnRent`. Handlers must not yield.
Remotes: `Jobs_GetListings/Apply/Quit`. Registers `ViewJobs` and `MoveOut` options with InteractionService (soft dependency).

### G-004 — DecisionService + EffectRunner + starter content
AI3 · P1 · READY (mocks). Owned: `Services/DecisionService.luau`, `Data/Decisions.luau`.
Acceptance: **≥16 decisions** (≥6 ages 1–12, ≥4 ages 13–17, ≥6 ages 18+) **plus ≥4 consequence events** keyed on flags `UnderageWorker` / `MovedOutTooYoung` (e.g. parents confront you, a social worker visits and forces you out via `QuitJob`, you talk your way out), all with conditions; weighted pick (flag-triggered consequence events weighted high); cooldowns; tuned to about one decision per game year (rolls happen per month); pending persisted in profile (survives save/load); sets/clears pause `"Decision"` so Age Up is interrupted; `Choose` rejects wrong/stale ids; effects applied only through service APIs incl. `AdvanceTime` and `QuitJob`; flags gate ≥3 follow-up events. Runs inside `FireSync`: no yielding.
Remote: `Decision_Choose`. Event: `Decision_Prompt`.

### W-001 — TimeService
AI2 · P0 · READY (mock ProfileStore from `tests/mocks/`). Owned: `Services/TimeService.luau`, `tests/mocks/MockProfileStore.luau`.
Objective: manual time per ARCHITECTURE §4. Acceptance: `Advance` steps month by month, `MonthAdvanced`/`YearAdvanced` via `FireSync`; stops early when paused and reports `stoppedBy`; rejects with `PAUSED` / `END_OF_CONTENT` / `NO_PROFILE` / `BAD_ARGS`; clamps to `MAX_ADVANCE_MONTHS`; `Time_Advance(months)` bound via RemoteGuard (`Is.Int(1,12)`) and the handler rejects any `months` not in `ADVANCE_STEPS` with `BAD_ARGS`; no timers or Heartbeat loops; state cleaned on Unloading.
Tests: month-stepping as a pure function (year rollover, pause mid-advance, age cap, +1 month vs +1 year) exposed for AI5 runner.

### W-002 — CityData + CityBuilder + WorldService
AI2 · P0 · READY (D-001 accepted). Owned: `Services/WorldService.luau`, `World/CityBuilder.luau`, `Data/CityData.luau`.
Acceptance: 6 locations generated from data; ProximityPrompts on doors (no hardcoded logic in prompt — it triggers client UI via `Interact_*`); Enter/Exit server-validated by distance; Town Hall placeholder non-interactive; mobile-friendly sizes; part count budget < 400.
Remotes: `World_Enter`, `World_Exit`.

### W-003 — NpcService + NPC data
AI2 · P1 · READY (mocks). Owned: `Services/NpcService.luau`, `Data/Npcs.luau`.
Acceptance: 8 NPCs seeded per profile into `Npcs` with fixed ids `parent_1`, `parent_2`, `sibling_1` (at Home) plus 5 others; yearly aging + occasional job change on `YearAdvanced`; `Talk` returns 2–4 dialogue lines varying by relationship (and by player age: child vs adult wording); relationship clamped; deterministic seed per profile; visual NPC models spawned only for player's current location (cap 12).

### W-004 — InteractionService + default providers
AI2 · P1 · TODO (needs W-002). Owned: `Services/InteractionService.luau`. Acceptance: provider registry per contract; unknown/forged targets → `NOT_FOUND`; range/location checks only (never age/skill); remotes bound via RemoteGuard.

### U-001 — UI foundation
AI4 · P0 · READY. Owned: `src/client/**` (Controllers, UI/Theme, UI/Components, Mocks). Deliver: Theme (palette, type scale, spacing, safe-area; flat high-contrast per D-012), reusable components (Button, Panel, Modal, ProgressBar, List), the four controllers per Contracts §4, `Mocks/MockState.luau` (valid PlayerView, age 1), CameraController top-down.
Acceptance: works at 360×640 and 1920×1080; touch targets ≥ 44px; no server logic.

### U-002 .. U-006 — Screens (all AI4, TODO until U-001 COMPLETED)
U-002 main menu & 3-slot screen (`Slots_*`) · U-003 character creation (`Slots_Create`, client pre-validation only cosmetic) · U-004 HUD: name/age/date/money/5 stats, **two Age Up buttons "+1 Month" (`Time_Advance(1)`) and "+1 Year" (`Time_Advance(12)`)**, disabled while `paused`, shows `AdvanceResult` feedback incl. interruption, toast notifications · U-005 interaction menu (`Interact_*`, incl. Home "Move out"), dialogue panel, job board (`Jobs_*`): shows `hireChancePct` and `warnings`, **never disables a job for age/skill** · U-006 decision modal (`Decision_Prompt`/`Decision_Choose`).
Acceptance each: handles `ok=false` visibly; no loading dead-ends; developed against mocks, then verified on real remotes at integration.

### Q-001 — Test runner + QA plan
AI5 · P0 · READY. Owned: `tests/**` (except mocks owned by creators), `docs/`-independent `tests/QA_PLAN.md`. Deliver: dependency-free runner (`describe/it/expect`) runnable in Studio command bar and, optionally, a CLI runtime if human approves; tests for `DateUtil`, `Signal` (including `FireSync` ordering and error isolation), `ProfileTemplate` (starts age 1), `RemoteGuard.Is`; QA plan + human playtest checklist template.

### Q-002 — Remote/security audit · Q-003 — Save integrity tests · Q-004 — M1 E2E sign-off
AI5 · TODO. Q-002 audits every remote against §3 and ARCHITECTURE §8 (incl. `Time_Advance` rejects any months other than 1 or 12, cannot Age Up while paused, cannot skip a pending decision, hire odds are server-computed and a client cannot influence them), files findings as blockers/issues. Q-003 fuzzes save/load, migration, lock, size. Q-004 runs/coordinates human playtest on candidate build (age 1 → 30), including a 5-year-old taking a job and moving out early, and issues pass/fail report required before INTEGRATED.

### A-002 / A-003 (AI1)
A-002 freeze contracts v1.0 (all Creative Director decisions are in); answer proposals. A-003 review PRs, merge to `integration`, verify API compatibility, request QA, mark INTEGRATED.
