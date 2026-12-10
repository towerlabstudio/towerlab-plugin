--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local function Navbar(scope: Scope, props: {
	LayoutOrder: number,
	OnHome: () -> (),
})
	return scope:New "Frame" {
		Name = "Header",
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Theme.Colors.Surface,
		[Children] = {
			Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.Compact }),
			Layout.Pad(scope, { All = Theme.Spacing.Compact }),
			scope:New "ImageLabel" {
				LayoutOrder = 1,
				Image = Icons.Logo,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				[Children] = {
					Style.Aspect(scope),
				},
			},
			scope:New "TextButton" {
				LayoutOrder = 2,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				AutoButtonColor = false,
				BackgroundColor3 = Theme.Colors.Background,
				Text = "",
				[OnEvent "Activated"] = function()
					props.OnHome()
				end,
				[Children] = {
					Layout.Flex(scope, { Mode = "Custom", Ratio = 1 }),
					Style.Corner(scope),
					Layout.Pad(scope, { All = Theme.Spacing.Field }),
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.Compact }),

					scope:New "ImageLabel" {
						LayoutOrder = 1,
						Image = Icons.Home,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							Style.Aspect(scope),
						},
					},

					scope:New "TextLabel" {
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						Text = "Home",
						TextColor3 = Theme.Colors.Text,
						Font = Theme.Typography.Font,
						TextScaled = true,
						TextXAlignment = Enum.TextXAlignment.Left,
					},
				},
			},
			scope:New "TextButton" {
				LayoutOrder = 3,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				AutoButtonColor = false,
				BackgroundColor3 = Theme.Colors.Background,
				Text = "",
				[Children] = {
					Layout.Flex(scope, { Mode = "Custom", Ratio = 3 }),
					Style.Corner(scope),
					Layout.Pad(scope, { All = Theme.Spacing.Field }),
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.Compact }),

					scope:New "ImageLabel" {
						LayoutOrder = 1,
						Image = Icons.Search,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							Style.Aspect(scope),
						},
					},

					scope:New "TextLabel" {
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						Text = "Go to...",
						TextColor3 = Theme.Colors.Text,
						Font = Theme.Typography.Font,
						TextScaled = true,
						TextXAlignment = Enum.TextXAlignment.Left,
					},
				},
			},
			scope:New "ImageButton" {
				LayoutOrder = 4,
				Image = Icons.Settings,
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				[Children] = {
					Style.Aspect(scope),
				},
			},
		},
	}
end

return Navbar
