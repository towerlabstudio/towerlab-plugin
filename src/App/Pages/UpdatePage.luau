--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Heading = require(script.Parent.Parent.Components.Heading)
local Hint = require(script.Parent.Parent.Components.Hint)
local Updates = require(script.Parent.Parent.Modules.Updates)

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

local STEPS = {
	--"Open Roblox Studio.",
	"1. Navigate to Plugins → Manage Plugins",
	"2. Find TowerLab",
	"3. Click Update",
	"If you never wanna see this again,\nenable Auto Update there as well"
}

local function UpdatePage(scope: Scope)
	local lines: { Instance } = {
		Layout.List(scope, { Gap = Theme.Spacing.SM }),
		Layout.Pad(scope, { All = Theme.Spacing.MD }),

		Heading(scope, { LayoutOrder = 1, Text = "Update" }),

		Hint(scope, {
			LayoutOrder = 2,
			Text = scope:Computed(function(use)
				return "Latest is " .. Updates.formatVersion(use(Updates.Latest)) .. "."
			end),
		}),
	}

	for index, step in STEPS do
		table.insert(lines, scope:New "TextLabel" {
			Name = "Step",
			LayoutOrder = index + 2,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Typography.Font,
			Text = step,
			TextSize = 20,
			TextColor3 = Theme.Colors.Text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end

	return scope:New "Frame" {
		Name = "UpdatePage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = lines,
	}
end

return UpdatePage
