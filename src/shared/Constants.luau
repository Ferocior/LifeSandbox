--!strict
-- Owner: AI 1. Shared tunables. Add values via AI 1 only.
return table.freeze({
	SCHEMA_VERSION = 1,
	SLOT_COUNT = 3,
	DEFAULT_WORLD_ID = "Hometown", -- the ONLY place the default world id may be written (D-014); services read Profile.World.worldId
	START_DATE = table.freeze({ year = 2025, month = 1 }),
	START_AGE = 1, -- characters begin as 1-year-olds (DECISIONS D-003)
	START_MONEY = 0,
	STAT_MIN = 0,
	STAT_MAX = 100,
	-- Time is manual (D-004): it moves only on an Age Up press or a decision's AdvanceTime effect.
	ADVANCE_STEPS = table.freeze({ 1, 12 }), -- Age Up sizes the player may pick, in months: +1 month or +1 year (D-010)
	MAX_ADVANCE_MONTHS = 24, -- hard cap for any single Advance call (including AdvanceTime effects)
	MVP_MAX_AGE = 30, -- first-version content ends here; Advance returns END_OF_CONTENT (D-011)
	-- Freedom with consequences (D-013): these are NOT locks. Players may attempt anything at any age;
	-- below the "legal" age the odds drop and consequences apply (see GAME_DESIGN).
	LEGAL_WORK_AGE = 16, -- default job `legalAge`; being below it triggers underage-work consequences
	HIRE_CHANCE_FLOOR_PCT = 2, -- a hire roll is never 0%: even a 5-year-old can get lucky
	RENT_START_AGE = 18, -- age at which the player starts living independently by default (flag LivesIndependently)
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
