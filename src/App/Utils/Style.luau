--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Theme)

type Scope = Fusion.Scope<typeof(Fusion)>

type CornerProps = {
	Radius: number?,
}
type StrokeProps = {
	Color: Fusion.UsedAs<Color3>?,
	Thickness: number?,
}
type AspectProps = {
	Ratio: number?,
}
type ScaleProps = {
	S: number?,
}
type LimitProps = {
	Min: Vector2?,
	Max: Vector2?,
}
type TextLimitProps = {
	Min: number?,
	Max: number?,
}
type GradientProps = {
	From: Color3?,
	To: Color3?,
	Rot: number?,
}

local Style = {}

-- Style.Corner(scope, { Radius = 8 }), defaults to the theme radius
function Style.Corner(scope: Scope, props: CornerProps?)
	local options = props or ({} :: CornerProps)
	local radius = options.Radius or Theme.Dimensions.CornerRadius
	return scope:New "UICorner" {
		CornerRadius = if typeof(radius) == "number"
			then UDim.new(0, radius)
			else scope:Computed(function(use)
				return UDim.new(0, use(radius))
			end),
	}
end

-- Style.Stroke(scope, { Color = Theme.Colors.Border, Thickness = 1 })
function Style.Stroke(scope: Scope, props: StrokeProps?)
	local options = props or ({} :: StrokeProps)
	return scope:New "UIStroke" {
		Color = assert(options.Color, "Style.Stroke needs a Color"),
		Thickness = options.Thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}
end

-- Style.Aspect(scope, { Ratio = 16 / 9 }), height-dominant, scales with parent
function Style.Aspect(scope: Scope, props: AspectProps?)
	local options = props or ({} :: AspectProps)
	return scope:New "UIAspectRatioConstraint" {
		AspectRatio = options.Ratio or 1,
		DominantAxis = Enum.DominantAxis.Height,
		AspectType = Enum.AspectType.ScaleWithParentSize,
	}
end

-- Style.Scale(scope, { S = 1.2 }), scales the whole subtree (UIScale)
function Style.Scale(scope: Scope, props: ScaleProps?)
	local options = props or ({} :: ScaleProps)
	return scope:New "UIScale" {
		Scale = options.S or 1,
	}
end

-- Style.Limit(scope, { Min = Vector2.new(80, 24), Max = Vector2.new(400, 400) })
-- Defaults: no minimum, no maximum (UISizeConstraint)
function Style.Limit(scope: Scope, props: LimitProps?)
	local options = props or ({} :: LimitProps)
	return scope:New "UISizeConstraint" {
		MinSize = options.Min or Vector2.new(0, 0),
		MaxSize = options.Max or Vector2.new(math.huge, math.huge),
	}
end

-- Style.TextLimit(scope, { Min = 8, Max = 16 }), clamps TextScaled (UITextSizeConstraint)
function Style.TextLimit(scope: Scope, props: TextLimitProps?)
	local options = props or ({} :: TextLimitProps)
	return scope:New "UITextSizeConstraint" {
		MinTextSize = options.Min or 8,
		MaxTextSize = options.Max or 24,
	}
end

-- Style.Gradient(scope, { From = Color3.new(1, 1, 1), To = Color3.new(0, 0, 0), Rot = 90 })
function Style.Gradient(scope: Scope, props: GradientProps?)
	local options = props or ({} :: GradientProps)
	return scope:New "UIGradient" {
		Color = ColorSequence.new(options.From or Color3.new(1, 1, 1), options.To or Color3.new(0, 0, 0)),
		Rotation = options.Rot or 0,
	}
end

return Style
