--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local castToState = require(script.Parent.Parent.Parent.Fusion.State.castToState)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)
local Icon = require(script.Parent.Icon)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

-- Options: an Enum (Enum.Material), or a list of strings, numbers, booleans,
-- EnumItems, or { Value, Label? }.
local ROW = 24
local MAX_HEIGHT = ROW * 8
local GAP = 4
local SPRING_SPEED = 30

type Choice = {
	Value: any,
	Label: string,
}

local function labelFor(value: any, label: any): string
	if typeof(label) == "string" and label ~= "" then
		return label
	end
	if typeof(value) == "EnumItem" then
		return (value :: EnumItem).Name
	end
	return tostring(value)
end

local function readOptions(source: any): { Choice }
	local result: { Choice } = {}

	if typeof(source) == "Enum" then
		local enumSource = source :: Enum
		for _, item in enumSource:GetEnumItems() do
			table.insert(result, {
				Value = item,
				Label = item.Name,
			})
		end
	elseif typeof(source) == "table" then
		local list = source :: { any }
		for index = 1, #list do
			local item = list[index]
			local kind = typeof(item)
			if kind == "string" or kind == "number" or kind == "boolean" then
				table.insert(result, {
					Value = item,
					Label = tostring(item),
				})
			elseif kind == "EnumItem" then
				local enumItem = item :: EnumItem
				table.insert(result, {
					Value = enumItem,
					Label = enumItem.Name,
				})
			elseif kind == "table" then
				local entry = item :: { Value: any, Label: string? }
				assert(entry.Value ~= nil, "Select option table needs a Value")
				table.insert(result, {
					Value = entry.Value,
					Label = labelFor(entry.Value, entry.Label),
				})
			else
				error(`Select option must be a string, number, boolean, EnumItem, or \{ Value, Label }, got {kind}`)
			end
		end
	else
		error("Select Options must be an Enum or a list")
	end

	assert(#result > 0, "Select needs at least one option")
	return result
end

local function Select(scope: Scope, props: {
	Value: Fusion.UsedAs<any>?,
	Options: any,
	Placeholder: string?,
	Disabled: Fusion.UsedAs<boolean>?,
	OnChange: ((any) -> ())?,
})
	assert(props.Options ~= nil, "Select needs Options")

	local choices = readOptions(props.Options)
	local menuHeight = math.min(#choices * ROW, MAX_HEIGHT)
	local scrolls = #choices * ROW > MAX_HEIGHT

	local disabled = props.Disabled or false
	local bound = castToState(props.Value)
	local current = bound or scope:Value(props.Value)
	local open = scope:Value(false)
	local hovered = scope:Value(false)
	local pressed = scope:Value(false)
	local popupParent = scope:Value(nil :: Instance?)
	local dismissParent = scope:Value(nil :: Instance?)
	local popupPos = scope:Value(UDim2.fromOffset(0, 0))
	local popupWidth = scope:Value(0)

	local label = scope:Computed(function(use)
		local value = use(current)
		if value == nil then
			return props.Placeholder or "Select"
		end
		for _, choice in choices do
			if choice.Value == value then
				return choice.Label
			end
		end
		return labelFor(value, nil)
	end)

	local textColor = scope:Computed(function(use)
		if use(disabled) then
			return use(Theme.Colors.Disabled)
		end
		if use(current) == nil then
			return use(Theme.Colors.Muted)
		end
		return use(Theme.Colors.Text)
	end)

	local fieldColor = scope:Spring(scope:Computed(function(use)
		if use(disabled) then
			return use(Theme.Colors.Surface)
		end
		if use(pressed) then
			return Theme.shade(use(Theme.Colors.Surface), use(Theme.ColorModifiers.Surface.Pressed))
		end
		if use(hovered) or use(open) then
			return Theme.shade(use(Theme.Colors.Surface), use(Theme.ColorModifiers.Surface.Hover))
		end
		return use(Theme.Colors.Surface)
	end), SPRING_SPEED, 1)

	local chevronColor = scope:Computed(function(use)
		if use(disabled) then
			return use(Theme.Colors.Disabled)
		end
		return if use(open) then use(Theme.Colors.Accent) else use(Theme.Colors.Muted)
	end)

	-- Asset points up. Closed points down; open points up.
	local chevronRotation = scope:Spring(scope:Computed(function(use)
		return if use(open) then 0 else 180
	end), SPRING_SPEED, 1)

	local field: GuiObject

	local function place()
		local object = field
		popupWidth:set(object.AbsoluteSize.X)

		local ancestor = object:FindFirstAncestorWhichIsA("LayerCollector")
		if ancestor ~= nil and ancestor:IsA("GuiBase2d") then
			local relative = object.AbsolutePosition - ancestor.AbsolutePosition
			local spaceBelow = ancestor.AbsoluteSize.Y - (relative.Y + object.AbsoluteSize.Y)
			local spaceAbove = relative.Y
			local above = spaceBelow < menuHeight + GAP and spaceAbove > spaceBelow
			local y = if above
				then relative.Y - menuHeight - GAP
				else relative.Y + object.AbsoluteSize.Y + GAP
			popupPos:set(UDim2.fromOffset(relative.X, y))
			popupParent:set(ancestor)
			dismissParent:set(ancestor)
		else
			popupPos:set(UDim2.new(0, 0, 1, GAP))
			popupParent:set(object)
			dismissParent:set(nil)
		end
	end

	local function setOpen(nextOpen: boolean)
		if peek(disabled) then
			return
		end
		if nextOpen then
			place()
		end
		open:set(nextOpen)
	end

	local optionButtons: { Instance } = {}
	for index, choice in choices do
		local hot = scope:Value(false)
		optionButtons[index] = scope:New "TextButton" {
			Name = "Option",
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, ROW),
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			BackgroundColor3 = scope:Computed(function(use)
				if use(current) == choice.Value then
					return use(Theme.Colors.Surface):Lerp(use(Theme.Colors.Accent), 0.18)
				end
				return Theme.shade(use(Theme.Colors.Surface), use(Theme.ColorModifiers.Surface.Hover))
			end),
			BackgroundTransparency = scope:Computed(function(use)
				if use(hot) or use(current) == choice.Value then
					return 0
				end
				return 1
			end),
			[Children] = {
				Layout.Pad(scope, { Left = Theme.Spacing.SM, Right = Theme.Spacing.XS }),
				scope:New "TextLabel" {
					Name = "Label",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = scope:Computed(function(use)
						return UDim2.new(1, -(12 + use(Theme.Spacing.XS)), 1, 0)
					end),
					Font = Theme.Typography.Font,
					Text = choice.Label,
					TextSize = Theme.Typography.SizeMD,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Active = false,
					TextColor3 = scope:Computed(function(use)
						return if use(current) == choice.Value
							then use(Theme.Colors.Accent)
							else use(Theme.Colors.Text)
					end),
				},
				Icon(scope, {
					Image = Icons.Check,
					Size = 12,
					Color = Theme.Colors.Accent,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, 0, 0.5, 0),
					Transparency = scope:Computed(function(use)
						return if use(current) == choice.Value then 0 else 1
					end),
				}),
			},
			[OnEvent "MouseEnter"] = function()
				hot:set(true)
			end,
			[OnEvent "MouseLeave"] = function()
				hot:set(false)
			end,
			[OnEvent "Activated"] = function()
				current:set(choice.Value)
				open:set(false)
				if props.OnChange then
					props.OnChange(choice.Value)
				end
			end,
		}
	end

	scope:New "TextButton" {
		Name = "SelectDismiss",
		Parent = dismissParent,
		Visible = open,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 40,
		[OnEvent "Activated"] = function()
			open:set(false)
		end,
	}

	scope:New "Frame" {
		Name = "SelectMenu",
		Parent = popupParent,
		Visible = open,
		Position = popupPos,
		Size = scope:Computed(function(use)
			return UDim2.fromOffset(use(popupWidth), menuHeight)
		end),
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 41,
		[Children] = {
			Style.Corner(scope),
			Style.Stroke(scope, {
				Color = Theme.Colors.Border,
				Thickness = Theme.Dimensions.Stroke,
			}),
			scope:New "ScrollingFrame" {
				Name = "List",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.fromScale(0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingEnabled = scrolls,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = if scrolls then 4 else 0,
				ScrollBarImageColor3 = Theme.Colors.Muted,
				VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
				ElasticBehavior = if scrolls
					then Enum.ElasticBehavior.WhenScrollable
					else Enum.ElasticBehavior.Never,
				[Children] = {
					Layout.List(scope),
					optionButtons,
				},
			},
		},
	}

	field = scope:New "TextButton" {
		Name = "Select",
		Size = UDim2.fromScale(1, 1),
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		BackgroundColor3 = fieldColor,
		Active = scope:Computed(function(use)
			return not use(disabled)
		end),
		[Children] = {
			Style.Corner(scope),
			Style.Stroke(scope, {
				Color = scope:Computed(function(use)
					return if use(open) then use(Theme.Colors.AccentBorder) else use(Theme.Colors.Border)
				end),
				Thickness = Theme.Dimensions.Stroke,
			}),
			Layout.Pad(scope, { All = Theme.Spacing.XS }),
			scope:New "TextLabel" {
				Name = "Value",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = scope:Computed(function(use)
					return UDim2.new(1, -(14 + use(Theme.Spacing.XS)), 1, 0)
				end),
				Font = Theme.Typography.Font,
				Text = label,
				TextScaled = true,
				TextColor3 = textColor,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				Active = false,
			},
			Icon(scope, {
				Image = Icons.ChevronUp,
				Size = 14,
				Color = chevronColor,
				Rotation = chevronRotation,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
			}),
		},
		[OnEvent "MouseEnter"] = function()
			hovered:set(true)
		end,
		[OnEvent "MouseLeave"] = function()
			hovered:set(false)
			pressed:set(false)
		end,
		[OnEvent "MouseButton1Down"] = function()
			if not peek(disabled) then
				pressed:set(true)
			end
		end,
		[OnEvent "MouseButton1Up"] = function()
			pressed:set(false)
		end,
		[OnEvent "Activated"] = function()
			setOpen(not peek(open))
		end,
	} :: GuiObject

	return field
end

return Select
