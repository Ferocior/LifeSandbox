--!nonstrict
-- Owner: AI 3 (G-001). Character creation, stats, yearly stat drift. Sole writer of Profile.Character.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Constants = require(Shared.Constants)
local ProfileTemplate = require(Shared.ProfileTemplate)
local Remotes = require(Shared.Remotes)
local RemoteGuard = require(script.Parent.Parent.Core.RemoteGuard)
local CharacterData = require(script.Parent.Parent.Data.CharacterData)

local WRITER = "CharacterService"
local STAT_NAMES = { "health", "happiness", "smarts", "looks", "morality" } -- mirrors Types.StatName
local CharacterService = {}

local registry
local creating = {} -- [player] = true while a Create is in flight
local rng = Random.new()

local function fail(code, msg)
	return { ok = false, code = code, error = msg }
end

local function clampStat(v)
	return math.clamp(v, Constants.STAT_MIN, Constants.STAT_MAX)
end

local function isFinite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- ===== validation (pure) =====
-- Letters first; then letters, space, apostrophe, hyphen. ASCII only (Assumption: non-Latin names are post-M1).
local function cleanName(v, label)
	if type(v) ~= "string" then
		return nil, label .. " must be text"
	end
	if #v > Constants.NAME_MAX * 4 then
		return nil, label .. " is too long"
	end
	local s = v:match("^%s*(.-)%s*$"):gsub("%s+", " ")
	if #s < Constants.NAME_MIN or #s > Constants.NAME_MAX then
		return nil, ("%s must be %d-%d characters"):format(label, Constants.NAME_MIN, Constants.NAME_MAX)
	end
	if not s:match("^%a[%a '%-]*$") then
		return nil, label .. " may only use letters, spaces, apostrophes and hyphens"
	end
	return s
end

-- Returns Result<CharacterOptions> with trimmed names. Only known fields are copied.
function CharacterService.ValidateOptions(options)
	if type(options) ~= "table" then
		return fail("BAD_ARGS", "options must be a table")
	end
	local first, e1 = cleanName(options.firstName, "First name")
	if not first then
		return fail("BAD_ARGS", e1)
	end
	local last, e2 = cleanName(options.lastName, "Last name")
	if not last then
		return fail("BAD_ARGS", e2)
	end
	if type(options.gender) ~= "string" or table.find(Constants.GENDERS, options.gender) == nil then
		return fail("BAD_ARGS", "Invalid gender")
	end
	local p = options.portraitId
	if type(p) ~= "number" or p ~= math.floor(p) or p < 1 or p > Constants.PORTRAIT_COUNT then
		return fail("BAD_ARGS", "Invalid portrait")
	end
	return { ok = true, value = { firstName = first, lastName = last, gender = options.gender, portraitId = p } }
end

-- Roblox text filter. Returns filtered string or nil on failure (yields).
local function defaultNameFilter(player, text)
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(result) == "string" then
		return result
	end
	return nil
end
local nameFilter = defaultNameFilter

-- TEST HOOK: replace the name filter in pure tests (no TextService outside Studio).
function CharacterService._SetNameFilterForTests(fn)
	nameFilter = fn or defaultNameFilter
end

-- Result<Stats>. Unknown world -> NOT_FOUND (D-014). rngOverride is for tests.
function CharacterService.RollStats(worldId, rngOverride)
	local world = CharacterData[worldId]
	if not world then
		return fail("NOT_FOUND", "No character data for world " .. tostring(worldId))
	end
	local r = rngOverride or rng
	local stats = {}
	for _, name in STAT_NAMES do
		local range = world.statRoll[name]
		stats[name] = range and clampStat(r:NextInteger(range[1], range[2])) or 50
	end
	return { ok = true, value = stats }
end

-- Unique id for one character. SaveService uses it to know a stored record is "the same character" (never overwrite another).
local function newCharacterId()
	local ok, id = pcall(function()
		return HttpService:GenerateGUID(false)
	end)
	if ok and type(id) == "string" and id ~= "" then
		return id
	end
	return ("%d-%d-%d"):format(os.time(), rng:NextInteger(1, 2000000000), rng:NextInteger(1, 2000000000))
end

-- ===== creation =====
local function createInner(player, slotId, options)
	if type(slotId) ~= "number" or slotId ~= math.floor(slotId) or slotId < 1 or slotId > Constants.SLOT_COUNT then
		return fail("BAD_ARGS", "Invalid slot")
	end
	local store = registry.Get("ProfileStore")
	if store.IsActive(player) then
		return fail("NOT_ALLOWED", "A character is already active")
	end
	local save = registry.TryGet("SaveService")
	if save and type(save.NewSlotAvailable) == "function" then
		local okSlot, free = pcall(save.NewSlotAvailable, player, slotId)
		if okSlot and free == false then
			return fail("NOT_ALLOWED", "That slot already has a character")
		end
	end

	local valid = CharacterService.ValidateOptions(options)
	if not valid.ok then
		return valid
	end
	local clean = valid.value
	local first = nameFilter(player, clean.firstName)
	local last = nameFilter(player, clean.lastName)
	if first == nil or last == nil then
		return fail("SERVER_ERROR", "Name check is unavailable, try again")
	end
	if first ~= clean.firstName or last ~= clean.lastName then
		return fail("BAD_ARGS", "That name is not allowed")
	end

	-- the filter yields: re-check the world has not changed under us
	if player.Parent == nil then
		return fail("NO_PROFILE", "Player left")
	end
	if store.IsActive(player) then
		return fail("NOT_ALLOWED", "A character is already active")
	end

	local profile = ProfileTemplate.New(slotId, os.time())
	local rolled = CharacterService.RollStats(profile.World.worldId)
	if not rolled.ok then
		return rolled
	end
	profile.Meta.characterId = newCharacterId() -- extra plain Meta field; Types proposal sent to AI 1 in the G-002 handoff
	local c = profile.Character
	c.firstName, c.lastName, c.gender, c.portraitId = clean.firstName, clean.lastName, clean.gender, clean.portraitId
	c.stats = rolled.value

	local okAttach, err = pcall(store.Attach, player, profile)
	if not okAttach then
		warn("[CharacterService] Attach failed: " .. tostring(err))
		return fail("SERVER_ERROR", "Could not start the character")
	end

	-- NPCs need an attached profile to write into. A failure here is not fatal (Assumption: NpcService may self-heal).
	local npc = registry.TryGet("NpcService")
	if npc and type(npc.SeedForNewProfile) == "function" then
		local okSeed, seeded = pcall(npc.SeedForNewProfile, player)
		if not okSeed or (type(seeded) == "table" and seeded.ok == false) then
			warn("[CharacterService] NPC seeding failed: " .. tostring(okSeed and seeded.error or seeded))
		end
	end

	local sync = registry.TryGet("StateSyncService")
	local view = sync and sync.BuildView(player)
	if not view then
		return fail("SERVER_ERROR", "Character created but view unavailable")
	end
	return { ok = true, value = view }
end

function CharacterService.Create(player, slotId, options)
	if creating[player] then
		return fail("NOT_ALLOWED", "Character creation already in progress")
	end
	creating[player] = true
	local ok, result = pcall(createInner, player, slotId, options)
	creating[player] = nil
	if not ok then
		warn("[CharacterService] Create failed: " .. tostring(result))
		return fail("SERVER_ERROR", "Internal error")
	end
	return result
end

-- ===== stats =====
-- Result<number> (new value). Clamped to STAT_MIN..STAT_MAX.
function CharacterService.AddStat(player, stat, amount)
	if type(stat) ~= "string" or table.find(STAT_NAMES, stat) == nil or not isFinite(amount) then
		return fail("BAD_ARGS", "AddStat: bad arguments")
	end
	local newValue
	local res = registry.Get("ProfileStore").Update(player, "Character", WRITER, function(c)
		newValue = clampStat(c.stats[stat] + amount)
		c.stats[stat] = newValue
	end)
	if not res.ok then
		return res
	end
	return { ok = true, value = newValue }
end

-- Copy of the player's Stats, or nil when there is no active profile.
function CharacterService.GetStats(player)
	local profile = registry.Get("ProfileStore").Get(player)
	if not profile then
		return nil
	end
	return table.clone(profile.Character.stats)
end

-- ===== yearly drift (runs inside TimeService's FireSync: must not yield) =====
local function onYearAdvanced(player)
	local store = registry.Get("ProfileStore")
	local profile = store.Get(player)
	local world = profile and CharacterData[profile.World.worldId]
	if not world then
		return
	end
	store.Update(player, "Character", WRITER, function(c)
		for _, name in STAT_NAMES do
			local range = world.yearlyDrift[name]
			if range then
				c.stats[name] = clampStat(c.stats[name] + rng:NextInteger(range[1], range[2]))
			end
		end
	end)
end
CharacterService._OnYearAdvanced = onYearAdvanced -- exposed for pure tests

function CharacterService.Init(reg)
	registry = reg
end

function CharacterService.Start(reg)
	local time = reg.TryGet("TimeService")
	if time and time.YearAdvanced then
		time.YearAdvanced:Connect(onYearAdvanced) -- Assumption: TimeService exposes Signal field YearAdvanced(player, date)
	else
		warn("[CharacterService] TimeService.YearAdvanced unavailable: stat drift disabled until W-001 is merged")
	end
	local okRemote, remote = pcall(Remotes.Get, "Slots_Create")
	if okRemote then
		RemoteGuard.BindFunction(remote, "Slots_Create", {
			RemoteGuard.Is.Int(1, Constants.SLOT_COUNT),
			RemoteGuard.Is.Table(),
		}, function(player, slotId, options)
			return CharacterService.Create(player, slotId, options)
		end)
	else
		warn("[CharacterService] Slots_Create remote missing")
	end
	Players.PlayerRemoving:Connect(function(player)
		creating[player] = nil
	end)
end

return CharacterService
