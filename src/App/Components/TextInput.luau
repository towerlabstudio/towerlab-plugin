--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local castToState = require(script.Parent.Parent.Parent.Fusion.State.castToState)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

local Children = Fusion.Children
local OnChange = Fusion.OnChange
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local function TextInput(scope: Scope, props: {
	Value: Fusion.UsedAs<string>?,
	Placeholder: string?,
	MultiLine: boolean?,
	Size: string?,
	Disabled: Fusion.UsedAs<boolean>?,
	OnChange: ((string) -> ())?,
	OnInput: ((string) -> ())?,
})
	local multiLine = props.MultiLine == true
	local sizeName = props.Size or "MD"
	assert(sizeName == "MD" or sizeName == "SM", `Unknown size: {sizeName}`)
	local compact = sizeName == "SM"
	local disabled = props.Disabled or false
	local bound = castToState(props.Value)
	local text = bound or scope:Value(if typeof(props.Value) == "string" then props.Value else "")

	return scope:New "TextBox" {
		Name = "TextInput",
		Size = UDim2.fromScale(1, 1),
		Active = scope:Computed(function(use)
			return not use(disabled)
		end),

		BackgroundColor3 = Theme.Colors.Surface,
		TextColor3 = Theme.Colors.Text,
		PlaceholderColor3 = Theme.Colors.Muted,

		Text = text,
		PlaceholderText = props.Placeholder or "",
		TextScaled = not multiLine and not compact,
		TextSize = Theme.Typography.SizeLG,
		TextWrapped = multiLine,
		MultiLine = multiLine,
		Font = Theme.Typography.Font,

		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = if multiLine then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
		ClearTextOnFocus = false,
		ClipsDescendants = true,

		[Children] = {
			Style.Corner(scope),
			Layout.Pad(scope, { All = Theme.Spacing.XS }),
			Style.Stroke(scope, {
				Color = Theme.Colors.Border,
				Thickness = Theme.Dimensions.Stroke,
			}),
		},

		[OnChange "Text"] = function(value: string)
			if bound == nil then
				(text :: Fusion.Value<string, any>):set(value)
			else
				bound:set(value)
			end
			if props.OnInput then
				props.OnInput(value)
			end
		end,

		[OnEvent "FocusLost"] = function(input: any)
			if props.OnChange then
				props.OnChange(input.Text)
			end
		end,
	}
end

return TextInput
