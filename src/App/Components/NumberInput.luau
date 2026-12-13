--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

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
	local last = initialValue
	local box: TextBox

	box = scope:New "TextBox" {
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
			Style.Corner(scope),
			Layout.Pad(scope, { All = Theme.Spacing.XS }),
			Style.Stroke(scope, {
				Color = Theme.Colors.Border,
				Thickness = Theme.Dimensions.Stroke,
			}),
		},

		[OnEvent "FocusLost"] = function()
			local value = tonumber(box.Text)

			if value == nil then
				box.Text = tostring(last)
				return
			end

			if props.Min ~= nil then
				value = math.max(props.Min, value)
			end

			if props.Max ~= nil then
				value = math.min(props.Max, value)
			end

			box.Text = tostring(value)
			last = value

			if props.OnChange then
				props.OnChange(value)
			end
		end,
	}

	return box
end

return NumberInput
