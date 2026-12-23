--!nonstrict
-- Owner: AI 3 (G-002). Persistence of Profile to DataStore. Contract: docs/API_CONTRACTS.md section 2 (SaveService).
-- Safety rules: UpdateAsync only; a session may overwrite only a record of the SAME character (Meta.characterId; Meta.createdAt only for legacy records without one) that is not
-- locked by another live server; a failed save never replaces stored data and never drops the in-memory profile;
-- unknown/newer/damaged records are never modified by a load.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Constants = require(Shared.Constants)
local DateUtil = require(Shared.DateUtil)
local Remotes = require(Shared.Remotes)
local RemoteGuard = require(script.Parent.Parent.Core.RemoteGuard)

local SaveService = {}

-- Tunables (Assumption: kept local because shared/Constants is AI 1's; proposal in the G-002 handoff).
local STORE_NAME = "LifeSandboxSlots_v1"
local LOCK_SECONDS = 120
local LOCK_REFRESH_SECONDS = 40
local SAVE_RETRIES = 3
local FINAL_RETRIES = 6 -- unload / shutdown saves try harder
local BACKOFF_SECONDS = 1
local MAX_BYTES = 3500000
local MANUAL_MIN_INTERVAL = 5
local RETRY_INTERVAL = 30
local TICK_SECONDS = 15
local MAX_FINAL_TICKS = 20
local CLOSE_WAIT_SECONDS = 25
local MAX_DEPTH = 12

-- Migrations[n] upgrades a profile table with schemaVersion n to n+1 (mutates the given copy; errors abort the load).
SaveService.Migrations = {}
SaveService.UsingFallback = false

local registry
local store, storeIsFallback = nil, false
local sessions = {} -- [player] = session
local busy = {} -- [player] = true during Load/Delete
local clock = os.time
local sleep = function(s) task.wait(s) end
local schemaOverride

local function fail(code, msg)
	return { ok = false, code = code, error = msg }
end
local function latest()
	return schemaOverride or Constants.SCHEMA_VERSION
end
local function jobId()
	return game.JobId
end
local function keyFor(player, slotId)
	return ("slot/%d/%d"):format(player.UserId, slotId)
end
local function validSlot(slotId)
	return type(slotId) == "number" and slotId == math.floor(slotId) and slotId >= 1 and slotId <= Constants.SLOT_COUNT
end
local function deepCopy(v, depth)
	depth = depth or 0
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
local function notify(player, kind, text)
	local sync = registry and registry.TryGet("StateSyncService")
	if sync then
		pcall(sync.Notify, player, kind, text)
	end
end

-- ===== stores (adapter = plain functions: UpdateAsync(key, fn), GetAsync(key)) =====
-- In-memory store: used for Studio fallback and tests. Values are deep-copied like a real serialization boundary.
function SaveService._NewMemoryStore()
	local data = {}
	local s = { data = data }
	function s.GetAsync(key)
		return deepCopy(data[key])
	end
	function s.UpdateAsync(key, fn)
		local new = fn(deepCopy(data[key]))
		if new ~= nil then
			data[key] = deepCopy(new)
			return deepCopy(new)
		end
		return deepCopy(data[key])
	end
	return s
end

local function wrapDataStore(ds)
	return {
		GetAsync = function(key)
			return (ds:GetAsync(key))
		end,
		UpdateAsync = function(key, fn)
			return (ds:UpdateAsync(key, fn))
		end,
	}
end

-- Test hook / injection point. fallback=true flags "progress is not saved" mode.
function SaveService._SetStore(adapter, fallback)
	store, storeIsFallback = adapter, fallback == true
	SaveService.UsingFallback = storeIsFallback
end
function SaveService._SetClockForTests(fn)
	clock = fn or os.time
end
function SaveService._SetSleepForTests(fn)
	sleep = fn or function(s) task.wait(s) end
end
function SaveService._SetSchemaVersionForTests(n)
	schemaOverride = n
end

-- Lazy: first use probes the DataStore. Outside Studio a failing probe returns nil (never silently falls back).
local function getStore()
	if store then
		return store
	end
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and ds then
		local okProbe = pcall(function()
			return ds:GetAsync("probe")
		end)
		if okProbe then
			store = wrapDataStore(ds)
			return store
		end
	end
	if RunService:IsStudio() then
		warn("[SaveService] DataStore unavailable (enable Studio Access to API Services). Using in-memory store: progress will NOT be saved.")
		SaveService._SetStore(SaveService._NewMemoryStore(), true)
		return store
	end
	return nil
end

-- ===== records =====
-- "empty" | "ok" | "newer" | "corrupt"
local function classify(env)
	if env == nil then
		return "empty"
	end
	if type(env) ~= "table" then
		return "corrupt"
	end
	if env.deleted == true then
		return "empty"
	end
	if type(env.data) ~= "table" then
		return "corrupt"
	end
	local v = env.data.schemaVersion
	if type(v) ~= "number" or v ~= math.floor(v) or v < 1 then
		return "corrupt"
	end
	if v > latest() or (type(env.v) == "number" and env.v > latest()) then
		return "newer"
	end
	return "ok"
end

-- Identity of a character in a stored record. characterId wins when both sides have one; records without one
-- (made before ids existed) fall back to the creation time.
local function sameCharacter(meta, who)
	if type(meta) ~= "table" then
		return false
	end
	if type(who.characterId) == "string" and type(meta.characterId) == "string" then
		return who.characterId == meta.characterId
	end
	return meta.createdAt == who.createdAt
end

local function newCharacterId()
	local ok, id = pcall(function()
		return HttpService:GenerateGUID(false)
	end)
	if ok and type(id) == "string" and id ~= "" then
		return id
	end
	return ("%d-%d"):format(clock(), math.random(1, 2000000000))
end

local function liveForeignLock(env, now)
	local lock = env and env.lock
	return type(lock) == "table" and lock.jobId ~= jobId() and type(lock.expires) == "number" and lock.expires > now
end

-- Runs migrations on a copy. Returns Result<Profile>.
function SaveService.MigrateProfile(data)
	local v = data.schemaVersion
	if type(v) ~= "number" or v ~= math.floor(v) or v < 1 then
		return fail("SERVER_ERROR", "Save data is damaged")
	end
	if v > latest() then
		return fail("NOT_ALLOWED", "This save was made by a newer version of the game")
	end
	while v < latest() do
		local m = SaveService.Migrations[v]
		if type(m) ~= "function" then
			return fail("SERVER_ERROR", "No migration from version " .. v)
		end
		local ok, err = pcall(m, data)
		if not ok then
			warn("[SaveService] migration " .. v .. " failed: " .. tostring(err))
			return fail("SERVER_ERROR", "Save could not be upgraded")
		end
		v += 1
		data.schemaVersion = v
	end
	return { ok = true, value = data }
end

local function summaryFor(slotId, env)
	local kind = classify(env)
	if kind == "empty" then
		return { slotId = slotId, empty = true }
	elseif kind == "newer" then
		return { slotId = slotId, empty = false, name = "Saved by a newer version" }
	elseif kind == "corrupt" then
		return { slotId = slotId, empty = false, name = "Damaged save" }
	end
	local d = env.data
	local okAge, age = pcall(function()
		return DateUtil.AgeAt(d.Character.birth, d.Time.date)
	end)
	return {
		slotId = slotId,
		empty = false,
		name = type(d.Character) == "table" and ((d.Character.firstName or "") .. " " .. (d.Character.lastName or "")) or nil,
		age = okAge and age or nil,
		date = type(d.Time) == "table" and d.Time.date or nil,
		money = type(d.Finance) == "table" and d.Finance.money or nil,
		lastSaved = env.savedAt,
	}
end

-- ===== sessions =====
local function newSession(player, slotId, fromStore, meta)
	local t = clock()
	local s = {
		player = player, slotId = slotId, key = keyFor(player, slotId), fromStore = fromStore, createdAt = meta.createdAt, characterId = meta.characterId,
		saving = false, again = false, dirty = false, gen = 0, queued = false,
		closing = false, profile = nil, lockLost = false, failNotified = false,
		lastSave = fromStore and t or 0, lastWrite = t, lastAttempt = 0, finalTicks = 0,
	}
	sessions[player] = s
	return s
end

-- One write attempt cycle (retries inside). Runs in a yieldable thread. Returns Result<true>.
local function doSave(s)
	local player = s.player
	local profileStore = registry.Get("ProfileStore")
	local profile = s.closing and s.profile or profileStore.Get(player)
	if not profile then
		return fail("NO_PROFILE", "No profile to save")
	end
	local st = getStore()
	if not st then
		s.dirty = true
		return fail("SERVER_ERROR", "Saving is unavailable")
	end
	local t = clock()
	s.lastAttempt = t
	local gen = s.gen
	-- Snapshot synchronously, before any yield, so later mutations cannot tear the saved value.
	local okCopy, copy = pcall(deepCopy, profile)
	if not okCopy then
		return fail("SERVER_ERROR", "Profile could not be copied")
	end
	copy.Meta.lastSaved = t
	local okS, why = profileStore.IsSerializable(copy)
	if not okS then
		warn("[SaveService] refusing to save non-serializable profile: " .. tostring(why))
		return fail("SERVER_ERROR", "Profile is not serializable")
	end
	local okSize, encoded = pcall(function()
		return HttpService:JSONEncode(copy)
	end)
	if not okSize or #encoded >= MAX_BYTES then
		warn("[SaveService] refusing to save: encode failed or profile too large")
		return fail("SERVER_ERROR", "Profile too large to save")
	end

	local refused
	local function fn(old)
		refused = nil
		local now = clock()
		local kind = classify(old)
		if kind == "newer" or kind == "corrupt" then
			refused = kind == "newer" and "newer" or "other"
			return nil
		end
		if kind == "ok" then
			if not sameCharacter(old.data.Meta, s) then
				refused = "other" -- a different character lives in this slot: never overwrite it
				return nil
			end
			if liveForeignLock(old, now) then
				refused = "locked"
				return nil
			end
		end
		local env = { v = latest(), savedAt = now, data = copy }
		if not s.closing then
			env.lock = { jobId = jobId(), expires = now + LOCK_SECONDS }
		end
		return env
	end

	local attempts = s.closing and FINAL_RETRIES or SAVE_RETRIES
	local lastErr
	for i = 1, attempts do
		local ok, err = pcall(st.UpdateAsync, s.key, fn)
		if ok then
			if refused then
				s.lockLost = true
				s.dirty = false
				warn(("[SaveService] save refused for %s (%s); stored data left untouched"):format(s.key, refused))
				notify(player, "Bad", "This character is open elsewhere or was replaced. Progress here can no longer be saved.")
				return fail("NOT_ALLOWED", "Save refused: " .. refused)
			end
			s.lastSave, s.lastWrite, s.failNotified = t, t, false
			if s.gen == gen then
				s.dirty = false
			end
			if not s.closing and profileStore.IsActive(player) then
				profileStore.Update(player, "Meta", "SaveService", function(m)
					m.lastSaved = t
				end)
			end
			return { ok = true, value = true }
		end
		lastErr = err
		if i < attempts then
			sleep(BACKOFF_SECONDS * 2 ^ (i - 1))
		end
	end
	s.dirty = true -- keep the in-memory profile; the tick retries later
	warn(("[SaveService] save failed for %s: %s"):format(s.key, tostring(lastErr)))
	if not s.failNotified and not s.closing then
		s.failNotified = true
		notify(player, "Bad", "Could not save your progress. We will keep trying.")
	end
	return fail("SERVER_ERROR", "Save failed; will retry")
end

local function finishClose(s)
	if s.closing and sessions[s.player] == s and not s.dirty then
		sessions[s.player] = nil
	end
end

-- Coalesced: at most one writer per session; extra requests set `again`.
local function runSave(s)
	if s.saving then
		s.again = true
		return { ok = true, value = true }
	end
	s.saving = true
	local result
	repeat
		s.again = false
		result = doSave(s)
	until not s.again or s.lockLost
	s.saving = false
	finishClose(s)
	return result
end

local function refreshLock(s)
	local st = getStore()
	if not st or s.saving then
		return
	end
	local refused
	local t = clock()
	local function fn(old)
		refused = nil
		if classify(old) ~= "ok" then
			return nil -- nothing stored yet (first save pending) or unreadable: never write from here
		end
		if not sameCharacter(old.data.Meta, s) then
			refused = "other"
			return nil
		end
		if liveForeignLock(old, clock()) then
			refused = "locked"
			return nil
		end
		local env = { v = old.v, savedAt = old.savedAt, data = old.data, lock = { jobId = jobId(), expires = clock() + LOCK_SECONDS } }
		return env
	end
	local ok = pcall(st.UpdateAsync, s.key, fn)
	if ok and refused then
		s.lockLost = true
		notify(s.player, "Bad", "This character is open elsewhere. Progress here can no longer be saved.")
	elseif ok then
		s.lastWrite = t
	end
end

-- Non-yielding: safe inside FireSync handlers. Marks dirty and saves (deferred) once the throttle allows.
local function queueAutosave(player)
	local s = sessions[player]
	if not s or s.closing or s.lockLost then
		return
	end
	s.dirty = true
	s.gen += 1
	if s.queued then
		return
	end
	s.queued = true
	task.defer(function()
		s.queued = false
		if s.dirty and not s.saving and not s.closing and clock() - s.lastSave >= Constants.AUTOSAVE_MIN_INTERVAL then
			task.spawn(runSave, s)
		end
	end)
end

-- Background upkeep: retry dirty saves, refresh locks. Called by the loop started in Start; tests call it directly.
function SaveService._Tick()
	local t = clock()
	for _, s in sessions do
		if not s.saving and not s.lockLost then
			if s.closing then
				s.finalTicks += 1
				if s.dirty and s.finalTicks > MAX_FINAL_TICKS then
					warn("[SaveService] giving up on final save for " .. s.key)
					sessions[s.player] = nil
				elseif s.dirty and t - s.lastAttempt >= RETRY_INTERVAL then
					task.spawn(runSave, s)
				end
			elseif s.dirty and t - s.lastSave >= Constants.AUTOSAVE_MIN_INTERVAL and t - s.lastAttempt >= RETRY_INTERVAL then
				task.spawn(runSave, s)
			elseif t - s.lastWrite >= LOCK_REFRESH_SECONDS then
				task.spawn(refreshLock, s)
			end
		end
	end
end

-- ===== signal handlers =====
local function onLoaded(player)
	if sessions[player] then
		return -- loaded from the store by LoadSlot
	end
	local profile = registry.Get("ProfileStore").Get(player)
	if not profile then
		return
	end
	local s = newSession(player, profile.Meta.slotId, false, profile.Meta)
	if storeIsFallback then
		notify(player, "Bad", "Studio test mode: your progress is NOT being saved.")
	end
	task.defer(function() -- deferred so NPC seeding done by CharacterService.Create is included in the first save
		if sessions[player] == s and not s.closing then
			task.spawn(runSave, s)
		end
	end)
end

local function onUnloading(player, profile)
	local s = sessions[player]
	if not s or s.closing then
		return
	end
	s.closing, s.profile = true, profile
	s.dirty = true
	s.gen += 1
	if s.lockLost then
		sessions[player] = nil
		return
	end
	runSave(s) -- Unloading is fired with Fire: this thread may yield
end

-- ===== public API =====
function SaveService.ListSlots(player)
	local st = getStore()
	if not st then
		return fail("SERVER_ERROR", "Saving is unavailable")
	end
	local out = {}
	for slotId = 1, Constants.SLOT_COUNT do
		local ok, env = pcall(st.GetAsync, keyFor(player, slotId))
		if not ok then
			return fail("SERVER_ERROR", "Could not read saves")
		end
		out[slotId] = summaryFor(slotId, env)
	end
	return { ok = true, value = out }
end

function SaveService.NewSlotAvailable(player, slotId)
	if not validSlot(slotId) then
		return false
	end
	for _, s in sessions do
		if s.player == player and s.slotId == slotId then
			return false
		end
	end
	local st = getStore()
	if not st then
		return false
	end
	local ok, env = pcall(st.GetAsync, keyFor(player, slotId))
	return ok and classify(env) == "empty"
end

local function releaseLock(st, key, who)
	pcall(st.UpdateAsync, key, function(old)
		if classify(old) == "ok" and old.lock and old.lock.jobId == jobId() and sameCharacter(old.data.Meta, who) then
			return { v = old.v, savedAt = old.savedAt, data = old.data }
		end
		return nil
	end)
end

function SaveService.LoadSlot(player, slotId)
	if not validSlot(slotId) then
		return fail("BAD_ARGS", "Invalid slot")
	end
	if busy[player] or sessions[player] or registry.Get("ProfileStore").IsActive(player) then
		return fail("NOT_ALLOWED", "A character is already loaded")
	end
	local st = getStore()
	if not st then
		return fail("SERVER_ERROR", "Saving is unavailable, try again")
	end
	busy[player] = true
	local ok, result = pcall(function()
		local key = keyFor(player, slotId)
		local outcome, loaded
		local function fn(old)
			outcome, loaded = nil, nil
			local kind = classify(old)
			if kind ~= "ok" then
				outcome = kind
				return nil
			end
			if liveForeignLock(old, clock()) then
				outcome = "locked"
				return nil
			end
			outcome = "ok"
			loaded = deepCopy(old.data)
			return { v = old.v, savedAt = old.savedAt, data = old.data, lock = { jobId = jobId(), expires = clock() + LOCK_SECONDS } }
		end
		local lastErr
		local done = false
		for i = 1, SAVE_RETRIES do
			local okCall, err = pcall(st.UpdateAsync, key, fn)
			if okCall then
				done = true
				break
			end
			lastErr = err
			if i < SAVE_RETRIES then
				sleep(BACKOFF_SECONDS * 2 ^ (i - 1))
			end
		end
		if not done then
			warn("[SaveService] load failed: " .. tostring(lastErr))
			return fail("SERVER_ERROR", "Could not reach the save server, try again")
		end
		if outcome == "empty" then
			return fail("NOT_FOUND", "No character in that slot")
		elseif outcome == "locked" then
			return fail("NOT_ALLOWED", "This character is open in another session. Wait a minute and try again.")
		elseif outcome == "newer" then
			return fail("NOT_ALLOWED", "This save was made by a newer version of the game")
		elseif outcome ~= "ok" then
			return fail("SERVER_ERROR", "Save data is damaged. It was not changed.")
		end

		-- Lock is ours now: every failure below must release it. Stored data is never modified by a failed load.
		local who = {
			createdAt = type(loaded.Meta) == "table" and loaded.Meta.createdAt or nil,
			characterId = type(loaded.Meta) == "table" and loaded.Meta.characterId or nil,
		}
		local function abort(res)
			releaseLock(st, key, who)
			return res
		end
		local fromVersion = loaded.schemaVersion
		local migrated = SaveService.MigrateProfile(loaded)
		if not migrated.ok then
			return abort(migrated)
		end
		local profileStore = registry.Get("ProfileStore")
		local valid, why = profileStore.ValidateProfile(loaded)
		if not valid or loaded.Meta.slotId ~= slotId then
			warn("[SaveService] invalid save " .. key .. ": " .. tostring(why or "slot mismatch"))
			return abort(fail("SERVER_ERROR", "Save data is damaged. It was not changed."))
		end
		if player.Parent == nil then
			return abort(fail("NO_PROFILE", "Player left"))
		end
		local legacy = type(loaded.Meta.characterId) ~= "string"
		if legacy then
			loaded.Meta.characterId = newCharacterId() -- upgrade old records; identity falls back to createdAt until saved
		end
		local s = newSession(player, slotId, true, loaded.Meta)
		local okAttach, err = pcall(profileStore.Attach, player, loaded)
		if not okAttach then
			sessions[player] = nil
			warn("[SaveService] attach failed: " .. tostring(err))
			return abort(fail("SERVER_ERROR", "Could not load the character"))
		end
		if loaded.schemaVersion ~= fromVersion or legacy then
			s.dirty = true -- upgraded in memory: persist at the next autosave
		end
		if storeIsFallback then
			notify(player, "Bad", "Studio test mode: your progress is NOT being saved.")
		end
		local sync = registry.TryGet("StateSyncService")
		local view = sync and sync.BuildView(player)
		if not view then
			return fail("SERVER_ERROR", "Character loaded but view unavailable")
		end
		return { ok = true, value = view }
	end)
	busy[player] = nil
	if not ok then
		warn("[SaveService] LoadSlot error: " .. tostring(result))
		return fail("SERVER_ERROR", "Internal error")
	end
	return result
end

function SaveService.DeleteSlot(player, slotId)
	if not validSlot(slotId) then
		return fail("BAD_ARGS", "Invalid slot")
	end
	if busy[player] then
		return fail("NOT_ALLOWED", "Busy")
	end
	for _, s in sessions do
		if s.player == player and s.slotId == slotId then
			return fail("NOT_ALLOWED", "That character is currently in play")
		end
	end
	local st = getStore()
	if not st then
		return fail("SERVER_ERROR", "Saving is unavailable, try again")
	end
	busy[player] = true
	local ok, result = pcall(function()
		local outcome
		local function fn(old)
			outcome = nil
			local kind = classify(old)
			if kind == "empty" then
				outcome = "empty"
				return nil
			elseif kind == "newer" then
				outcome = "newer"
				return nil
			elseif liveForeignLock(old, clock()) then
				outcome = "locked"
				return nil
			end
			outcome = "deleted"
			return { v = latest(), savedAt = clock(), deleted = true } -- tombstone: loads and listings treat it as empty
		end
		local lastErr
		for i = 1, SAVE_RETRIES do
			local okCall, err = pcall(st.UpdateAsync, keyFor(player, slotId), fn)
			if okCall then
				lastErr = nil
				break
			end
			lastErr = err
			if i < SAVE_RETRIES then
				sleep(BACKOFF_SECONDS * 2 ^ (i - 1))
			end
		end
		if lastErr then
			return fail("SERVER_ERROR", "Could not delete, try again")
		end
		if outcome == "deleted" then
			return { ok = true, value = true }
		elseif outcome == "empty" then
			return fail("NOT_FOUND", "That slot is already empty")
		elseif outcome == "locked" then
			return fail("NOT_ALLOWED", "That character is open in another session")
		end
		return fail("NOT_ALLOWED", "This save was made by a newer version and is protected")
	end)
	busy[player] = nil
	if not ok then
		warn("[SaveService] DeleteSlot error: " .. tostring(result))
		return fail("SERVER_ERROR", "Internal error")
	end
	return result
end

-- Manual save. Yields. Within MANUAL_MIN_INTERVAL of the last write it returns ok without writing (data is that fresh).
function SaveService.Save(player)
	local s = sessions[player]
	if not s or s.closing or not registry.Get("ProfileStore").IsActive(player) then
		return fail("NO_PROFILE", "No active character")
	end
	if s.lockLost then
		return fail("NOT_ALLOWED", "This character is open elsewhere; saving is disabled")
	end
	if clock() - s.lastSave < MANUAL_MIN_INTERVAL and s.lastSave > 0 then
		return { ok = true, value = true }
	end
	s.gen += 1
	return runSave(s)
end

function SaveService.Init(reg)
	registry = reg
end

function SaveService.Start(reg)
	local profileStore = reg.Get("ProfileStore")
	profileStore.Loaded:Connect(onLoaded)
	profileStore.Unloading:Connect(onUnloading)
	profileStore.SectionChanged:Connect(function(player, section)
		if section == "Decisions" then
			queueAutosave(player)
		end
	end)
	local time = reg.TryGet("TimeService")
	if time and time.YearAdvanced then
		time.YearAdvanced:Connect(queueAutosave)
	else
		warn("[SaveService] TimeService.YearAdvanced unavailable: no yearly autosave")
	end

	local function bind(name, validators, handler)
		local okRemote, remote = pcall(Remotes.Get, name)
		if okRemote then
			RemoteGuard.BindFunction(remote, name, validators, handler)
		else
			warn("[SaveService] remote missing: " .. name)
		end
	end
	local slotArg = RemoteGuard.Is.Int(1, Constants.SLOT_COUNT)
	bind("Slots_List", {}, function(player) return SaveService.ListSlots(player) end)
	bind("Slots_Load", { slotArg }, function(player, slotId) return SaveService.LoadSlot(player, slotId) end)
	bind("Slots_Delete", { slotArg }, function(player, slotId) return SaveService.DeleteSlot(player, slotId) end)
	bind("Save_Now", {}, function(player) return SaveService.Save(player) end)

	game:BindToClose(function()
		for player, s in sessions do
			if not s.closing then
				local profile = profileStore.Get(player)
				if profile then
					task.spawn(onUnloading, player, profile)
				end
			end
		end
		local waited = 0
		while next(sessions) ~= nil and waited < CLOSE_WAIT_SECONDS do
			task.wait(0.25)
			waited += 0.25
		end
	end)

	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local okTick, err = pcall(SaveService._Tick)
			if not okTick then
				warn("[SaveService] tick failed: " .. tostring(err))
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
end

return SaveService
