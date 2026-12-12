--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local LightingPreview = require(script.Parent.Parent.Modules.Lighting.LightingPreview)
local NumberInput = require(script.Parent.Parent.Components.NumberInput)

local Selection = game:GetService("Selection")

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32

local function GeometryPage(scope: Scope)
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
            }),

            PropertyRow(scope, {
                LayoutOrder = 3,
                Label = "Wall thickness",
                Control = NumberInput(scope, {
                    Value = 1,
                    Min = 0.1,
                    Max = 100,
                    OnChange = function(value)
                    end,
                }),
            }),

            PropertyRow(scope, {
				LayoutOrder = 4,
				Label = "Location",
				Control = Select(scope, {
					Value = "Inside",
					Options = {
						{ Value = "Inside", Label = "Inside" },
                        -- { Value = "Center", Label = "Center" }, -- this can cause user confusion and have uneven, 0.5 stud placements
						{ Value = "Outside", Label = "Outside" },
					},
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
					})),
					slot(2, Button(scope, {
						Text = "Negate",
						Icon = Icons.BoxMargin,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
					})),
				},
			},

            -- this advanced option will be moved to settings later
            --[[PropertyRow(scope, {
				LayoutOrder = 7,
				Label = "Direction",
				Control = Select(scope, {
					Value = "Vertical",
					Options = {
						{ Value = "Vertical", Label = "Vertical" },
						{ Value = "Horizontal", Label = "Horizontal" },
					},
				}),
			}),]]

            heading(8, "Distribute evenly between parts"),

            Button(scope, {
                LayoutOrder = 9,
                Text = "Distribute",
                Icon = Icons.LayoutDistributeVertical,
                Variant = "Solid",
                Color = "Primary",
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
						--Icon = Icons.LayersDifference,
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
					})),
					slot(2, Button(scope, {
						Text = "Parts to Origin",
						--Icon = Icons.BoxMargin,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
					})),
				},
			},

        }
    }
end

return GeometryPage