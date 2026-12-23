--!nonstrict
-- List.new{ items?, render?(item, index) -> GuiObject, emptyText?, size?, layoutOrder? } -> ScrollingFrame
-- Default rows: items with onClick become Buttons ({text, onClick, variant?, disabled?}), others are text.
-- To update, add/remove children or build a new List on a state change (never per frame).
local Theme = require(script.Parent.Parent.Theme)
local Button = require(script.Parent.Button)

local List = {}

local function defaultRow(item)
	if type(item) ~= "table" then
		return Theme.newText("Body", tostring(item))
	end
	if item.onClick then
		return Button.new({
			text = item.text,
			onClick = item.onClick,
			disabled = item.disabled,
			variant = item.variant or "Secondary",
		})
	end
	return Theme.newText("Body", item.text)
end

function List.new(props)
	props = props or {}
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = props.size or UDim2.fromScale(1, 1)
	list.LayoutOrder = props.layoutOrder or 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Theme.Colors.InkSoft
	Theme.stack(list, Theme.Space.S)
	Theme.pad(list, 0).PaddingRight = UDim.new(0, Theme.Space.M) -- room for the scrollbar

	local items = props.items or {}
	local render = props.render or defaultRow
	for index, item in items do
		local row = render(item, index)
		row.LayoutOrder = index
		row.Parent = list
	end
	if #items == 0 and props.emptyText then
		Theme.newText("Body", props.emptyText, Theme.Colors.InkSoft).Parent = list
	end
	return list
end

return table.freeze(List)
