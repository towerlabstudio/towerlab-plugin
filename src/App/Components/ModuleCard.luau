--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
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
	OnActivated: (() -> ())?,
	Selected: Fusion.UsedAs<boolean>?,
	Disabled: Fusion.UsedAs<boolean>?,
})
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
			color = Theme.shade(color, Theme.ColorModifiers.Surface.Selected)
		end
		if use(pressed) then
			color = Theme.shade(color, Theme.ColorModifiers.Surface.Pressed)
		elseif use(hovered) then
			color = Theme.shade(color, Theme.ColorModifiers.Surface.Hover)
		end
		return color
	end), SPRING_SPEED, 1)

	local textColor = scope:Computed(function(use)
		return if use(disabled) then use(Theme.Colors.Disabled) else use(Theme.Colors.Text)
	end)

	return scope:New "TextButton" {
		Name = "ModuleCard",
		LayoutOrder = props.LayoutOrder,
		BackgroundColor3 = background,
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
			Layout.Pad(scope, { All = Theme.Spacing.Compact }),
			Layout.List(scope, {
				Gap = Theme.Spacing.Compact,
				HAlign = "Center",
				VAlign = "Center",
			}),
			scope:New "ImageLabel" {
				LayoutOrder = 1,
				Image = props.Icon,
				ImageColor3 = scope:Computed(function(use)
					return if use(disabled) then use(Theme.Colors.Disabled) else Color3.new(1, 1, 1)
				end),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = false,
				Size = UDim2.new(0, Theme.Dimensions.SizeLG, 0, Theme.Dimensions.SizeLG),
			},
			scope:New "TextLabel" {
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = false,
				Size = UDim2.new(1, 0, 0, Theme.Dimensions.SizeMD),
				TextScaled = true,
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
