--!strict
local DEBUG = require(script.debug)

local App = require(script.App)
local Icons = require(script.App.Icons)
local Analytics = require(script.App.Modules.Analytics)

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

local function onWidgetVisibilityChanged()
	if widget.Enabled then
		Analytics.track("plugin_opened")
	else
		Analytics.track("plugin_closed")
	end
end

if widget.Enabled then
	Analytics.track("plugin_opened")
end
widget:GetPropertyChangedSignal("Enabled"):Connect(onWidgetVisibilityChanged)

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
	local exportButton = toolbar:CreateButton("TowerLab.Export", "Export TowerLab's UI", Icons.Cube, "EXPORT UI")
	exportButton.Click:Connect(function()
		exportGui(app.Root)
	end)
	local StudioColors = require(script.App.Modules.StudioColors)
	local colorsButton = toolbar:CreateButton("TowerLab.Colors", "Export Studio theme colors", Icons.ColorPicker, "COLORS")
	colorsButton.Click:Connect(function()
		StudioColors.export()
	end)
	-- this should become a towerlab utility on its own fr
	local cameraButton = toolbar:CreateButton("TowerLab.Camera", "Set your CurrentCamera to the selected part", Icons.Camera, "SET CAMERA")
	cameraButton.Click:Connect(function()
		local Selection = game:GetService("Selection")
		local parts = Selection:Get()
		if #parts > 0 then
			local part = parts[1]
			workspace.CurrentCamera.CFrame = part.CFrame
		else
			local part = workspace:FindFirstChild("CameraPart")
			if part then
				workspace.CurrentCamera.CFrame = part.CFrame
			end
		end
	end)
	--[[local testButton = toolbar:CreateButton("TowerLab.test", "Export TowerLab's UI", Icons.Logo, "DOCSTEST")
	testButton.Click:Connect(function()
		plugin:OpenWikiPage("en-us/api-reference/class/Part")
		--plugin:OpenWikiPage("dashboard/creations")
	end)]]
end

-- cleanup
plugin.Unloading:Connect(function()
	--Analytics.track("plugin_unloaded")
	app.destroy()
end)
