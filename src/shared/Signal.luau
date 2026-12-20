--!nonstrict
-- Owner: AI 1. Minimal in-process signal for server-side service events.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _handlers = {} }, Signal)
end

function Signal:Connect(fn)
	local handlers = self._handlers
	table.insert(handlers, fn)
	return {
		Disconnect = function()
			local i = table.find(handlers, fn)
			if i then
				table.remove(handlers, i)
			end
		end,
	}
end

-- Async: each handler runs in its own thread (may yield). Use for notifications.
function Signal:Fire(...)
	for _, fn in table.clone(self._handlers) do
		task.spawn(fn, ...)
	end
end

-- Sync: handlers run to completion, in order, before this returns. Handlers MUST NOT yield.
-- A failing handler is warned about and does not stop the others. Used by TimeService per month step.
function Signal:FireSync(...)
	for _, fn in table.clone(self._handlers) do
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[Signal] handler error: " .. tostring(err))
		end
	end
end

return Signal
