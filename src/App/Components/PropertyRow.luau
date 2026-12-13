--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local function PropertyRow(scope: Scope, props: {
	Label: string,
	Control: Fusion.Child,
	LayoutOrder: number?,
})
	return scope:New "Frame" {
		Name = "PropertyRow",
		LayoutOrder = props.LayoutOrder or 0,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,

		[Children] = {
			Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.LG }),

			scope:New "TextLabel" {
				Name = "Label",
				Size = UDim2.new(0.4, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = props.Label,
				TextColor3 = Theme.Colors.Text,
				TextScaled = true,
				Font = Theme.Typography.Font,
				TextXAlignment = Enum.TextXAlignment.Left,
				[Children] = {
					Layout.Pad(scope, { All = Theme.Spacing.Field }),
				},
			},

			scope:New "Frame" {
				Name = "Control",
				Size = scope:Computed(function(use)
					return UDim2.new(0.6, -use(Theme.Spacing.LG), 1, 0)
				end),
				BackgroundTransparency = 1,

				[Children] = { props.Control },
			},
		},
	}
end

return PropertyRow
