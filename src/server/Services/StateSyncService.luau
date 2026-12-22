--!nonstrict
-- Owner: AI 3 (G-001). Projects Profile -> PlayerView and pushes State_Snapshot / State_Delta / Notify to the owning player only.
-- Server -> client display data only; the client never writes state.
local Shared = game:GetService("ReplicatedStorage").Shared
local DateUtil = require(Shared.DateUtil)
local Remotes = require(Shared.Remotes)

local StateSyncService = {}

local NOTIFY_KINDS = table.freeze({ "Info", "Good", "Bad" })
local registry
local events = {} -- name -> RemoteEvent
local lastView = {} -- [player] = last PlayerView sent
local flushQueued = {} -- [player] = true

local function copyTable(t)
	local out = {}
	for k, v in t do
		out[k] = type(v) == "table" and copyTable(v) or v
	end
	return out
end

local function equalDeep(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not equalDeep(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function safeCall(svc, method, ...)
	if svc and type(svc[method]) == "function" then
		local ok, result = pcall(svc[method], ...)
		if ok then
			return result
		end
		warn(("[StateSync] %s.%s failed: %s"):format("service", method, tostring(result)))
	end
	return nil
end

-- PlayerView (Types.PlayerView) or nil without an active profile.
function StateSyncService.BuildView(player)
	local profile = registry.Get("ProfileStore").Get(player)
	if not profile then
		return nil
	end
	local c = profile.Character
	local date = profile.Time.date

	local paused = profile.Decisions.pending ~= nil
	if not paused then
		paused = safeCall(registry.TryGet("TimeService"), "IsPaused", player) == true
	end

	local job
	if profile.Career.jobId ~= nil then
		job = safeCall(registry.TryGet("EmploymentService"), "GetCurrentJob", player)
		if job == nil then -- degraded: employment data unavailable
			job = { jobId = profile.Career.jobId, title = profile.Career.jobId, monthlySalary = 0, monthsInJob = profile.Career.monthsInJob }
		end
	end

	local location = safeCall(registry.TryGet("WorldService"), "GetLocation", player)
	if location == nil then -- degraded: WorldService not loaded; the id is all we know
		location = { id = profile.World.locationId, name = profile.World.locationId, kind = "Unknown", inside = false }
	end

	return {
		slotId = profile.Meta.slotId,
		firstName = c.firstName, lastName = c.lastName, gender = c.gender, portraitId = c.portraitId,
		age = DateUtil.AgeAt(c.birth, date),
		date = { year = date.year, month = date.month },
		paused = paused,
		stats = table.clone(c.stats),
		money = profile.Finance.money,
		job = job and copyTable(job) or nil,
		location = copyTable(location),
	}
end

-- A key that became nil (e.g. job after quitting) is sent as `false` (documented in the G-001 handoff).
local function diff(old, new)
	local delta, any = {}, false
	for k, v in new do
		if not equalDeep(old[k], v) then
			delta[k] = v
			any = true
		end
	end
	for k in old do
		if new[k] == nil then
			delta[k] = false
			any = true
		end
	end
	return delta, any
end

local function fire(name, player, payload)
	local ev = events[name]
	if ev then
		ev:FireClient(player, payload)
	end
end

local function sendSnapshot(player)
	local view = StateSyncService.BuildView(player)
	if view then
		lastView[player] = view
		fire("State_Snapshot", player, copyTable(view))
	end
end

local function flush(player)
	flushQueued[player] = nil
	local old = lastView[player]
	local view = StateSyncService.BuildView(player)
	if not old or not view then
		return
	end
	local delta, any = diff(old, view)
	if any then
		lastView[player] = view
		fire("State_Delta", player, delta)
	end
end

-- Coalesced: many SectionChanged in one frame (e.g. a 12-month Age Up) produce one delta.
local function queueFlush(player)
	if flushQueued[player] or not lastView[player] then
		return
	end
	flushQueued[player] = true
	task.defer(flush, player)
end

-- Force a delta check now-ish (call after changing state that is not a Profile section, e.g. TimeService.SetPaused).
function StateSyncService.Refresh(player)
	queueFlush(player)
end

-- kind: "Info" | "Good" | "Bad". Text must already be safe for the recipient (server-authored).
function StateSyncService.Notify(player, kind, text)
	if table.find(NOTIFY_KINDS, kind) == nil or type(text) ~= "string" or text == "" or #text > 200 then
		return { ok = false, code = "BAD_ARGS", error = "Notify: bad arguments" }
	end
	fire("Notify", player, { kind = kind, text = text })
	return { ok = true, value = true }
end

function StateSyncService.Init(reg)
	registry = reg
end

function StateSyncService.Start(reg)
	for _, name in Remotes.Events do
		local ok, ev = pcall(Remotes.Get, name)
		if ok then
			events[name] = ev
		else
			warn("[StateSync] remote event missing: " .. name)
		end
	end
	local store = reg.Get("ProfileStore")
	store.Loaded:Connect(sendSnapshot)
	store.SectionChanged:Connect(function(player)
		queueFlush(player)
	end)
	store.Unloading:Connect(function(player)
		lastView[player] = nil
		flushQueued[player] = nil
	end)
end

return StateSyncService
