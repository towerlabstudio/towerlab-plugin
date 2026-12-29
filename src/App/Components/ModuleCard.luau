--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local SPRING_SPEED = 40

local function ModuleCard(scope: Scope, props: {
	LayoutOrder: number,
	Label: string,
	Icon: string,
	Variant: string?,
	Size: string?,
	OnActivated: (() -> ())?,
	Selected: Fusion.UsedAs<boolean>?,
	Disabled: Fusion.UsedAs<boolean>?,
})
	local variant = props.Variant or "Solid"
	assert(variant == "Solid" or variant == "Outline", `Unknown variant: {variant}`)
	local outline = variant == "Outline"
	local sizeName = props.Size or "MD"
	assert(sizeName == "MD" or sizeName == "SM", `Unknown size: {sizeName}`)
	local compact = sizeName == "SM"

	local selected = props.Selected or false
	local disabled = props.Disabled or false
	local hovered = scope:Value(false)
	local pressed = scope:Value(false)

	local background = scope:Spring(scope:Computed(function(use)
		if use(disabled) then
			return use(Theme.Colors.AccentBorder)
		end
		local color = use(Theme.Colors.Surface)
		if use(selected) then
			color = Theme.shade(color, use(Theme.ColorModifiers.Surface.Selected))
		end
		if use(pressed) then
			color = Theme.shade(color, use(Theme.ColorModifiers.Surface.Pressed))
		elseif use(hovered) then
			color = Theme.shade(color, use(Theme.ColorModifiers.Surface.Hover))
		end
		return color
	end), SPRING_SPEED, 1)

	local backgroundTransparency = scope:Spring(scope:Computed(function(use)
		if not outline or use(disabled) or use(selected) or use(pressed) or use(hovered) then
			return 0
		end
		return 1
	end), SPRING_SPEED, 1)

	local textColor = scope:Computed(function(use)
		return if use(disabled) then use(Theme.Colors.Disabled) else use(Theme.Colors.Text)
	end)

	return scope:New "TextButton" {
		Name = "ModuleCard",
		LayoutOrder = props.LayoutOrder,
		BackgroundColor3 = background,
		BackgroundTransparency = backgroundTransparency,
		Size = UDim2.new(1, 0, 1, 0),
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Text = "",
		Active = scope:Computed(function(use)
			return not use(disabled)
		end),
		[OnEvent "MouseEnter"] = function()
			hovered:set(true)
		end,
		[OnEvent "MouseLeave"] = function()
			hovered:set(false)
			pressed:set(false)
		end,
		[OnEvent "MouseButton1Down"] = function()
			if not peek(disabled) then
				pressed:set(true)
			end
		end,
		[OnEvent "MouseButton1Up"] = function()
			pressed:set(false)
		end,
		[OnEvent "Activated"] = function()
			if peek(disabled) then
				return
			end
			if props.OnActivated then
				props.OnActivated()
			end
		end,
		[Children] = {
			Style.Corner(scope),
			Layout.Pad(scope, { All = if compact then Theme.Spacing.XS else Theme.Spacing.Compact }),
			Layout.List(scope, {
				Gap = if compact then Theme.Spacing.XS else Theme.Spacing.Compact,
				HAlign = "Center",
				VAlign = "Center",
			}),
			Style.Stroke(scope, {
				Color = Theme.Colors.Border,
				Thickness = Theme.Dimensions.Stroke,
			}),
			scope:New "ImageLabel" {
				LayoutOrder = 1,
				Image = props.Icon,
				ImageColor3 = scope:Computed(function(use)
					if use(disabled) then
						return use(Theme.Colors.Disabled)
					end
					return if outline then use(Theme.Colors.Text) else Color3.new(1, 1, 1)
				end),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = false,
				Size = scope:Computed(function(use)
					local side = use(Theme.Dimensions.SizeLG)
					return UDim2.fromOffset(side, side)
				end),
			},
			scope:New "TextLabel" {
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = false,
				Size = if compact
					then UDim2.new(1, 0, 0, 0)
					else scope:Computed(function(use)
						return UDim2.new(1, 0, 0, use(Theme.Dimensions.SizeMD))
					end),
				AutomaticSize = if compact then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
				TextScaled = not compact,
				TextWrapped = compact,
				TextSize = Theme.Typography.SizeMD,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				Font = Theme.Typography.Font,
				TextColor3 = textColor,
				Text = props.Label,
			},
		},
	}
end

return ModuleCard
