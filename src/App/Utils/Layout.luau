--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)

type Scope = Fusion.Scope<typeof(Fusion)>

local Dir: { [string]: Enum.FillDirection } = {
	Row = Enum.FillDirection.Horizontal,
	Col = Enum.FillDirection.Vertical,
}
local HAlign: { [string]: Enum.HorizontalAlignment } = {
	Left = Enum.HorizontalAlignment.Left,
	Center = Enum.HorizontalAlignment.Center,
	Right = Enum.HorizontalAlignment.Right,
}
local VAlign: { [string]: Enum.VerticalAlignment } = {
	Top = Enum.VerticalAlignment.Top,
	Center = Enum.VerticalAlignment.Center,
	Bottom = Enum.VerticalAlignment.Bottom,
}
local FlexMode: { [string]: Enum.UIFlexMode } = {
	None = Enum.UIFlexMode.None,
	Grow = Enum.UIFlexMode.Grow,
	Shrink = Enum.UIFlexMode.Shrink,
	Fill = Enum.UIFlexMode.Fill,
	Custom = Enum.UIFlexMode.Custom,
}

type Pixels = Fusion.UsedAs<number>?

type ListProps = {
	Dir: string?,
	Gap: Pixels,
	HAlign: string?,
	VAlign: string?,
}
type PadProps = {
	All: Pixels,
	X: Pixels,
	Y: Pixels,
	Top: Pixels,
	Bottom: Pixels,
	Left: Pixels,
	Right: Pixels,
}
type GridProps = {
	Dir: string?,
	Count: number?,
	Gap: Pixels,
	Cross: Pixels,
}
type FlexProps = {
	Mode: string?,
	Ratio: number?,
}

local Layout = {}

-- A theme token is a value. A plain number stays a number.
local function pixels(scope: Scope, value: any): any
	if typeof(value) ~= "number" then
		return scope:Computed(function(use)
			return UDim.new(0, use(value))
		end)
	end
	return UDim.new(0, value)
end

-- Looks up a short key, falling back to a default and erroring on typos
local function pick<T>(map: { [string]: T }, key: string?, default: T, label: string): T
	if key == nil then
		return default
	end
	return assert(map[key], `Unknown {label}: {tostring(key)}`)
end

-- Layout.List(scope, { Dir = "Row", Gap = 8, HAlign = "Center", VAlign = "Center" })
function Layout.List(scope: Scope, props: ListProps?)
	local options = props or ({} :: ListProps)
	return scope:New "UIListLayout" {
		FillDirection = pick(Dir, options.Dir, Dir.Col, "direction"),
		Padding = pixels(scope, options.Gap or 0),
		HorizontalAlignment = pick(HAlign, options.HAlign, HAlign.Left, "h-align"),
		VerticalAlignment = pick(VAlign, options.VAlign, VAlign.Top, "v-align"),
		SortOrder = Enum.SortOrder.LayoutOrder, -- fixed, so LayoutOrder always works
	}
end

-- Layout.Pad(scope, { All = 12 }) or { X = 8, Top = 4 }
-- Precedence: side > axis (X/Y) > All
function Layout.Pad(scope: Scope, props: PadProps?)
	local options = props or ({} :: PadProps)
	local all = options.All or 0
	local x = options.X or all
	local y = options.Y or all
	return scope:New "UIPadding" {
		PaddingTop = pixels(scope, options.Top or y),
		PaddingBottom = pixels(scope, options.Bottom or y),
		PaddingLeft = pixels(scope, options.Left or x),
		PaddingRight = pixels(scope, options.Right or x),
	}
end

-- Layout.Grid(scope, { Dir = "Row", Count = 2, Gap = 16, Cross = 80 })
-- Row: fills left to right, Count = columns, Cross = cell height in px
-- Col: fills top to bottom, Count = rows, Cross = cell width in px
function Layout.Grid(scope: Scope, props: GridProps?)
	local options = props or ({} :: GridProps)
	local isRow = (options.Dir or "Row") == "Row"
	local count = options.Count or 1
	local gap = options.Gap or 0
	local cross = options.Cross or 0
	local share = 1 / count

	local function metrics(read: (any) -> number): (UDim2, UDim2)
		local gapPx = if typeof(gap) == "number" then gap else read(gap)
		local crossPx = if typeof(cross) == "number" then cross else read(cross)
		local spare = -gapPx * (count - 1) / count -- removes the gaps from the split
		local cellSize = if isRow
			then UDim2.new(share, spare, 0, crossPx)
			else UDim2.new(0, crossPx, share, spare)
		return cellSize, UDim2.fromOffset(gapPx, gapPx)
	end

	local cellSize: any
	local cellPadding: any
	if typeof(gap) ~= "number" or typeof(cross) ~= "number" then
		cellSize = scope:Computed(function(use)
			local size, _padding = metrics(use)
			return size
		end)
		cellPadding = scope:Computed(function(use)
			local _size, padding = metrics(use)
			return padding
		end)
	else
		cellSize, cellPadding = metrics(function(value)
			return value
		end)
	end

	return scope:New "UIGridLayout" {
		FillDirection = if isRow then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		FillDirectionMaxCells = count,
		CellPadding = cellPadding,
		CellSize = cellSize,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}
end

-- Layout.Flex(scope, { Mode = "Custom", Ratio = 3 })
function Layout.Flex(scope: Scope, props: FlexProps?)
	local options = props or ({} :: FlexProps)
	return scope:New "UIFlexItem" {
		FlexMode = pick(FlexMode, options.Mode, FlexMode.None, "flex mode"),
		GrowRatio = options.Ratio or 1,
	}
end

return Layout
