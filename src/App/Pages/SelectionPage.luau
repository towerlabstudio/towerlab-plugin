--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local BoxSelect = require(script.Parent.Parent.Modules.Selection.BoxSelect)
local Analytics = require(script.Parent.Parent.Modules.Analytics)

local Selection = game:GetService("Selection")

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32

local MODE_HINT: { [BoxSelect.BoxMode]: string } = {
	BoundingBox = "One box around the selected parts. A single part keeps its own box.",
	SelectionBox = "Each selected part, or each object inside a selected model or folder, is its own box.",
}

local INSIDE_HINT: { [BoxSelect.InsideMode]: string } = {
	Majority = "Selects a part when most of it sits inside the box.",
	FullyInside = "Selects a part only when the whole part sits inside the box.",
	Touching = "Selects any part the box touches.",
}

local function SelectionPage(scope: Scope)
	local canUse = scope:Value(BoxSelect.selectionCanUse())
	local boxMode = scope:Value(BoxSelect.getBoxMode())
	local insideMode = scope:Value(BoxSelect.getInsideMode())
	local notice = scope:Value("")
	local noticeWarn = scope:Value(false)

	local function refresh()
		canUse:set(BoxSelect.selectionCanUse())
	end

	local function show(result: BoxSelect.Result)
		notice:set(result.message)
		noticeWarn:set(not result.ok)
		refresh()
	end

	table.insert(scope, Selection.SelectionChanged:Connect(refresh))

	local function heading(order: number, text: string)
		return scope:New "TextLabel" {
			Name = "Heading",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			Font = Theme.Typography.FontBold,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}
	end

	local function hint(order: number, text: Fusion.UsedAs<string>)
		return scope:New "TextLabel" {
			Name = "Hint",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Typography.Font,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	end

	return scope:New "Frame" {
		Name = "SelectionPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			hint(1, "Select parts that form a box, then select everything inside it."),
			hint(2, scope:Computed(function(use)
				return if use(canUse) then "Selection can be used as a box" else "Select a part, model, or folder"
			end)),

			scope:New "Frame" {
				Name = "Actions",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Button(scope, {
						Text = "Select inside",
						Icon = Icons.Select,
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canUse)
						end),
						OnClick = function()
							local result = BoxSelect.select()
							if result.ok then
								Analytics.featureUsed("box_selector", "select_inside")
							end
							show(result)
						end,
					}),
				},
			},

			heading(4, "Box"),
			PropertyRow(scope, {
				LayoutOrder = 5,
				Label = "Mode",
				Control = Select(scope, {
					Value = peek(boxMode),
					Options = {
						{ Value = "BoundingBox", Label = "Bounding box" },
						{ Value = "SelectionBox", Label = "Selection box" },
					},
					OnChange = function(value)
						if value ~= "BoundingBox" and value ~= "SelectionBox" then
							return
						end
						local mode = value :: BoxSelect.BoxMode
						boxMode:set(mode)
						show(BoxSelect.setBoxMode(mode))
					end,
				}),
			}),
			hint(6, scope:Computed(function(use)
				return MODE_HINT[use(boxMode)]
			end)),

			PropertyRow(scope, {
				LayoutOrder = 7,
				Label = "Inside",
				Control = Select(scope, {
					Value = peek(insideMode),
					Options = {
						{ Value = "Majority", Label = "Majority" },
						{ Value = "FullyInside", Label = "Fully inside" },
						{ Value = "Touching", Label = "Touching" },
					},
					OnChange = function(value)
						if value ~= "Majority" and value ~= "FullyInside" and value ~= "Touching" then
							return
						end
						local mode = value :: BoxSelect.InsideMode
						insideMode:set(mode)
						show(BoxSelect.setInsideMode(mode))
					end,
				}),
			}),
			hint(8, scope:Computed(function(use)
				return INSIDE_HINT[use(insideMode)]
			end)),

			scope:New "TextLabel" {
				Name = "Notice",
				LayoutOrder = 9,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.Font,
				Text = notice,
				TextSize = Theme.Typography.SizeMD,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColor3 = scope:Computed(function(use)
					return if use(noticeWarn) then use(Theme.Colors.Text) else use(Theme.Colors.Muted)
				end),
				Visible = scope:Computed(function(use)
					return use(notice) ~= "" and use(noticeWarn)
				end),
			},
		},
	}
end

return SelectionPage
