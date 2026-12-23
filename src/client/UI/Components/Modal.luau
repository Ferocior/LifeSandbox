--!nonstrict
-- Modal.new{ title, body, buttons = { {text, onClick, variant?, disabled?} } } -> full-screen Frame
-- Parent it into your screen's gui and :Destroy() it to close. Blocks input behind; long text scrolls.
local Theme = require(script.Parent.Parent.Theme)
local Button = require(script.Parent.Button)

local MAX_WIDTH = 480

local Modal = {}

function Modal.new(props)
	props = props or {}
	local root = Instance.new("Frame")
	root.Name = "Modal"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)

	-- Oversized so it also dims notches and the top bar.
	local scrim = Instance.new("TextButton")
	scrim.Name = "Scrim"
	scrim.Text = ""
	scrim.AutoButtonColor = false
	scrim.Selectable = false
	scrim.BorderSizePixel = 0
	scrim.BackgroundColor3 = Theme.Colors.Ink
	scrim.BackgroundTransparency = 0.35
	scrim.AnchorPoint = Vector2.new(0.5, 0.5)
	scrim.Position = UDim2.fromScale(0.5, 0.5)
	scrim.Size = UDim2.fromScale(3, 3)
	scrim.Parent = root

	local dialog = Instance.new("Frame")
	dialog.Name = "Dialog"
	dialog.Active = true
	dialog.BorderSizePixel = 0
	dialog.BackgroundColor3 = Theme.Colors.Paper
	dialog.AnchorPoint = Vector2.new(0.5, 0.5)
	dialog.Position = UDim2.fromScale(0.5, 0.5)
	dialog.Size = UDim2.new(1, -2 * Theme.Space.L, 0.8, 0)
	dialog.ZIndex = 2
	Theme.corner(dialog, Theme.Radius.Panel)
	local widest = Instance.new("UISizeConstraint")
	widest.MaxSize = Vector2.new(MAX_WIDTH, math.huge)
	widest.Parent = dialog
	dialog.Parent = root

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Content"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Theme.Colors.InkSoft
	Theme.pad(scroll, Theme.Space.L)
	local layout = Theme.stack(scroll, Theme.Space.M)
	scroll.Parent = dialog

	local title = Theme.newText("Heading", props.title)
	title.LayoutOrder = 1
	title.Parent = scroll
	local body = Theme.newText("Body", props.body)
	body.LayoutOrder = 2
	body.Parent = scroll

	for index, def in props.buttons or {} do
		Button.new({
			text = def.text,
			onClick = def.onClick,
			disabled = def.disabled,
			variant = def.variant or (if index == 1 then "Primary" else "Secondary"),
			layoutOrder = 2 + index,
		}).Parent = scroll
	end

	-- Shrink the dialog to its content, capped at 92% of the available height.
	local function fit()
		local scale = Theme.scaleOf(root)
		local available = root.AbsoluteSize.Y / scale * 0.92
		local wanted = layout.AbsoluteContentSize.Y / scale + 2 * Theme.Space.L
		if available > 0 then
			dialog.Size = UDim2.new(1, -2 * Theme.Space.L, 0, math.min(wanted, available))
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	return root
end

return table.freeze(Modal)
