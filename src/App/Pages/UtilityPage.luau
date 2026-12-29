--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Button = require(script.Parent.Parent.Components.Button)
local Checkbox = require(script.Parent.Parent.Components.Checkbox)
local ModuleCard = require(script.Parent.Parent.Components.ModuleCard)
local TextInput = require(script.Parent.Parent.Components.TextInput)
local Heading = require(script.Parent.Parent.Components.Heading)
local Hint = require(script.Parent.Parent.Components.Hint)

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local FAT_HEIGHT = 40
local SYNC_HEIGHT = 72
local CARD_HEIGHT = 72
local ROW_HEIGHT = 32

local function UtilityPage(scope: Scope)
	local applyToAll = scope:Value(false)
	local itemId = scope:Value("")

	local function syncButton(order: number, text: string, icon: string)
		--[[return Button(scope, {
			LayoutOrder = order,
			Text = text,
			Icon = icon,
			Variant = "Solid",
			Color = "Surface",
			Size = "SM",
			Dir = "Col",
			Fill = true,
			OnClick = function() end,
		})]]
		return ModuleCard(scope, {
			LayoutOrder = order,
			Label = text,
			Icon = icon,
			Size = "SM",
			OnActivated = function() end,
		})
	end

	local function toolCard(order: number, label: string, icon: string)
		return ModuleCard(scope, {
			LayoutOrder = order,
			Label = label,
			Icon = icon,
			Size = "SM",
			OnActivated = function() end,
		})
	end

	return scope:New "Frame" {
		Name = "UtilityPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			scope:New "Frame" {
				Name = "ZFight",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, FAT_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Button(scope, {
						Text = "Fix Z-Fighting",
						Icon = Icons.LayersDifference,
						Variant = "Solid",
						Color = "Primary",
						Size = "MD",
						Fill = true,
						OnClick = function() end,
					}),
				},
			},

			Heading(scope, { LayoutOrder = 2, Text = "Sync" }),

			scope:New "Frame" {
				Name = "SyncActions",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, SYNC_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.Grid(scope, { Count = 4, Gap = Theme.Spacing.SM, Cross = SYNC_HEIGHT }),
					syncButton(1, "Killbrick Color", Icons.Killbrick),
					syncButton(2, "Conveyor Speed", Icons.ChevronsUp),
					syncButton(3, "Rope Length", Icons.JumpRope),
					syncButton(4, "Beam Width", Icons.ArrowAutofitWidth),
				},
			},

			PropertyRow(scope, {
				LayoutOrder = 4,
				Label = "Apply to all parts",
				Control = Checkbox(scope, {
					Value = peek(applyToAll),
					OnChange = function(enabled)
						applyToAll:set(enabled)
					end,
				}),
			}),

			Hint(scope, {
				LayoutOrder = 5,
				Text = "Off applies to the current selection. On applies to every matching part in the place.",
			}),

			Heading(scope, { LayoutOrder = 6, Text = "More" }),

			scope:New "Frame" {
				Name = "Tools",
				LayoutOrder = 7,
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, CARD_HEIGHT * 2 + use(Theme.Spacing.SM))
				end),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.Grid(scope, { Count = 4, Gap = Theme.Spacing.SM, Cross = CARD_HEIGHT }),
					toolCard(1, "Fix stud sizes", Icons.Cube),
					toolCard(2, "Fix wallhop", Icons.BoxMargin),
					toolCard(3, "Auto sequencer", Icons.List),
					toolCard(4, "Fill trusses", Icons.BoxModel),
					toolCard(5, "Visualize ziplines", Icons.Eye),
				},
			},

			Heading(scope, { LayoutOrder = 8, Text = "Insert item by ID" }),

			scope:New "Frame" {
				Name = "InsertItem",
				LayoutOrder = 9,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					scope:New "Frame" {
						Name = "IdSlot",
						LayoutOrder = 1,
						Size = UDim2.fromScale(0, 1),
						BackgroundTransparency = 1,
						[Children] = {
							Layout.Flex(scope, { Mode = "Fill" }),
							TextInput(scope, {
								Value = itemId,
								Size = "SM",
								Placeholder = "rbxassetid://0",
							}),
						},
					},
					Button(scope, {
						LayoutOrder = 2,
						Icon = Icons.ChevronRight,
						IconRotation = 90,
						Variant = "Solid",
						Color = "Primary",
						OnClick = function() end,
					}),
				},
			},
		},
	}
end

return UtilityPage
