--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local NumberInput = require(script.Parent.Parent.Components.NumberInput)
local Heading = require(script.Parent.Parent.Components.Heading)
local Hint = require(script.Parent.Parent.Components.Hint)
local GeometryTools = require(script.Parent.Parent.Modules.Geometry.GeometryTools)
local Analytics = require(script.Parent.Parent.Modules.Analytics)

local Selection = game:GetService("Selection")

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32

local function GeometryPage(scope: Scope)
	local canHollow = scope:Value(false)
	local canFrame = scope:Value(false)
	local canCut = scope:Value(false)
	local canNegate = scope:Value(false)
	local canDistribute = scope:Value(false)
	local canEditModel = scope:Value(false)
	local sizeWatches: { RBXScriptConnection } = {}

	local function clearSizeWatches()
		for _, connection in ipairs(sizeWatches) do
			connection:Disconnect()
		end
		table.clear(sizeWatches)
	end

	local function refresh()
		clearSizeWatches()
		canHollow:set(GeometryTools.canHollow())
		canFrame:set(GeometryTools.canFrame())
		canCut:set(GeometryTools.canCut())
		canNegate:set(GeometryTools.canNegate())
		canDistribute:set(GeometryTools.canDistribute())
		canEditModel:set(GeometryTools.canEditModel())

		for _, inst in ipairs(Selection:Get()) do
			if inst:IsA("BasePart") then
				table.insert(sizeWatches, inst:GetPropertyChangedSignal("Size"):Connect(function()
					canHollow:set(GeometryTools.canHollow())
					canFrame:set(GeometryTools.canFrame())
				end))
			end
		end
	end

	table.insert(scope, Selection.SelectionChanged:Connect(refresh))
	table.insert(scope, clearSizeWatches)
	refresh()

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

			Heading(scope, { LayoutOrder = 1, Text = "Cut into part" }),

			scope:New "Frame" {
				Name = "CutActions",
				LayoutOrder = 2,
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
							Analytics.featureUsed("geometry_tools", "cut")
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
							Analytics.featureUsed("geometry_tools", "negate")
							refresh()
						end,
					})),
				},
			},

			Hint(scope, {
				LayoutOrder = 3,
				Text = "Select a part as your mask, press Negate. Then place it inside a wall or frame, and press Cut. You can use multiple masks or select multiple parts.",
			}),

			Heading(scope, { LayoutOrder = 4, Text = "Create frame around parts" }),

			Button(scope, {
				LayoutOrder = 5,
				Text = "Frame",
				Icon = Icons.BoxModel2,
				Variant = "Solid",
				Color = "Primary",
				Disabled = scope:Computed(function(use)
					return not use(canFrame)
				end),
				OnClick = function()
					GeometryTools.frame()
					Analytics.featureUsed("geometry_tools", "frame")
					refresh()
				end,
			}),

			PropertyRow(scope, {
				LayoutOrder = 6,
				Label = "Direction",
				Control = Select(scope, {
					Value = GeometryTools.getDirection(),
					Options = {
						{ Value = "Y", Label = "Up" },
						{ Value = "X", Label = "Side" },
						{ Value = "Z", Label = "Back" },
						{ Value = "Box", Label = "Box" },
					},
					OnChange = function(value)
						if value ~= "X" and value ~= "Y" and value ~= "Z" and value ~= "Box" then
							return
						end
						GeometryTools.setDirection(value)
						refresh()
					end,
				}),
			}),

			Hint(scope, {
				LayoutOrder = 7,
				Text = "Creates a frame around every selected part. Direction decides where the holes will be.",
			}),

			-- Direction (vertical / horizontal) moves to settings later.
			Heading(scope, { LayoutOrder = 8, Text = "Distribute evenly between parts" }),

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
					Analytics.featureUsed("geometry_tools", "distribute")
					refresh()
				end,
			}),

			Hint(scope, {
				LayoutOrder = 10,
				Text = "Select multiple parts, and it evenly distributes the parts placed in between the two farthest parts.",
			}),

			Heading(scope, { LayoutOrder = 11, Text = "Hollow / Create room" }),

			Button(scope, {
				LayoutOrder = 12,
				Text = "Make Hollow",
				Icon = Icons.BoxModel,
				Variant = "Solid",
				Color = "Primary",
				Disabled = scope:Computed(function(use)
					return not use(canHollow)
				end),
				OnClick = function()
					GeometryTools.hollow()
					Analytics.featureUsed("geometry_tools", "hollow")
					refresh()
				end,
			}),

			PropertyRow(scope, {
				LayoutOrder = 13,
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
				LayoutOrder = 14,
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

			Hint(scope, {
				LayoutOrder = 15,
				Text = "Select one or more parts, set thickness and location, and each one becomes an enclosed box.",
			}),

			Heading(scope, { LayoutOrder = 16, Text = "Set Model Origin" }),

			scope:New "Frame" {
				Name = "ModelActions",
				LayoutOrder = 17,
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
							Analytics.featureUsed("geometry_tools", "recenter_origin")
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
							Analytics.featureUsed("geometry_tools", "parts_to_origin")
							refresh()
						end,
					})),
				},
			},

			Hint(scope, {
				LayoutOrder = 18,
				Text = "Recenter origin sets the model's origin to the center of parts, and parts to origin moves the center of parts to the model's origin.",
			}),
		},
	}
end

return GeometryPage
