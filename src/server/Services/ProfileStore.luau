--!nonstrict
-- Owner: AI 3 (G-001). Authoritative in-memory Profile container (docs/API_CONTRACTS.md section 1).
-- Single-writer enforcement per section; all mutations are atomic (work on a copy, swap in on success).
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Signal = require(Shared.Signal)

local ProfileStore = {}

-- section -> the only service name allowed to write it (ARCHITECTURE section 3)
local SECTION_WRITERS = table.freeze({
	Time = "TimeService",
	Character = "CharacterService",
	Finance = "EconomyService",
	Career = "EmploymentService",
	Flags = "DecisionService",
	World = "WorldService",
	Npcs = "NpcService",
	Decisions = "DecisionService",
	Meta = "SaveService",
})
ProfileStore.SectionWriters = SECTION_WRITERS

local STAT_NAMES = { "health", "happiness", "smarts", "looks", "morality" }
local MAX_DEPTH = 12

-- Signals. Loaded/Unloading use Fire (handlers may yield). Unloading(player, profile) passes the profile as an
-- extra arg so a yielding handler (SaveService) keeps it after Detach. SectionChanged uses FireSync: handlers MUST NOT yield.
ProfileStore.Loaded = Signal.new()
ProfileStore.Unloading = Signal.new()
ProfileStore.SectionChanged = Signal.new()

local profiles = {} -- [player] = Profile

local function fail(code, msg)
	return { ok = false, code = code, error = msg }
end

local function deepCopy(v, depth)
	if type(v) ~= "table" then
		return v
	end
	if depth > MAX_DEPTH then
		error("table too deep")
	end
	local out = {}
	for k, x in v do
		out[k] = deepCopy(x, depth + 1)
	end
	return out
end

-- Saved data must be plain: string/number(finite)/boolean, string-keyed or dense-array tables, valid UTF-8, no metatables.
local function serializable(v, depth, path)
	local t = type(v)
	if t == "boolean" then
		return true
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return false, path .. " is NaN/inf"
		end
		return true
	elseif t == "string" then
		if utf8.len(v) == nil then
			return false, path .. " is not valid UTF-8"
		end
		return true
	elseif t == "table" then
		if depth > MAX_DEPTH then
			return false, path .. " is too deep (or cyclic)"
		end
		if getmetatable(v) ~= nil then
			return false, path .. " has a metatable"
		end
		local count, strKeys, intKeys = 0, 0, 0
		for k in v do
			count += 1
			if type(k) == "string" then
				strKeys += 1
			elseif type(k) == "number" and k == math.floor(k) and k >= 1 then
				intKeys += 1
			else
				return false, path .. " has an invalid key type"
			end
		end
		if strKeys > 0 and intKeys > 0 then
			return false, path .. " mixes string and number keys"
		end
		if intKeys > 0 then
			for i = 1, count do
				if v[i] == nil then
					return false, path .. " is a sparse array"
				end
			end
		end
		for k, x in v do
			local ok, why = serializable(x, depth + 1, path .. "." .. tostring(k))
			if not ok then
				return false, why
			end
		end
		return true
	end
	return false, path .. " has unsupported type " .. t
end

function ProfileStore.IsSerializable(value)
	return serializable(value, 0, "value")
end

local function validDate(d)
	return type(d) == "table" and type(d.year) == "number" and type(d.month) == "number" and d.month >= 1 and d.month <= 12
end

-- Structural validation of a whole profile (used by Attach; SaveService should call it on loaded data too).
function ProfileStore.ValidateProfile(profile)
	if type(profile) ~= "table" then
		return false, "profile is not a table"
	end
	if type(profile.schemaVersion) ~= "number" then
		return false, "schemaVersion missing"
	end
	for section in SECTION_WRITERS do
		if type(profile[section]) ~= "table" then
			return false, "section missing: " .. section
		end
	end
	if not validDate(profile.Time.date) then
		return false, "Time.date invalid"
	end
	local c = profile.Character
	if type(c.firstName) ~= "string" or type(c.lastName) ~= "string" or type(c.gender) ~= "string" or type(c.portraitId) ~= "number" then
		return false, "Character fields invalid"
	end
	if not validDate(c.birth) then
		return false, "Character.birth invalid"
	end
	if type(c.stats) ~= "table" then
		return false, "Character.stats missing"
	end
	for _, s in STAT_NAMES do
		local x = c.stats[s]
		if type(x) ~= "number" or x ~= x or x < 0 or x > 100 then
			return false, "stat invalid: " .. s
		end
	end
	local money = profile.Finance.money
	if type(money) ~= "number" or money ~= money or money == math.huge or money == -math.huge then
		return false, "Finance.money invalid"
	end
	if type(profile.World.worldId) ~= "string" or type(profile.World.locationId) ~= "string" then
		return false, "World invalid"
	end
	if type(profile.Meta.slotId) ~= "number" then
		return false, "Meta.slotId invalid"
	end
	return serializable(profile, 0, "profile")
end

function ProfileStore.Get(player)
	return profiles[player]
end

function ProfileStore.IsActive(player)
	return profiles[player] ~= nil
end

-- Called by SaveService / CharacterService only. Errors on misuse (invalid profile, already attached).
function ProfileStore.Attach(player, profile)
	if player == nil then
		error("ProfileStore.Attach: player is nil", 2)
	end
	local ok, why = ProfileStore.ValidateProfile(profile)
	if not ok then
		error("ProfileStore.Attach: invalid profile: " .. tostring(why), 2)
	end
	if profiles[player] ~= nil then
		error("ProfileStore.Attach: player already has an active profile (Detach first)", 2)
	end
	profiles[player] = profile
	ProfileStore.Loaded:Fire(player)
end

-- Fires Unloading first (profile still readable), then removes it. Returns the profile, or nil if none.
function ProfileStore.Detach(player)
	local profile = profiles[player]
	if profile == nil then
		return nil
	end
	ProfileStore.Unloading:Fire(player, profile)
	profiles[player] = nil
	return profile
end

-- fn(sectionCopy) mutates the section. Atomic: if fn errors or leaves non-serializable data, nothing changes.
-- The live section table keeps its identity; its contents are replaced on success.
function ProfileStore.Update(player, section, writer, fn)
	if type(section) ~= "string" or type(writer) ~= "string" or type(fn) ~= "function" then
		return fail("BAD_ARGS", "Update: bad arguments")
	end
	local owner = SECTION_WRITERS[section]
	if owner == nil then
		return fail("BAD_ARGS", "Update: unknown section " .. section)
	end
	if writer ~= owner then
		return fail("NOT_ALLOWED", ("%s may not write section %s (owner: %s)"):format(writer, section, owner))
	end
	local profile = profiles[player]
	if profile == nil then
		return fail("NO_PROFILE", "No active profile")
	end
	local live = profile[section]
	local okCopy, working = pcall(deepCopy, live, 0)
	if not okCopy then
		return fail("SERVER_ERROR", "Update: section could not be copied")
	end
	local ok, err = pcall(fn, working)
	if not ok then
		warn(("[ProfileStore] %s update of %s failed: %s"):format(writer, section, tostring(err)))
		return fail("SERVER_ERROR", "Update failed")
	end
	if profiles[player] ~= profile then
		return fail("NO_PROFILE", "Profile changed during update")
	end
	local okS, why = serializable(working, 0, section)
	if not okS then
		warn(("[ProfileStore] %s update of %s rejected: %s"):format(writer, section, tostring(why)))
		return fail("SERVER_ERROR", "Update produced invalid data")
	end
	for k in live do
		live[k] = nil
	end
	for k, v in working do
		live[k] = v
	end
	ProfileStore.SectionChanged:FireSync(player, section)
	return { ok = true, value = true }
end

function ProfileStore.Start()
	-- Safety net: never leak a profile if a player leaves. SaveService saves from the Unloading signal.
	Players.PlayerRemoving:Connect(function(player)
		ProfileStore.Detach(player)
	end)
end

return ProfileStore
