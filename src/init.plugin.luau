--!strict
local DEBUG = true

local Fusion = require(script.Fusion)
local Hydrate = Fusion.Hydrate
local New = Fusion.New
local Children = Fusion.Children
local Value = Fusion.Value
local scope = Fusion.scoped(Fusion)

--========== theme ==========--
local icons = {
	Logo = "rbxassetid://95508113614467",
	Settings = "rbxassetid://123802788977158",
	List = "rbxassetid://132293869106608",
	Cube = "rbxassetid://115865204324615",
	Bulb = "rbxassetid://100868196910362",
	Tool = "rbxassetid://140054017003422",
	Pointer = "rbxassetid://89543006368599",
	ColorPicker = "rbxassetid://117489268716530",
	ArrowBigUpLines = "rbxassetid://110137220971880",
	Notes = "rbxassetid://124152296626963",
	ArrowsDiff = "rbxassetid://135006440626781",
	Home = "rbxassetid://123209111521796",
	Search = "rbxassetid://124720799360909",
	Check = "rbxassetid://129170135048823",
	X = "rbxassetid://119058583962559"
}
local theme = {
	--========== SCALARS ==========--
	-- corner radius
	CornerRadius = 5,
	
	-- spacing
	-- inner fields padding
	PadMD = 3,
	-- inner forms padding
	PadLG = 5,
	-- inner menus/cards padding
	PadXL = 16,
	
	-- font
	Font = Enum.Font.BuilderSans,
	FontBold = Enum.Font.BuilderSansBold,
	
	-- font sizes
	-- smaller text
	FontSM = 10,
	-- fields and normal text
	FontMD = 12, -- 12
	-- cards
	FontLG = 16,
	
	SizeSM = 10,
	SizeMD = 16,
	SizeLG = 28,
	
	--========== COLORS ==========--
	-- app bg
	Background = Color3.fromRGB(25, 26, 31),
	-- text
	Text = Color3.fromRGB(255, 255, 255),
	-- card
	Surface = Color3.fromRGB(32, 34, 39),
	
	-- secondary text
	Muted = Color3.fromRGB(106, 111, 129),
	-- disabled text
	Disabled = Color3.fromRGB(73, 77, 90),
	-- card border
	Border = Color3.fromRGB(40, 41, 49),
	
	-- primary button
	Accent = Color3.fromRGB(45, 212, 191),
	-- primary button text
	AccentText = Color3.fromRGB(15, 25, 25),
	
	-- text 2 (idk why studio uses this)
	--SubText = Color3.fromRGB(188, 190, 200),
	-- input (idk why studio uses this)
	--Input = Color3.fromRGB(40, 41, 49),
	-- input border (same here)
	--InputBorder = Color3.fromRGB(53, 55, 65)
}

--========== widget ==========--
local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Left, false, false, 400, 500, 300, 250)
local widget = plugin:CreateDockWidgetPluginGuiAsync("TowerLab.Main", widgetInfo)
widget.Title = "TowerLab"

--========== toolbar ==========--
local toolbar = plugin:CreateToolbar("TowerLab")
local toggleButton = toolbar:CreateButton("TowerLab.Open", "Open TowerLab", icons.Logo, "TowerLab")

toggleButton.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)
toggleButton:SetActive(widget.Enabled)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toggleButton:SetActive(widget.Enabled)
end)

--========== fusion utils ==========--
-- UIListLayout
local function flex(dir: "row" | "col", gap: number?)
	if not gap then
		gap = 0
	end
	return scope:New "UIListLayout" {
		FillDirection = if dir == "row" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}
end
local function flexRow(gap: number?)
	return flex("row", gap)
end
local function flexCol(gap: number?)
	return flex("col", gap)
end

-- UIPadding
local function padding(
	top: number,
	bottom: number?,
	left: number?,
	right: number?
)
	bottom = bottom or top
	left = left or top
	right = right or left

	return scope:New "UIPadding" {
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
	}
end

-- UICorner
local function rounding(radius: number)
	return scope:New "UICorner" {
		CornerRadius = UDim.new(0, radius),
	}
end

-- UIGridLayout
local function gridCol(gap: number, height: number, columns: number)
	return scope:New "UIGridLayout" {
		FillDirection = Enum.FillDirection.Horizontal,
		FillDirectionMaxCells = columns,

		CellPadding = UDim2.fromOffset(gap, gap),
		CellSize = UDim2.new(1 / columns, -gap * (columns - 1) / columns, 0, height),

		SortOrder = Enum.SortOrder.LayoutOrder,
	}
end

-- UIFlexItem
local function grow()
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Grow,
	}
end
local function shrink()
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Shrink,
	}
end
local function fill()
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Fill,
	}
end
local function growCustom(ratio: number?)
	return scope:New "UIFlexItem" {
		FlexMode = Enum.UIFlexMode.Custom,
		GrowRatio = ratio or 1,
	}
end

-- UIAspectRatioConstraint
local function aspect(ratio: number?)
	return scope:New "UIAspectRatioConstraint" {
		AspectRatio = ratio or 1,
		DominantAxis = Enum.DominantAxis.Height,
		AspectType = Enum.AspectType.ScaleWithParentSize
	}
end

-- general
local function new(class)
	return scope:New(class)
end
local function ShowIfEq(comp, var, eq)
	return Hydrate(comp) {
		Visible = scope:Computed(function(use)
			return use(var) == eq
		end),
	}
end

--========== fusion values ==========--
local currentPage = scope:Value("Home")

--========== fusion components ==========--
-- todo: experiment whether having the same LayoutOrder randomizes the order of cards or no (also check whether it depends on when you call the function, aka, the position in the script)
local function ModuleCard(index: number, name: string, icon: string)
	return new "TextButton" {
		Name = "ModuleCard",
		LayoutOrder = index,
		BackgroundColor3 = theme.Surface,
		Size = UDim2.new(1, 0, 1, 0),
		AutoButtonColor = true,
		Text = "",
		[Fusion.OnEvent "Activated"] = function()
			currentPage:set(name)
		end,
		[Children] = {
			rounding(theme.CornerRadius),
			padding(theme.PadLG),
			new "UIListLayout" {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, theme.PadLG),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			},
			new "ImageLabel" {
				LayoutOrder = 1,
				Image = icon,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, theme.SizeLG, 0, theme.SizeLG) 
			},
			new "TextLabel" {
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, theme.SizeMD),
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				Font = theme.Font,
				TextColor3 = theme.Text,
				Text = name
			},
		}
	}
end

local function PropertyRow(label: string, control: Fusion.Child)
    return new "Frame" {
        Name = "PropertyRow",
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,

        [Children] = {
            flexRow(theme.PadXL),

            new "TextLabel" {
                Name = "Label",
                Size = UDim2.new(0.4, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = label,
                TextColor3 = theme.Text,
                --TextSize = theme.FontMD,
				TextScaled = true,
                Font = theme.Font,
                TextXAlignment = Enum.TextXAlignment.Left,
				[Children] = {
					padding(theme.PadMD)
				},
            },

            new "Frame" {
                Name = "Control",
                Size = UDim2.new(0.6, -theme.PadXL, 1, 0),
                BackgroundTransparency = 1,

                [Children] = { control },
            },
        },
    }
end

local function TextInput(props: {
    Value: string?,
    Placeholder: string?,
    OnChange: ((string) -> ())?,
})
    return new "TextBox" {
        Name = "TextInput",
        Size = UDim2.fromScale(1, 1),

        BackgroundColor3 = theme.Surface,
        TextColor3 = theme.Text,
        PlaceholderColor3 = theme.Muted,

        Text = props.Value or "",
        PlaceholderText = props.Placeholder or "",
        --TextSize = theme.FontMD,
		TextScaled = true,
        Font = theme.Font,

        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,

        [Children] = {
            rounding(theme.CornerRadius),
            padding(4),
			new "UIStroke" {
				Color = theme.Border,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			}
        },

        [Fusion.OnEvent "FocusLost"] = function(input)
            if props.OnChange then
                props.OnChange(input.Text)
            end
        end,
    }
end

local function NumberInput(props: {
    Value: number?,
    Placeholder: string?,
    Min: number?,
    Max: number?,
    OnChange: ((number) -> ())?,
})
    local initialValue = props.Value or 0

    return new "TextBox" {
        Name = "NumberInput",
        Size = UDim2.fromScale(1, 1),

        BackgroundColor3 = theme.Surface,
        TextColor3 = theme.Text,
        PlaceholderColor3 = theme.Muted,

        Text = tostring(initialValue),
        PlaceholderText = props.Placeholder or "",
        --TextSize = theme.FontMD,
		TextScaled = true,
        Font = theme.Font,

        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,

        [Children] = {
            rounding(theme.CornerRadius),
            padding(4),
			new "UIStroke" {
				Color = theme.Border,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			}
        },

        [Fusion.OnEvent "FocusLost"] = function(input)
            local value = tonumber(input.Text)

            if value == nil then
                input.Text = tostring(initialValue)
                return
            end

            if props.Min then
                value = math.max(props.Min, value)
            end

            if props.Max then
                value = math.min(props.Max, value)
            end

            input.Text = tostring(value)

            if props.OnChange then
                props.OnChange(value)
            end
        end,
    }
end

local function Checkbox(props: {
    Value: boolean?,
    OnChange: ((boolean) -> ())?,
    Disabled: boolean?,
})
    local checked = scope:Value(props.Value or false)

    -- 0 = unchecked, 1 = checked
    local progress = scope:Spring(
        scope:Computed(function(use)
            return if use(checked) then 1 else 0
        end),
        64
    )

    local backgroundColor = scope:Computed(function(use)
        return theme.Surface:Lerp(theme.Accent, use(progress))
    end)

    local borderColor = scope:Computed(function(use)
        return theme.Border:Lerp(theme.Accent, use(progress))
    end)

    return new "TextButton" {
        Name = "Checkbox",
        Size = UDim2.fromOffset(24, 24),

        BackgroundColor3 = backgroundColor,
        Text = "",
        AutoButtonColor = false,
        Active = not (props.Disabled or false),

        [Children] = {
            rounding(theme.CornerRadius),

            new "UIStroke" {
                Color = borderColor,
                Thickness = 1,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            },

            -- Check icon
            new "ImageLabel" {
                Name = "CheckIcon",
                Image = icons.Check,
                ImageColor3 = theme.AccentText,
                ImageTransparency = scope:Computed(function(use)
                    return 1 - use(progress)
                end),

                Size = UDim2.fromOffset(14, 14),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                BackgroundTransparency = 1,
            },

            -- X icon
            new "ImageLabel" {
                Name = "XIcon",
                Image = icons.X,
                ImageColor3 = theme.Muted,
                ImageTransparency = scope:Computed(function(use)
                    return use(progress)
                end),

                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                BackgroundTransparency = 1,
            },
        },

        [Fusion.OnEvent "Activated"] = function()
            if props.Disabled then
                return
            end

            local nextValue = not Fusion.peek(checked)
            checked:set(nextValue)

            if props.OnChange then
                props.OnChange(nextValue)
            end
        end,
    }
end

local function HomePage()
	return new "Frame" {
		Name = "HomePage",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		[Children] = {
			gridCol(theme.PadXL, 80, 2),
			padding(theme.PadXL),
			ModuleCard(1, "Properties", icons.List),
			ModuleCard(2, "Geometry", icons.Cube),
			ModuleCard(3, "Lighting", icons.Bulb),
			ModuleCard(4, "Utilities", icons.Tool),
			ModuleCard(5, "Selection", icons.Pointer),
			ModuleCard(5, "Color", icons.ColorPicker),
			ModuleCard(6, "Package", icons.ArrowBigUpLines),
			ModuleCard(7, "Convert", icons.ArrowsDiff),
			--ModuleCard(8, "Managers", icons.Notes),
		}
	}
end

local function PropertiesPage()
	return new "Frame" {
		Name = "PropertiesPage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[Children] = {
			flexCol(4),
			padding(12),
			PropertyRow("Name", TextInput {
				Value = "TowerLab",
				Placeholder = "Enter name",
				OnChange = function(value)
					print("Name:", value)
				end,
			}),
			PropertyRow("Transparency", NumberInput {
				Value = 0.5,
				Min = 0,
				Max = 1,
				OnChange = function(value)
					print("Transparency:", value)
				end,
			}),
			PropertyRow("Anchored", Checkbox {
				Value = true,
				OnChange = function(value)
					print("Anchored:", value)
				end,
			}),
		}
	}
end

local function Navbar(order: number)
	return new "Frame" {
		Name = "Header",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = theme.Surface,
		[Children] = {
			flexRow(theme.PadLG),
			padding(theme.PadLG),
			new "ImageLabel" {
				LayoutOrder = 1,
				Image = icons.Logo,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				[Children] = {
					aspect(),
				}
			},
			new "TextButton" {
				LayoutOrder = 2,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				AutoButtonColor = false,
				BackgroundColor3 = theme.Background,
				Text = "",
				[Fusion.OnEvent "Activated"] = function()
					currentPage:set("Home")
				end,
				[Children] = {
					growCustom(1),
					rounding(theme.CornerRadius),
					padding(theme.PadMD),
					flexRow(theme.PadLG),

					new "ImageLabel" {
						LayoutOrder = 1,
						Image = icons.Home,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							aspect(),
						},
					},

					new "TextLabel" {
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						Text = "Home",
						TextColor3 = theme.Text,
						Font = theme.Font,
						TextScaled = true,
						TextXAlignment = Enum.TextXAlignment.Left,
					},
				},
			},
			new "TextButton" {
				LayoutOrder = 3,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				AutoButtonColor = false,
				BackgroundColor3 = theme.Background,
				Text = "",
				[Children] = {
					growCustom(3),
					rounding(theme.CornerRadius),
					padding(theme.PadMD),
					flexRow(theme.PadLG),

					new "ImageLabel" {
						LayoutOrder = 1,
						Image = icons.Search,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						[Children] = {
							aspect(),
						},
					},

					new "TextLabel" {
						LayoutOrder = 2,
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.X,
						Text = "Go to...",
						TextColor3 = theme.Text,
						Font = theme.Font,
						TextScaled = true,
						TextXAlignment = Enum.TextXAlignment.Left,
					},
				},
			},
			--[[new "Frame" {
				LayoutOrder = 3,
				BackgroundTransparency = 1,
				[Children] = {
					grow(1),
				}
			},]]
			new "ImageButton" {
				LayoutOrder = 4,
				Image = icons.Settings,
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 0, 1, 0),
				[Children] = {
					aspect(),
				}
			}
		}
	}
end

--========== fusion ==========--
-- https://github.com/dphfox/Fusion/blob/main/src/Instances/defaultProps.luau
local root = scope:New "Frame" {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = theme.Background,
	BorderSizePixel = 0,
	Parent = widget,
	[Children] = {
		flexCol(),
		Navbar(1),
		new "Frame" {
			Name = "Body",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = theme.Background,
			[Children] = {
				fill(),
				--ShowIfEq(HomePage(), currentPage, "Home"),
				--ShowIfEq(PropertiesPage(), currentPage, "Properties"),
				scope:Hydrate(HomePage()) {
                    Visible = scope:Computed(function(use)
                        return use(currentPage) == "Home"
                    end),
                },
                scope:Hydrate(PropertiesPage()) {
                    Visible = scope:Computed(function(use)
                        return use(currentPage) == "Properties"
                    end),
                },
			}
		}
	},
}

-- debug mode stuff
local function exportGui()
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
	local exportButton = toolbar:CreateButton("TowerLab.Export", "Export TowerLab's UI", icons.Logo, "EXPORT")
	exportButton.Click:Connect(function()
		exportGui()
	end)
end

-- cleanup
plugin.Unloading:Connect(function()
	scope:doCleanup()
end)