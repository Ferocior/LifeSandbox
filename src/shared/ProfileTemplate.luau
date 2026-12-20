--!strict
-- Owner: AI 1. Empty profile skeleton. CharacterService fills Character on creation.
local Constants = require(script.Parent.Constants)
local Types = require(script.Parent.Types)

local ProfileTemplate = {}

function ProfileTemplate.New(slotId: number, nowUnix: number): Types.Profile
	local start = Constants.START_DATE
	return {
		schemaVersion = Constants.SCHEMA_VERSION,
		Meta = { slotId = slotId, createdAt = nowUnix, lastSaved = nowUnix },
		Time = { date = { year = start.year, month = start.month } },
		Character = {
			firstName = "", lastName = "", gender = "NonBinary", portraitId = 1,
			birth = { year = start.year - Constants.START_AGE, month = start.month },
			stats = { health = 50, happiness = 50, smarts = 50, looks = 50, morality = 50 },
		},
		Finance = { money = Constants.START_MONEY, ledger = {} },
		Career = { jobId = nil, monthsInJob = 0, history = {} },
		Flags = {},
		World = { worldId = Constants.DEFAULT_WORLD_ID, locationId = "Home" }, -- worldId: future worlds are data (D-014)
		Npcs = {},
		Decisions = { lastSeen = {}, pending = nil },
	}
end

return ProfileTemplate
