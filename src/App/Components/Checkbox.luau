--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local function Checkbox(scope: Scope, props: {
	Value: boolean?,
	OnChange: ((boolean) -> ())?,
	Disabled: boolean?,
})
	local checked = scope:Value(props.Value or false)

	-- 0 = unchecked, 1 = checked
	local progress = scope:Spring(scope:Computed(function(use)
		return if use(checked) then 1 else 0
	end), 64)

	local backgroundColor = scope:Computed(function(use)
		return Theme.Colors.Surface:Lerp(Theme.Colors.Accent, use(progress))
	end)

	local borderColor = scope:Computed(function(use)
		return Theme.Colors.Border:Lerp(Theme.Colors.Accent, use(progress))
	end)

	return scope:New "TextButton" {
		Name = "Checkbox",
		Size = UDim2.fromOffset(24, 24),

		BackgroundColor3 = backgroundColor,
		Text = "",
		AutoButtonColor = false,
		Active = not (props.Disabled or false),

		[Children] = {
			Layout.rounding(scope, Theme.Dimensions.CornerRadius),

			scope:New "UIStroke" {
				Color = borderColor,
				Thickness = Theme.Dimensions.Stroke,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},

			scope:New "ImageLabel" {
				Name = "CheckIcon",
				Image = Icons.Check,
				ImageColor3 = Theme.Colors.AccentText,
				ImageTransparency = scope:Computed(function(use)
					return 1 - use(progress)
				end),

				Size = UDim2.fromOffset(14, 14),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),

				BackgroundTransparency = 1,
			},

			scope:New "ImageLabel" {
				Name = "XIcon",
				Image = Icons.X,
				ImageColor3 = Theme.Colors.Muted,
				ImageTransparency = scope:Computed(function(use)
					return use(progress)
				end),

				Size = UDim2.fromOffset(12, 12),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),

				BackgroundTransparency = 1,
			},
		},

		[OnEvent "Activated"] = function()
			if props.Disabled then
				return
			end

			local nextValue = not peek(checked)
			checked:set(nextValue)

			if props.OnChange then
				props.OnChange(nextValue)
			end
		end,
	}
end

return Checkbox
