--!nonstrict
-- Button.new{ text, onClick, variant?, disabled?, size?, layoutOrder?, name? } -> TextButton
-- Update later with button.Text and button:SetAttribute("Disabled", boolean).
-- onClick may yield; extra taps are ignored until it returns.
-- D-013: disable only for true impossibilities or a paused Age Up, never for age/stat/skill.
local Theme = require(script.Parent.Parent.Theme)

local white = Color3.new(1, 1, 1)
local shade = Color3.new(0.72, 0.72, 0.72)
-- Hard color stop = a flat "keycap lip" along the bottom that flattens when pressed.
local LIP = ColorSequence.new({
	ColorSequenceKeypoint.new(0, white),
	ColorSequenceKeypoint.new(0.899, white),
	ColorSequenceKeypoint.new(0.9, shade),
	ColorSequenceKeypoint.new(1, shade),
})
local FLAT = ColorSequence.new(white)
local PRESSED = ColorSequence.new(Color3.new(0.88, 0.88, 0.88))

local Button = {}

function Button.new(props)
	props = props or {}
	local variant = Theme.Variants[props.variant or "Primary"] or Theme.Variants.Primary

	local button = Instance.new("TextButton")
	button.Name = props.name or "Button"
	button.Size = props.size or UDim2.new(1, 0, 0, Theme.ControlHeight)
	button.LayoutOrder = props.layoutOrder or 0
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.Text = props.text or ""
	Theme.text(button, "Label", variant.text)
	Theme.corner(button, Theme.Radius.Button)
	local padding = Theme.pad(button, Theme.Space.S)

	local minimum = Instance.new("UISizeConstraint")
	minimum.MinSize = Vector2.new(Theme.MinTouch, Theme.MinTouch)
	minimum.Parent = button

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = button

	local hovering, pressed, busy = false, false, false

	local function paint()
		local off = button:GetAttribute("Disabled") == true
		local down = pressed and not off
		local background = if off then Theme.Colors.Disabled else variant.background
		if hovering and not off then
			-- shift away from the text color so contrast never drops
			local away = if variant.text == Theme.Colors.White then Theme.Colors.Ink else Theme.Colors.White
			background = background:Lerp(away, 0.15)
		end
		button.BackgroundColor3 = background
		button.TextColor3 = if off then Theme.Colors.InkSoft else variant.text
		button.Active = not off
		gradient.Color = if off then FLAT elseif down then PRESSED else LIP
		padding.PaddingTop = UDim.new(0, Theme.Space.S + (if down then 2 else 0))
		padding.PaddingBottom = UDim.new(0, Theme.Space.S - (if down then 2 else 0))
	end

	button.MouseEnter:Connect(function()
		hovering = true
		paint()
	end)
	button.MouseLeave:Connect(function()
		hovering, pressed = false, false
		paint()
	end)
	button.MouseButton1Down:Connect(function()
		pressed = true
		paint()
	end)
	button.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			pressed = false
			paint()
		end
	end)
	button.Activated:Connect(function()
		if busy or button:GetAttribute("Disabled") or not props.onClick then
			return
		end
		busy = true
		local ok, err = pcall(props.onClick, button)
		busy = false
		if not ok then
			warn("[Button] onClick failed: " .. tostring(err))
		end
	end)

	button:GetAttributeChangedSignal("Disabled"):Connect(paint)
	button:SetAttribute("Disabled", props.disabled == true)
	paint()
	return button
end

return table.freeze(Button)
