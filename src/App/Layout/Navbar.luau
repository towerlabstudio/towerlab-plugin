--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)

local TextService = game:GetService("TextService")

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

type Scope = Fusion.Scope<typeof(Fusion)>

local HEADER_HEIGHT = 36
local TITLE_SIZE = 18
-- Same spring as the page slide: 6 Hz, critically damped.
local SPRING_SPEED = 6 * math.pi * 2
local SPRING_DAMPING = 1

local function Navbar(scope: Scope, props: {
	LayoutOrder: number,
	CurrentPage: Fusion.UsedAs<string>,
	OnHome: () -> (),
})
	-- 0 on the home page, 1 on any other page. Forward sends TowerLab off the
	-- left while Home enters from the right. Backward runs that path in reverse.
	local away = scope:Spring(scope:Computed(function(use)
		return if use(props.CurrentPage) == "Home" then 0 else 1.5
	end), SPRING_SPEED, SPRING_DAMPING)

	local function title(text: string, slide: Fusion.UsedAs<number>)
		return scope:New "TextLabel" {
			Name = text,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Position = scope:Computed(function(use)
				return UDim2.fromScale(use(slide), 0)
			end),
			Font = Theme.Typography.FontBold,
			Text = text,
			TextSize = TITLE_SIZE,
			TextColor3 = Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
		}
	end

	local function iconButton(order: number, name: string, image: string)
		return scope:New "ImageButton" {
			Name = name,
			LayoutOrder = order,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 1, 0),
			[Children] = {
				Style.Aspect(scope),
				Layout.Pad(scope, { All = 2 }),
				scope:New "ImageLabel" {
					Name = "Icon",
					Image = image,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, 0),
				}
			},
		}
	end

	local titleWidth = TextService:GetTextSize(
		"TowerLab",
		TITLE_SIZE,
		Theme.Typography.FontBold,
		Vector2.new(400, TITLE_SIZE)
	).X

	return scope:New "Frame" {
		Name = "Header",
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		[Children] = {
			-- The whole bar, including the empty stretch, goes home.
			-- The icon buttons sit above this and keep their own clicks.
			scope:New "TextButton" {
				Name = "HomeHit",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				ZIndex = 1,
				[OnEvent "Activated"] = function()
					props.OnHome()
				end,
			},
			scope:New "Frame" {
				Name = "Bar",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Active = false,
				ZIndex = 2,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					Layout.Pad(scope, { All = Theme.Spacing.Compact }),

					scope:New "ImageLabel" {
						Name = "Logo",
						LayoutOrder = 1,
						Image = Icons.Logo,
						BackgroundTransparency = 1,
						Active = false,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							Style.Aspect(scope),
						},
					},

					-- Width stays on the longer word so the slide does not shift the icons.
					scope:New "Frame" {
						Name = "Title",
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Active = false,
						ClipsDescendants = true,
						Size = UDim2.new(0, titleWidth, 1, 0),
						[Children] = {
							title("TowerLab", scope:Computed(function(use)
								return -use(away)
							end)),
							title("Home", scope:Computed(function(use)
								return 1.5 - use(away)
							end)),
						},
					},

					scope:New "Frame" {
						Name = "Spacer",
						LayoutOrder = 3,
						BackgroundTransparency = 1,
						Active = false,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							Layout.Flex(scope, { Mode = "Fill" }),
						},
					},

					scope:New "Frame" {
						Name = "NavbarActions",
						LayoutOrder = 4,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						[Children] = {
							Layout.List(scope, { Dir = "Row", VAlign = "Center" }),
							iconButton(1, "Search", Icons.Search),
							iconButton(2, "Settings", Icons.Settings),
						},
					}
				},
			},
		},
	}
end

return Navbar
