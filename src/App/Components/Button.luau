--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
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
		Height = 24,
		PadX = 10,
		Icon = 14,
		Text = Theme.Typography.SizeMD,
		Gap = 6,
	},
	MD = {
		Height = 32,
		PadX = 12,
		Icon = 16,
		Text = Theme.Typography.SizeLG,
		Gap = 8,
	},
	LG = {
		Height = 40,
		PadX = 16,
		Icon = 20,
		Text = 20,
		Gap = 8,
	},
}

local function paint(
	use: Fusion.Use,
	variant: string,
	tone: string,
	isDisabled: boolean,
	isSelected: boolean,
	isPressed: boolean,
	isHovered: boolean
): Paint
	if isDisabled then
		return {
			Background = if tone == "Primary" then use(Theme.Colors.AccentBorder) else use(Theme.Colors.Surface),
			BackgroundTransparency = if variant == "Solid" then 0 else 1,
			Text = if tone == "Primary" then use(Theme.Colors.AccentText) else use(Theme.Colors.Disabled),
			Border = if variant == "Outline" and tone == "Primary"
				then use(Theme.Colors.Disabled)
				else use(Theme.Colors.Border),
		}
	end

	if variant == "Solid" and tone == "Primary" then
		local background = use(Theme.Colors.Accent)
		if isSelected then
			background = Theme.shade(background, use(Theme.ColorModifiers.Accent.Selected))
		end
		if isPressed then
			background = Theme.shade(background, use(Theme.ColorModifiers.Accent.Pressed))
		elseif isHovered then
			background = Theme.shade(background, use(Theme.ColorModifiers.Accent.Hover))
		end
		return {
			Background = background,
			BackgroundTransparency = 0,
			Text = use(Theme.Colors.AccentText),
			Border = background,
		}
	end

	if variant == "Solid" then
		local background = use(Theme.Colors.Surface)
		if isSelected then
			background = Theme.shade(background, use(Theme.ColorModifiers.Surface.Selected))
		end
		if isPressed then
			background = Theme.shade(background, use(Theme.ColorModifiers.Surface.Pressed))
		elseif isHovered then
			background = Theme.shade(background, use(Theme.ColorModifiers.Surface.Hover))
		end
		return {
			Background = background,
			BackgroundTransparency = 0,
			Text = use(Theme.Colors.Text),
			Border = if isSelected then use(Theme.Colors.AccentBorder) else use(Theme.Colors.Border),
		}
	end

	local primary = tone == "Primary"
	local background = if primary then use(Theme.Colors.Accent) else use(Theme.Colors.Surface)
	local text = if primary then use(Theme.Colors.Accent) else use(Theme.Colors.Text)
	local border = if primary then use(Theme.Colors.AccentBorder) else use(Theme.Colors.Border)
	local transparency = 1
	local accentTransparency = Theme.Transparencies.Accent

	if isSelected then
		if primary then
			transparency = use(accentTransparency.Selected)
		elseif variant == "Outline" then
			text = use(Theme.Colors.Accent)
			border = use(Theme.Colors.AccentBorder)
		else
			text = use(Theme.Colors.Accent)
			transparency = 0
		end
	end

	if isPressed then
		if primary then
			transparency = use(accentTransparency.Pressed)
		else
			background = Theme.shade(use(Theme.Colors.Surface), use(Theme.ColorModifiers.Subtle.Pressed))
			transparency = 0
		end
	elseif isHovered then
		if primary then
			transparency = if isSelected
				then use(accentTransparency.SelectedHover)
				else use(accentTransparency.Hover)
		else
			background = Theme.shade(use(Theme.Colors.Surface), use(Theme.ColorModifiers.Subtle.Hover))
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
	Dir: string?,
	IconRotation: Fusion.UsedAs<number>?,
	Disabled: Fusion.UsedAs<boolean>?,
	Selected: Fusion.UsedAs<boolean>?,
	OnClick: (() -> ())?,
})
	local variant = props.Variant or "Solid"
	local tone = props.Color or "Primary"
	local sizeName = props.Size or "MD"
	local dir = props.Dir or "Row"
	local column = dir == "Col"
	assert(dir == "Row" or dir == "Col", `Unknown direction: {dir}`)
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
		return paint(use, variant, tone, use(disabled), use(selected), use(pressed), use(hovered))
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
	elseif column then
		size = UDim2.fromOffset(0, 0)
		automatic = Enum.AutomaticSize.XY
	else
		size = UDim2.fromOffset(0, spec.Height)
		automatic = Enum.AutomaticSize.X
	end

	local children: { Instance } = {
		Style.Corner(scope),
		Layout.List(scope, {
			Dir = dir,
			Gap = if hasIcon and hasText
				then (if column then Theme.Spacing.Compact else spec.Gap)
				else 0,
			HAlign = "Center",
			-- Center in a fixed or filled box. A hugging column sizes to its
			-- contents, so top alignment keeps the padding even.
			VAlign = if column and not props.Fill then "Top" else "Center",
		}),
	}

	if not iconOnly then
		if column then
			table.insert(children, Layout.Pad(scope, { All = Theme.Spacing.Compact }))
		else
			table.insert(children, Layout.Pad(scope, { X = spec.PadX }))
		end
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
			Rotation = props.IconRotation,
			LayoutOrder = 1,
		}))
	end
	if hasText then
		table.insert(children, scope:New "TextLabel" {
			Name = "Label",
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = if column
				then (if props.Fill then UDim2.new(1, 0, 0, 0) else UDim2.fromOffset(0, 0))
				else UDim2.fromScale(0, 1),
			AutomaticSize = if column
				then (if props.Fill then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY)
				else Enum.AutomaticSize.X,
			Font = Theme.Typography.Font,
			Text = props.Text or "",
			TextSize = spec.Text,
			TextWrapped = column and props.Fill == true,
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
