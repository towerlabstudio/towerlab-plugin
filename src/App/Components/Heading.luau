--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)

type Scope = Fusion.Scope<typeof(Fusion)>

local function Heading(scope: Scope, props: {
	Text: string,
	LayoutOrder: number?,
})
	return scope:New "TextLabel" {
		Name = "Heading",
		LayoutOrder = props.LayoutOrder or 0,
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Font = Theme.Typography.FontBold,
		Text = props.Text,
		TextSize = Theme.Typography.SizeMD,
		TextColor3 = Theme.Colors.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
end

return Heading
