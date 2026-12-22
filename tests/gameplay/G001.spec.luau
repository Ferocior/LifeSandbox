-- Owner: AI 3. G-001 pure-logic tests (ProfileStore, CharacterService, StateSyncService). Run: bash tests/gameplay/run.sh
-- Mocks below are labeled -- MOCK and only stand in for services owned by other agents (approved contracts).

local CORE = { "ProfileStore", "CharacterService", "StateSyncService" }

local function boot(extra)
	local W = newWorld()
	local names = table.clone(CORE)
	if extra then
		for name, svc in extra do
			W.registry.Register(name, svc) -- registered before boot so Init/Start see them
		end
	end
	W.boot(names)
	W.store = W.registry.Get("ProfileStore")
	W.char = W.registry.Get("CharacterService")
	W.sync = W.registry.Get("StateSyncService")
	W.char._SetNameFilterForTests(function(_, text) return text end)
	return W
end

local GOOD = { firstName = "Mia", lastName = "O'Neil-Smith", gender = "Female", portraitId = 3 }
local function opts(patch)
	local o = table.clone(GOOD)
	for k, v in patch or {} do o[k] = v end
	return o
end
local function newProfile(W, slot)
	local T = W.load("shared/ProfileTemplate")
	local p = T.New(slot or 1, 1000)
	p.Character.firstName, p.Character.lastName = "A", "B"
	return p
end
local function created(W, id)
	local p = W.player(id or 1)
	local r = W.char.Create(p, 1, opts())
	assert(r.ok, "create failed: " .. tostring(r.error))
	W.flush()
	return p, r.value
end

-- ===================== ProfileStore =====================
test("Update rejects non-owner writer, unknown section, bad args, no profile", function()
	local W = boot()
	local p = W.player(1)
	eq(W.store.Update(p, "Character", "CharacterService", function() end).code, "NO_PROFILE")
	W.store.Attach(p, newProfile(W))
	eq(W.store.Update(p, "Character", "EconomyService", function() end).code, "NOT_ALLOWED")
	eq(W.store.Update(p, "Finance", "CharacterService", function() end).code, "NOT_ALLOWED")
	eq(W.store.Update(p, "Nope", "CharacterService", function() end).code, "BAD_ARGS")
	eq(W.store.Update(p, "Character", "CharacterService", "x").code, "BAD_ARGS")
	eq(W.store.Update(p, "Flags", "DecisionService", function() end).ok, true)
	eq(W.store.Update(p, "Meta", "SaveService", function() end).ok, true)
end)

test("Update mutates in place, keeps table identity, fires SectionChanged once", function()
	local W = boot()
	local p = W.player(1)
	local prof = newProfile(W)
	W.store.Attach(p, prof)
	local fin = prof.Finance
	local fired = {}
	W.store.SectionChanged:Connect(function(pl, sec) table.insert(fired, sec) end)
	local r = W.store.Update(p, "Finance", "EconomyService", function(f) f.money += 50 end)
	eq(r.ok, true)
	eq(prof.Finance, fin, "identity")
	eq(fin.money, 50)
	eq(#fired, 1)
	eq(fired[1], "Finance")
end)

test("Update is atomic when fn errors", function()
	local W = boot()
	local p = W.player(1)
	local prof = newProfile(W)
	W.store.Attach(p, prof)
	local fired = 0
	W.store.SectionChanged:Connect(function() fired += 1 end)
	local r = W.store.Update(p, "Finance", "EconomyService", function(f)
		f.money = 999
		error("boom")
	end)
	eq(r.ok, false)
	eq(r.code, "SERVER_ERROR")
	eq(prof.Finance.money, 0)
	eq(fired, 0)
end)

test("Update rejects non-serializable section data and leaves state untouched", function()
	local W = boot()
	local p = W.player(1)
	local prof = newProfile(W)
	W.store.Attach(p, prof)
	local bad = {
		function(f) f.money = 0 / 0 end,
		function(f) f.money = math.huge end,
		function(f) f.extra = function() end end,
		function(f) f.ledger = { [1] = "a", [3] = "c" } end, -- sparse array
		function(f) f.ledger = { 1, x = 2 } end, -- mixed keys
		function(f) f.ledger = { [1.5] = "a" } end,
		function(f) f.ledger = setmetatable({}, {}) end,
		function(f) f.note = "bad \255 utf8" end,
		function(f) local t = {} t.self = t f.cycle = t end,
	}
	for i, fn in bad do
		local r = W.store.Update(p, "Finance", "EconomyService", fn)
		eq(r.ok, false, "case " .. i)
		eq(prof.Finance.money, 0, "state case " .. i)
		eq(prof.Finance.extra, nil, "state case " .. i)
	end
	eq(W.store.Update(p, "Finance", "EconomyService", function(f) f.ledger = { { amount = 1 } } end).ok, true)
end)

test("Attach validates, forbids double attach; Detach fires Unloading with profile", function()
	local W = boot()
	local p = W.player(1)
	local loaded, unloading = 0, nil
	W.store.Loaded:Connect(function() loaded += 1 end)
	W.store.Unloading:Connect(function(pl, prof) unloading = prof; truthy(W.store.IsActive(pl), "still readable") end)
	eq(pcall(W.store.Attach, p, {}), false)
	local bad = newProfile(W)
	bad.Character.stats.health = 101
	eq(pcall(W.store.Attach, p, bad), false)
	eq(W.store.IsActive(p), false)
	local prof = newProfile(W)
	W.store.Attach(p, prof)
	eq(loaded, 1)
	eq(W.store.Get(p), prof)
	eq(pcall(W.store.Attach, p, newProfile(W)), false, "double attach")
	eq(W.store.Detach(p), prof)
	eq(unloading, prof)
	eq(W.store.IsActive(p), false)
	eq(W.store.Get(p), nil)
	eq(W.store.Detach(p), nil)
end)

test("PlayerRemoving detaches active profile", function()
	local W = boot()
	local p = W.player(1)
	W.store.Attach(p, newProfile(W))
	W.PlayerRemoving:Fire(p)
	eq(W.store.IsActive(p), false)
end)

test("Profiles are isolated per player", function()
	local W = boot()
	local a, b = W.player(1), W.player(2)
	W.store.Attach(a, newProfile(W, 1))
	W.store.Attach(b, newProfile(W, 2))
	W.store.Update(a, "Finance", "EconomyService", function(f) f.money = 10 end)
	eq(W.store.Get(b).Finance.money, 0)
end)

-- ===================== CharacterService.ValidateOptions =====================
test("ValidateOptions accepts good input and trims/collapses spaces", function()
	local W = boot()
	local r = W.char.ValidateOptions(opts({ firstName = "  Anna   Maria ", extra = "ignored" }))
	eq(r.ok, true)
	eq(r.value.firstName, "Anna Maria")
	eq(r.value.extra, nil)
end)

test("ValidateOptions rejects bad names, gender, portrait, shape", function()
	local W = boot()
	local bads = {
		"nil", opts({ firstName = "A" }), opts({ firstName = "" }), opts({ firstName = "   " }),
		opts({ firstName = string.rep("a", 21) }), opts({ firstName = string.rep("a", 500) }),
		opts({ lastName = "Smith2" }), opts({ firstName = "<b>x</b>" }), opts({ firstName = "-Ann" }),
		opts({ firstName = "Ann\1x" }), opts({ firstName = 5 }), opts({ lastName = {} }),
		opts({ gender = "Robot" }), opts({ gender = 1 }), opts({ portraitId = 0 }), opts({ portraitId = 9 }),
		opts({ portraitId = 1.5 }), opts({ portraitId = "1" }), opts({ portraitId = 0 / 0 }),
	}
	for i, o in bads do
		eq(W.char.ValidateOptions(o).ok, false, "case " .. i)
		eq(W.char.ValidateOptions(o).code, "BAD_ARGS")
	end
	eq(W.char.ValidateOptions(opts({ firstName = "Al" })).ok, true, "min length")
	eq(W.char.ValidateOptions(opts({ firstName = string.rep("a", 20) })).ok, true, "max length")
end)

-- ===================== Create =====================
test("Create builds age-1, $0, clamped stats, attaches and returns PlayerView", function()
	local W = boot()
	local p, view = created(W)
	local prof = W.store.Get(p)
	eq(view.age, 1)
	eq(view.money, 0)
	eq(view.slotId, 1)
	eq(view.firstName, "Mia")
	eq(view.paused, false)
	eq(view.job, nil)
	eq(view.location.id, "Home")
	eq(prof.World.worldId, W.load("shared/Constants").DEFAULT_WORLD_ID)
	for _, s in { "health", "happiness", "smarts", "looks", "morality" } do
		truthy(view.stats[s] >= 0 and view.stats[s] <= 100, s)
		eq(view.stats[s], prof.Character.stats[s])
	end
	eq(W.store.ValidateProfile(prof), true)
	eq(#W.sentTo("State_Snapshot"), 1)
	eq(W.sentTo("State_Snapshot")[1].payload.age, 1)
end)

test("Create rejects bad slot, bad options, active character; no profile attached on failure", function()
	local W = boot()
	local p = W.player(1)
	eq(W.char.Create(p, 0, opts()).code, "BAD_ARGS")
	eq(W.char.Create(p, 4, opts()).code, "BAD_ARGS")
	eq(W.char.Create(p, 1.5, opts()).code, "BAD_ARGS")
	eq(W.char.Create(p, 1, opts({ firstName = "1" })).code, "BAD_ARGS")
	eq(W.store.IsActive(p), false)
	eq(W.char.Create(p, 1, opts()).ok, true)
	eq(W.char.Create(p, 2, opts()).code, "NOT_ALLOWED")
end)

test("Create name filter: rejects changed names, handles filter outage", function()
	local W = boot()
	local p = W.player(1)
	W.char._SetNameFilterForTests(function(_, t) return string.rep("#", #t) end)
	eq(W.char.Create(p, 1, opts()).code, "BAD_ARGS")
	W.char._SetNameFilterForTests(function() return nil end)
	eq(W.char.Create(p, 1, opts()).code, "SERVER_ERROR")
	eq(W.store.IsActive(p), false)
end)

test("Create blocks concurrent creation for one player", function()
	local W = boot()
	local p = W.player(1)
	local inner
	W.char._SetNameFilterForTests(function(pl, t)
		inner = inner or W.char.Create(pl, 2, opts())
		return t
	end)
	eq(W.char.Create(p, 1, opts()).ok, true)
	eq(inner.code, "NOT_ALLOWED")
	eq(W.store.Get(p).Meta.slotId, 1)
end)

test("Create respects SaveService.NewSlotAvailable and seeds NPCs", function()
	local seeded = 0
	local W = boot({
		-- MOCK of SaveService (G-002) per API_CONTRACTS section 2
		SaveService = { NewSlotAvailable = function(_, slot) return slot ~= 2 end },
		-- MOCK of NpcService (W-003)
		NpcService = { SeedForNewProfile = function() seeded += 1 end },
	})
	local p = W.player(1)
	eq(W.char.Create(p, 2, opts()).code, "NOT_ALLOWED")
	eq(seeded, 0)
	eq(W.char.Create(p, 3, opts()).ok, true)
	eq(seeded, 1)
end)

test("Create survives a failing NpcService and a player who left", function()
	local W = boot({ NpcService = { SeedForNewProfile = function() error("npc down") end } })
	local p = W.player(1)
	eq(W.char.Create(p, 1, opts()).ok, true)
	local gone = W.player(2)
	W.char._SetNameFilterForTests(function(pl, t) pl.Parent = nil return t end)
	eq(W.char.Create(gone, 1, opts()).code, "NO_PROFILE")
	eq(W.store.IsActive(gone), false)
end)

test("Slots_Create remote is bound through RemoteGuard", function()
	local W = boot()
	local remote = W.folder._c.Slots_Create
	truthy(remote.OnServerInvoke, "bound")
	local p = W.player(1)
	eq(remote.OnServerInvoke(p, 9, GOOD).code, "BAD_ARGS")
	eq(remote.OnServerInvoke(p, 1, "x").code, "BAD_ARGS")
	eq(remote.OnServerInvoke(p, 1, GOOD, "extra").code, "BAD_ARGS")
	local r = remote.OnServerInvoke(p, 1, GOOD)
	eq(r.ok, true)
	eq(r.value.age, 1)
end)

-- ===================== Stats =====================
test("RollStats stays in range and unknown world is NOT_FOUND", function()
	local W = boot()
	for _ = 1, 200 do
		local r = W.char.RollStats("Hometown")
		eq(r.ok, true)
		for _, v in r.value do truthy(v >= 0 and v <= 100) end
		truthy(r.value.health >= 40 and r.value.health <= 70, "health range")
	end
	eq(W.char.RollStats("Atlantis").code, "NOT_FOUND")
end)

test("AddStat/GetStats without a profile", function()
	local W = boot()
	local p = W.player(1)
	eq(W.char.AddStat(p, "health", 1).code, "NO_PROFILE")
	eq(W.char.GetStats(p), nil)
end)

test("AddStat clamps and validates", function()
	local W = boot()
	local p = created(W)
	eq(W.char.AddStat(p, "health", 1000).value, 100)
	eq(W.char.AddStat(p, "health", -1000).value, 0)
	eq(W.char.AddStat(p, "smarts", -5).ok, true)
	for _, bad in { { "luck", 1 }, { "health", 0 / 0 }, { "health", math.huge }, { "health", "5" }, { 5, 1 } } do
		eq(W.char.AddStat(p, bad[1], bad[2]).code, "BAD_ARGS")
	end
	eq(W.store.Get(p).Character.stats.health, 0)
	local copy = W.char.GetStats(p)
	copy.health = 77
	eq(W.store.Get(p).Character.stats.health, 0, "copy")
end)

test("Yearly drift keeps stats within 0..100 and never touches morality range 0,0", function()
	local W = boot()
	local p = created(W)
	W.store.Update(p, "Character", "CharacterService", function(c)
		c.stats = { health = 0, happiness = 100, smarts = 100, looks = 0, morality = 42 }
	end)
	for _ = 1, 300 do W.char._OnYearAdvanced(p) end
	local s = W.store.Get(p).Character.stats
	for _, v in s do truthy(v >= 0 and v <= 100) end
	eq(s.morality, 42)
	eq(W.char._OnYearAdvanced(W.player(99)), nil, "no profile is a no-op")
end)

test("Drift is wired to TimeService.YearAdvanced when present", function()
	local connected
	local W = boot({ TimeService = { YearAdvanced = { Connect = function(_, fn) connected = fn end } } })
	truthy(connected, "connected")
end)

-- ===================== StateSyncService =====================
test("Delta contains only changed keys; updates in one frame coalesce", function()
	local W = boot()
	local p = created(W)
	W.sent = {}
	W.char.AddStat(p, "health", -1)
	W.char.AddStat(p, "happiness", -1)
	W.store.Update(p, "Finance", "EconomyService", function(f) f.money = 25 end)
	eq(#W.sentTo("State_Delta"), 0, "deferred")
	W.flush()
	local d = W.sentTo("State_Delta")
	eq(#d, 1)
	eq(d[1].payload.money, 25)
	truthy(d[1].payload.stats, "stats")
	eq(d[1].payload.firstName, nil)
	eq(d[1].payload.date, nil)
	W.flush()
	eq(#W.sentTo("State_Delta"), 1, "no empty delta")
	W.store.Update(p, "Flags", "DecisionService", function(f) f.X = true end)
	W.flush()
	eq(#W.sentTo("State_Delta"), 1, "unchanged view sends nothing")
end)

test("Date change updates age in the delta; cleared job is sent as false", function()
	local W = boot()
	local p = created(W)
	W.sent = {}
	W.store.Update(p, "Time", "TimeService", function(t) t.date = { year = t.date.year + 1, month = t.date.month } end)
	W.flush()
	local d = W.sentTo("State_Delta")[1].payload
	eq(d.age, 2)
	W.store.Update(p, "Career", "EmploymentService", function(c) c.jobId = "x" end) -- no EmploymentService loaded: degraded stub
	W.flush()
	eq(W.sentTo("State_Delta")[2].payload.job.jobId, "x")
	W.store.Update(p, "Career", "EmploymentService", function(c) c.jobId = nil end)
	W.flush()
	eq(W.sentTo("State_Delta")[3].payload.job, false)
end)

test("paused follows pending decision and TimeService.IsPaused", function()
	local isPaused = false
	local W = boot({ TimeService = { IsPaused = function() return isPaused end } }) -- MOCK of TimeService (W-001)
	local p, view = created(W)
	eq(view.paused, false)
	W.store.Update(p, "Decisions", "DecisionService", function(d) d.pending = { decisionId = "d1", issuedAt = 1 } end)
	eq(W.sync.BuildView(p).paused, true)
	W.store.Update(p, "Decisions", "DecisionService", function(d) d.pending = nil end)
	eq(W.sync.BuildView(p).paused, false)
	isPaused = true
	eq(W.sync.BuildView(p).paused, true)
end)

test("BuildView nil without profile; unload stops deltas; Notify validates", function()
	local W = boot()
	local p = created(W)
	eq(W.sync.BuildView(W.player(77)), nil)
	eq(W.sync.Notify(p, "Good", "Hi").ok, true)
	eq(W.sentTo("Notify")[1].payload.kind, "Good")
	eq(W.sync.Notify(p, "Loud", "Hi").code, "BAD_ARGS")
	eq(W.sync.Notify(p, "Info", "").code, "BAD_ARGS")
	eq(W.sync.Notify(p, "Info", string.rep("x", 201)).code, "BAD_ARGS")
	W.sent = {}
	W.store.Update(p, "Finance", "EconomyService", function(f) f.money = 1 end)
	W.store.Detach(p)
	W.flush()
	eq(#W.sentTo("State_Delta"), 0)
end)

test("View does not alias profile tables", function()
	local W = boot()
	local p, view = created(W)
	view.stats.health = -5
	view.date.year = 0
	local prof = W.store.Get(p)
	truthy(prof.Character.stats.health >= 0)
	truthy(prof.Time.date.year > 0)
end)

finish()
