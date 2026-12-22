--!nonstrict
-- Owner: AI 4. Push(kind, text): toast queue, max 3 visible, tap to dismiss. Also shows server `Notify`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Theme = require(script.Parent.Parent.UI.Theme)

local MAX_QUEUED = 30 -- a +1 Year press can burst; the oldest waiting toast is dropped first
local MAX_WIDTH = 420
local TOAST_Z = 1000 -- above every screen

local NotificationController = {}

local queue = {}
local visible = 0
local order = 0
local holder = nil

local function pump()
	while holder and visible < Theme.MaxToasts and #queue > 0 do
		local item = table.remove(queue, 1)
		local style = Theme.Kinds[item.kind]

		local toast = Instance.new("TextButton")
		toast.Name = item.kind
		toast.AutoButtonColor = false
		toast.BorderSizePixel = 0
		toast.BackgroundColor3 = style.color
		toast.Size = UDim2.new(1, 0, 0, Theme.ControlHeight)
		toast.AutomaticSize = Enum.AutomaticSize.Y
		toast.Text = style.prefix .. item.text
		Theme.text(toast, "Label", Theme.Colors.White)
		Theme.corner(toast, Theme.Radius.Button)
		Theme.pad(toast, Theme.Space.M)

		local scale = Instance.new("UIScale")
		scale.Scale = 0.9
		scale.Parent = toast

		local function dismiss()
			if toast.Parent then
				toast:Destroy()
				visible -= 1
				pump()
			end
		end

		visible += 1
		order += 1
		toast.LayoutOrder = order
		toast.Activated:Connect(dismiss)
		toast.Parent = holder
		Theme.tween(scale, { Scale = 1 })
		task.delay(Theme.ToastSeconds, dismiss)
	end
end

function NotificationController.Push(kind: string, text: string)
	if type(text) ~= "string" or text == "" then
		return
	end
	if not Theme.Kinds[kind] then
		kind = "Info"
	end
	table.insert(queue, { kind = kind, text = text })
	if #queue > MAX_QUEUED then
		table.remove(queue, 1)
	end
	pump()
end

function NotificationController.Start(registry)
	local layer = registry.Get("ScreenController").CreateLayer("Toasts", TOAST_Z)

	holder = Instance.new("Frame")
	holder.Name = "Stack"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, Theme.Space.S)
	holder.Size = UDim2.new(1, -2 * Theme.Space.L, 0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	local widest = Instance.new("UISizeConstraint")
	widest.MaxSize = Vector2.new(MAX_WIDTH, math.huge)
	widest.Parent = holder
	Theme.stack(holder, Theme.Space.S)
	holder.Parent = layer
	pump()

	task.spawn(function()
		local ok, err = pcall(function()
			Remotes.Get("Notify").OnClientEvent:Connect(function(note)
				if type(note) == "table" then
					NotificationController.Push(note.kind, note.text)
				end
			end)
		end)
		if not ok then
			warn("[NotificationController] server notices unavailable: " .. tostring(err))
		end
	end)
end

return NotificationController
