--!strict

local Fusion = require(script.Parent.Fusion)
local Theme = require(script.Theme)
local Layout = require(script.Utils.Layout)
local Navbar = require(script.Layout.Navbar)
local HomePage = require(script.Pages.HomePage)
local PropertiesPage = require(script.Pages.PropertiesPage)

local Children = Fusion.Children

type Scope = Fusion.Scope<typeof(Fusion)>

export type AppHandle = {
	Root: Instance,
	destroy: () -> (),
}

-- The app owns the root scope. Both pages stay mounted for that scope's
-- lifetime and only toggle Visible, so they share it instead of taking
-- child scopes. The plugin script destroys this scope on unload.
local function mount(widget: DockWidgetPluginGui): AppHandle
	local scope = Fusion.scoped(Fusion)
	local currentPage = scope:Value("Home")

	local function navigate(page: string)
		currentPage:set(page)
	end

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
				OnHome = function()
					navigate("Home")
				end,
			}),
			scope:New "Frame" {
				Name = "Body",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = Theme.Colors.Background,
				[Children] = {
					Layout.Flex(scope, { Mode = "Fill" }),
					scope:Hydrate(HomePage(scope, {
						OnNavigate = navigate,
					})) {
						Visible = scope:Computed(function(use)
							return use(currentPage) == "Home"
						end),
					},
					scope:Hydrate(PropertiesPage(scope)) {
						Visible = scope:Computed(function(use)
							return use(currentPage) == "Properties"
						end),
					},
				},
			},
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
