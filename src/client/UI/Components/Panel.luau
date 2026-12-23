--!nonstrict
-- Panel.new{ title?, size?, position?, anchorPoint?, layoutOrder?, name? } -> Frame
-- Children stack vertically (give them LayoutOrder >= 1). Without `size` the height fits the content.
local Theme = require(script.Parent.Parent.Theme)

local Panel = {}

function Panel.new(props)
	props = props or {}
	local panel = Instance.new("Frame")
	panel.Name = props.name or "Panel"
	panel.BackgroundColor3 = Theme.Colors.Paper
	panel.BorderSizePixel = 0
	panel.Size = props.size or UDim2.new(1, 0, 0, 0)
	panel.AutomaticSize = if props.size then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
	panel.Position = props.position or UDim2.new()
	panel.AnchorPoint = props.anchorPoint or Vector2.zero
	panel.LayoutOrder = props.layoutOrder or 0
	Theme.corner(panel, Theme.Radius.Panel)
	Theme.pad(panel, Theme.Space.L)
	Theme.stack(panel, Theme.Space.S)
	if props.title then
		local title = Theme.newText("Heading", props.title)
		title.LayoutOrder = 0
		title.Parent = panel
	end
	return panel
end

return table.freeze(Panel)
