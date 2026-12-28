--!strict
-- One JSON document under plugin setting "TowerLab".
-- version is the schema. Bump it and extend migrate() when the shape changes.
-- Older per-key settings are folded in once, the first time this document is missing.

local HttpService = game:GetService("HttpService")

local PluginConfig = {}

local KEY = "TowerLab"
local VERSION = 4

local LEGACY_BOX_MODE = "TowerLab_BoxSelect_Mode"
local LEGACY_BOX_INSIDE = "TowerLab_BoxSelect_Inside"
local LEGACY_LIGHTING = "TowerLab_LightingApplyMode"

export type ThemeMode = "auto" | "light" | "dark"
export type BoxMode = "BoundingBox" | "SelectionBox"
export type InsideMode = "Majority" | "FullyInside" | "Touching"
export type ApplyMode = "Replace" | "Stack"
export type UpdateNotify = "all" | "hotfixes" | "off"

export type Data = {
	version: number,
	installationId: string,
	theme: ThemeMode,
	boxSelect: {
		mode: BoxMode,
		inside: InsideMode,
	},
	lighting: {
		applyMode: ApplyMode,
	},
	updates: {
		notify: UpdateNotify,
		latest: string,
		lastUpdated: string,
	},
	privacy: {
		usageAnalytics: boolean,
	},
}

local pluginRef: Plugin? = nil

local function isInstallationId(value: any): boolean
	return typeof(value) == "string"
		and string.match(value, "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
end

local function newInstallationId(): string
	return string.lower(HttpService:GenerateGUID(false))
end

local function defaults(): Data
	return {
		version = VERSION,
		installationId = newInstallationId(),
		theme = "auto",
		boxSelect = {
			mode = "SelectionBox",
			inside = "Majority",
		},
		lighting = {
			applyMode = "Replace",
		},
		updates = {
			notify = "all",
			latest = "",
			lastUpdated = "",
		},
		privacy = {
			usageAnalytics = true,
		},
	}
end

local data: Data = defaults()

local function isThemeMode(value: any): boolean
	return value == "auto" or value == "light" or value == "dark"
end

local function isBoxMode(value: any): boolean
	return value == "BoundingBox" or value == "SelectionBox"
end

local function isInsideMode(value: any): boolean
	return value == "Majority" or value == "FullyInside" or value == "Touching"
end

local function isApplyMode(value: any): boolean
	return value == "Replace" or value == "Stack"
end

local function isUpdateNotify(value: any): boolean
	return value == "all" or value == "hotfixes" or value == "off"
end

-- Known fields are copied onto defaults. Unknown fields are dropped.
-- version 0 is the pre-document settings. When VERSION increases, branch on
-- fromVersion here before returning.
local function migrate(source: { [string]: any }): Data
	local nextData = defaults()
	if isInstallationId(source.installationId) then
		nextData.installationId = string.lower(source.installationId)
	end
	if isThemeMode(source.theme) then
		nextData.theme = source.theme
	end
	local box = source.boxSelect
	if typeof(box) == "table" then
		if isBoxMode(box.mode) then
			nextData.boxSelect.mode = box.mode
		end
		if isInsideMode(box.inside) then
			nextData.boxSelect.inside = box.inside
		end
	end
	local lighting = source.lighting
	if typeof(lighting) == "table" and isApplyMode(lighting.applyMode) then
		nextData.lighting.applyMode = lighting.applyMode
	end
	local updates = source.updates
	if typeof(updates) == "table" then
		if isUpdateNotify(updates.notify) then
			nextData.updates.notify = updates.notify
		end
		if typeof(updates.latest) == "string" then
			nextData.updates.latest = updates.latest
		end
		if typeof(updates.lastUpdated) == "string" then
			nextData.updates.lastUpdated = updates.lastUpdated
		end
	end
	local privacy = source.privacy
	if typeof(privacy) == "table" and typeof(privacy.usageAnalytics) == "boolean" then
		nextData.privacy.usageAnalytics = privacy.usageAnalytics
	end
	nextData.version = VERSION
	return nextData
end

local function save()
	local host = pluginRef
	if host == nil then
		return
	end
	host:SetSetting(KEY, HttpService:JSONEncode(data))
end

local function readLegacy(host: Plugin, into: Data)
	local boxMode = host:GetSetting(LEGACY_BOX_MODE)
	if isBoxMode(boxMode) then
		into.boxSelect.mode = boxMode
	end
	local inside = host:GetSetting(LEGACY_BOX_INSIDE)
	if isInsideMode(inside) then
		into.boxSelect.inside = inside
	end
	local applyMode = host:GetSetting(LEGACY_LIGHTING)
	if isApplyMode(applyMode) then
		into.lighting.applyMode = applyMode
	end
end

function PluginConfig.start(host: Plugin)
	pluginRef = host
	local raw = host:GetSetting(KEY)
	local parsed: { [string]: any }? = nil
	if typeof(raw) == "string" and raw ~= "" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and typeof(decoded) == "table" then
			parsed = decoded
		end
	elseif typeof(raw) == "table" then
		parsed = raw :: { [string]: any }
	end

	if parsed == nil then
		local fresh = defaults()
		readLegacy(host, fresh)
		data = fresh
		save()
		return
	end

	local fromVersion = if typeof(parsed.version) == "number" then parsed.version else 0
	local hadInstallationId = isInstallationId(parsed.installationId)
	data = migrate(parsed)
	if fromVersion ~= VERSION or not hadInstallationId then
		save()
	end
end

function PluginConfig.getInstallationId(): string
	if not isInstallationId(data.installationId) then
		data.installationId = newInstallationId()
		save()
	end
	return data.installationId
end

function PluginConfig.getTheme(): ThemeMode
	return data.theme
end

function PluginConfig.setTheme(mode: ThemeMode)
	if not isThemeMode(mode) or data.theme == mode then
		return
	end
	data.theme = mode
	save()
end

function PluginConfig.getBoxMode(): BoxMode
	return data.boxSelect.mode
end

function PluginConfig.setBoxMode(mode: BoxMode)
	if not isBoxMode(mode) or data.boxSelect.mode == mode then
		return
	end
	data.boxSelect.mode = mode
	save()
end

function PluginConfig.getInsideMode(): InsideMode
	return data.boxSelect.inside
end

function PluginConfig.setInsideMode(mode: InsideMode)
	if not isInsideMode(mode) or data.boxSelect.inside == mode then
		return
	end
	data.boxSelect.inside = mode
	save()
end

function PluginConfig.getApplyMode(): ApplyMode
	return data.lighting.applyMode
end

function PluginConfig.setApplyMode(mode: ApplyMode)
	if not isApplyMode(mode) or data.lighting.applyMode == mode then
		return
	end
	data.lighting.applyMode = mode
	save()
end

function PluginConfig.getUpdateNotify(): UpdateNotify
	return data.updates.notify
end

function PluginConfig.setUpdateNotify(mode: UpdateNotify)
	if not isUpdateNotify(mode) or data.updates.notify == mode then
		return
	end
	data.updates.notify = mode
	save()
end

function PluginConfig.getCachedVersion(): string
	return data.updates.latest
end

function PluginConfig.getCachedUpdated(): string
	return data.updates.lastUpdated
end

function PluginConfig.setVersionCache(latest: string, lastUpdated: string)
	if data.updates.latest == latest and data.updates.lastUpdated == lastUpdated then
		return
	end
	data.updates.latest = latest
	data.updates.lastUpdated = lastUpdated
	save()
end

function PluginConfig.getUsageAnalytics(): boolean
	return data.privacy.usageAnalytics
end

function PluginConfig.setUsageAnalytics(enabled: boolean)
	if typeof(enabled) ~= "boolean" or data.privacy.usageAnalytics == enabled then
		return
	end
	data.privacy.usageAnalytics = enabled
	save()
end

return PluginConfig
