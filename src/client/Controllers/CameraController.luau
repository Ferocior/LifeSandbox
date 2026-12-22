--!nonstrict
-- Owner: AI 4. SetMode("TopDown" | "Menu"). TopDown = overhead follow camera (D-001); Menu = static.
-- The default Roblox camera stays in charge until a screen calls SetMode.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BIND_NAME = "LifeSandboxTopDown"
local OFFSET = Vector3.new(0, 60, 36)
local FIELD_OF_VIEW = 40
local MENU_VIEW = CFrame.lookAt(Vector3.new(0, 90, 90), Vector3.zero)

local CameraController = {}

local mode = nil
local bound = false
local focus = Vector3.zero

local function apply()
	local camera = workspace.CurrentCamera
	if not camera or not mode then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FIELD_OF_VIEW
	if mode == "Menu" then
		camera.CFrame = MENU_VIEW
		return
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		focus = root.Position
	end
	-- Portrait screens pull back so the sides stay visible.
	local view = camera.ViewportSize
	local pullBack = if view.X > 0 then math.clamp(view.Y / view.X, 1, 1.5) else 1
	camera.CFrame = CFrame.lookAt(focus + OFFSET * pullBack, focus)
end

function CameraController.SetMode(newMode: string)
	if newMode ~= "TopDown" and newMode ~= "Menu" then
		warn("[CameraController] unknown mode: " .. tostring(newMode))
		return
	end
	mode = newMode
	if mode == "TopDown" and not bound then
		bound = true
		RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, apply)
	elseif mode == "Menu" and bound then
		bound = false
		RunService:UnbindFromRenderStep(BIND_NAME)
	end
	apply()
end

function CameraController.Init()
	-- Respawns and camera swaps can reset a static view.
	Players.LocalPlayer.CharacterAdded:Connect(function()
		task.defer(apply)
	end)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(apply)
end

return CameraController
