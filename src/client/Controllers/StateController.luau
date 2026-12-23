--!nonstrict
-- Owner: AI 4. Display cache of the server's PlayerView. Never computes gameplay values.
-- Signals: Snapshot(view) on full replace; Changed(view, changedKeys: {string}) on snapshot and delta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Signal)

local StateController = {}
StateController.Changed = Signal.new()
StateController.Snapshot = Signal.new()

-- Kept apart so mock data can never mix into server state.
local liveView = nil
local mockView = nil

function StateController.GetView()
	return mockView or liveView
end

local function keysOf(map)
	local keys = {}
	for key in map do
		table.insert(keys, key)
	end
	return keys
end

local function publishSnapshot(view)
	StateController.Snapshot:Fire(view)
	StateController.Changed:Fire(view, keysOf(view))
end

local function applySnapshot(payload)
	if type(payload) ~= "table" then
		return
	end
	liveView = table.freeze(table.clone(payload))
	if not mockView then
		publishSnapshot(liveView)
	end
end

local function applyDelta(delta)
	if type(delta) ~= "table" or not liveView then
		return
	end
	local merged = table.clone(liveView)
	for key, value in delta do
		merged[key] = value
	end
	liveView = table.freeze(merged)
	if not mockView then
		StateController.Changed:Fire(liveView, keysOf(delta))
	end
end

function StateController.SetMock(enabled: boolean)
	if enabled then
		mockView = table.freeze(table.clone(require(script.Parent.Parent.Mocks.MockState)))
		publishSnapshot(mockView)
	elseif mockView then
		mockView = nil
		if liveView then
			publishSnapshot(liveView)
		end
	end
end

function StateController.Start()
	-- Remotes.Get can wait several seconds; don't hold up the other controllers.
	task.spawn(function()
		local ok, err = pcall(function()
			Remotes.Get("State_Snapshot").OnClientEvent:Connect(applySnapshot)
			Remotes.Get("State_Delta").OnClientEvent:Connect(applyDelta)
		end)
		if not ok then
			warn("[StateController] server state unavailable: " .. tostring(err))
		end
	end)
end

return StateController
