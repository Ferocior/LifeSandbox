-- Owner: AI 3. G-002 pure-logic tests for SaveService with an injectable in-memory store (no DataStore).
-- Mocks are labeled -- MOCK. "Two servers" = two isolated worlds sharing one store with different game.JobId values.

local NAMES = { "ProfileStore", "CharacterService", "StateSyncService", "SaveService" }
local GOODOPTS = { firstName = "Mia", lastName = "Stone", gender = "Female", portraitId = 2 }

local function deepEq(a, b, skip, path)
	path = path or ""
	if type(a) ~= type(b) then return false, path end
	if type(a) ~= "table" then return a == b, path end
	for k, v in a do
		if not (skip and skip[path .. "." .. tostring(k)]) then
			local ok, p = deepEq(v, b[k], skip, path .. "." .. tostring(k))
			if not ok then return false, p end
		end
	end
	for k in b do
		if a[k] == nil and not (skip and skip[path .. "." .. tostring(k)]) then return false, path .. "." .. tostring(k) end
	end
	return true
end
local SKIP_LASTSAVED = { [".Meta.lastSaved"] = true }

-- server = a booted world. opts: store, jobId, now, extra services, isStudio, withTime (real TimeService)
local function server(o)
	o = o or {}
	local W = newWorld()
	W.now = o.now or 1000
	W.isStudio = o.isStudio ~= false
	W.game.JobId = o.jobId or "job-A"
	if o.extra then for n, svc in o.extra do W.registry.Register(n, svc) end end
	local names = table.clone(NAMES)
	if o.withTime then table.insert(names, 2, "TimeService") end
	W.boot(names)
	W.store = W.registry.Get("ProfileStore")
	W.char = W.registry.Get("CharacterService")
	W.save = W.registry.Get("SaveService")
	W.char._SetNameFilterForTests(function(_, t) return t end)
	if o.store then W.save._SetStore(o.store, false) end
	W.save._SetClockForTests(function() return W.now end)
	W.slept = {}
	W.save._SetSleepForTests(function(s) table.insert(W.slept, s) end)
	return W
end
local function create(W, id, slot)
	local p = W.player(id or 1)
	local r = W.char.Create(p, slot or 1, GOODOPTS)
	assert(r.ok, "create failed: " .. tostring(r.error))
	W.flush()
	return p
end
local function key(p, slot) return ("slot/%d/%d"):format(p.UserId, slot or 1) end
local function envelope(W, mem, p, slot) return mem.GetAsync(key(p, slot or 1)) end
-- wrapper store that counts writes and can inject failures
local function flaky(mem)
	local f = { writes = 0, failNext = 0, throwAfterWrite = 0, hook = nil }
	f.GetAsync = mem.GetAsync
	function f.UpdateAsync(k, fn)
		if f.hook then f.hook() end
		if f.failNext > 0 then f.failNext -= 1 error("datastore down") end
		local before = mem.GetAsync(k)
		local res = mem.UpdateAsync(k, fn)
		if not deepEq(before, mem.GetAsync(k)) then f.writes += 1 end
		if f.throwAfterWrite > 0 then f.throwAfterWrite -= 1 error("write ok but reported failure") end
		return res
	end
	return f
end

test("G2: new character is saved with lock, version, and survives a round trip", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	local env = envelope(A, mem, p)
	eq(env.v, 1)
	eq(env.lock.jobId, "job-A")
	eq(env.lock.expires, A.now + 120)
	local original = A.store.Detach(p) -- final save releases the lock
	A.flush()
	eq(envelope(A, mem, p).lock, nil, "lock released on unload")
	local B = server({ store = mem, jobId = "job-B" })
	local pb = B.player(1)
	local r = B.save.LoadSlot(pb, 1)
	eq(r.ok, true, r.error)
	eq(r.value.firstName, "Mia")
	local ok, where = deepEq(original, B.store.Get(pb), SKIP_LASTSAVED)
	truthy(ok, "round trip differs at " .. tostring(where))
	local ok2 = deepEq(B.store.Get(pb), original, SKIP_LASTSAVED)
	truthy(ok2)
end)

test("G2: lock prevents dual load, expires, takeover blocks the old server from overwriting", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	local before = envelope(A, mem, p)
	local B = server({ store = mem, jobId = "job-B" })
	local pb = B.player(1)
	eq(B.save.LoadSlot(pb, 1).code, "NOT_ALLOWED")
	truthy(deepEq(before, envelope(A, mem, p)), "stored data untouched by refused load")
	eq(B.store.IsActive(pb), false)
	B.now = A.now + 121 -- A's lock expired
	eq(B.save.LoadSlot(pb, 1).ok, true)
	-- server A (stale) now tries to save: must be refused, stored data must stay B's
	A.now = B.now
	local stored = envelope(A, mem, p)
	eq(A.save.Save(p).code, "NOT_ALLOWED")
	truthy(deepEq(stored, envelope(A, mem, p)), "A did not overwrite B")
	eq(A.save.Save(p).code, "NOT_ALLOWED", "stays disabled")
	truthy(#A.sentTo("Notify") >= 1, "player told")
end)

test("G2: failed saves never touch stored data, keep memory state, and retry later", function()
	local mem = server().save._NewMemoryStore()
	local f = flaky(mem)
	local A = server({ store = f })
	local p = create(A)
	local saved = envelope(A, mem, p)
	A.store.Update(p, "Finance", "EconomyService", function(x) x.money = 500 end)
	A.now += 61
	f.failNext = 99
	A.registry.TryGet("SaveService") -- keep reference
	A.save._Tick() -- nothing dirty yet
	A.store.Update(p, "Decisions", "DecisionService", function(d) d.lastSeen.x = 1 end) -- triggers autosave
	A.flush()
	truthy(deepEq(saved, envelope(A, mem, p)), "stored unchanged after failures")
	eq(A.store.Get(p).Finance.money, 500, "memory kept")
	eq(#A.slept, 2, "backoff between 3 attempts")
	eq(A.slept[1], 1)
	eq(A.slept[2], 2)
	f.failNext = 0
	A.now += 31
	A.save._Tick()
	eq(envelope(A, mem, p).data.Finance.money, 500, "retried and saved")
end)

test("G2: write that succeeds but reports failure is retried safely (no refusal of own record)", function()
	local mem = server().save._NewMemoryStore()
	local f = flaky(mem)
	local A = server({ store = f })
	f.throwAfterWrite = 1
	local p = create(A)
	eq(envelope(A, mem, p).data.Character.firstName, "Mia")
	eq(A.store.IsActive(p), true)
end)

test("G2: autosave throttling, yearly and decision triggers", function()
	local mem = server().save._NewMemoryStore()
	local f = flaky(mem)
	local time = {} -- MOCK of TimeService (W-001); signal assigned once a world exists
	local A = server({ store = f, extra = { TimeService = time } })
	time.YearAdvanced = A.load("shared/Signal").new()
	A.save.Start(A.registry) -- re-run Start so the mock signal is connected
	local p = create(A)
	eq(f.writes, 1, "initial save")
	A.now += 10
	A.store.Update(p, "Finance", "EconomyService", function(x) x.money = 5 end)
	time.YearAdvanced:FireSync(p, { year = 2026, month = 1 })
	A.flush()
	eq(f.writes, 1, "throttled")
	A.now += 60
	time.YearAdvanced:FireSync(p, { year = 2027, month = 1 })
	A.flush()
	eq(f.writes, 2, "yearly save after throttle")
	eq(envelope(A, mem, p).data.Finance.money, 5)
	A.now += 61
	A.store.Update(p, "Decisions", "DecisionService", function(d) d.pending = { decisionId = "d", issuedAt = 1 } end)
	A.flush()
	eq(f.writes, 3, "decision change saves")
	A.store.Update(p, "Flags", "DecisionService", function(x) x.F = true end)
	A.flush()
	eq(f.writes, 3, "other sections do not trigger")
end)

test("G2: unload saves immediately, releases lock, coalesces with an in-flight save", function()
	local mem = server().save._NewMemoryStore()
	local f = flaky(mem)
	local A = server({ store = f })
	local p = create(A)
	A.store.Update(p, "Finance", "EconomyService", function(x) x.money = 77 end)
	A.now += 1 -- well inside the throttle window: unload must still save
	A.store.Detach(p)
	A.flush()
	local env = envelope(A, mem, p)
	eq(env.data.Finance.money, 77)
	eq(env.lock, nil)
	-- unload while a save is in flight
	local C = server({ store = f, jobId = "job-A", now = 5000 })
	local pc = create(C, 2)
	C.store.Update(pc, "Finance", "EconomyService", function(x) x.money = 9 end)
	local fired = false
	f.hook = function()
		if not fired then fired = true C.store.Detach(pc) end
	end
	C.now += 100
	C.save.Save(pc)
	f.hook = nil
	C.flush()
	local e2 = envelope(C, mem, pc)
	eq(e2.data.Finance.money, 9)
	eq(e2.lock, nil, "final write released the lock")
	eq(C.save.LoadSlot(pc, 1).ok, true, "session cleared and lock released: slot loadable again")
end)

test("G2: BindToClose saves every active player and releases locks", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p1, p2 = create(A, 1), create(A, 2)
	A.store.Update(p1, "Finance", "EconomyService", function(x) x.money = 1 end)
	A.store.Update(p2, "Finance", "EconomyService", function(x) x.money = 2 end)
	A.closeHandler()
	A.flush()
	eq(envelope(A, mem, p1).data.Finance.money, 1)
	eq(envelope(A, mem, p2).data.Finance.money, 2)
	eq(envelope(A, mem, p1).lock, nil)
	eq(envelope(A, mem, p2).lock, nil)
end)

test("G2: unknown/newer, damaged and invalid records are rejected and left untouched", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	A.store.Detach(p)
	A.flush()
	local good = envelope(A, mem, p)
	local function put(env) mem.UpdateAsync(key(p, 1), function() return env end) end
	local function variant(mut)
		local c = mem.GetAsync(key(p, 1))
		mut(c)
		return c
	end
	local cases = {
		newer = variant(function(c) c.data.schemaVersion = 99 end),
		newerEnv = variant(function(c) c.v = 99 end),
		garbageData = variant(function(c) c.data = "garbage" end),
		noVersion = variant(function(c) c.data.schemaVersion = nil end),
		badStat = variant(function(c) c.data.Character.stats.health = 500 end),
		missingSection = variant(function(c) c.data.Finance = nil end),
		wrongSlot = variant(function(c) c.data.Meta.slotId = 2 end),
	}
	for name, env in cases do
		put(env)
		local before = mem.GetAsync(key(p, 1))
		local B = server({ store = mem, jobId = "job-B" })
		local pb = B.player(1)
		local r = B.save.LoadSlot(pb, 1)
		eq(r.ok, false, name)
		truthy(r.code == "NOT_ALLOWED" or r.code == "SERVER_ERROR", name .. " code " .. tostring(r.code))
		eq(B.store.IsActive(pb), false, name)
		truthy(deepEq(before, mem.GetAsync(key(p, 1))), name .. ": stored record unchanged (lock released)")
		eq(B.save.NewSlotAvailable(pb, 1), false, name .. " slot not reusable")
	end
	put(good)
end)

test("G2: a session never overwrites a record that became newer or belongs to another character", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	-- someone upgraded the record to a future version
	mem.UpdateAsync(key(p, 1), function(old) old.data.schemaVersion = 99 return old end)
	local stored = envelope(A, mem, p)
	A.now += 100
	eq(A.save.Save(p).code, "NOT_ALLOWED")
	truthy(deepEq(stored, envelope(A, mem, p)))
	-- another character in the slot
	local mem2 = server().save._NewMemoryStore()
	local A2 = server({ store = mem2 })
	local p2 = create(A2)
	local B2 = server({ store = mem2, jobId = "job-B", now = 2000 }) -- different os.time => different createdAt
	B2.save.NewSlotAvailable = function() return true end -- MOCK: simulate the race where both servers passed the check
	local pb = B2.player(1)
	local before = envelope(A2, mem2, p2)
	eq(B2.char.Create(pb, 1, GOODOPTS).ok, true)
	B2.flush()
	truthy(deepEq(before, envelope(A2, mem2, p2)), "existing character not overwritten")
	truthy(#B2.sentTo("Notify") >= 1)
end)

test("G2: migrations run in order, are validated, and failures never attach or modify data", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	A.store.Detach(p)
	A.flush()
	local B = server({ store = mem, jobId = "job-B" })
	B.save._SetSchemaVersionForTests(3)
	local order = {}
	B.save.Migrations[1] = function(d) table.insert(order, 1) d.Flags.migrated1 = true end
	B.save.Migrations[2] = function(d) table.insert(order, 2) d.Flags.migrated2 = true end
	local pb = B.player(1)
	eq(B.save.LoadSlot(pb, 1).ok, true)
	eq(order[1], 1)
	eq(order[2], 2)
	local prof = B.store.Get(pb)
	eq(prof.schemaVersion, 3)
	eq(prof.Flags.migrated2, true)
	B.now += 100
	B.store.Detach(pb)
	B.flush()
	eq(envelope(B, mem, pb).data.schemaVersion, 3, "upgraded version persisted")
	eq(envelope(B, mem, pb).v, 3)
	-- failing and missing migrations
	local C = server({ store = mem, jobId = "job-C", now = 5000 })
	C.save._SetSchemaVersionForTests(4)
	C.save.Migrations[3] = function() error("boom") end
	local pc = C.player(1)
	local before = mem.GetAsync(key(pc, 1))
	eq(C.save.LoadSlot(pc, 1).code, "SERVER_ERROR")
	truthy(deepEq(before, mem.GetAsync(key(pc, 1))))
	eq(C.store.IsActive(pc), false)
	C.save._SetSchemaVersionForTests(5)
	eq(C.save.LoadSlot(pc, 1).code, "SERVER_ERROR", "missing migration 4")
end)

test("G2: lock refresh extends our lock; foreign live lock is respected", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	A.now += 45
	A.save._Tick()
	eq(envelope(A, mem, p).lock.expires, A.now + 120)
	local B = server({ store = mem, jobId = "job-B", now = A.now + 100 })
	eq(B.save.LoadSlot(B.player(1), 1).code, "NOT_ALLOWED", "still locked thanks to refresh")
end)

test("G2: ListSlots / NewSlotAvailable / DeleteSlot", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A, 1, 2)
	local list = A.save.ListSlots(p)
	eq(list.ok, true)
	eq(#list.value, 3)
	eq(list.value[1].empty, true)
	eq(list.value[2].empty, false)
	eq(list.value[2].name, "Mia Stone")
	eq(list.value[2].age, 1)
	eq(list.value[2].money, 0)
	eq(A.save.NewSlotAvailable(p, 1), true)
	eq(A.save.NewSlotAvailable(p, 2), false)
	eq(A.save.NewSlotAvailable(p, 0), false)
	eq(A.save.DeleteSlot(p, 2).code, "NOT_ALLOWED", "active slot")
	eq(A.save.DeleteSlot(p, 1).code, "NOT_FOUND")
	eq(A.save.DeleteSlot(p, 9).code, "BAD_ARGS")
	A.store.Detach(p)
	A.flush()
	eq(A.save.DeleteSlot(p, 2).ok, true)
	eq(A.save.ListSlots(p).value[2].empty, true)
	eq(A.save.NewSlotAvailable(p, 2), true)
	eq(A.save.LoadSlot(p, 2).code, "NOT_FOUND")
	-- locked by another live server
	local B = server({ store = mem, jobId = "job-B" })
	local pb = create(B, 1, 3)
	eq(A.save.DeleteSlot(p, 3).code, "NOT_ALLOWED")
	-- a failing read must not look like an empty slot
	local f = flaky(mem)
	f.GetAsync = function() error("down") end
	local C = server({ store = f })
	eq(C.save.ListSlots(C.player(1)).code, "SERVER_ERROR")
	eq(C.save.NewSlotAvailable(C.player(1), 1), false)
end)

test("G2: damaged and newer slots are labelled in ListSlots, not hidden", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = A.player(1)
	mem.UpdateAsync(key(p, 1), function() return { v = 1, data = "junk" } end)
	mem.UpdateAsync(key(p, 2), function() return { v = 1, data = { schemaVersion = 50 } } end)
	local v = A.save.ListSlots(p).value
	eq(v[1].empty, false)
	eq(v[1].name, "Damaged save")
	eq(v[2].name, "Saved by a newer version")
	eq(A.save.DeleteSlot(p, 2).code, "NOT_ALLOWED", "newer save protected")
	eq(A.save.DeleteSlot(p, 1).ok, true, "damaged save may be cleared by the player")
end)

test("G2: Studio fallback uses memory, flags it and tells the player; production never falls back", function()
	local A = server() -- no store injected, Studio
	local p = create(A)
	eq(A.save.UsingFallback, true)
	truthy(#A.sentTo("Notify") >= 1, "notified")
	eq(A.sentTo("Notify")[1].payload.kind, "Bad")
	eq(A.save.ListSlots(p).value[1].empty, false, "memory store works")
	local P = server({ isStudio = false })
	local pp = P.player(1)
	eq(P.save.UsingFallback, false)
	eq(P.save.ListSlots(pp).code, "SERVER_ERROR")
	eq(P.save.LoadSlot(pp, 1).code, "SERVER_ERROR")
	eq(P.save.NewSlotAvailable(pp, 1), false)
	eq(P.char.Create(pp, 1, GOODOPTS).code, "NOT_ALLOWED", "cannot create a character that cannot be saved")
	eq(P.save.UsingFallback, false)
end)

test("G2: oversized profile is refused without touching stored data", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	local before = envelope(A, mem, p)
	A.store.Update(p, "Npcs", "NpcService", function(n) n.big = string.rep("x", 3600000) end)
	A.now += 100
	eq(A.save.Save(p).code, "SERVER_ERROR")
	truthy(deepEq(before, envelope(A, mem, p)))
end)

test("G2: remotes validated through RemoteGuard", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	local fn = function(n) return A.folder._c[n].OnServerInvoke end
	eq(fn("Slots_Load")(p, 0).code, "BAD_ARGS")
	eq(fn("Slots_Load")(p, 4).code, "BAD_ARGS")
	eq(fn("Slots_Delete")(p, "1").code, "BAD_ARGS")
	eq(fn("Slots_List")(p, "extra").code, "BAD_ARGS")
	eq(fn("Slots_List")(p).value[1].empty, false)
	eq(fn("Slots_Load")(p, 1).code, "NOT_ALLOWED", "already loaded")
	A.now += 10
	eq(fn("Save_Now")(p).ok, true)
	eq(fn("Save_Now")(A.player(50)).code, "NO_PROFILE")
end)

test("G2: no world or building ids are hardcoded in SaveService", function()
	local src = SOURCES["src/server/Services/SaveService.luau"]
	eq(src:find("Hometown", 1, true), nil)
	eq(src:find("SetAsync", 1, true), nil, "UpdateAsync only")
end)

test("G2: characters created in the same second have different ids and never overwrite each other", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem, now = 1000 })
	local pa = create(A)
	local ida = A.store.Get(pa).Meta.characterId
	A.store.Detach(pa) -- releases A's lock, so only character identity (not the lock) can protect the record
	A.flush()
	eq(envelope(A, mem, pa).lock, nil)
	local B = server({ store = mem, jobId = "job-B", now = 1000 }) -- same os.time => same Meta.createdAt
	B.save.NewSlotAvailable = function() return true end -- MOCK: both servers passed the availability check
	local pb = B.player(1)
	eq(B.char.Create(pb, 1, GOODOPTS).ok, true)
	local idb = B.store.Get(pb).Meta.characterId
	eq(type(ida), "string")
	truthy(ida ~= idb, "unique ids")
	eq(envelope(A, mem, pa).data.Meta.createdAt, B.store.Get(pb).Meta.createdAt, "createdAt collides, as intended")
	local before = envelope(A, mem, pa)
	B.flush()
	truthy(deepEq(before, envelope(A, mem, pa)), "A's character not overwritten")
	eq(envelope(A, mem, pa).data.Meta.characterId, ida)
	truthy(#B.sentTo("Notify") >= 1, "B's player told")
end)

test("G2: legacy records without characterId load, get an id, and keep working", function()
	local mem = server().save._NewMemoryStore()
	local A = server({ store = mem })
	local p = create(A)
	A.store.Detach(p)
	A.flush()
	mem.UpdateAsync(key(p, 1), function(old) old.data.Meta.characterId = nil return old end)
	local B = server({ store = mem, jobId = "job-B" })
	local pb = B.player(1)
	eq(B.save.LoadSlot(pb, 1).ok, true)
	local id = B.store.Get(pb).Meta.characterId
	eq(type(id), "string", "id assigned on load")
	B.now += 100
	B.store.Detach(pb)
	B.flush()
	eq(envelope(B, mem, pb).data.Meta.characterId, id, "persisted")
	eq(envelope(B, mem, pb).lock, nil)
end)

test("G2: real TimeService year advance triggers the autosave", function()
	local mem = server().save._NewMemoryStore()
	local f = flaky(mem)
	local A = server({ store = f, withTime = true })
	local p = create(A)
	local startYear = envelope(A, mem, p).data.Time.date.year
	local writes = f.writes
	A.now += 61
	local r = A.registry.Get("TimeService").Advance(p, 12, "Button")
	eq(r.ok, true, r.error)
	A.flush()
	eq(f.writes, writes + 1)
	eq(envelope(A, mem, p).data.Time.date.year, startYear + 1)
end)
