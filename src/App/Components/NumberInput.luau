--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local function NumberInput(scope: Scope, props: {
	Value: number?,
	Placeholder: string?,
	Min: number?,
	Max: number?,
	OnChange: ((number) -> ())?,
})
	local initialValue = props.Value or 0

	return scope:New "TextBox" {
		Name = "NumberInput",
		Size = UDim2.fromScale(1, 1),

		BackgroundColor3 = Theme.Colors.Surface,
		TextColor3 = Theme.Colors.Text,
		PlaceholderColor3 = Theme.Colors.Muted,

		Text = tostring(initialValue),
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
			local value = tonumber(input.Text)

			if value == nil then
				input.Text = tostring(initialValue)
				return
			end

			if props.Min then
				value = math.max(props.Min, value)
			end

			if props.Max then
				value = math.min(props.Max, value)
			end

			input.Text = tostring(value)

			if props.OnChange then
				props.OnChange(value)
			end
		end,
	}
end

return NumberInput
