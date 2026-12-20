--!nonstrict
-- Owner: AI 1 (reviewed by AI 5). Every client->server RemoteFunction MUST be bound through this.
-- Provides: per-player rate limit, argument validation, pcall isolation, uniform Result errors.
local Players = game:GetService("Players")
local Constants = require(game:GetService("ReplicatedStorage").Shared.Constants)

local Guard = {}
local buckets = {}

local function allow(player)
	local now = os.clock()
	local b = buckets[player]
	if not b then
		b = { tokens = Constants.REMOTE_BURST, last = now }
		buckets[player] = b
	end
	b.tokens = math.min(Constants.REMOTE_BURST, b.tokens + (now - b.last) * Constants.REMOTE_RATE_PER_SEC)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

Players.PlayerRemoving:Connect(function(p)
	buckets[p] = nil
end)

local function fail(code, msg)
	return { ok = false, code = code, error = msg }
end

-- validators: array of predicates, one per argument position. handler(player, ...) must return a Result.
function Guard.BindFunction(remote: RemoteFunction, name: string, validators: { (any) -> boolean }, handler)
	remote.OnServerInvoke = function(player, ...)
		if not allow(player) then
			return fail("RATE_LIMITED", "Too many requests")
		end
		local args = table.pack(...)
		if args.n > #validators then
			return fail("BAD_ARGS", name .. ": too many arguments")
		end
		for i, check in validators do
			if not check(args[i]) then
				return fail("BAD_ARGS", name .. ": invalid argument " .. i)
			end
		end
		local ok, result = pcall(handler, player, ...)
		if not ok then
			warn(("[RemoteGuard] %s failed: %s"):format(name, tostring(result)))
			return fail("SERVER_ERROR", "Internal error")
		end
		if type(result) ~= "table" or type(result.ok) ~= "boolean" then
			warn("[RemoteGuard] handler for " .. name .. " did not return a Result")
			return fail("SERVER_ERROR", "Internal error")
		end
		return result
	end
end

-- Predicate factories
Guard.Is = {
	Int = function(min: number, max: number)
		return function(v)
			return type(v) == "number" and v == math.floor(v) and v >= min and v <= max
		end
	end,
	String = function(maxLen: number)
		return function(v)
			return type(v) == "string" and #v > 0 and #v <= maxLen
		end
	end,
	Table = function()
		return function(v)
			return type(v) == "table"
		end
	end,
}

return Guard
