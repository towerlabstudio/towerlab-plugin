--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)

type Scope = Fusion.Scope<typeof(Fusion)>

local function Hint(scope: Scope, props: {
	Text: Fusion.UsedAs<string>,
	LayoutOrder: number?,
})
	return scope:New "TextLabel" {
		Name = "Hint",
		LayoutOrder = props.LayoutOrder or 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Theme.Typography.Font,
		Text = props.Text,
		TextSize = Theme.Typography.SizeMD,
		TextColor3 = Theme.Colors.Muted,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}
end

return Hint
