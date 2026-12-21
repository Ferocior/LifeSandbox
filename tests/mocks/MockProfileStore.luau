--!nonstrict
-- MOCK (owner: AI 2). In-memory stand-in for ProfileStore (API_CONTRACTS section 1). Tests only.
-- Usage: local store = MockProfileStore.new(); store.Attach(player, profile). Any table can be a player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Signal)

local WRITERS = {
	Time = "TimeService",
	Character = "CharacterService",
	Finance = "EconomyService",
	Career = "EmploymentService",
	Flags = "DecisionService",
	World = "WorldService",
	Npcs = "NpcService",
	Decisions = "DecisionService",
	Meta = "SaveService",
	schemaVersion = "SaveService",
}

local MockProfileStore = {}

function MockProfileStore.new()
	local profiles = {}
	local store = {
		Loaded = Signal.new(),
		Unloading = Signal.new(),
		SectionChanged = Signal.new(),
	}

	function store.Get(player)
		return profiles[player]
	end

	function store.IsActive(player)
		return profiles[player] ~= nil
	end

	function store.Update(player, section, writer, fn)
		local profile = profiles[player]
		if not profile then
			return { ok = false, code = "NO_PROFILE", error = "No active profile" }
		end
		if WRITERS[section] ~= writer then
			return { ok = false, code = "NOT_ALLOWED", error = "Writer does not own section" }
		end
		fn(profile[section])
		store.SectionChanged:FireSync(player, section)
		return { ok = true, value = true }
	end

	function store.Attach(player, profile)
		profiles[player] = profile
		store.Loaded:FireSync(player)
	end

	function store.Detach(player)
		local profile = profiles[player]
		if profile then
			store.Unloading:FireSync(player)
			profiles[player] = nil
		end
		return profile
	end

	return store
end

return MockProfileStore
