--!nonstrict
-- Owner: AI 4. The only place colors, type, spacing and motion are defined (D-012: flat, high-contrast).
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Theme = {}
local rgb = Color3.fromRGB

local colors = table.freeze({
	Ink = rgb(27, 23, 51), -- main text
	InkSoft = rgb(85, 80, 122), -- secondary text
	Paper = rgb(245, 244, 251), -- panel surface
	Mist = rgb(227, 224, 242), -- secondary buttons, tracks
	Marigold = rgb(255, 197, 49), -- primary action
	Good = rgb(15, 123, 85),
	Bad = rgb(196, 40, 60),
	Info = rgb(43, 85, 212),
	White = rgb(255, 255, 255),
	Disabled = rgb(216, 213, 232),
})
Theme.Colors = colors

Theme.Variants = table.freeze({
	Primary = { background = colors.Marigold, text = colors.Ink },
	Secondary = { background = colors.Mist, text = colors.Ink },
	Good = { background = colors.Good, text = colors.White },
	Danger = { background = colors.Bad, text = colors.White },
})

-- The prefix carries the meaning too, so color is never the only signal.
Theme.Kinds = table.freeze({
	Info = { color = colors.Info, prefix = "" },
	Good = { color = colors.Good, prefix = "Good news: " },
	Bad = { color = colors.Bad, prefix = "Bad news: " },
})

-- Serif headings (a life story), rounded sans for everything you read and tap.
local display = Font.fromName("Merriweather", Enum.FontWeight.Bold)
local body = Font.fromName("Nunito", Enum.FontWeight.Medium)
local strong = Font.fromName("Nunito", Enum.FontWeight.ExtraBold)

Theme.Type = table.freeze({
	Title = { font = display, size = 28 },
	Heading = { font = display, size = 22 },
	Body = { font = body, size = 18 },
	Label = { font = strong, size = 18 },
	Caption = { font = body, size = 15 },
})

Theme.Space = table.freeze({ XS = 4, S = 8, M = 12, L = 16, XL = 24 })
Theme.Radius = table.freeze({ Panel = 16, Button = 10, Bar = 6 })
Theme.MinTouch = 44
Theme.ControlHeight = 48
Theme.MaxToasts = 3
Theme.ToastSeconds = 4
Theme.MotionTime = 0.18

function Theme.corner(gui, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
	return corner
end

function Theme.pad(gui, px)
	local padding = Instance.new("UIPadding")
	local inset = UDim.new(0, px)
	padding.PaddingTop = inset
	padding.PaddingBottom = inset
	padding.PaddingLeft = inset
	padding.PaddingRight = inset
	padding.Parent = gui
	return padding
end

function Theme.stack(gui, gap)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gui
	return layout
end

-- Applies a type style to a TextLabel/TextButton.
function Theme.text(gui, styleName, color)
	local style = Theme.Type[styleName] or Theme.Type.Body
	gui.FontFace = style.font
	gui.TextSize = style.size
	gui.TextColor3 = color or colors.Ink
	gui.TextWrapped = true
	gui.RichText = false
end

-- Full-width, auto-height, left-aligned text.
function Theme.newText(styleName, text, color)
	local label = Instance.new("TextLabel")
	label.Name = styleName
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text or ""
	Theme.text(label, styleName, color)
	return label
end

-- 1 on phones, up to 1.35 on large desktop screens; never below 1 so touch targets hold.
function Theme.scaleFor(viewport)
	return math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 1, 1.35)
end

-- Combined UIScale applied to an instance by itself and its ancestors.
function Theme.scaleOf(gui)
	local scale = 1
	local node = gui
	while node do
		local uiScale = node:FindFirstChildOfClass("UIScale")
		if uiScale then
			scale *= uiScale.Scale
		end
		node = node.Parent
	end
	return scale
end

-- Keeps content clear of notches and the Roblox top bar; full-screen dimmers may still bleed out.
function Theme.applySafeArea(screenGui)
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.ClipToDeviceSafeArea = false
end

function Theme.insets()
	local topLeft, bottomRight = GuiService:GetGuiInset()
	return { top = topLeft.Y, left = topLeft.X, bottom = bottomRight.Y, right = bottomRight.X }
end

-- Honors the player's reduced-motion setting.
function Theme.tween(instance, goal)
	if GuiService.ReducedMotionEnabled then
		for property, value in goal do
			instance[property] = value
		end
		return
	end
	local info = TweenInfo.new(Theme.MotionTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(instance, info, goal):Play()
end

return table.freeze(Theme)
