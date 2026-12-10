--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local function ModuleCard(scope: Scope, props: {
	LayoutOrder: number,
	Label: string,
	Icon: string,
	OnActivated: (() -> ())?,
})
	return scope:New "TextButton" {
		Name = "ModuleCard",
		LayoutOrder = props.LayoutOrder,
		BackgroundColor3 = Theme.Colors.Surface,
		Size = UDim2.new(1, 0, 1, 0),
		AutoButtonColor = true,
		Text = "",
		[OnEvent "Activated"] = function()
			if props.OnActivated then
				props.OnActivated()
			end
		end,
		[Children] = {
			Style.Corner(scope),
			Layout.Pad(scope, { All = Theme.Spacing.Compact }),
			Layout.List(scope, {
				Gap = Theme.Spacing.Compact,
				HAlign = "Center",
				VAlign = "Center",
			}),
			scope:New "ImageLabel" {
				LayoutOrder = 1,
				Image = props.Icon,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, Theme.Dimensions.SizeLG, 0, Theme.Dimensions.SizeLG),
			},
			scope:New "TextLabel" {
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, Theme.Dimensions.SizeMD),
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				Font = Theme.Typography.Font,
				TextColor3 = Theme.Colors.Text,
				Text = props.Label,
			},
		},
	}
end

return ModuleCard
