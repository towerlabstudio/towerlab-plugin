--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local Checkbox = require(script.Parent.Parent.Components.Checkbox)
local Updates = require(script.Parent.Parent.Modules.Updates)
local PluginConfig = require(script.Parent.Parent.Modules.PluginConfig)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local ROW_HEIGHT = 32

local function SettingsPage(scope: Scope, props: {
	OnUpdate: () -> (),
})
	local usageAnalytics = scope:Value(PluginConfig.getUsageAnalytics())

	local function heading(order: number, text: string)
		return scope:New "TextLabel" {
			Name = "Heading",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			Font = Theme.Typography.FontBold,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}
	end

	local function hint(order: number, text: string)
		return scope:New "TextLabel" {
			Name = "Hint",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Typography.Font,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	end

	local function readOnly(text: Fusion.UsedAs<string>)
		return scope:New "TextLabel" {
			Name = "Value",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Theme.Typography.Font,
			Text = text,
			TextSize = Theme.Typography.SizeMD,
			TextColor3 = Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}
	end

	local function copyableInstallationId()
		local id = PluginConfig.getInstallationId()
		return scope:New "TextBox" {
			Name = "InstallationId",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Colors.Surface,
			TextColor3 = Theme.Colors.Text,
			Text = id,
			TextSize = Theme.Typography.SizeMD,
			Font = Theme.Typography.Font,
			TextEditable = false,
			ClearTextOnFocus = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			[Children] = {
				Style.Corner(scope),
				Layout.Pad(scope, { All = Theme.Spacing.XS }),
				Style.Stroke(scope, {
					Color = Theme.Colors.Border,
					Thickness = Theme.Dimensions.Stroke,
				}),
			},
			[OnEvent "Focused"] = function(box)
				task.defer(function()
					local text = box.Text
					box.SelectionStart = 1
					box.CursorPosition = #text + 1
				end)
			end,
		}
	end

	local function slot(order: number, button: Instance)
		return scope:New "Frame" {
			Name = "Slot",
			LayoutOrder = order,
			Size = UDim2.fromScale(0, 1),
			BackgroundTransparency = 1,
			[Children] = {
				Layout.Flex(scope, { Mode = "Fill" }),
				button,
			},
		}
	end

	return scope:New "Frame" {
		Name = "SettingsPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			heading(1, "Appearance"),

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

			hint(3, "Auto follows the Studio theme and updates when that theme changes."),

			heading(4, "Updates"),

			scope:New "Frame" {
				Name = "UpdateBanner",
				LayoutOrder = 5,
				Visible = scope:Computed(function(use)
					return Updates.pending(use) ~= "none"
				end),
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,
				[Children] = {
					Style.Corner(scope),
					Style.Stroke(scope, {
						Color = Theme.Colors.Border,
						Thickness = Theme.Dimensions.Stroke,
					}),
					Layout.Pad(scope, { All = Theme.Spacing.SM }),
					Layout.List(scope),
					scope:New "TextLabel" {
						Name = "Message",
						LayoutOrder = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundTransparency = 1,
						Font = Theme.Typography.Font,
						Text = scope:Computed(function(use)
							if Updates.pending(use) == "hotfix" then
								return "A hotfix update is available. This is likely urgent. Click below to upgrade."
							end
							return "A new update is available. Click below to upgrade."
						end),
						TextSize = Theme.Typography.SizeMD,
						TextColor3 = Theme.Colors.Text,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
					},
				},
			},

			scope:New "Frame" {
				Name = "UpdateActions",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					slot(1, Button(scope, {
						Text = "Refresh",
						Icon = Icons.Refresh,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						Disabled = Updates.Checking,
						OnClick = function()
							Updates.refresh()
						end,
					})),
					slot(2, Button(scope, {
						Text = "Update",
						Icon = Icons.Download,
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not Updates.hasUpdate(use)
						end),
						OnClick = function()
							props.OnUpdate()
						end,
					})),
				},
			},

			PropertyRow(scope, {
				LayoutOrder = 7,
				Label = "Current version",
				Control = readOnly(Updates.formatVersion(Updates.current())),
			}),

			PropertyRow(scope, {
				LayoutOrder = 8,
				Label = "Latest version",
				Control = readOnly(scope:Computed(function(use)
					return Updates.formatVersion(use(Updates.Latest))
				end)),
			}),

			PropertyRow(scope, {
				LayoutOrder = 9,
				Label = "Last update",
				Control = readOnly(scope:Computed(function(use)
					return Updates.formatUpdated(use(Updates.Updated))
				end)),
			}),

			PropertyRow(scope, {
				LayoutOrder = 10,
				Label = "Notifications",
				Control = Select(scope, {
					Value = peek(Updates.Notify),
					Options = {
						{ Value = "all", Label = "Enabled" },
						{ Value = "hotfixes", Label = "Hotfixes Only" },
						{ Value = "off", Label = "Disabled" },
					},
					OnChange = function(value)
						if value ~= "all" and value ~= "hotfixes" and value ~= "off" then
							return
						end
						Updates.setNotify(value)
					end,
				}),
			}),

			hint(11, "Enabled notifies about every release. Hotfixes Only notifies about urgent releases. Disabled stays quiet."),

			heading(12, "Privacy & Analytics"),

			PropertyRow(scope, {
				LayoutOrder = 13,
				Label = "Usage analytics",
				Control = Checkbox(scope, {
					Value = peek(usageAnalytics),
					OnChange = function(enabled)
						usageAnalytics:set(enabled)
						PluginConfig.setUsageAnalytics(enabled)
					end,
				}),
			}),

			hint(
				14,
				"Help improve TowerLab by sharing anonymous usage information. No Roblox username, user ID, or project contents are collected. You can turn this off at any time."
			),

			PropertyRow(scope, {
				LayoutOrder = 15,
				Label = "Installation ID",
				Control = copyableInstallationId(),
			}),

			hint(
				16,
				"A randomly generated identifier used to distinguish this TowerLab installation from others. It is not linked to your Roblox account."
			),
		},
	}
end

return SettingsPage
