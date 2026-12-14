
--!strict
-- Theme objects only. The runtime that swaps them lives in Utils/Theme.

local Theme = require(script.Parent.Utils.Theme)

type ThemeSpec = Theme.ThemeSpec
type Shade = Theme.Shade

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

-- Shared design tokens. These should generally stay identical
-- across themes.
local Shared: {
	shade: Shade,
	Typography: Theme.Typography,
	Spacing: Theme.Spacing,
	Dimensions: Theme.Dimensions,
} = {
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

local Dark: ThemeSpec = {
	Colors = {
		Background = Color3.fromRGB(25, 26, 31),
		Text = Color3.fromRGB(240, 241, 245),
		Surface = Color3.fromRGB(32, 34, 39),
		Muted = Color3.fromRGB(106, 111, 129),
		Disabled = Color3.fromRGB(73, 77, 90),
		Border = Color3.fromRGB(40, 41, 49),
		Accent = Color3.fromRGB(45, 212, 191),
		AccentText = Color3.fromRGB(15, 25, 25),
		AccentBorder = Color3.fromRGB(22, 107, 96),
	},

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

	Transparencies = {
		Accent = {
			Hover = 0.84,
			Pressed = 0.55,
			Selected = 0.78,
			SelectedHover = 0.62,
		},
	},

	shade = Shared.shade,
	Typography = Shared.Typography,
	Spacing = Shared.Spacing,
	Dimensions = Shared.Dimensions,
}

local Light: ThemeSpec = {
	Colors = {
		-- Layout
		-- yo apparently light mode studio doesnt even HAVE the definition of "background", light mode ui just matches surface and background sobbb
		Background = Color3.fromRGB(255, 255, 255), -- Midlight (used to be 218, 219, 222)
		Surface = Color3.fromRGB(255, 255, 255), -- MainBackground

		-- Content
		Text = Color3.fromRGB(32, 32, 32), -- Custom near-black
		Muted = Color3.fromRGB(106, 111, 129), -- DimmedText
		Disabled = Color3.fromRGB(188, 190, 200), -- ScriptInformation
		Border = Color3.fromRGB(213, 215, 221), -- FilterButtonBorderAlt

		-- Brand
		Accent = Color3.fromRGB(45, 212, 191),
		AccentText = Color3.fromRGB(15, 35, 33),
		AccentBorder = Color3.fromRGB(20, 152, 137),
	},

	ColorModifiers = {
		Accent = {
			Hover = 0.07,
			Pressed = -0.10,
			Selected = 0.10,
		},
		Surface = {
			Hover = -0.035,
			Pressed = -0.075,
			Selected = -0.055,
		},
		Subtle = {
			Hover = -0.035,
			Pressed = -0.075,
		},
	},

	Transparencies = {
		Accent = {
			Hover = 0.84,
			Pressed = 0.55,
			Selected = 0.78,
			SelectedHover = 0.62,
		},
	},

	shade = Shared.shade,
	Typography = Shared.Typography,
	Spacing = Shared.Spacing,
	Dimensions = Shared.Dimensions,
}

Theme.addTheme("dark", Dark)
Theme.addTheme("light", Light)

return {}
