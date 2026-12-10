--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local function TextInput(scope: Scope, props: {
	Value: string?,
	Placeholder: string?,
	OnChange: ((string) -> ())?,
})
	return scope:New "TextBox" {
		Name = "TextInput",
		Size = UDim2.fromScale(1, 1),

		BackgroundColor3 = Theme.Colors.Surface,
		TextColor3 = Theme.Colors.Text,
		PlaceholderColor3 = Theme.Colors.Muted,

		Text = props.Value or "",
		PlaceholderText = props.Placeholder or "",
		TextScaled = true,
		Font = Theme.Typography.Font,

		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,

		[Children] = {
			Layout.rounding(scope, Theme.Dimensions.CornerRadius),
			Layout.padding(scope, Theme.Spacing.XS),
			scope:New "UIStroke" {
				Color = Theme.Colors.Border,
				Thickness = Theme.Dimensions.Stroke,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
		},

		[OnEvent "FocusLost"] = function(input: any)
			if props.OnChange then
				props.OnChange(input.Text)
			end
		end,
	}
end

return TextInput
