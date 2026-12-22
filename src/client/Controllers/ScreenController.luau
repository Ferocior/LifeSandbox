--!nonstrict
-- Owner: AI 4. Navigation: one ScreenGui; screens are modules with Show(gui, params) / Hide().
-- `gui` is a fresh full-screen Frame per Show, destroyed after Hide(). Last shown draws on top.
-- Screens must disconnect their own signal connections in Hide().
local Players = game:GetService("Players")
local Theme = require(script.Parent.Parent.UI.Theme)

local ScreenController = {}

local screenGui = nil
local registered = {}
local openLayers = {}
local topZ = 0

local function fit(layer)
	local scale = Theme.scaleFor(screenGui.AbsoluteSize)
	layer:FindFirstChildOfClass("UIScale").Scale = scale
	layer.Size = UDim2.fromScale(1 / scale, 1 / scale) -- still exactly fills the screen once scaled
end

-- A scaled, transparent, full-screen Frame (also used by NotificationController).
function ScreenController.CreateLayer(name: string, zIndex: number)
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.BackgroundTransparency = 1
	layer.ZIndex = zIndex
	Instance.new("UIScale").Parent = layer
	fit(layer)
	layer.Parent = screenGui
	return layer
end

function ScreenController.Hide(name: string)
	local layer = openLayers[name]
	if not layer then
		return
	end
	openLayers[name] = nil
	local ok, err = pcall(registered[name].Hide)
	if not ok then
		warn(("[ScreenController] %s.Hide failed: %s"):format(name, tostring(err)))
	end
	layer:Destroy()
end

function ScreenController.Register(name: string, module)
	assert(
		type(module) == "table" and type(module.Show) == "function" and type(module.Hide) == "function",
		"Screen needs Show and Hide: " .. name
	)
	ScreenController.Hide(name)
	registered[name] = module
end

-- Re-showing an open screen rebuilds it with the new params. Returns false if it could not open.
function ScreenController.Show(name: string, params)
	local module = registered[name]
	if not module or not screenGui then
		warn("[ScreenController] cannot show: " .. name)
		return false
	end
	ScreenController.Hide(name)
	topZ += 1
	local layer = ScreenController.CreateLayer(name, topZ)
	openLayers[name] = layer
	local ok, err = pcall(module.Show, layer, params)
	if not ok then
		warn(("[ScreenController] %s.Show failed: %s"):format(name, tostring(err)))
		if openLayers[name] == layer then
			ScreenController.Hide(name)
		end
		return false
	end
	return openLayers[name] == layer -- false if the screen closed itself while opening
end

function ScreenController.IsOpen(name: string): boolean
	return openLayers[name] ~= nil
end

function ScreenController.Init()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "LifeSandboxUI"
	screenGui.DisplayOrder = 10
	Theme.applySafeArea(screenGui)
	screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		for _, child in screenGui:GetChildren() do
			if child:IsA("Frame") then
				fit(child)
			end
		end
	end)
end

return ScreenController
