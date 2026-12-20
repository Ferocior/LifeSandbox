--!strict
-- Owner: AI 1. Shared tunables. Add values via AI 1 only.
return table.freeze({
	SCHEMA_VERSION = 1,
	SLOT_COUNT = 3,
	START_DATE = table.freeze({ year = 2025, month = 1 }),
	START_AGE = 18, -- MVP: characters begin as adults (see DECISIONS D-003)
	START_MONEY = 500,
	STAT_MIN = 0,
	STAT_MAX = 100,
	-- Real seconds per in-game month, by speed. 0 = paused.
	SPEED_MONTH_SECONDS = table.freeze({ [0] = 0, [1] = 30, [2] = 12, [3] = 4 }),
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
