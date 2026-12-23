# API Contracts v0.3 (owner: AI 1)

Status: **DRAFT-APPROVED by AI 1; decisions D-001/D-003/D-004/D-006/D-010/D-011/D-013 approved by the Creative Director; contracts become binding for mocks at A-002.** See changelog at the end. Types: `src/shared/Types.luau`. All service calls are server-side unless stated. `Result<T>` = `{ok=true,value}` | `{ok=false,code,error}`. Error codes UPPER_SNAKE (e.g. `BAD_ARGS, RATE_LIMITED, NOT_ALLOWED, NOT_FOUND, INSUFFICIENT_FUNDS, TOO_FAR, NO_PROFILE, PAUSED, END_OF_CONTENT, SERVER_ERROR`). Per D-013, `NOT_ALLOWED` is only for true impossibilities (wrong place, busy, not your target), **never for age, stat or skill**.
Signals use `shared/Signal` (`:Connect(fn)`, `:Fire(...)` async, `:FireSync(...)` sync). "Player" = Roblox `Player`.

## 1. ProfileStore — owner AI3 — consumers: all server services
| Function | Returns | Notes |
|---|---|---|
| `Get(player)` | `Profile?` | Read-only by convention. nil = no active slot. |
| `Update(player, section, writer, fn)` | `Result<true>` | `fn(sectionTable)` mutates in place; rejected unless `writer` is the section's owner (table in ProfileStore). Fires `SectionChanged`. |
| `Attach(player, profile)` / `Detach(player): Profile?` | `()` / profile | Called by SaveService/CharacterService only. Attach fires `Loaded`. Detach fires `Unloading` first. |
| `IsActive(player)` | boolean | |
Signals: `Loaded(player)`, `Unloading(player)`, `SectionChanged(player, sectionName)`.

## 2. Server services
**TimeService (AI2):** `GetDate(player): GameDate` · `GetAge(player): number` · `Advance(player, months:int 1..MAX_ADVANCE_MONTHS, source:"Button"|"Choice"): Result<AdvanceResult>` · `SetPaused(player, reason:string, paused:boolean)` · `IsPaused(player): boolean`. Time is **manual**: no clock, timer or speed. For `source="Button"`, `months` must be in `Constants.ADVANCE_STEPS` ({1, 12}) else `BAD_ARGS`. `Advance` steps one month at a time (see ARCHITECTURE §4): sets `Time.date`, fires `MonthAdvanced(player, date)` with `FireSync`, and `YearAdvanced(player, date)` with `FireSync` when the new month is 1. Stops early when paused (`stoppedBy="Decision"`). Errors: `PAUSED` (a pause reason is active), `END_OF_CONTENT` (age ≥ `MVP_MAX_AGE`), `NO_PROFILE`, `BAD_ARGS`. Handlers of these signals must not yield. Writes `Time` only.

**CharacterService (AI3):** `Create(player, slotId, options:CharacterOptions): Result<PlayerView>` (validates name length/charset, gender ∈ Constants.GENDERS, portrait range; filters name; rolls stats; builds profile from `ProfileTemplate` (age `START_AGE`=1); seeds NPCs via `NpcService.SeedForNewProfile`; `ProfileStore.Attach`) · `AddStat(player, stat:StatName, amount:number)` (clamps 0..100) · `GetStats(player): Stats`.
Stat drift on `YearAdvanced` is owned here.

**EconomyService (AI3):** `GetMoney(player)` · `AddMoney(player, amount>0, reason): Result<number>` · `Spend(player, amount>0, reason): Result<number>` (`INSUFFICIENT_FUNDS`) · `MoveOut(player): Result<true>` (sets flag `LivesIndependently`; allowed at any age; if age < `LEGAL_WORK_AGE` it sets flag `MovedOutTooYoung` to trigger consequence decisions). Charges rent each `MonthAdvanced` **only while flag `LivesIndependently` is set**; the flag is set automatically when age reaches `RENT_START_AGE`. Rent shortfall sets/clears `BehindOnRent` via `DecisionService.SetFlag`; money floors at 0. Ledger capped at 50. Registers Building option `MoveOut` on `Home` with InteractionService.

**EmploymentService (AI3):** `GetListings(player, buildingId): Result<{JobListing}>` (each listing has server-computed `hireChancePct` and `warnings`) · `Apply(player, jobId): Result<ApplicationResult>` (server rolls hire using `hireChance` × age factor × stat factor, never below `HIRE_CHANCE_FLOOR_PCT`; requires only being inside that building via `WorldService.GetLocation`; **no age or stat lock**) · `Quit(player): Result<true>` · `GetCurrentJob(player): JobView?`. Pays salary through `EconomyService.AddMoney` on every `MonthAdvanced`. **Underage consequences:** while employed below the job's `legalAge`, each month it sets flag `UnderageWorker` (via `DecisionService.SetFlag`), applies stat penalties (happiness, smarts, health via `CharacterService.AddStat`) and lowers relationships with `parent_1`/`parent_2` (via `NpcService.AdjustRelationship`); magnitudes live in data (`server/Data/Jobs.luau`). Follow-up events come from decisions keyed on those flags. Job data: `server/Data/Jobs.luau` (AI3).

**WorldService (AI2):** `GetBuilding(id): BuildingDef?` · `GetBuildings(): {BuildingDef}` · `GetLocation(player): LocationView` · `Enter(player, buildingId): Result<LocationView>` (checks character distance ≤ `INTERACT_MAX_DISTANCE`, building interactive) · `Exit(player): Result<LocationView>`. Signal: `LocationChanged(player, locationId)`. City data in `server/Data/CityData.luau` (AI2).

**NpcService (AI2):** `SeedForNewProfile(player)` (writes `Npcs`: fixed ids `parent_1`, `parent_2`, `sibling_1` at Home, plus 5 others) · `GetNpcsAt(player, locationId): {NpcView}` · `GetNpc(player, npcId): NpcView?` · `Talk(player, npcId): Result<InteractionResult>` (kind `Dialogue`) · `AdjustRelationship(player, npcId, amount): Result<number>` (clamp −100..100). NPC aging/job changes on `YearAdvanced`. NPC data in `server/Data/Npcs.luau`.

**InteractionService (AI2):** `RegisterProvider(targetType:string, provider)` where `provider = { GetOptions(player, targetId): {InteractionOption}, Execute(player, targetId, optionId): Result<InteractionResult> }` · `GetOptions(player, targetType, targetId): Result<{InteractionOption}>` · `Execute(player, targetType, targetId, optionId): Result<InteractionResult>`. Must verify target exists and player is within range/at location.
Default providers — AI2: Building (`Enter`, `Exit`), Npc (`Talk`). AI3 registers Building extras `ViewJobs` (returns `OpenJobBoard`) from EmploymentService and `MoveOut` (on `Home`) from EconomyService.

**DecisionService (AI3):** `SetFlag(player, flag, value)` · `HasFlag(player, flag): boolean` · `ApplyEffects(player, {Effect})` (EffectRunner; calls Economy/Character/Npc/Employment APIs; `AdvanceTime` calls `TimeService.Advance(player, months, "Choice")`; `QuitJob` calls `EmploymentService.Quit`) · `EvaluateConditions(player, {Condition}): boolean` · `Choose(player, decisionId, optionId): Result<DecisionOutcome>` (must match `Decisions.pending`; re-checks `requires`; clears pending and `SetPaused(player,"Decision",false)`). On `MonthAdvanced`: if no pending, roll weighted eligible decision (context-gated by age/flags; cooldown via `lastSeen`; tuned to ~1 per game year; flag-triggered consequence events get higher weight) → set pending → `TimeService.SetPaused(player,"Decision",true)` → fire `Decision_Prompt`. Defs: `server/Data/Decisions.luau`. Randomness server-only. Runs inside `FireSync`: no yielding.

**SaveService (AI3):** `ListSlots(player): Result<{SlotSummary}>` · `LoadSlot(player, slotId): Result<PlayerView>` · `DeleteSlot(player, slotId): Result<true>` · `Save(player): Result<true>` · `NewSlotAvailable(player, slotId): boolean`. Handles session lock, migrations, autosave (on `YearAdvanced`, after decisions, throttled; saves in own thread), BindToClose. **Addendum (G-002, merged):** `Save` is manual and skips the write if the last write was <5 s ago. Error codes: `NOT_FOUND` empty slot · `NOT_ALLOWED` locked by another live server / newer-version save / slot in play / refused overwrite · `SERVER_ERROR` damaged data or store unreachable. A session may overwrite a stored record only if it is empty or has the same `Meta.characterId` (legacy records without one: same `Meta.createdAt`) and no other live server holds its lock; otherwise the save is refused and the player notified. Outside Studio there is no in-memory fallback: with the DataStore unreachable, list/load fail and `NewSlotAvailable` returns false, so `CharacterService.Create` is blocked. Delete writes a tombstone and is refused for a slot in play. `StateSyncService.Refresh(player)`, `ProfileStore.ValidateProfile/IsSerializable` and `Unloading(player, profile)` are additive G-001 interfaces.

**StateSyncService (AI3):** `BuildView(player): PlayerView?` · on `Loaded` fires `State_Snapshot`; on `SectionChanged` fires `State_Delta` with changed keys. `Notify(player, kind, text)` helper (fires `Notify`).

## 3. Remotes (client→server `RemoteFunction`, all bound with `RemoteGuard`, all return `Result`)
| Remote | Args (validated) | Returns | Bound by |
|---|---|---|---|
| `Slots_List` | — | `{SlotSummary}` | SaveService |
| `Slots_Create` | `slotId:int 1..3, options:table` | `PlayerView` | CharacterService |
| `Slots_Load` | `slotId:int 1..3` | `PlayerView` | SaveService |
| `Slots_Delete` | `slotId:int 1..3` | `true` | SaveService |
| `Save_Now` | — | `true` | SaveService |
| `Time_Advance` | `months:int 1..12` (guard shape) and handler requires `months ∈ Constants.ADVANCE_STEPS` ({1, 12}) else `BAD_ARGS` | `AdvanceResult` | TimeService |
| `World_Enter` | `buildingId:string≤32` | `LocationView` | WorldService |
| `World_Exit` | — | `LocationView` | WorldService |
| `Interact_GetOptions` | `targetType:string≤16, targetId:string≤32` | `{InteractionOption}` | InteractionService |
| `Interact_Execute` | `targetType, targetId, optionId:string≤32` | `InteractionResult` | InteractionService |
| `Jobs_GetListings` | `buildingId:string≤32` | `{JobListing}` | EmploymentService |
| `Jobs_Apply` | `jobId:string≤32` | `ApplicationResult` | EmploymentService |
| `Jobs_Quit` | — | `true` | EmploymentService |
| `Decision_Choose` | `decisionId, optionId:string≤32` | `DecisionOutcome` | DecisionService |

Server→client `RemoteEvent`: `State_Snapshot(PlayerView)` · `State_Delta(StateDelta)` · `Notify(Notification)` · `Decision_Prompt(DecisionPrompt)`. Client treats all as display data only. Name → text for NPCs/players shown to others must be filtered.

## 4. Client controllers (AI4)
**StateController:** `GetView(): PlayerView?` · signals `Changed(view, changedKeys)`, `Snapshot(view)`. Subscribes to State events. **ScreenController:** `Show(name, params)`, `Hide(name)`, `IsOpen(name)`. **NotificationController:** `Push(kind, text)`. **CameraController:** `SetMode("TopDown"|"Menu")`. Client calls remotes via `Remotes.Get(name):InvokeServer(...)`, always handling `ok=false` (show `error`). The HUD has two Age Up buttons, **+1 Month** (`Time_Advance(1)`) and **+1 Year** (`Time_Advance(12)`); both are disabled while `PlayerView.paused` and show the `AdvanceResult` (e.g. "Interrupted by an event"). The job board shows each listing's `hireChancePct` and `warnings` and **never greys out a job because of age or skill** (D-013).

## 5. Change process
Proposal in `coordination/HANDOFFS.md`: existing → proposed · reason · affected agents · compatibility risk · migration. AI 1 approves/denies; breaking changes bump contract version and `Constants.SCHEMA_VERSION` if saves are affected.

## 6. Changelog
**v0.3 (2026-12-20, D-013 freedom with consequences):** removed hard age/stat locks. `JobDef.minAge`/`minStats` → `legalAge`/`preferredStats`; `JobListing.eligible/reason` → `hireChancePct/warnings`; added `Effect.QuitJob`, `EconomyService.MoveOut`, fixed NPC ids `parent_1/parent_2/sibling_1`, flags `UnderageWorker`, `LivesIndependently`, `MovedOutTooYoung`; `WORK_MIN_AGE` → `LEGAL_WORK_AGE` (consequence threshold, not a lock), added `HIRE_CHANCE_FLOOR_PCT`. No saves exist yet, so no migration.
**v0.2.1 (2026-12-20, D-010):** `Time_Advance` takes `months` ∈ `Constants.ADVANCE_STEPS` ({1, 12}); player picks +1 month or +1 year; `ADVANCE_BUTTON_MONTHS` removed.
**v0.2 (2026-12-20, D-003/D-004):** removed `Time_SetSpeed`, `TimeService.SetSpeed`, `Time.speed`, `PlayerView.speed`; added `Time_Advance`, `TimeService.Advance`, `AdvanceResult`, `AdvanceTime` effect, `Signal:FireSync`; start age 1. No saves exist yet, so no migration; `SCHEMA_VERSION` stays 1.
**v0.3.1 (2026-12-23, G-002):** additive, no schema bump: optional `Profile.Meta.characterId: string` written by `CharacterService.Create`; SaveService contract addendum (error codes, overwrite rule, fallback behaviour).
