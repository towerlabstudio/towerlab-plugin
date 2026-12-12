--!strict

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

local Theme = {
	Colors = {
		-- app bg
		Background = Color3.fromRGB(25, 26, 31),
		-- text
		Text = Color3.fromRGB(255, 255, 255),
		-- card
		Surface = Color3.fromRGB(32, 34, 39),
		-- secondary text
		Muted = Color3.fromRGB(106, 111, 129),
		-- disabled text
		Disabled = Color3.fromRGB(73, 77, 90),
		-- card border
		Border = Color3.fromRGB(40, 41, 49),
		-- primary button
		Accent = Color3.fromRGB(45, 212, 191),
		-- primary button text
		AccentText = Color3.fromRGB(15, 25, 25),
	},

	-- Positive lightens toward white, negative darkens toward black.
	ColorModifiers = {
		Selected = 0.16,
		Pressed = -0.12,
		Hover = 0.12,
		SubtleHover = 0.1,
		SubtlePressed = 0.08,
	},

	shade = shade,

	Typography = {
		Font = Enum.Font.BuilderSans,
		FontBold = Enum.Font.BuilderSansBold,
		-- smaller text
		SizeSM = 10,
		-- fields and normal text
		SizeMD = 12,
		-- cards
		SizeLG = 16,
	},

	-- 4px scale for new spacing. Field and Compact keep the existing 3px and 5px
	-- insets (previously PadMD and PadLG). LG is the existing 16px PadXL inset.
	-- XS and MD are the other paddings already used by the UI.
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

return Theme
