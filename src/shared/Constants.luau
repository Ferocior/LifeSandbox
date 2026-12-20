--!strict
-- Owner: AI 1. Shared tunables. Add values via AI 1 only.
return table.freeze({
	SCHEMA_VERSION = 1,
	SLOT_COUNT = 3,
	START_DATE = table.freeze({ year = 2025, month = 1 }),
	START_AGE = 1, -- characters begin as 1-year-olds (DECISIONS D-003)
	START_MONEY = 0,
	STAT_MIN = 0,
	STAT_MAX = 100,
	-- Time is manual (D-004): it moves only on an Age Up press or a decision's AdvanceTime effect.
	ADVANCE_STEPS = table.freeze({ 1, 12 }), -- Age Up sizes the player may pick, in months: +1 month or +1 year (D-010)
	MAX_ADVANCE_MONTHS = 24, -- hard cap for any single Advance call (including AdvanceTime effects)
	MVP_MAX_AGE = 30, -- first-version content ends here; Advance returns END_OF_CONTENT (D-011)
	WORK_MIN_AGE = 16, -- earliest age any job can require
	RENT_START_AGE = 18, -- before this, parents cover housing
	NAME_MIN = 2,
	NAME_MAX = 20,
	GENDERS = table.freeze({ "Female", "Male", "NonBinary" }),
	PORTRAIT_COUNT = 8,
	TARGET_TYPES = table.freeze({ "Building", "Npc" }),
	INTERACT_MAX_DISTANCE = 14, -- studs, server-validated
	AUTOSAVE_MIN_INTERVAL = 60, -- seconds
	REMOTE_RATE_PER_SEC = 8,
	REMOTE_BURST = 16,
})
