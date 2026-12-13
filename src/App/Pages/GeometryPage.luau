--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local NumberInput = require(script.Parent.Parent.Components.NumberInput)
local GeometryTools = require(script.Parent.Parent.Modules.Geometry.GeometryTools)

local Selection = game:GetService("Selection")

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32

local function GeometryPage(scope: Scope)
	local canHollow = scope:Value(false)
	local canCut = scope:Value(false)
	local canNegate = scope:Value(false)
	local canDistribute = scope:Value(false)
	local canEditModel = scope:Value(false)
	local sizeWatch: RBXScriptConnection? = nil

	local function refresh()
		if sizeWatch ~= nil then
			sizeWatch:Disconnect()
			sizeWatch = nil
		end
		canHollow:set(GeometryTools.canHollow())
		canCut:set(GeometryTools.canCut())
		canNegate:set(GeometryTools.canNegate())
		canDistribute:set(GeometryTools.canDistribute())
		canEditModel:set(GeometryTools.canEditModel())

		local part = GeometryTools.getHollowPart()
		if part ~= nil then
			sizeWatch = part:GetPropertyChangedSignal("Size"):Connect(function()
				canHollow:set(GeometryTools.canHollow())
			end)
		end
	end

	table.insert(scope, Selection.SelectionChanged:Connect(refresh))
	table.insert(scope, function()
		if sizeWatch ~= nil then
			sizeWatch:Disconnect()
			sizeWatch = nil
		end
	end)
	refresh()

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

	local function slot(order: number, button: Instance)
		return scope:New "Frame" {
			Name = "Slot",
			LayoutOrder = order,
			Size = UDim2.fromScale(0, 1),
			BackgroundTransparency = 1,
			[Children] = {
				Layout.Flex(scope, { Mode = "Fill" }),
				button,
			},
		}
	end

	return scope:New "Frame" {
		Name = "GeometryPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			heading(1, "Hollow / Create Room"),

			Button(scope, {
				LayoutOrder = 2,
				Text = "Make Hollow",
				Icon = Icons.BoxModel2,
				Variant = "Solid",
				Color = "Primary",
				Disabled = scope:Computed(function(use)
					return not use(canHollow)
				end),
				OnClick = function()
					GeometryTools.hollow()
					refresh()
				end,
			}),

			PropertyRow(scope, {
				LayoutOrder = 3,
				Label = "Wall thickness",
				Control = NumberInput(scope, {
					Value = GeometryTools.getThickness(),
					Min = 0.1,
					Max = 100,
					OnChange = function(value)
						GeometryTools.setThickness(value)
						refresh()
					end,
				}),
			}),

			PropertyRow(scope, {
				LayoutOrder = 4,
				Label = "Location",
				Control = Select(scope, {
					Value = GeometryTools.getLocation(),
					Options = {
						{ Value = "Inside", Label = "Inside" },
						-- { Value = "Center", Label = "Center" }, -- uneven 0.5 stud walls
						{ Value = "Outside", Label = "Outside" },
					},
					OnChange = function(value)
						if value ~= "Inside" and value ~= "Outside" then
							return
						end
						GeometryTools.setLocation(value)
						refresh()
					end,
				}),
			}),

			heading(5, "Cut into part"),

			scope:New "Frame" {
				Name = "CutActions",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					slot(1, Button(scope, {
						Text = "Cut",
						Icon = Icons.LayersDifference,
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canCut)
						end),
						OnClick = function()
							GeometryTools.cut()
							refresh()
						end,
					})),
					slot(2, Button(scope, {
						Text = "Negate",
						Icon = Icons.BoxMargin,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canNegate)
						end),
						OnClick = function()
							GeometryTools.negate()
							refresh()
						end,
					})),
				},
			},

			-- Direction (vertical / horizontal) moves to settings later.
			heading(8, "Distribute evenly between parts"),

			Button(scope, {
				LayoutOrder = 9,
				Text = "Distribute",
				Icon = Icons.LayoutDistributeVertical,
				Variant = "Solid",
				Color = "Primary",
				Disabled = scope:Computed(function(use)
					return not use(canDistribute)
				end),
				OnClick = function()
					GeometryTools.distribute()
					refresh()
				end,
			}),

			heading(10, "Set Model Origin"),

			scope:New "Frame" {
				Name = "ModelActions",
				LayoutOrder = 11,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					slot(1, Button(scope, {
						Text = "Recenter Origin",
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canEditModel)
						end),
						OnClick = function()
							GeometryTools.recenterOrigin()
							refresh()
						end,
					})),
					slot(2, Button(scope, {
						Text = "Parts to Origin",
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canEditModel)
						end),
						OnClick = function()
							GeometryTools.partsToOrigin()
							refresh()
						end,
					})),
				},
			},
		},
	}
end

return GeometryPage
