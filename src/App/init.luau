--!strict

local Fusion = require(script.Parent.Fusion)
local Theme = require(script.Utils.Theme)
require(script.Themes)
local Layout = require(script.Utils.Layout)
local Navbar = require(script.Layout.Navbar)
local PageRouter = require(script.PageRouter)
local HomePage = require(script.Pages.HomePage)
local PropertiesPage = require(script.Pages.PropertiesPage)
local LightingPage = require(script.Pages.LightingPage)
local LightingPreview = require(script.Modules.Lighting.LightingPreview)
local SelectionPage = require(script.Pages.SelectionPage)
local BoxSelect = require(script.Modules.Selection.BoxSelect)
local GeometryPage = require(script.Pages.GeometryPage)
local GeometryTools = require(script.Modules.Geometry.GeometryTools)
local UtilityPage = require(script.Pages.UtilityPage)
local PlaceStore = require(script.Modules.PlaceStore)
local PluginConfig = require(script.Modules.PluginConfig)
local SettingsPage = require(script.Pages.SettingsPage)
local UpdatePage = require(script.Pages.UpdatePage)
local FeedbackPage = require(script.Pages.FeedbackPage)
local Updates = require(script.Modules.Updates)
local Analytics = require(script.Modules.Analytics)

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

export type AppHandle = {
	Root: Instance,
	destroy: () -> (),
}

-- The app owns the root scope. A page mounts into an inner scope when it
-- becomes active, stays through its exit spring, and that scope is destroyed
-- once the spring settles at zero. Unload cleans the root scope and any page
-- scopes still inside it.
local MODULE_ANALYTICS: { [string]: Analytics.ModuleName } = {
	gt = "geometry_tools",
	ut = "utility_tools",
	bs = "box_selector",
	lcp = "lighting_preview",
}

local function mount(widget: DockWidgetPluginGui, host: Plugin): AppHandle
	PlaceStore.start()
	PluginConfig.start(host)
	Analytics.track("plugin_initialized")
	local stopUpdates = Updates.start()
	local stopTheme = Theme.start()
	LightingPreview.start(host)
	BoxSelect.start(host)
	GeometryTools.start(host)

	local scope = Fusion.scoped(Fusion)
	table.insert(scope, stopTheme)
	table.insert(scope, stopUpdates)
	local currentPage = scope:Value("home")
	local lastPage = scope:Value("home")
	local navigatingBackward = scope:Value(false)

	local function navigate(page: string, backward: boolean?)
		navigatingBackward:set(backward == true)
		lastPage:set(peek(currentPage))
		currentPage:set(page)
		if page == "feedback" then
			Analytics.track("feedback_opened")
			return
		end
		local moduleName = MODULE_ANALYTICS[page]
		if moduleName ~= nil then
			Analytics.moduleOpened(moduleName)
		end
	end
	local function navigateBack()
		navigatingBackward:set(true)
		currentPage:set(peek(lastPage))
	end

	local body = scope:New "Frame" {
		Name = "Body",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.Colors.Background,
		ClipsDescendants = true,
		[Children] = {
			Layout.Flex(scope, { Mode = "Fill" }),
		},
	}

	PageRouter(scope, {
		Parent = body,
		CurrentPage = currentPage,
		Backward = navigatingBackward,
		Pages = {
			home = function(pageScope)
				return HomePage(pageScope, {
					OnNavigate = navigate,
				})
			end,
			lcp = function(pageScope)
				return LightingPage(pageScope)
			end,
			bs = function(pageScope)
				return SelectionPage(pageScope)
			end,
			gt = function(pageScope)
				return GeometryPage(pageScope)
			end,
			ut = function(pageScope)
				return UtilityPage(pageScope)
			end,
			settings = function(pageScope)
				return SettingsPage(pageScope, {
					OnUpdate = function()
						navigate("update")
					end,
				})
			end,
			update = function(pageScope)
				return UpdatePage(pageScope)
			end,
			feedback = function(pageScope)
				return FeedbackPage(pageScope)
			end,
		},
	})
	--[[Properties = function(pageScope)
		return PropertiesPage(pageScope)
	end,]]

	local root = scope:New "Frame" {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Background,
		BorderSizePixel = 0,
		Parent = widget,
		[Children] = {
			Layout.List(scope),
			Navbar(scope, {
				LayoutOrder = 1,
				CurrentPage = currentPage,
				OnHome = function()
					navigate("home", true)
				end,
				OnSettings = function()
					if peek(currentPage) == "settings" then
						navigateBack()
					else
						navigate("settings")
					end
				end,
			}),
			body,
		},
	}

	return {
		Root = root,
		destroy = function()
			scope:doCleanup()
		end,
	}
end

return {
	mount = mount,
}
