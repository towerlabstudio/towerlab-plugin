--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local function SettingsPage(scope: Scope)
	return scope:New "Frame" {
		Name = "SettingsPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			scope:New "TextLabel" {
				Name = "Heading",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				Font = Theme.Typography.FontBold,
				Text = "Appearance",
				TextSize = Theme.Typography.SizeMD,
				TextColor3 = Theme.Colors.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
			},

			PropertyRow(scope, {
				LayoutOrder = 2,
				Label = "Theme",
				Control = Select(scope, {
					Value = Theme.getMode(),
					Options = {
						{ Value = "auto", Label = "Auto" },
						{ Value = "light", Label = "Light" },
						{ Value = "dark", Label = "Dark" },
					},
					OnChange = function(value)
						if value ~= "auto" and value ~= "light" and value ~= "dark" then
							return
						end
						Theme.setMode(value)
					end,
				}),
			}),

			scope:New "TextLabel" {
				Name = "Hint",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.Font,
				Text = "Auto follows the Studio theme and updates when that theme changes.",
				TextSize = Theme.Typography.SizeMD,
				TextColor3 = Theme.Colors.Muted,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
			},
		},
	}
end

return SettingsPage
