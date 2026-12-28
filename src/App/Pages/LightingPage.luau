--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local PropertyRow = require(script.Parent.Parent.Components.PropertyRow)
local Select = require(script.Parent.Parent.Components.Select)
local Button = require(script.Parent.Parent.Components.Button)
local LightingPreview = require(script.Parent.Parent.Modules.Lighting.LightingPreview)
local Analytics = require(script.Parent.Parent.Modules.Analytics)

local Selection = game:GetService("Selection")

local Children = Fusion.Children
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local DELETE_CONFIRM_WINDOW = 3
local DELETE_CONFIRM_MESSAGE = string.format(
	"Click Delete again within %d seconds to confirm. Export first if you want to keep this lighting.",
	DELETE_CONFIRM_WINDOW
)
local ROW_HEIGHT = 32

local MODE_HINT = {
	Replace = "Restores the saved lighting, then applies the selection.",
	Stack = "Applies the selection on top of the current lighting.",
}

local function LightingPage(scope: Scope)
	local hasBackup = scope:Value(LightingPreview.hasBackup())
	local canPreview = scope:Value(LightingPreview.selectionCanPreview())
	local applyMode = scope:Value(LightingPreview.getApplyMode())
	local notice = scope:Value("")
	local noticeWarn = scope:Value(false)
	local deleteArmed = scope:Value(false)
	local confirmToken = 0

	local function refresh()
		hasBackup:set(LightingPreview.hasBackup())
		canPreview:set(LightingPreview.selectionCanPreview())
	end

	local function show(result: LightingPreview.Result)
		notice:set(result.message)
		noticeWarn:set(not result.ok)
		refresh()
	end

	local function disarmDelete()
		confirmToken += 1
		deleteArmed:set(false)
	end

	table.insert(scope, function()
		confirmToken += 1
	end)
	table.insert(scope, Selection.SelectionChanged:Connect(refresh))
	table.insert(scope, LightingPreview.watchBackup(refresh))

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

	local function hint(order: number, text: Fusion.UsedAs<string>)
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

	local function onDelete()
		if not peek(hasBackup) then
			return
		end
		if peek(deleteArmed) then
			disarmDelete()
			local result = LightingPreview.deleteBackup()
			if result.ok then
				Analytics.featureUsed("lighting_preview", "delete_backup")
			end
			show(result)
			return
		end

		confirmToken += 1
		local mine = confirmToken
		deleteArmed:set(true)
		noticeWarn:set(true)
		notice:set(DELETE_CONFIRM_MESSAGE)
		warn("TowerLab: " .. DELETE_CONFIRM_MESSAGE)
		task.delay(DELETE_CONFIRM_WINDOW, function()
			if mine ~= confirmToken then
				return
			end
			deleteArmed:set(false)
			if peek(notice) == DELETE_CONFIRM_MESSAGE then
				notice:set("")
				noticeWarn:set(false)
			end
		end)
	end

	return scope:New "Frame" {
		Name = "LightingPage",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			Layout.List(scope, { Gap = Theme.Spacing.SM }),
			Layout.Pad(scope, { All = Theme.Spacing.MD }),

			hint(1, "Preview, undo, and export lighting changers without playtesting."),
			--[[hint(2, scope:Computed(function(use)
				local parts = {}
				if use(canPreview) then
					table.insert(parts, "Selection can be previewed")
				else
					table.insert(parts, "Select a lighting changer")
				end
				if use(hasBackup) then
					table.insert(parts, "Backup saved")
				end
				return table.concat(parts, "  ·  ")
			end)),]]

			heading(3, "Select a lighting changer"),
			scope:New "Frame" {
				Name = "PreviewActions",
				LayoutOrder = 4,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					slot(1, Button(scope, {
						Text = "Preview",
						Icon = Icons.Eye,
						Variant = "Solid",
						Color = "Primary",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(canPreview)
						end),
						OnClick = function()
							disarmDelete()
							local result = LightingPreview.preview()
							if result.ok then
								Analytics.featureUsed("lighting_preview", "preview")
							end
							show(result)
						end,
					})),
					slot(2, Button(scope, {
						Text = "Undo",
						Icon = Icons.History,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						Disabled = scope:Computed(function(use)
							return not use(hasBackup)
						end),
						OnClick = function()
							disarmDelete()
							local result = LightingPreview.undo()
							if result.ok then
								Analytics.featureUsed("lighting_preview", "undo")
							end
							show(result)
						end,
					})),
				},
			},

			heading(5, "Export"),
			scope:New "Frame" {
				Name = "ExportActions",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				[Children] = {
					Layout.List(scope, { Dir = "Row", Gap = Theme.Spacing.SM, VAlign = "Center" }),
					slot(1, Button(scope, {
						Text = "v6",
						Icon = Icons.FileExport,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						OnClick = function()
							disarmDelete()
							local result = LightingPreview.export("v6")
							if result.ok then
								Analytics.featureUsed("lighting_preview", "export_v6")
							end
							show(result)
						end,
					})),
					slot(2, Button(scope, {
						Text = "v5.5",
						Icon = Icons.Script,
						Variant = "Solid",
						Color = "Surface",
						Fill = true,
						OnClick = function()
							disarmDelete()
							local result = LightingPreview.export("v5.5")
							if result.ok then
								Analytics.featureUsed("lighting_preview", "export_v55")
							end
							show(result)
						end,
					})),
				},
			},
			hint(7, "Writes the current lighting into Workspace and selects it. v6 is one script. v5.5 is one script per effect."),

			heading(8, "Settings"),
			PropertyRow(scope, {
				LayoutOrder = 9,
				Label = "Apply Mode",
				Control = Select(scope, {
					Value = peek(applyMode),
					Options = {
						{ Value = "Replace", Label = "Replace" },
						{ Value = "Stack", Label = "Stack" },
					},
					OnChange = function(value)
						if value ~= "Replace" and value ~= "Stack" then
							return
						end
						local mode = value :: LightingPreview.ApplyMode
						applyMode:set(mode)
						disarmDelete()
						LightingPreview.setApplyMode(mode)
					end,
				}),
			}),
			hint(10, scope:Computed(function(use)
				return MODE_HINT[use(applyMode)] or MODE_HINT.Replace
			end)),

			--heading(11, "Backup"),
			Button(scope, {
				LayoutOrder = 12,
				Text = "Delete backup",
				Icon = Icons.Trash,
				Variant = "Outline",
				Color = "Surface",
				Selected = deleteArmed,
				Disabled = scope:Computed(function(use)
					return not use(hasBackup)
				end),
				OnClick = onDelete,
			}),
			scope:New "TextLabel" {
				Name = "Notice",
				LayoutOrder = 13,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.Font,
				Text = notice,
				TextSize = Theme.Typography.SizeMD,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColor3 = scope:Computed(function(use)
					return if use(noticeWarn) then use(Theme.Colors.Text) else use(Theme.Colors.Muted)
				end),
				Visible = scope:Computed(function(use)
					return use(notice) ~= "" and use(noticeWarn)
				end),
			},
			hint(14, "DANGER: Wipe the current backup if something went wrong, or you wanna clear the current Undo state."),
		},
	}
end

return LightingPage
