# M1 Task Specifications (owner: AI 1)
Common handoff requirements: use CLAUDE.md handoff format. Common required tests: state tier (pure/mock/needs-human). Branch: `agent/<role>/<task-id>`. Base: `integration`.

### G-001 — ProfileStore + CharacterService + StateSyncService
Agent AI3 · P0 · READY. Objective: authoritative profile container, character creation, client state sync.
Owned: `src/server/Services/{ProfileStore,CharacterService,StateSyncService}.luau`, `src/server/Data/CharacterData.luau`.
Deps: none (NpcService.SeedForNewProfile optional-call: `TryGet`). Interfaces: Contracts §1, CharacterService, StateSync, `Slots_Create`, events.
Acceptance: section-writer enforcement; Create validates all inputs & filters names; stats clamped; Snapshot on load, Delta on change; PlayerView matches Types.
Tests: pure tests for validation/clamp/writer-enforcement (ask AI5 runner); document Studio checks.

### G-002 — SaveService
AI3 · P0 · TODO (needs G-001 Attach/Detach). Owned: `Services/SaveService.luau`.
Objective: slots, UpdateAsync, retries, session lock, size guard, migrations table, autosave, BindToClose.
Interfaces: Contracts SaveService, `Slots_List/Load/Delete`, `Save_Now`. Acceptance: round-trip equals original profile; lock prevents dual-load; failure never corrupts existing slot; Studio-without-API-access degrades gracefully (in-memory fallback flagged).
Tests: serialize/migrate pure tests; DataStore calls via injectable store interface.

### G-003 — EconomyService + EmploymentService
AI3 · P1 · READY (mock TimeService signals, ProfileStore). Owned: `Services/{EconomyService,EmploymentService}.luau`, `Data/Jobs.luau`.
Acceptance: monthly rent/salary on `MonthAdvanced`; hire roll server-side; Apply requires being inside the building; listings show eligibility reason; ledger cap 50; no negative money from client paths (rent may cause debt? **No** → sets `BehindOnRent`, money floors at 0).
Remotes: `Jobs_GetListings/Apply/Quit`. Registers `ViewJobs` option with InteractionService (soft dependency).

### G-004 — DecisionService + EffectRunner + starter content
AI3 · P1 · READY (mocks). Owned: `Services/DecisionService.luau`, `Data/Decisions.luau`.
Acceptance: ≥10 decisions, all with conditions; weighted pick; cooldowns; pending persisted in profile (survives save/load); time paused while pending; `Choose` rejects wrong/stale ids; effects applied only through service APIs; flags gate ≥3 follow-up events.
Remote: `Decision_Choose`. Event: `Decision_Prompt`.

### W-001 — TimeService
AI2 · P0 · READY (mock ProfileStore from `tests/mocks/`). Owned: `Services/TimeService.luau`, `tests/mocks/MockProfileStore.luau`.
Acceptance: accumulator-based ticks, speeds per Constants, reason-based pause, no drift when frame hitches (carry remainder; max 1 tick per frame to prevent catch-up bursts), `Time_SetSpeed` bound via RemoteGuard, stops on Unloading.
Tests: tick math as pure function exposed for AI5 runner.

### W-002 — CityData + CityBuilder + WorldService
AI2 · P0 · READY (D-001 default). Owned: `Services/WorldService.luau`, `World/CityBuilder.luau`, `Data/CityData.luau`.
Acceptance: 6 locations generated from data; ProximityPrompts on doors (no hardcoded logic in prompt — it triggers client UI via `Interact_*`); Enter/Exit server-validated by distance; Town Hall placeholder non-interactive; mobile-friendly sizes; part count budget < 400.
Remotes: `World_Enter`, `World_Exit`.

### W-003 — NpcService + NPC data
AI2 · P1 · READY (mocks). Owned: `Services/NpcService.luau`, `Data/Npcs.luau`.
Acceptance: 8 NPCs seeded per profile into `Npcs`; yearly aging + occasional job change; `Talk` returns 2–4 dialogue lines varying by relationship; relationship clamped; deterministic seed per profile; visual NPC models spawned only for player's current location (cap 12).

### W-004 — InteractionService + default providers
AI2 · P1 · TODO (needs W-002). Owned: `Services/InteractionService.luau`. Acceptance: provider registry per contract; unknown/forged targets → `NOT_FOUND`; range/location checks; remotes bound via RemoteGuard.

### U-001 — UI foundation
AI4 · P0 · READY. Owned: `src/client/**` (Controllers, UI/Theme, UI/Components, Mocks). Deliver: Theme (palette, type scale, spacing, safe-area), reusable components (Button, Panel, Modal, ProgressBar, List), the four controllers per Contracts §4, `Mocks/MockState.luau` (valid PlayerView), CameraController top-down.
Acceptance: works at 360×640 and 1920×1080; touch targets ≥ 44px; no server logic.

### U-002 .. U-006 — Screens (all AI4, TODO until U-001 COMPLETED)
U-002 main menu & 3-slot screen (`Slots_*`) · U-003 character creation (`Slots_Create`, client pre-validation only cosmetic) · U-004 HUD: name/age/date/money/5 stats, speed buttons (`Time_SetSpeed`), toast notifications · U-005 interaction menu (`Interact_*`), dialogue panel, job board (`Jobs_*`) · U-006 decision modal (`Decision_Prompt`/`Decision_Choose`).
Acceptance each: handles `ok=false` visibly; no loading dead-ends; developed against mocks, then verified on real remotes at integration.

### Q-001 — Test runner + QA plan
AI5 · P0 · READY. Owned: `tests/**` (except mocks owned by creators), `docs/`-independent `tests/QA_PLAN.md`. Deliver: dependency-free runner (`describe/it/expect`) runnable in Studio command bar and, optionally, a CLI runtime if human approves; tests for `DateUtil`, `Signal`, `ProfileTemplate`, `RemoteGuard.Is`; QA plan + human playtest checklist template.

### Q-002 — Remote/security audit · Q-003 — Save integrity tests · Q-004 — M1 E2E sign-off
AI5 · TODO. Q-002 audits every remote against §3 and ARCHITECTURE §8, files findings as blockers/issues. Q-003 fuzzes save/load, migration, lock, size. Q-004 runs/coordinates human playtest on candidate build and issues pass/fail report required before INTEGRATED.

### A-002 / A-003 (AI1)
A-002 freeze contracts v1.0 after Creative Director review; answer proposals. A-003 review PRs, merge to `integration`, verify API compatibility, request QA, mark INTEGRATED.
