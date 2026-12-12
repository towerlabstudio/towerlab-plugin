--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)
local Icon = require(script.Parent.Icon)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

-- Variant: Solid, Outline, Ghost. Color: Primary, Surface.
-- Size: SM, MD, LG. Icon only is square. Fill stretches to the parent.
local SPRING_SPEED = 40

type Paint = {
	Background: Color3,
	BackgroundTransparency: number,
	Text: Color3,
	Border: Color3,
}

type Metrics = {
	Height: number,
	PadX: number,
	Icon: number,
	Text: number,
	Gap: number,
}

local SIZES: { [string]: Metrics } = {
	SM = {
		Height = 20,
		PadX = 8,
		Icon = 12,
		Text = Theme.Typography.SizeSM,
		Gap = 4,
	},
	MD = {
		Height = 24,
		PadX = 10,
		Icon = 14,
		Text = Theme.Typography.SizeMD,
		Gap = 6,
	},
	LG = {
		Height = 32,
		PadX = 12,
		Icon = 16,
		Text = Theme.Typography.SizeLG,
		Gap = 8,
	},
}

local function lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function paint(
	variant: string,
	tone: string,
	isDisabled: boolean,
	isSelected: boolean,
	isPressed: boolean,
	isHovered: boolean
): Paint
	if isDisabled then
		return {
			Background = Theme.Colors.Surface,
			BackgroundTransparency = if variant == "Solid" then 0 else 1,
			Text = Theme.Colors.Disabled,
			Border = if variant == "Outline" and tone == "Primary"
				then Theme.Colors.Disabled
				else Theme.Colors.Border,
		}
	end

	if variant == "Solid" and tone == "Primary" then
		local background = Theme.Colors.Accent
		if isSelected then
			background = lighten(background, 0.16)
		end
		if isPressed then
			background = darken(background, 0.12)
		elseif isHovered then
			background = lighten(background, 0.12)
		end
		return {
			Background = background,
			BackgroundTransparency = 0,
			Text = Theme.Colors.AccentText,
			Border = background,
		}
	end

	if variant == "Solid" then
		local background = Theme.Colors.Surface
		if isPressed then
			background = Theme.Colors.Background
		elseif isHovered then
			background = lighten(background, 0.1)
		end
		return {
			Background = background,
			BackgroundTransparency = 0,
			Text = Theme.Colors.Text,
			Border = if isSelected then Theme.Colors.Accent else Theme.Colors.Border,
		}
	end

	local primary = tone == "Primary"
	local background = if primary then Theme.Colors.Accent else Theme.Colors.Surface
	local text = if primary then Theme.Colors.Accent else Theme.Colors.Text
	local border = if primary then Theme.Colors.Accent else Theme.Colors.Border
	local transparency = 1

	if isSelected then
		if primary then
			transparency = 0.78
		elseif variant == "Outline" then
			text = Theme.Colors.Accent
			border = Theme.Colors.Accent
		else
			text = Theme.Colors.Accent
			transparency = 0
		end
	end

	if isPressed then
		if primary then
			transparency = 0.55
		else
			background = lighten(Theme.Colors.Surface, 0.08)
			transparency = 0
		end
	elseif isHovered then
		if primary then
			transparency = if isSelected then 0.62 else 0.84
		else
			transparency = 0
		end
	end

	return {
		Background = background,
		BackgroundTransparency = transparency,
		Text = text,
		Border = border,
	}
end

local function Button(scope: Scope, props: {
	Text: string?,
	Icon: string?,
	Variant: string?,
	Color: string?,
	Size: string?,
	Fill: boolean?,
	LayoutOrder: number?,
	Disabled: Fusion.UsedAs<boolean>?,
	Selected: Fusion.UsedAs<boolean>?,
	OnClick: (() -> ())?,
})
	local variant = props.Variant or "Solid"
	local tone = props.Color or "Primary"
	local sizeName = props.Size or "MD"
	assert(
		variant == "Solid" or variant == "Outline" or variant == "Ghost",
		`Unknown variant: {variant}`
	)
	assert(tone == "Primary" or tone == "Surface", `Unknown color: {tone}`)
	local spec = assert(SIZES[sizeName], `Unknown size: {sizeName}`)

	local hasIcon = props.Icon ~= nil and props.Icon ~= ""
	local hasText = props.Text ~= nil and props.Text ~= ""
	assert(hasIcon or hasText, "Button needs Text or Icon")
	local iconOnly = hasIcon and not hasText

	local disabled = props.Disabled or false
	local selected = props.Selected or false
	local hovered = scope:Value(false)
	local pressed = scope:Value(false)

	local function appearance(use: Fusion.Use): Paint
		return paint(variant, tone, use(disabled), use(selected), use(pressed), use(hovered))
	end

	local background = scope:Spring(scope:Computed(function(use)
		return appearance(use).Background
	end), SPRING_SPEED, 1)
	local backgroundTransparency = scope:Spring(scope:Computed(function(use)
		return appearance(use).BackgroundTransparency
	end), SPRING_SPEED, 1)
	local textColor = scope:Spring(scope:Computed(function(use)
		return appearance(use).Text
	end), SPRING_SPEED, 1)
	local borderColor = scope:Spring(scope:Computed(function(use)
		return appearance(use).Border
	end), SPRING_SPEED, 1)

	local showBorder = variant == "Outline" or (variant == "Solid" and tone == "Surface")

	local size: UDim2
	local automatic = Enum.AutomaticSize.None
	local square = false
	if iconOnly and props.Fill then
		size = UDim2.new(0, 0, 1, 0)
		square = true
	elseif iconOnly then
		size = UDim2.fromOffset(spec.Height, spec.Height)
	elseif props.Fill then
		size = UDim2.fromScale(1, 1)
	else
		size = UDim2.fromOffset(0, spec.Height)
		automatic = Enum.AutomaticSize.X
	end

	local children: { Instance } = {
		Style.Corner(scope),
		Layout.List(scope, {
			Dir = "Row",
			Gap = if hasIcon and hasText then spec.Gap else 0,
			HAlign = "Center",
			VAlign = "Center",
		}),
	}

	if not iconOnly then
		table.insert(children, Layout.Pad(scope, { X = spec.PadX }))
	end
	if showBorder then
		table.insert(children, Style.Stroke(scope, {
			Color = borderColor,
			Thickness = Theme.Dimensions.Stroke,
		}))
	end
	if square then
		table.insert(children, Style.Aspect(scope))
	end
	if hasIcon then
		table.insert(children, Icon(scope, {
			Image = props.Icon or "",
			Size = spec.Icon,
			Color = textColor,
			LayoutOrder = 1,
		}))
	end
	if hasText then
		table.insert(children, scope:New "TextLabel" {
			Name = "Label",
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			Font = Theme.Typography.Font,
			Text = props.Text or "",
			TextSize = spec.Text,
			TextColor3 = textColor,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Active = false,
		})
	end

	return scope:New "TextButton" {
		Name = "Button",
		LayoutOrder = props.LayoutOrder or 0,
		Size = size,
		AutomaticSize = automatic,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Text = "",
		ClipsDescendants = props.Fill == true,
		BackgroundColor3 = background,
		BackgroundTransparency = backgroundTransparency,
		Active = scope:Computed(function(use)
			return not use(disabled)
		end),
		[Children] = children,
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
			if props.OnClick then
				props.OnClick()
			end
		end,
	}
end

return Button
