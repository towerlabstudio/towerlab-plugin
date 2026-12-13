--!strict
-- Snapshot of the current Studio theme. Every StudioStyleGuideColor is read
-- with settings().Studio.Theme:GetColor and written as 0-255 rgb.

local HttpService = game:GetService("HttpService")
local Selection = game:GetService("Selection")
local ServerStorage = game:GetService("ServerStorage")

local StudioColors = {}

local EXPORT_NAME = "TowerLabStudioColors"

local function channel(value: number): number
	return math.clamp(math.floor(value * 255 + 0.5), 0, 255)
end

local function readTheme(): StudioTheme?
	local ok, theme = pcall(function()
		return settings().Studio.Theme
	end)
	if ok and typeof(theme) == "Instance" and theme:IsA("StudioTheme") then
		return theme
	end
	return nil
end

local function readColor(theme: StudioTheme, style: Enum.StudioStyleGuideColor): Color3?
	local ok, color = pcall(function()
		return theme:GetColor(style)
	end)
	if ok and typeof(color) == "Color3" then
		return color
	end
	return nil
end

function StudioColors.json(): string
	local theme = readTheme()
	if theme == nil then
		return "{}"
	end

	local names: { string } = {}
	local colors: { [string]: { r: number, g: number, b: number } } = {}
	for _, style in Enum.StudioStyleGuideColor:GetEnumItems() do
		local color = readColor(theme, style)
		if color ~= nil then
			table.insert(names, style.Name)
			colors[style.Name] = {
				r = channel(color.R),
				g = channel(color.G),
				b = channel(color.B),
			}
		end
	end
	table.sort(names)

	local lines = { "{" }
	table.insert(lines, `\t"_theme": {HttpService:JSONEncode(theme.Name)},`)
	for index, name in names do
		local color = colors[name]
		local comma = if index == #names then "" else ","
		table.insert(
			lines,
			`\t{HttpService:JSONEncode(name)}: \{ "r": {color.r}, "g": {color.g}, "b": {color.b} }}{comma}`
		)
	end
	table.insert(lines, "}")
	return table.concat(lines, "\n")
end

function StudioColors.printColors()
	local json = StudioColors.json()
	if json == "{}" then
		warn("TowerLab: Studio theme colors could not be read")
		return
	end
	print(json)
end

-- Prints the snapshot and selects a StringValue holding the same JSON.
function StudioColors.export()
	local json = StudioColors.json()
	if json == "{}" then
		warn("TowerLab: Studio theme colors could not be read")
		return
	end
	print(json)

	local existing = ServerStorage:FindFirstChild(EXPORT_NAME)
	local value = if existing ~= nil and existing:IsA("StringValue") then existing else nil
	if value == nil then
		if existing ~= nil then
			existing:Destroy()
		end
		local created = Instance.new("StringValue")
		created.Name = EXPORT_NAME
		created.Parent = ServerStorage
		value = created
	end
	value.Value = json
	Selection:Set({ value })
end

return StudioColors
