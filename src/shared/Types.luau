--!strict
-- Owner: AI 1. Public data shapes (see docs/API_CONTRACTS.md). Breaking changes need an approved proposal.
local Types = {}

export type Result<T> = { ok: true, value: T } | { ok: false, code: string, error: string }

export type GameDate = { year: number, month: number } -- month 1..12
export type StatName = "health" | "happiness" | "smarts" | "looks" | "morality"
export type Stats = { health: number, happiness: number, smarts: number, looks: number, morality: number }
export type CharacterOptions = { firstName: string, lastName: string, gender: string, portraitId: number }

-- ===== Profile (authoritative, server-only, saved). One writer service per section. =====
export type LedgerEntry = { date: GameDate, amount: number, reason: string }
export type JobHistoryEntry = { jobId: string, from: GameDate, to: GameDate? }
export type NpcState = {
	id: string, firstName: string, lastName: string, birth: GameDate,
	jobId: string?, homeId: string, relationship: number, alive: boolean,
}
export type PendingDecision = { decisionId: string, issuedAt: number }

export type Profile = {
	schemaVersion: number,
	Meta: { slotId: number, createdAt: number, lastSaved: number, characterId: string? }, -- characterId: unique per character (CharacterService.Create); nil only on legacy saves, SaveService assigns one on load
	Time: { date: GameDate },                                                 -- writer: TimeService (manual time, no speed)
	Character: { firstName: string, lastName: string, gender: string, portraitId: number, birth: GameDate, stats: Stats }, -- CharacterService
	Finance: { money: number, ledger: { LedgerEntry } },                      -- EconomyService (ledger capped at 50)
	Career: { jobId: string?, monthsInJob: number, history: { JobHistoryEntry } }, -- EmploymentService
	Flags: { [string]: boolean },                                             -- DecisionService (EffectRunner)
	World: { worldId: string, locationId: string },                           -- WorldService
	Npcs: { [string]: NpcState },                                             -- NpcService
	Decisions: { lastSeen: { [string]: number }, pending: PendingDecision? }, -- DecisionService (lastSeen = month index)
}

-- ===== Client-visible projections (what remotes send) =====
export type LocationView = { id: string, name: string, kind: string, inside: boolean }
export type JobView = { jobId: string, title: string, monthlySalary: number, monthsInJob: number }
export type PlayerView = {
	slotId: number,
	firstName: string, lastName: string, gender: string, portraitId: number,
	age: number, date: GameDate, paused: boolean, -- paused = Age Up blocked (e.g. decision pending)
	stats: Stats, money: number, job: JobView?, location: LocationView,
}
export type StateDelta = { [string]: any } -- shallow: only changed top-level PlayerView keys
export type SlotSummary = { slotId: number, empty: boolean, name: string?, age: number?, date: GameDate?, money: number?, lastSaved: number? }
export type NpcView = { id: string, name: string, age: number, jobTitle: string?, relationship: number }
export type InteractionOption = { id: string, label: string, enabled: boolean, reason: string? } -- enabled=false only for true impossibilities (wrong place, busy), never for age/skill
export type InteractionResult =
	{ kind: "Dialogue", npcName: string, lines: { string } }
	| { kind: "OpenJobBoard", buildingId: string }
	| { kind: "Message", text: string }
-- Freedom with consequences (D-013): every job can be attempted; the server shows odds and warnings instead of locking it.
export type JobListing = {
	jobId: string, title: string, monthlySalary: number, legalAge: number,
	hireChancePct: number, -- server-computed, HIRE_CHANCE_FLOOR_PCT..100
	warnings: { string }, -- e.g. "Under the legal working age: your parents and school will notice"
}
export type ApplicationResult = { hired: boolean, message: string }
export type DecisionOption = { id: string, label: string, enabled: boolean, reason: string? }
export type DecisionPrompt = { decisionId: string, title: string, body: string, options: { DecisionOption } }
export type DecisionOutcome = { text: string }
export type Notification = { kind: string, text: string } -- kind: "Info" | "Good" | "Bad"
export type AdvanceResult = {
	monthsAdvanced: number, requested: number,
	stoppedBy: "Done" | "Decision", -- Decision = a pending decision interrupted the advance
	date: GameDate, age: number,
}

-- ===== Data-driven definitions (content lives in server data modules) =====
-- Conditions choose WHICH events appear (context); they never lock the player's own actions.
export type Condition =
	{ type: "MinAge", value: number } | { type: "MaxAge", value: number }
	| { type: "HasFlag", flag: string } | { type: "NotFlag", flag: string }
	| { type: "MinMoney", value: number } | { type: "HasJob" } | { type: "NoJob" }
	| { type: "MinStat", stat: StatName, value: number }
export type Effect =
	{ type: "AddMoney", amount: number } | { type: "AddStat", stat: StatName, amount: number }
	| { type: "SetFlag", flag: string, value: boolean }
	| { type: "AdjustRelationship", npcId: string, amount: number }
	| { type: "AdvanceTime", months: number } -- a choice that costs time (1..Constants.MAX_ADVANCE_MONTHS)
	| { type: "QuitJob" } -- e.g. an authority forces the player out of an underage job
export type DecisionOptionDef = { id: string, label: string, requires: { Condition }?, effects: { Effect }, resultText: string }
export type DecisionDef = {
	id: string, title: string, body: string, weight: number, cooldownMonths: number,
	conditions: { Condition }, options: { DecisionOptionDef },
}
export type BuildingDef = { id: string, name: string, kind: string, position: Vector3, size: Vector3, jobIds: { string } }
-- legalAge: below it the job is still allowed but odds drop and underage consequences apply. preferredStats: shortfalls lower the odds (never a lock).
export type JobDef = { id: string, title: string, buildingId: string, monthlySalary: number, legalAge: number, preferredStats: { [string]: number }?, hireChance: number }

return Types
