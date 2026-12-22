--!nonstrict
-- Owner: AI 5. Dependency-free test runner.
-- Studio command bar: require(game.ServerStorage.Tests.Runner).RunAll()
-- A spec is a ModuleScript under `specs` returning function(T), where T is this module.
local Runner = {}

local results
local suite = ""

local function reset()
	results = { passed = 0, failed = 0, expectedFailed = 0, unexpectedPassed = 0 }
	suite = ""
end
reset()

local function recordFailure(name, message)
	results.failed += 1
	warn(("[FAIL] %s: %s"):format(name, tostring(message)))
end

local function deepEqual(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return a ~= a and b ~= b -- NaN equals NaN here
	end
	for k, v in pairs(a) do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function Runner.describe(name, fn)
	local parent = suite
	suite = parent .. name .. " > "
	local ok, err = pcall(fn)
	if not ok then
		recordFailure(suite .. "(describe)", err)
	end
	suite = parent
end

function Runner.it(name, fn)
	local ok, err = pcall(fn)
	if ok then
		results.passed += 1
	else
		recordFailure(suite .. name, err)
	end
end

-- Regression test for an open bug. `signature` is the plain-text assertion message the bug
-- produces, so any other error still counts as a real failure.
function Runner.knownBug(bugId, name, signature, fn)
	local label = ("%s %s%s"):format(bugId, suite, name)
	local ok, err = pcall(fn)
	if ok then
		results.unexpectedPassed += 1
		warn("[UNEXPECTED PASS] " .. label .. " (bug looks fixed: change knownBug to it)")
	elseif string.find(tostring(err), signature, 1, true) then
		results.expectedFailed += 1
		print("[EXPECTED FAIL] " .. label)
	else
		recordFailure(label, err)
	end
end

function Runner.expect(value)
	local e = {}
	function e:toBe(expected)
		if value ~= expected then
			error(("expected %s, got %s"):format(tostring(expected), tostring(value)), 2)
		end
	end
	function e:toEqual(expected)
		if not deepEqual(value, expected) then
			error(("deep equality failed (expected %s, got %s)"):format(tostring(expected), tostring(value)), 2)
		end
	end
	function e:toBeTruthy()
		if not value then
			error("expected a truthy value, got " .. tostring(value), 2)
		end
	end
	function e:toThrow()
		if type(value) ~= "function" then
			error("toThrow needs a function", 2)
		end
		if pcall(value) then
			error("expected function to throw", 2)
		end
	end
	return e
end

function Runner.RunAll()
	reset()

	local specs = {}
	local folder = script.Parent:FindFirstChild("specs")
	if folder then
		for _, child in folder:GetDescendants() do
			if child:IsA("ModuleScript") then
				table.insert(specs, child)
			end
		end
	end
	table.sort(specs, function(a, b)
		return a.Name < b.Name
	end)
	if #specs == 0 then
		recordFailure("Runner", "no specs found") -- an empty run must never look like a pass
	end

	for _, module in specs do
		local ok, err = pcall(function()
			require(module)(Runner)
		end)
		if not ok then
			recordFailure(module.Name, err)
		end
		suite = ""
	end

	print(("[Tests] passed: %d, failed: %d, expected failures: %d, unexpected passes: %d"):format(
		results.passed, results.failed, results.expectedFailed, results.unexpectedPassed))
	return table.clone(results)
end

return Runner
