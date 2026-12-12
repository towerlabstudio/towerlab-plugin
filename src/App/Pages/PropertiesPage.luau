--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local TextInput = require(script.Parent.Parent.Components.TextInput)
local NumberInput = require(script.Parent.Parent.Components.NumberInput)
local Checkbox = require(script.Parent.Parent.Components.Checkbox)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local Spacer = require(script.Parent.Parent.Components.Spacer)

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local function PropertiesPage(scope: Scope)
	local locked = scope:Value(false)

	return scope:New "Frame" {
		Name = "PropertiesPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.XS }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),
			PropertyRow(scope, {
				LayoutOrder = 1,
				Label = "Name",
				Control = TextInput(scope, {
					Value = "TowerLab",
					Placeholder = "Enter name",
					OnChange = function(value)
						print("Name:", value)
					end,
				}),
			}),
			PropertyRow(scope, {
				LayoutOrder = 2,
				Label = "Transparency",
				Control = NumberInput(scope, {
					Value = 0.5,
					Min = 0,
					Max = 1,
					OnChange = function(value)
						print("Transparency:", value)
					end,
				}),
			}),
			PropertyRow(scope, {
				LayoutOrder = 3,
				Label = "Anchored",
				Control = Checkbox(scope, {
					Value = true,
					OnChange = function(value)
						print("Anchored:", value)
					end,
				}),
			}),
			PropertyRow(scope, {
				LayoutOrder = 4,
				Label = "Material",
				Control = Select(scope, {
					Value = Enum.Material.Plastic,
					Options = Enum.Material,
					OnChange = function(value)
						print("Material:", value)
					end,
				}),
			}),
			PropertyRow(scope, {
				LayoutOrder = 5,
				Label = "Shape",
				Control = Select(scope, {
					Value = Enum.PartType.Block,
					Options = {
						{ Value = Enum.PartType.Block, Label = "Block" },
						{ Value = Enum.PartType.Ball, Label = "Ball" },
						{ Value = Enum.PartType.Cylinder, Label = "Cylinder" },
						{ Value = Enum.PartType.Wedge, Label = "Wedge" },
					},
					OnChange = function(value)
						print("Shape:", value)
					end,
				}),
			}),
			Button(scope, {
				LayoutOrder = 5,
				Text = "Apply",
				Icon = Icons.Check,
				Dir = "Col",
				Variant = "Solid",
				Color = "Surface",
				Disabled = true,
				OnClick = function()
					print("Apply")
				end,
			}),
			Button(scope, {
				LayoutOrder = 5,
				Text = "Apply",
				Icon = Icons.Check,
				Dir = "Col",
				Variant = "Solid",
				Color = "Primary",
				Disabled = true,
				OnClick = function()
					print("Apply")
				end,
			}),
			scope:New "Frame" {
				Name = "Actions",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, {
						Dir = "Row",
						Gap = Theme.Spacing.SM,
						VAlign = "Center",
					}),
					Button(scope, {
						LayoutOrder = 1,
						Icon = Icons.Search,
						Variant = "Ghost",
						Color = "Surface",
						OnClick = function()
							print("Search")
						end,
					}),
					Button(scope, {
						LayoutOrder = 2,
						Text = "Lock",
						Variant = "Outline",
						Color = "Surface",
						Selected = locked,
						OnClick = function()
							locked:set(not peek(locked))
						end,
					}),
					Button(scope, {
						LayoutOrder = 3,
						Text = "Reset",
						Variant = "Solid",
						Color = "Surface",
						OnClick = function()
							print("Reset")
						end,
					}),
					Spacer(scope, {
						LayoutOrder = 4,
					}),
					Button(scope, {
						LayoutOrder = 5,
						Text = "Apply",
						Icon = Icons.Check,
						Variant = "Solid",
						Color = "Primary",
						OnClick = function()
							print("Apply")
						end,
					}),
				},
			},
		},
	}
end

return PropertiesPage
