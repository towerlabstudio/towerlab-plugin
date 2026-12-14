--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)
local Updates = require(script.Parent.Parent.Modules.Updates)

local StarterPlayer = game:GetService("StarterPlayer")
local TextService = game:GetService("TextService")

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local HEADER_HEIGHT = 36
local TITLE_SIZE = 18
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function Navbar(scope: Scope, props: {
	LayoutOrder: number,
	CurrentPage: Fusion.UsedAs<string>,
	OnHome: () -> (),
	OnSettings: () -> (),
})
	-- 0 on the home page ("TowerLab"), 1 on every other page ("Home").
	local away = scope:Tween(scope:Computed(function(use)
		return if use(props.CurrentPage) == "home" then 0 else 1
	end), FADE)

	local function title(text: string, transparency: Fusion.UsedAs<number>)
		return scope:New "TextLabel" {
			Name = text,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = Theme.Typography.FontBold,
			Text = text,
			TextSize = TITLE_SIZE,
			TextColor3 = Theme.Colors.Text,
			TextTransparency = transparency,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
		}
	end

	local function iconButton(order: number, name: string, image: string, onClick: () -> ())
		return scope:New "ImageButton" {
			Name = name,
			LayoutOrder = order,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 1, 0),
			[OnEvent "Activated"] = onClick,
			[Children] = {
				Style.Aspect(scope),
				Layout.Pad(scope, { All = 2 }),
				scope:New "ImageLabel" {
					Name = "Icon",
					Image = image,
					ImageColor3 = Theme.Colors.Text,
					BackgroundTransparency = 1,
					Active = false,
					Size = UDim2.new(1, 0, 1, 0),
				}
			},
		}
	end

	local titleWidth = TextService:GetTextSize(
		"TowerLab",
		TITLE_SIZE,
		peek(Theme.Typography.FontBold),
		Vector2.new(400, TITLE_SIZE)
	).X

	return scope:New "Frame" {
		Name = "Header",
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		[Children] = {
			scope:New "Frame" {
				Name = "Border",
				Active = false,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, use(Theme.Dimensions.Stroke))
				end),
				BackgroundColor3 = Theme.Colors.Border,
				BorderSizePixel = 0,
				ZIndex = 3,
			},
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

					-- Width stays on the longer word so the crossfade does not shift the icons.
					scope:New "Frame" {
						Name = "Title",
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Active = false,
						Size = UDim2.new(0, titleWidth, 1, 0),
						[Children] = {
							title("TowerLab", away),
							title("Home", scope:Computed(function(use)
								return 1 - use(away)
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
						Active = false,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						[Children] = {
							Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
							-- Quiet text until a release should be shown. Then it becomes a badge.
							-- Active stays off so a click here still goes home.
							scope:New "Frame" {
								Name = "Version",
								LayoutOrder = 1,
								Active = false,
								AutomaticSize = Enum.AutomaticSize.XY,
								Size = UDim2.fromOffset(0, 0),
								BackgroundColor3 = Theme.Colors.Background,
								BackgroundTransparency = scope:Computed(function(use)
									return if Updates.notice(use) == "none" then 1 else 0
								end),
								BorderSizePixel = 0,
								[Children] = {
									Style.Corner(scope),
									Layout.List(scope, {
										Dir = "Row",
										Gap = scope:Computed(function(use)
											return if Updates.notice(use) == "none" then 0 else 4
										end),
										VAlign = "Center",
									}),
									Layout.Pad(scope, {
										X = scope:Computed(function(use)
											return if Updates.notice(use) == "none" then 0 else 6
										end),
										Y = scope:Computed(function(use)
											return if Updates.notice(use) == "none" then 0 else 3
										end),
									}),
									scope:New "ImageLabel" {
										Name = "Icon",
										LayoutOrder = 1,
										Active = false,
										BackgroundTransparency = 1,
										Image = Icons.Download,
										ImageColor3 = scope:Computed(function(use)
											return if Updates.notice(use) == "hotfix"
												then use(Theme.Colors.Accent)
												else use(Theme.Colors.Text)
										end),
										ScaleType = Enum.ScaleType.Fit,
										Size = UDim2.fromOffset(12, 12),
										Visible = scope:Computed(function(use)
											return Updates.notice(use) ~= "none"
										end),
									},
									scope:New "TextLabel" {
										Name = "Label",
										LayoutOrder = 2,
										Active = false,
										AutomaticSize = Enum.AutomaticSize.XY,
										Size = UDim2.fromOffset(0, 0),
										BackgroundTransparency = 1,
										Font = Theme.Typography.Font,
										Text = "v" .. Updates.current(),
										TextSize = Theme.Typography.SizeMD,
										TextColor3 = scope:Computed(function(use)
											local notice = Updates.notice(use)
											if notice == "hotfix" then
												return use(Theme.Colors.Accent)
											end
											if notice == "release" then
												return use(Theme.Colors.Text)
											end
											return use(Theme.Colors.Muted)
										end),
										TextXAlignment = Enum.TextXAlignment.Left,
										TextYAlignment = Enum.TextYAlignment.Center,
									},
								},
							},
							--iconButton(1, "Search", Icons.Search, function() end),
							iconButton(3, "Settings", Icons.Settings, props.OnSettings),
						},
					}
				},
			},
		},
	}
end

return Navbar
