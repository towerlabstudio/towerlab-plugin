--!strict

local Fusion = require(script.Parent.Parent.Fusion)
local PluginConfig = require(script.Parent.Modules.PluginConfig)

local peek = Fusion.peek

type ColorValue = Fusion.Value<Color3>

local function lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function shade(color: Color3, amount: number): Color3
	if amount >= 0 then
		return lighten(color, amount)
	else
		return darken(color, -amount)
	end
end

type Palette = {
	Background: Color3,
	Text: Color3,
	Surface: Color3,
	Muted: Color3,
	Disabled: Color3,
	Border: Color3,
	Accent: Color3,
	AccentText: Color3,
	AccentBorder: Color3,
}

-- Current dark palette. Names match the Studio guide where they were taken from it.
local DARK: Palette = {
	Background = Color3.fromRGB(25, 26, 31),
	Text = Color3.fromRGB(240, 241, 245),
	Surface = Color3.fromRGB(32, 34, 39),
	Muted = Color3.fromRGB(106, 111, 129),
	Disabled = Color3.fromRGB(73, 77, 90),
	Border = Color3.fromRGB(40, 41, 49),
	Accent = Color3.fromRGB(45, 212, 191),
	AccentText = Color3.fromRGB(15, 25, 25),
	AccentBorder = Color3.fromRGB(22, 107, 96),
}

local LIGHT: Palette = {
	Background = Color3.fromRGB(255, 255, 255), -- MainBackground
	Text = Color3.fromRGB(15, 15, 15), -- Custom near-black
	Surface = Color3.fromRGB(238, 239, 241), -- Mid / Light
	Muted = Color3.fromRGB(106, 111, 129), -- DimmedText
	Disabled = Color3.fromRGB(188, 190, 200), -- ScriptInformation
	Border = Color3.fromRGB(188, 190, 200), -- InputFieldBorder
	Accent = Color3.fromRGB(45, 212, 191),
	AccentText = Color3.fromRGB(15, 25, 25),
	AccentBorder = Color3.fromRGB(22, 107, 96),
}

-- Lives for the plugin session. Instances bind these values, and Computeds
-- must use() them so a theme change repaints an already open widget.
local themeScope = Fusion.scoped(Fusion)

local function valuesFrom(palette: Palette): { [string]: ColorValue }
	local values: { [string]: ColorValue } = {}
	for key, color in palette do
		values[key] = themeScope:Value(color)
	end
	return values
end

local colors = valuesFrom(DARK)
local listening = false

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

local function resolvedPalette(): Palette
	local mode = PluginConfig.getTheme()
	if mode == "light" then
		return LIGHT
	end
	if mode == "dark" then
		return DARK
	end
	return if studioIsLight() then LIGHT else DARK
end

local function apply()
	local palette = resolvedPalette() :: { [string]: Color3 }
	for key, value in colors do
		local nextColor = palette[key]
		if nextColor ~= nil and peek(value) ~= nextColor then
			value:set(nextColor)
		end
	end
end

local Theme = {
	Colors = colors :: {
		Background: ColorValue,
		Text: ColorValue,
		Surface: ColorValue,
		Muted: ColorValue,
		Disabled: ColorValue,
		Border: ColorValue,
		Accent: ColorValue,
		AccentText: ColorValue,
		AccentBorder: ColorValue,
	},

	-- fed to shade(). positive lightens, negative darkens.
	-- Accent: solid primary button
	-- Surface: solid surface button, select field, select row, module card
	-- Subtle: outline and ghost surface buttons
	ColorModifiers = {
		Accent = {
			Hover = 0.12,
			Pressed = -0.12,
			Selected = 0.16,
		},
		Surface = {
			Hover = 0.05,
			Pressed = -0.05,
			Selected = 0.18,
		},
		Subtle = {
			Hover = 0,
			Pressed = 0.08,
		},
	},

	-- BackgroundTransparency for outline and ghost primary. 1 is empty, 0 is solid.
	Transparencies = {
		Accent = {
			Hover = 0.84,
			Pressed = 0.55,
			Selected = 0.78,
			SelectedHover = 0.62,
		},
	},

	shade = shade,

	Typography = {
		Font = Enum.Font.BuilderSans,
		FontBold = Enum.Font.BuilderSansBold,
		SizeSM = 10,
		SizeMD = 12,
		SizeLG = 16,
	},

	Spacing = {
		XS = 4,
		SM = 8,
		MD = 12,
		LG = 16,
		XL = 20,
		XXL = 24,
		XXXL = 32,
		Field = 3,
		Compact = 5,
	},

	Dimensions = {
		CornerRadius = 5,
		SizeSM = 10,
		SizeMD = 16,
		SizeLG = 28,
		Stroke = 1,
	},
}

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
