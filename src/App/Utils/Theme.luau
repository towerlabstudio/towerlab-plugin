--!strict
-- Live theme. Definitions are registered with addTheme from App/Themes.luau.
-- Applying a theme copies the whole object onto these values, so a mode
-- change can alter any field, not only colors.

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local PluginConfig = require(script.Parent.Parent.Modules.PluginConfig)

local peek = Fusion.peek

local Theme = {} :: ThemeModule

export type Shade = (color: Color3, amount: number) -> Color3

export type ColorTokens = {
	Background: Color3,
	Surface: Color3,
	Text: Color3,
	Muted: Color3,
	Disabled: Color3,
	Border: Color3,
	Accent: Color3,
	AccentText: Color3,
	AccentBorder: Color3,
}

export type ColorModifiers = {
	Accent: { Hover: number, Pressed: number, Selected: number },
	Surface: { Hover: number, Pressed: number, Selected: number },
	Subtle: { Hover: number, Pressed: number },
}

export type Transparencies = {
	Accent: {
		Hover: number,
		Pressed: number,
		Selected: number,
		SelectedHover: number,
	},
}

export type Typography = {
	Font: EnumItem,
	FontBold: EnumItem,
	SizeSM: number,
	SizeMD: number,
	SizeLG: number,
}

export type Spacing = {
	XS: number,
	SM: number,
	MD: number,
	LG: number,
	XL: number,
	XXL: number,
	XXXL: number,
	Field: number,
	Compact: number,
}

export type Dimensions = {
	CornerRadius: number,
	SizeSM: number,
	SizeMD: number,
	SizeLG: number,
	Stroke: number,
}

export type ThemeSpec = {
	Colors: ColorTokens,
	ColorModifiers: ColorModifiers,
	Transparencies: Transparencies,
	Typography: Typography,
	Spacing: Spacing,
	Dimensions: Dimensions,
	shade: Shade?,
}

export type LiveColors = {
	Background: Fusion.Value<Color3>,
	Surface: Fusion.Value<Color3>,
	Text: Fusion.Value<Color3>,
	Muted: Fusion.Value<Color3>,
	Disabled: Fusion.Value<Color3>,
	Border: Fusion.Value<Color3>,
	Accent: Fusion.Value<Color3>,
	AccentText: Fusion.Value<Color3>,
	AccentBorder: Fusion.Value<Color3>,
}

export type LiveColorModifiers = {
	Accent: { Hover: Fusion.Value<number>, Pressed: Fusion.Value<number>, Selected: Fusion.Value<number> },
	Surface: { Hover: Fusion.Value<number>, Pressed: Fusion.Value<number>, Selected: Fusion.Value<number> },
	Subtle: { Hover: Fusion.Value<number>, Pressed: Fusion.Value<number> },
}

export type LiveTransparencies = {
	Accent: {
		Hover: Fusion.Value<number>,
		Pressed: Fusion.Value<number>,
		Selected: Fusion.Value<number>,
		SelectedHover: Fusion.Value<number>,
	},
}

export type LiveTypography = {
	Font: Fusion.Value<EnumItem>,
	FontBold: Fusion.Value<EnumItem>,
	SizeSM: Fusion.Value<number>,
	SizeMD: Fusion.Value<number>,
	SizeLG: Fusion.Value<number>,
}

export type LiveSpacing = {
	XS: Fusion.Value<number>,
	SM: Fusion.Value<number>,
	MD: Fusion.Value<number>,
	LG: Fusion.Value<number>,
	XL: Fusion.Value<number>,
	XXL: Fusion.Value<number>,
	XXXL: Fusion.Value<number>,
	Field: Fusion.Value<number>,
	Compact: Fusion.Value<number>,
}

export type LiveDimensions = {
	CornerRadius: Fusion.Value<number>,
	SizeSM: Fusion.Value<number>,
	SizeMD: Fusion.Value<number>,
	SizeLG: Fusion.Value<number>,
	Stroke: Fusion.Value<number>,
}

export type ThemeModule = {
	Colors: LiveColors,
	ColorModifiers: LiveColorModifiers,
	Transparencies: LiveTransparencies,
	Typography: LiveTypography,
	Spacing: LiveSpacing,
	Dimensions: LiveDimensions,

	addTheme: (name: string, spec: ThemeSpec) -> (),
	shade: Shade,
	getMode: () -> PluginConfig.ThemeMode,
	setMode: (mode: PluginConfig.ThemeMode) -> (),
	start: () -> (() -> ()),
}

local registry: { [string]: ThemeSpec } = {}
local live: { [string]: any }? = nil
local shadeImpl: Shade = function(color)
	return color
end
local themeScope = Fusion.scoped(Fusion)
local listening = false

local function isLeaf(value: any): boolean
	local kind = typeof(value)
	return kind == "Color3" or kind == "number" or kind == "EnumItem"
end

local function build(source: { [string]: any }): { [string]: any }
	local node: { [string]: any } = {}
	for key, value in source do
		if typeof(value) == "table" then
			node[key] = build(value)
		elseif isLeaf(value) then
			node[key] = themeScope:Value(value)
		end
	end
	return node
end

local function applyOnto(source: { [string]: any }, node: { [string]: any })
	for key, value in source do
		local slot = node[key]
		if slot == nil then
			continue
		end
		if typeof(value) == "table" then
			applyOnto(value, slot)
		elseif isLeaf(value) and peek(slot) ~= value then
			slot:set(value)
		end
	end
end

local function studioIsLight(): boolean
	local ok, theme = pcall(function()
		return settings().Studio.Theme
	end)
	if not ok or typeof(theme) ~= "Instance" or not theme:IsA("StudioTheme") then
		return false
	end
	if theme.Name == "Light" then
		return true
	end
	if theme.Name == "Dark" then
		return false
	end
	local colorOk, background = pcall(function()
		return theme:GetColor(Enum.StudioStyleGuideColor.MainBackground)
	end)
	if not colorOk or typeof(background) ~= "Color3" then
		return false
	end
	return (background.R + background.G + background.B) / 3 > 0.6
end

local function resolvedName(): string
	local mode = PluginConfig.getTheme()
	if mode == "light" or mode == "dark" then
		return mode
	end
	return if studioIsLight() then "light" else "dark"
end

local function apply()
	local spec = registry[resolvedName()]
	local node = live
	if spec == nil or node == nil then
		return
	end
	applyOnto(spec, node)
	if typeof(spec.shade) == "function" then
		shadeImpl = spec.shade
	end
end

function Theme.addTheme(name: string, spec: ThemeSpec)
	registry[name] = spec
	if live == nil then
		local built = build(spec)
		live = built
		Theme.Colors = built.Colors :: LiveColors
		Theme.ColorModifiers = built.ColorModifiers :: LiveColorModifiers
		Theme.Transparencies = built.Transparencies :: LiveTransparencies
		Theme.Typography = built.Typography :: LiveTypography
		Theme.Spacing = built.Spacing :: LiveSpacing
		Theme.Dimensions = built.Dimensions :: LiveDimensions
	end
	if typeof(spec.shade) == "function" and shadeImpl ~= spec.shade and resolvedName() == name then
		shadeImpl = spec.shade
	end
end

function Theme.shade(color: Color3, amount: number): Color3
	return shadeImpl(color, amount)
end

function Theme.getMode(): PluginConfig.ThemeMode
	return PluginConfig.getTheme()
end

function Theme.setMode(mode: PluginConfig.ThemeMode)
	PluginConfig.setTheme(mode)
	apply()
end

function Theme.start(): () -> ()
	apply()
	if listening then
		return function() end
	end
	listening = true
	local connection = settings().Studio.ThemeChanged:Connect(function()
		if PluginConfig.getTheme() == "auto" then
			apply()
		end
	end)
	return function()
		connection:Disconnect()
		listening = false
	end
end

return Theme
