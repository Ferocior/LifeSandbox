--!nonstrict
-- Owner: AI 4. Net.Call(remoteName, ...) -> Result. Never throws, never hangs forever.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local TIMEOUT_SECONDS = 20

local Net = {}

local function failure(message)
	return { ok = false, code = "NETWORK", error = message }
end

local function invoke(remoteName, args)
	local ok, result = pcall(function()
		return Remotes.Get(remoteName):InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn(("[Net] %s failed: %s"):format(remoteName, tostring(result)))
		return failure("Could not reach the server. Try again.")
	end
	if type(result) ~= "table" or type(result.ok) ~= "boolean" then
		return failure("The server sent an unreadable reply.")
	end
	if not result.ok and type(result.error) ~= "string" then
		return { ok = false, code = result.code or "UNKNOWN", error = "That did not work." }
	end
	return result
end

function Net.Call(remoteName: string, ...)
	local args = table.pack(...)
	local thread = coroutine.running()
	local result = nil
	local waiting = false
	local function finish(value)
		if result then
			return
		end
		result = value
		if waiting then
			task.spawn(thread)
		end
	end
	task.spawn(function()
		finish(invoke(remoteName, args))
	end)
	if not result then
		-- A timed-out action may still complete on the server; State events stay authoritative.
		local timer = task.delay(TIMEOUT_SECONDS, finish, failure("The server took too long to reply."))
		waiting = true
		coroutine.yield()
		waiting = false
		if coroutine.status(timer) == "suspended" then
			task.cancel(timer)
		end
	end
	return result
end

return table.freeze(Net)
