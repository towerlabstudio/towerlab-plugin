--!strict
local DEBUG = true

local App = require(script.App)
local Icons = require(script.App.Icons)

--========== widget ==========--
local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Left, false, false, 400, 500, 300, 250)
local widget = plugin:CreateDockWidgetPluginGuiAsync("TowerLab.Main", widgetInfo)
widget.Title = "TowerLab"
widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

--========== toolbar ==========--
local toolbar = plugin:CreateToolbar("TowerLab")
local toggleButton = toolbar:CreateButton("TowerLab.Open", "Open TowerLab", Icons.Logo, "TowerLab")

toggleButton.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)
toggleButton:SetActive(widget.Enabled)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toggleButton:SetActive(widget.Enabled)
end)

local app = App.mount(widget, plugin)

-- debug mode stuff
local function exportGui(root: Instance)
	local ServerStorage = game:GetService("ServerStorage")
	local clone = root:Clone()
	local gui = ServerStorage:FindFirstChild("TowerLabGui")
	if gui then
		gui:Destroy()
		gui = nil
	end
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "TowerLabGui"
		gui.Parent = ServerStorage
	end
	clone.Parent = gui
	local Selection = game:GetService("Selection")
	Selection:Set({clone})
end
if DEBUG then
	local exportButton = toolbar:CreateButton("TowerLab.Export", "Export TowerLab's UI", Icons.Logo, "EXPORT")
	exportButton.Click:Connect(function()
		exportGui(app.Root)
	end)
	--[[local testButton = toolbar:CreateButton("TowerLab.test", "Export TowerLab's UI", Icons.Logo, "DOCSTEST")
	testButton.Click:Connect(function()
		plugin:OpenWikiPage("en-us/api-reference/class/Part")
		--plugin:OpenWikiPage("dashboard/creations")
	end)]]
end

-- cleanup
plugin.Unloading:Connect(function()
	app.destroy()
end)
