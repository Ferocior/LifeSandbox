# API Contracts v0.1 (owner: AI 1)

Status: **DRAFT-APPROVED by AI 1; binding for mocks once Creative Director approves the foundation.** Types: `src/shared/Types.luau`. All service calls are server-side unless stated. `Result<T>` = `{ok=true,value}` | `{ok=false,code,error}`. Error codes UPPER_SNAKE (e.g. `BAD_ARGS, RATE_LIMITED, NOT_ALLOWED, NOT_FOUND, INSUFFICIENT_FUNDS, TOO_FAR, NO_PROFILE, SERVER_ERROR`).
Signals use `shared/Signal` (`:Connect(fn)`, `:Fire(...)`). "Player" = Roblox `Player`.

## 1. ProfileStore — owner AI3 — consumers: all server services
| Function | Returns | Notes |
|---|---|---|
| `Get(player)` | `Profile?` | Read-only by convention. nil = no active slot. |
| `Update(player, section, writer, fn)` | `Result<true>` | `fn(sectionTable)` mutates in place; rejected unless `writer` is the section's owner (table in ProfileStore). Fires `SectionChanged`. |
| `Attach(player, profile)` / `Detach(player): Profile?` | `()` / profile | Called by SaveService/CharacterService only. Attach fires `Loaded`. Detach fires `Unloading` first. |
| `IsActive(player)` | boolean | |
Signals: `Loaded(player)`, `Unloading(player)`, `SectionChanged(player, sectionName)`.

## 2. Server services
**TimeService (AI2):** `GetDate(player): GameDate` · `GetAge(player): number` · `SetSpeed(player, speed:0..3): Result<true>` · `SetPaused(player, reason:string, paused:boolean)` · `IsPaused(player): boolean`. Signals: `MonthAdvanced(player, date)`, `YearAdvanced(player, date)`. Starts on `ProfileStore.Loaded`, stops on `Unloading`. Writes `Time` only.

**CharacterService (AI3):** `Create(player, slotId, options:CharacterOptions): Result<PlayerView>` (validates name length/charset, gender ∈ Constants.GENDERS, portrait range; filters name; rolls stats; builds profile from `ProfileTemplate`; seeds NPCs via `NpcService.SeedForNewProfile`; `ProfileStore.Attach`) · `AddStat(player, stat:StatName, amount:number)` (clamps 0..100) · `GetStats(player): Stats`.
Aging/stat drift on `YearAdvanced` is owned here.

**EconomyService (AI3):** `GetMoney(player)` · `AddMoney(player, amount>0, reason): Result<number>` · `Spend(player, amount>0, reason): Result<number>` (`INSUFFICIENT_FUNDS`). Charges rent each `MonthAdvanced` (sets/clears flag `BehindOnRent` via `DecisionService.SetFlag`). Ledger capped at 50.

**EmploymentService (AI3):** `GetListings(player, buildingId): Result<{JobListing}>` · `Apply(player, jobId): Result<ApplicationResult>` (server rolls hire; requires being inside that building via `WorldService.GetLocation`) · `Quit(player): Result<true>` · `GetCurrentJob(player): JobView?`. Pays salary through `EconomyService.AddMoney` on `MonthAdvanced`. Job data: `server/Data/Jobs.luau` (AI3).

**WorldService (AI2):** `GetBuilding(id): BuildingDef?` · `GetBuildings(): {BuildingDef}` · `GetLocation(player): LocationView` · `Enter(player, buildingId): Result<LocationView>` (checks character distance ≤ `INTERACT_MAX_DISTANCE`, building interactive) · `Exit(player): Result<LocationView>`. Signal: `LocationChanged(player, locationId)`. City data in `server/Data/CityData.luau` (AI2).

**NpcService (AI2):** `SeedForNewProfile(player)` (writes `Npcs`) · `GetNpcsAt(player, locationId): {NpcView}` · `GetNpc(player, npcId): NpcView?` · `Talk(player, npcId): Result<InteractionResult>` (kind `Dialogue`) · `AdjustRelationship(player, npcId, amount): Result<number>` (clamp −100..100). NPC aging/job changes on `YearAdvanced`. NPC data in `server/Data/Npcs.luau`.

**InteractionService (AI2):** `RegisterProvider(targetType:string, provider)` where `provider = { GetOptions(player, targetId): {InteractionOption}, Execute(player, targetId, optionId): Result<InteractionResult> }` · `GetOptions(player, targetType, targetId): Result<{InteractionOption}>` · `Execute(player, targetType, targetId, optionId): Result<InteractionResult>`. Must verify target exists and player is within range/at location.
Default providers — AI2: Building (`Enter`, `Exit`), Npc (`Talk`). AI3 registers Building extra `ViewJobs` (returns `OpenJobBoard`) from EmploymentService.

**DecisionService (AI3):** `SetFlag(player, flag, value)` · `HasFlag(player, flag): boolean` · `ApplyEffects(player, {Effect})` (EffectRunner; calls Economy/Character/Npc APIs) · `EvaluateConditions(player, {Condition}): boolean` · `Choose(player, decisionId, optionId): Result<DecisionOutcome>` (must match `Decisions.pending`; re-checks `requires`). On `MonthAdvanced`: if no pending, roll weighted eligible decision (cooldown via `lastSeen`) → set pending → `TimeService.SetPaused(player,"Decision",true)` → fire `Decision_Prompt`. Defs: `server/Data/Decisions.luau`. Randomness server-only.

**SaveService (AI3):** `ListSlots(player): Result<{SlotSummary}>` · `LoadSlot(player, slotId): Result<PlayerView>` · `DeleteSlot(player, slotId): Result<true>` · `Save(player): Result<true>` · `NewSlotAvailable(player, slotId): boolean`. Handles session lock, migrations, autosave, BindToClose.

**StateSyncService (AI3):** `BuildView(player): PlayerView?` · on `Loaded` fires `State_Snapshot`; on `SectionChanged` fires `State_Delta` with changed keys. `Notify(player, kind, text)` helper (fires `Notify`).

## 3. Remotes (client→server `RemoteFunction`, all bound with `RemoteGuard`, all return `Result`)
| Remote | Args (validated) | Returns | Bound by |
|---|---|---|---|
| `Slots_List` | — | `{SlotSummary}` | SaveService |
| `Slots_Create` | `slotId:int 1..3, options:table` | `PlayerView` | CharacterService |
| `Slots_Load` | `slotId:int 1..3` | `PlayerView` | SaveService |
| `Slots_Delete` | `slotId:int 1..3` | `true` | SaveService |
| `Save_Now` | — | `true` | SaveService |
| `Time_SetSpeed` | `speed:int 0..3` | `true` | TimeService |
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
**StateController:** `GetView(): PlayerView?` · signals `Changed(view, changedKeys)`, `Snapshot(view)`. Subscribes to State events. **ScreenController:** `Show(name, params)`, `Hide(name)`, `IsOpen(name)`. **NotificationController:** `Push(kind, text)`. **CameraController:** `SetMode("TopDown"|"Menu")`. Client calls remotes via `Remotes.Get(name):InvokeServer(...)`, always handling `ok=false` (show `error`).

## 5. Change process
Proposal in `coordination/HANDOFFS.md`: existing → proposed · reason · affected agents · compatibility risk · migration. AI 1 approves/denies; breaking changes bump contract version and `Constants.SCHEMA_VERSION` if saves are affected.
