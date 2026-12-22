--!nonstrict
-- ProgressBar.new{ value, max, label?, color?, size?, layoutOrder? } -> Frame
-- Update with bar:SetAttribute("Value", n) or ("Max", n). With `label`, shows "label" and "value/max".
local Theme = require(script.Parent.Parent.Theme)

local TRACK_HEIGHT = 12

local ProgressBar = {}

function ProgressBar.new(props)
	props = props or {}
	local root = Instance.new("Frame")
	root.Name = "ProgressBar"
	root.BackgroundTransparency = 1
	root.Size = props.size or UDim2.new(1, 0, 0, if props.label then 36 else TRACK_HEIGHT)
	root.LayoutOrder = props.layoutOrder or 0

	local amount = nil
	if props.label then
		Theme.newText("Caption", props.label).Parent = root
		amount = Theme.newText("Caption", "", Theme.Colors.InkSoft)
		amount.Name = "Amount"
		amount.TextXAlignment = Enum.TextXAlignment.Right
		amount.Parent = root
	end

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Theme.Colors.Mist
	track.AnchorPoint = Vector2.new(0, 1)
	track.Position = UDim2.fromScale(0, 1)
	track.Size = UDim2.new(1, 0, 0, TRACK_HEIGHT)
	Theme.corner(track, Theme.Radius.Bar)
	track.Parent = root

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = props.color or Theme.Colors.Info
	Theme.corner(fill, Theme.Radius.Bar)
	fill.Parent = track

	local function paint()
		local value = tonumber(root:GetAttribute("Value")) or 0
		local max = tonumber(root:GetAttribute("Max")) or 0
		local ratio = if max > 0 then value / max else 0
		ratio = if ratio >= 0 then math.min(ratio, 1) else 0 -- also catches NaN
		fill.Size = UDim2.fromScale(ratio, 1)
		fill.Visible = ratio > 0
		if amount then
			amount.Text = string.format("%.0f/%.0f", value, max)
		end
	end

	root:SetAttribute("Value", props.value or 0)
	root:SetAttribute("Max", props.max or 100)
	root:GetAttributeChangedSignal("Value"):Connect(paint)
	root:GetAttributeChangedSignal("Max"):Connect(paint)
	paint()
	return root
end

return table.freeze(ProgressBar)
