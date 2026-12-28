--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local ModuleCard = require(script.Parent.Parent.Components.ModuleCard)

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local CARD_HEIGHT = 80

local function HomePage(scope: Scope, props: {
	OnNavigate: (page: string) -> (),
})
	local function moduleCard(layoutOrder: number, label: string, nav: string?, icon: string)
		return ModuleCard(scope, {
			LayoutOrder = layoutOrder,
			Label = label,
			Icon = icon,
			OnActivated = function()
				props.OnNavigate(nav or label)
			end,
		})
	end

	return scope:New "Frame" {
		Name = "HomePage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.LG }),
			Layout.Pad(scope, { All = Theme.Spacing.LG }),
			scope:New "Frame" {
				Name = "Modules",
				LayoutOrder = 1,
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, CARD_HEIGHT * 2 + use(Theme.Spacing.LG))
				end),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.Grid(scope, { Count = 2, Gap = Theme.Spacing.LG, Cross = CARD_HEIGHT }),
					moduleCard(1, "Lighting Preview", "lcp", Icons.LightingChangerPreview),
					moduleCard(2, "Box Selector", "bs", Icons.BoxSelect),
					moduleCard(3, "Geometry Tools", "gt", Icons.GeometryTools),
				},
			},
			scope:New "Frame" {
				Name = "FeedbackSlot",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, CARD_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					ModuleCard(scope, {
						LayoutOrder = 1,
						Label = "Have ideas or bugs?",
						Icon = Icons.Notes,
						Variant = "Outline",
						OnActivated = function()
							props.OnNavigate("feedback")
						end,
					}),
				},
			},
		},
	}
end

return HomePage

-- to do: experiment whether having the same LayoutOrder randomizes the order of cards or no (also check whether it depends on when you call the function, aka, the position in the script)
--[[moduleCard(1, "Properties", Icons.List),
moduleCard(2, "Geometry", Icons.Cube),
moduleCard(3, "Lighting", Icons.Bulb),
moduleCard(4, "Utilities", Icons.Tool),
moduleCard(5, "Selection", Icons.Pointer),
moduleCard(5, "Color", Icons.ColorPicker),
moduleCard(6, "Package", Icons.ArrowBigUpLines),
moduleCard(7, "Convert", Icons.ArrowsDiff),]]
--moduleCard(8, "Managers", Icons.Notes),
