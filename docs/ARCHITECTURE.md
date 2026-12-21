# Architecture (owner: AI 1)

## 1. Layers
- `src/shared` — types, constants, pure logic (`DateUtil`), `Signal`, remote names, manifests. No game state.
- `src/server` — authoritative services. Bootstrap `Main.server.luau` loads `ServiceManifest.Server` in order: `require` all → `Init(registry)` all → `Start(registry)` all. Never call other services at require-time.
- `src/client` — controllers + UI. Presentation only; holds a read-only `PlayerView` cache fed by server events.
- `tests/` — in-repo test runner and mocks (mapped to `ServerStorage.Tests`).

## 2. Data flow
Client input → RemoteFunction (via `RemoteGuard`: rate-limit, validate, pcall) → service validates against Profile → service mutates **its own** section via `ProfileStore.Update` → `SectionChanged` → `StateSyncService` builds `PlayerView` delta → `State_Delta` to that player only.
Cross-system effects use service APIs or `Signal`s, never direct profile writes.

## 3. Profile (see `shared/Types.luau`)
Sections and their **single writer**: `Time`→TimeService · `Character`→CharacterService · `Finance`→EconomyService · `Career`→EmploymentService · `Flags`→DecisionService (EffectRunner) · `World`→WorldService · `Npcs`→NpcService · `Decisions`→DecisionService · `Meta`/`schemaVersion`→SaveService. `ProfileStore.Update(player, section, writerName, fn)` rejects other writers. Reads via `ProfileStore.Get` (treat as read-only).

## 4. Time (manual — no real-time clock, D-004)
Time moves only when the player presses **Age Up** (`Time_Advance(months)`, where `months` must be one of `Constants.ADVANCE_STEPS` = {1, 12}: +1 month or +1 year) or a decision effect `AdvanceTime{months}` calls `TimeService.Advance(player, months, "Choice")`. There is no Heartbeat accumulator, speed setting or timer.
`Advance` steps **one month at a time**: update `Time.date`, then `MonthAdvanced:FireSync(player, date)` (handlers run to completion in the same frame and must not yield), then `YearAdvanced:FireSync` when the new month is 1. Salary, rent and decision rolls therefore resolve in order, month by month.
If any service sets a pause (`SetPaused(player, reason, true)`, e.g. DecisionService with `"Decision"` when an event becomes pending) the loop stops after that month and returns `stoppedBy = "Decision"` with the months actually advanced. While paused, `Advance` is rejected with `PAUSED`. Reaching `Constants.MVP_MAX_AGE` returns `END_OF_CONTENT`. Requests above `Constants.MAX_ADVANCE_MONTHS` are clamped. Handler order within a month is not a contract; handlers must be independent.

## 5. Persistence
DataStore key `slot/<userId>/<slotId>`, value = envelope `{ v, savedAt, lock = {jobId, until}, data = Profile }`. `UpdateAsync` only, 3 retries with backoff, session lock to prevent dupe loads, size check (< 3.5 MB), `schemaVersion` + migration table (`SaveService.Migrations[n]`) for forward compat. Autosave: on `YearAdvanced`, after each decision outcome (min 60 s apart, throttled), and on `PlayerRemoving`/`BindToClose`. Saves run in their own thread (`task.spawn`), never inside a `FireSync` handler. No client data is ever saved.

## 6. World
Code-first: city generated at server start from `CityData` (building defs, positions) by `CityBuilder` — nothing hand-placed in a `.rbxl` (not versioned). Rendering approach (D-001): flat top-down Roblox world, fixed overhead camera, avatar walking, ScreenGui UI. Doors use `ProximityPrompt`; server re-checks distance (`Constants.INTERACT_MAX_DISTANCE`) before any enter/interact.
`World.worldId` (default `"Hometown"`) is reserved so future worlds = additional `CityData` sets, not rewrites.

## 7. Interactions
`InteractionService` holds a provider registry: `RegisterProvider(targetType, { GetOptions, Execute })`. World registers Building/Npc providers; Gameplay registers extra actions (e.g. job board) — no cross-module edits needed.

## 8. Security checklist (QA enforces)
Typed/ranged args · rate limit · server-side distance & state checks · server rolls all randomness · money/stat changes only via services · time advances only via `TimeService.Advance`, and the client may only pick an allowed step size from `ADVANCE_STEPS` · text input filtered with `TextService:FilterStringAsync` before showing to others · no `loadstring`, no secrets · remotes return `Result`, never raw errors.

## 9. Performance
Static buildings = few parts, anchored, `CanQuery=false` where possible. NPCs are data-first; spawn visual models only for the player's current location, cap ~12. UI: reuse frames, no per-frame tweens on lists, touch targets ≥ 44px, safe-area aware. Deltas not snapshots. A 12-month Advance runs 12 synchronous month steps in one frame: keep handlers cheap.

## 10. Testing reality
Agents cannot run Studio. Tiers: (a) pure-logic tests (`DateUtil`, effect/condition evaluators, migrations, month-stepping) via `tests/Runner`; (b) mock-based service tests; (c) human Studio playtests from AI 5's checklist. Reports must state which tier was run.
