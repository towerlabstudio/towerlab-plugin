--!strict
-- Preview, undo, and export for lighting changers.
-- The revert snapshot is the LightingBaseline StringValue in
-- ServerStorage._TowerLab.Backups. An older LCP_Baseline attribute on
-- Lighting is copied there once. Apply mode is a TowerLab plugin setting.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local LightingSerializer = require(script.Parent.LightingSerializer)
local PlaceStore = require(script.Parent.Parent.PlaceStore)

local LightingPreview = {}

local APPLY_MODE = "Replace"
local APPLY_MODE_KEY = "TowerLab_LightingApplyMode"
local LEGACY_BASELINE_ATTR = "LCP_Baseline"
local BASELINE_NAME = "LightingBaseline"
local BASELINE_VERSION = 1

local EFFECT_ORDER = {
	"DepthOfFieldEffect",
	"ColorCorrectionEffect",
	"BlurEffect",
	"BloomEffect",
	"SunRaysEffect",
	"Atmosphere",
	"Sky",
}

type ExportEntry = {
	target: string,
	props: { [string]: any },
	order: { string },
}

export type ApplyMode = "Replace" | "Stack"

export type Result = {
	ok: boolean,
	message: string,
}

local pluginRef: Plugin? = nil
local applyMode: ApplyMode = "Replace"
local started = false

local function isValidBaseline(data: any): boolean
	if typeof(data) ~= "table" then
		return false
	end
	if typeof(data.lightingProps) ~= "table" or typeof(data.children) ~= "table" then
		return false
	end
	for _, child in ipairs(data.children) do
		if typeof(child) ~= "table" or typeof(child.className) ~= "string" or typeof(child.name) ~= "string" then
			return false
		end
	end
	return true
end

local function finishRecording(recordingId: string?, ok: boolean)
	if recordingId ~= nil and recordingId ~= "" then
		ChangeHistoryService:FinishRecording(
			recordingId,
			if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
		)
	end
end

local function findBaseline(): StringValue?
	local backups = PlaceStore.backups()
	for _, child in ipairs(backups:GetChildren()) do
		if child.Name == BASELINE_NAME and child:IsA("StringValue") then
			return child
		end
	end
	return nil
end

local function baselineValue(): StringValue
	local found = findBaseline()
	if found ~= nil then
		return found
	end
	local created = Instance.new("StringValue")
	created.Name = BASELINE_NAME
	created.Parent = PlaceStore.backups()
	return created
end

local function readBaseline(): any?
	local value = findBaseline()
	if value == nil or value.Value == "" then
		return nil
	end
	local raw = value.Value

	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if ok and typeof(data) == "table" and data.version == BASELINE_VERSION and isValidBaseline(data.snapshot) then
		return data.snapshot
	end

	-- Unreadable or from another format: discard so Preview can rebuild it.
	local recordingId = ChangeHistoryService:TryBeginRecording("DeleteLightingBackup", "Delete lighting backup")
	local function discard()
		value.Value = ""
	end
	if recordingId == nil or recordingId == "" then
		discard()
		return nil
	end
	local discarded, discardErr = pcall(discard)
	finishRecording(recordingId, discarded)
	if not discarded then
		warn("TowerLab: discarding the lighting backup failed - " .. tostring(discardErr))
	end
	return nil
end

local function writeBaseline(snapshot: any)
	baselineValue().Value = HttpService:JSONEncode({
		version = BASELINE_VERSION,
		snapshot = snapshot,
	})
end

local function clearBaseline()
	local value = baselineValue()
	if value.Value ~= "" then
		value.Value = ""
	end
end

local function adoptLegacyBaseline()
	local legacy = Lighting:GetAttribute(LEGACY_BASELINE_ATTR)
	if legacy == nil then
		return
	end
	local current = findBaseline()
	local legacyText = if typeof(legacy) == "string" then legacy else ""
	local needsCopy = legacyText ~= "" and (current == nil or current.Value == "")
	local needsClear = legacy ~= nil
	if not needsCopy and not needsClear then
		return
	end

	local recordingId = ChangeHistoryService:TryBeginRecording("LightingBaseline", "Lighting backup")
	local function apply()
		if legacyText ~= "" then
			local value = baselineValue()
			if value.Value == "" then
				value.Value = legacyText
			end
		end
		if Lighting:GetAttribute(LEGACY_BASELINE_ATTR) ~= nil then
			Lighting:SetAttribute(LEGACY_BASELINE_ATTR, nil)
		end
	end
	if recordingId == nil or recordingId == "" then
		apply()
		warn("TowerLab: moving the lighting backup was not recorded")
		return
	end
	local ok, err = pcall(apply)
	finishRecording(recordingId, ok)
	if not ok then
		warn("TowerLab: moving the lighting backup failed - " .. tostring(err))
	end
end

function LightingPreview.start(host: Plugin)
	if started then
		return
	end
	started = true
	pluginRef = host

	local saved = host:GetSetting(APPLY_MODE_KEY)
	if saved == "Replace" or saved == "Stack" then
		applyMode = saved
	end

	adoptLegacyBaseline()

	if LightingPreview.hasBackup() then
		print("TowerLab: A lighting preview in this place was never undone. Open Lighting and undo to restore the original.")
	end
end

function LightingPreview.getApplyMode(): ApplyMode
	return applyMode
end

function LightingPreview.setApplyMode(mode: ApplyMode): Result
	applyMode = mode
	local host = pluginRef
	if host then
		host:SetSetting(APPLY_MODE_KEY, mode)
	end
	local message = "Apply mode set to " .. mode
	print("TowerLab: " .. message)
	return { ok = true, message = message }
end

function LightingPreview.hasBackup(): boolean
	local value = findBaseline()
	return value ~= nil and value.Value ~= ""
end

function LightingPreview.watchBackup(callback: () -> ()): { RBXScriptConnection }
	local backups = PlaceStore.backups()
	local connections: { RBXScriptConnection } = {}
	local function bind(value: StringValue)
		table.insert(connections, value.Changed:Connect(function()
			callback()
		end))
	end
	local current = findBaseline()
	if current ~= nil then
		bind(current)
	end
	table.insert(connections, backups.ChildAdded:Connect(function(child)
		if child.Name == BASELINE_NAME and child:IsA("StringValue") then
			bind(child)
			callback()
		end
	end))
	return connections
end

-- Shallow check only: runs on every selection change, so no require or descendant scans
function LightingPreview.selectionCanPreview(): boolean
	for _, inst in ipairs(Selection:Get()) do
		if inst:IsA("ModuleScript") or inst:IsA("Configuration") then
			return true
		end
		if inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("Folder") then
			if inst:FindFirstChild("LightingChangerConfiguration") ~= nil or inst:FindFirstChildWhichIsA("ModuleScript") ~= nil then
				return true
			end
		end
	end
	return false
end

local function collectParsedSelection(): { any }
	local results: { any } = {}

	for _, root in ipairs(Selection:Get()) do
		local moduleScript = LightingSerializer.resolveLightingModule(root)
		if not moduleScript then
			warn("TowerLab: No Lighting ModuleScript found in " .. root:GetFullName())
		else
			local parsed = LightingSerializer.parseLightingModule(moduleScript)
			if parsed and #parsed.entries > 0 then
				table.insert(results, parsed)
			else
				warn("TowerLab: Failed to parse " .. moduleScript:GetFullName())
			end
		end
	end

	return results
end

function LightingPreview.preview(): Result
	local parsedList = collectParsedSelection()
	if #parsedList == 0 then
		local message = "Nothing valid selected to preview"
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	-- Only capture a baseline once we know at least one changer is valid.
	-- The write stays inside the recording with the lighting edit.
	local existing = readBaseline()
	local baseline = existing
	if not baseline then
		baseline = LightingSerializer.captureLightingSnapshot()
	end

	local recordingId = ChangeHistoryService:TryBeginRecording("PreviewLighting", "Preview Lighting Changer")
	local ok, err = pcall(function()
		if existing == nil then
			writeBaseline(baseline)
		end
		-- Replace mode: start from the original lighting so only the selection shows.
		-- If the baseline was just captured, the current state already is the original.
		if applyMode == "Replace" and existing ~= nil then
			LightingSerializer.restoreLightingSnapshot(baseline)
		end

		for _, parsed in ipairs(parsedList) do
			LightingSerializer.applyParsedConfig(parsed)
		end
	end)
	finishRecording(recordingId, ok)

	if not ok then
		local message = "Error applying preview - " .. tostring(err)
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	return { ok = true, message = "Preview applied" }
end

function LightingPreview.undo(): Result
	local baseline = readBaseline()
	if not baseline then
		local message = "No backup to undo"
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	local recordingId = ChangeHistoryService:TryBeginRecording("UndoLighting", "Undo Lighting Preview")
	local ok, err = pcall(function()
		LightingSerializer.restoreLightingSnapshot(baseline)
		clearBaseline()
	end)
	finishRecording(recordingId, ok)
	if not ok then
		-- Cancel put the backup back. A failed restore is still thrown away.
		local clearId = ChangeHistoryService:TryBeginRecording("DeleteLightingBackup", "Delete lighting backup")
		local cleared, clearErr = pcall(clearBaseline)
		finishRecording(clearId, cleared)
		if not cleared then
			err = clearErr
		end
		local message = "Error restoring backup, backup discarded - " .. tostring(err)
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	return { ok = true, message = "Lighting restored" }
end

local function formatValue(val: any): string
	local t = typeof(val)
	if t == "string" then
		return string.format("%q", val)
	elseif t == "boolean" or t == "number" then
		return tostring(val)
	elseif t == "table" and val.__type == "Color3" then
		return string.format(
			"Color3.fromRGB(%d, %d, %d)",
			math.round(val.r * 255),
			math.round(val.g * 255),
			math.round(val.b * 255)
		)
	elseif t == "table" and val.__type == "Vector3" then
		return string.format("Vector3.new(%s, %s, %s)", tostring(val.x), tostring(val.y), tostring(val.z))
	end
	return "nil"
end

local function formatConfig(props: { [string]: any }, order: { string }, indent: string): string
	local lines = {}
	for _, name in ipairs(order) do
		local val = props[name]
		if val ~= nil then
			table.insert(lines, string.format("%s%s = %s,", indent, name, formatValue(val)))
		end
	end
	return table.concat(lines, "\n")
end

local function buildEntries(snap: any): { ExportEntry }
	local entries: { ExportEntry } = {
		{
			target = "Lighting",
			props = snap.lightingProps,
			order = LightingSerializer.LIGHTING_PROPS,
		},
	}

	local present: { [string]: any } = {}
	for _, child in ipairs(snap.children) do
		present[child.className] = child
	end

	for _, className in ipairs(EFFECT_ORDER) do
		local order = table.clone(LightingSerializer.CHILD_PROP_MAP[className] or {})
		if className == "Atmosphere" then
			table.insert(order, 1, "Enabled")
		end

		local child = present[className]
		if child then
			local props = table.clone(child.props)
			if className == "Atmosphere" and props.Enabled == nil then
				props.Enabled = true
			end
			table.insert(entries, { target = className, props = props, order = order })
		elseif className == "Atmosphere" then
			-- Absent Atmosphere is written as Enabled = false so applying the export removes it
			table.insert(entries, { target = className, props = { Enabled = false }, order = order })
		end
	end

	return entries
end

local function buildV6Source(entries: { ExportEntry }): string
	local blocks = {}
	for _, e in ipairs(entries) do
		table.insert(
			blocks,
			string.format(
				'\tChange "%s" {\n\t\tConfiguration = {\n%s\n\t\t},\n\t},',
				e.target,
				formatConfig(e.props, e.order, "\t\t\t")
			)
		)
	end

	return table.concat({
		"--!strict",
		'local Change = require(game:GetService("ReplicatedStorage").Framework.Kit.Repository.Visual.LightingChanger.TypeDefs)',
		"-- DON'T TOUCH THE LINE ABOVE -- -- DON'T TOUCH THE LINE ABOVE --",
		"",
		"return {",
		"\tTweenInfo = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),",
		"",
		table.concat(blocks, "\n\n"),
		"}",
	}, "\n")
end

local function buildV55Source(e: ExportEntry): string
	return table.concat({
		"return {",
		string.format('    Type = "%s",', e.target),
		"    Configuration = {",
		formatConfig(e.props, e.order, "        "),
		"    },",
		"    ",
		"    TweenInfo = TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)",
		"}",
	}, "\n")
end

local function uniqueName(base: string): string
	local name = base
	local n = 2
	while workspace:FindFirstChild(name) do
		name = base .. "_" .. n
		n += 1
	end
	return name
end

function LightingPreview.export(format: string): Result
	local snap = LightingSerializer.captureLightingSnapshot()
	local entries = buildEntries(snap)
	local created: { Instance } = {}

	local recordingId = ChangeHistoryService:TryBeginRecording("ExportLighting", "Export Lighting Changer")
	local ok, err = pcall(function()
		if format == "v6" then
			local mod = Instance.new("ModuleScript")
			mod.Name = uniqueName("LightingChanger_v6")
			mod.Source = buildV6Source(entries)
			mod.Parent = workspace
			table.insert(created, mod)
		else
			for _, e in ipairs(entries) do
				local mod = Instance.new("ModuleScript")
				mod.Name = uniqueName("LightingChanger_v5.5_" .. e.target)
				mod.Source = buildV55Source(e)
				mod.Parent = workspace
				table.insert(created, mod)
			end
		end
	end)
	finishRecording(recordingId, ok)

	if not ok then
		local message = "Error exporting lighting - " .. tostring(err)
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	Selection:Set(created)

	-- OpenScriptDocumentAsync yields, so keep it off the click handler
	local first = created[1]
	if first and first:IsA("LuaSourceContainer") then
		task.spawn(function()
			pcall(function()
				ScriptEditorService:OpenScriptDocumentAsync(first)
			end)
		end)
	end

	local message = string.format("Exported %d script(s) as %s", #created, format)
	print("TowerLab: " .. message)
	return { ok = true, message = message }
end

function LightingPreview.deleteBackup(): Result
	if not LightingPreview.hasBackup() then
		return { ok = true, message = "No backup to delete" }
	end
	local recordingId = ChangeHistoryService:TryBeginRecording("DeleteLightingBackup", "Delete lighting backup")
	local ok, err = pcall(clearBaseline)
	finishRecording(recordingId, ok)
	if not ok then
		local message = "Error deleting backup - " .. tostring(err)
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end
	local message = "Backup deleted"
	print("TowerLab: " .. message)
	return { ok = true, message = message }
end

return LightingPreview
