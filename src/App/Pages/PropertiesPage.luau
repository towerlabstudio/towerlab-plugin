--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local TextInput = require(script.Parent.Parent.Components.TextInput)
local NumberInput = require(script.Parent.Parent.Components.NumberInput)
local Checkbox = require(script.Parent.Parent.Components.Checkbox)

local Children = Fusion.Children 

type Scope = Fusion.Scope<typeof(Fusion)>

local function PropertiesPage(scope: Scope)
	return scope:New "Frame" {
		Name = "PropertiesPage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.XS }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),
			PropertyRow(scope, {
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
				Label = "Anchored",
				Control = Checkbox(scope, {
					Value = true,
					OnChange = function(value)
						print("Anchored:", value)
					end,
				}),
			}),
		},
	}
end

return PropertiesPage
