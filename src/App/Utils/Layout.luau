--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)

type Scope = Fusion.Scope<typeof(Fusion)>

local function flex(scope: Scope, dir: "row" | "col", gap: number?)
	local resolvedGap = gap or 0
	return scope:New "UIListLayout" {
		FillDirection = if dir == "row" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, resolvedGap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}
end

local function flexRow(scope: Scope, gap: number?)
	return flex(scope, "row", gap)
end

local function flexCol(scope: Scope, gap: number?)
	return flex(scope, "col", gap)
end

local function padding(scope: Scope, top: number, bottom: number?, left: number?, right: number?)
	local resolvedBottom = bottom or top
	local resolvedLeft = left or top
	local resolvedRight = right or resolvedLeft

	return scope:New "UIPadding" {
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, resolvedBottom),
		PaddingLeft = UDim.new(0, resolvedLeft),
		PaddingRight = UDim.new(0, resolvedRight),
	}
end

local function rounding(scope: Scope, radius: number)
	return scope:New "UICorner" {
		CornerRadius = UDim.new(0, radius),
	}
end

local function gridCol(scope: Scope, gap: number, height: number, columns: number)
	return scope:New "UIGridLayout" {
		FillDirection = Enum.FillDirection.Horizontal,
		FillDirectionMaxCells = columns,

		CellPadding = UDim2.fromOffset(gap, gap),
		CellSize = UDim2.new(1 / columns, -gap * (columns - 1) / columns, 0, height),

		SortOrder = Enum.SortOrder.LayoutOrder,
	}
end

local function grow(scope: Scope)
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Grow,
	}
end

local function shrink(scope: Scope)
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Shrink,
	}
end

local function fill(scope: Scope)
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Fill,
	}
end

local function growCustom(scope: Scope, ratio: number?)
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Custom,
		GrowRatio = ratio or 1,
	}
end

local function aspect(scope: Scope, ratio: number?)
	return scope:New "UIAspectRatioConstraint" {
		AspectRatio = ratio or 1,
		DominantAxis = Enum.DominantAxis.Height,
		AspectType = Enum.AspectType.ScaleWithParentSize,
	}
end

return {
	flex = flex,
	flexRow = flexRow,
	flexCol = flexCol,
	padding = padding,
	rounding = rounding,
	gridCol = gridCol,
	grow = grow,
	shrink = shrink,
	fill = fill,
	growCustom = growCustom,
	aspect = aspect,
}
