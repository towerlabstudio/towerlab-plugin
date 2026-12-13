--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)

type Scope = Fusion.Scope<typeof(Fusion)>

-- Square image. Size is the side length in pixels.
local function Icon(scope: Scope, props: {
	Image: string,
	Size: number?,
	Color: Fusion.UsedAs<Color3>?,
	Transparency: Fusion.UsedAs<number>?,
	Rotation: Fusion.UsedAs<number>?,
	LayoutOrder: number?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
})
	local size = props.Size or Theme.Dimensions.SizeMD

	return scope:New "ImageLabel" {
		Name = "Icon",
		LayoutOrder = props.LayoutOrder or 0,
		Active = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = props.Image,
		ImageColor3 = props.Color or Theme.Colors.Text,
		ImageTransparency = props.Transparency or 0,
		Rotation = props.Rotation or 0,
		ScaleType = Enum.ScaleType.Fit,
		Size = if typeof(size) == "number"
			then UDim2.fromOffset(size, size)
			else scope:Computed(function(use)
				local side = use(size)
				return UDim2.fromOffset(side, side)
			end),
		Position = props.Position or UDim2.fromScale(0, 0),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
	}
end

return Icon
