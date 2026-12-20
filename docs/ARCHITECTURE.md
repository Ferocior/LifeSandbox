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

## 4. Time
TimeService runs one accumulator per active profile (Heartbeat). Tick = 1 month; seconds-per-month from `Constants.SPEED_MONTH_SECONDS`. Fires `MonthAdvanced(player, date)` then, on month 1, `YearAdvanced`. Pausing is reason-based (`SetPaused(player, reason, bool)`), e.g. `"Decision"`, `"Menu"`. Subscribers order within a tick is not guaranteed; handlers must be independent.

## 5. Persistence
DataStore key `slot/<userId>/<slotId>`, value = envelope `{ v, savedAt, lock = {jobId, until}, data = Profile }`. `UpdateAsync` only, 3 retries with backoff, session lock to prevent dupe loads, size check (< 3.5 MB), `schemaVersion` + migration table (`SaveService.Migrations[n]`) for forward compat. Autosave: every 12 game months (min 60 s apart) and on `PlayerRemoving`/`BindToClose`. No client data is ever saved.

## 6. World
Code-first: city generated at server start from `CityData` (building defs, positions) by `CityBuilder` — nothing hand-placed in a `.rbxl` (not versioned). Rendering approach **proposed D-001**: flat top-down Roblox world, fixed overhead camera, avatar walking, ScreenGui UI. Doors use `ProximityPrompt`; server re-checks distance (`Constants.INTERACT_MAX_DISTANCE`) before any enter/interact.
`World.worldId` (default `"Hometown"`) is reserved so future worlds = additional `CityData` sets, not rewrites.

## 7. Interactions
`InteractionService` holds a provider registry: `RegisterProvider(targetType, { GetOptions, Execute })`. World registers Building/Npc providers; Gameplay registers extra actions (e.g. job board) — no cross-module edits needed.

## 8. Security checklist (QA enforces)
Typed/ranged args · rate limit · server-side distance & state checks · server rolls all randomness · money/stat changes only via services · text input filtered with `TextService:FilterStringAsync` before showing to others · no `loadstring`, no secrets · remotes return `Result`, never raw errors.

## 9. Performance
Static buildings = few parts, anchored, `CanQuery=false` where possible. NPCs are data-first; spawn visual models only for the player's current location, cap ~12. UI: reuse frames, no per-frame tweens on lists, touch targets ≥ 44px, safe-area aware. Deltas not snapshots.

## 10. Testing reality
Agents cannot run Studio. Tiers: (a) pure-logic tests (`DateUtil`, effect/condition evaluators, migrations) via `tests/Runner`; (b) mock-based service tests; (c) human Studio playtests from AI 5's checklist. Reports must state which tier was run.
