--!strict
-- Installed version is src/version.luau. The latest release comes from
-- GET https://towerlab.acdev.app/api/version and is cached in PluginConfig
-- so the navbar can paint before the request returns, including while offline.

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local PluginConfig = require(script.Parent.PluginConfig)
local TowerLabHttp = require(script.Parent.TowerLabHttp)
local VersionInfo = require(script.Parent.Parent.Parent.version) :: { Version: string }

local HttpService = game:GetService("HttpService")

local peek = Fusion.peek

local Updates = {}

local CURRENT = if typeof(VersionInfo.Version) == "string" then VersionInfo.Version else "0.0.0+0"

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

export type Notice = "none" | "release" | "hotfix"

type Parsed = {
	major: number,
	minor: number,
	patch: number,
	build: number,
	hotfix: boolean,
}

local scope = Fusion.scoped(Fusion)
local latest = scope:Value("")
local updated = scope:Value("")
local notify = scope:Value(PluginConfig.getUpdateNotify())
local checking = scope:Value(false)

local started = false
local alive = false
local refreshing = false

Updates.Latest = latest
Updates.Updated = updated
Updates.Notify = notify
Updates.Checking = checking

local function parseVersion(text: string): Parsed?
	local major, minor, patch, build, suffix = string.match(text, "^(%d+)%.(%d+)%.(%d+)%+(%d+)([Hh]?)$")
	if major == nil or minor == nil or patch == nil or build == nil then
		return nil
	end
	return {
		major = tonumber(major) :: number,
		minor = tonumber(minor) :: number,
		patch = tonumber(patch) :: number,
		build = tonumber(build) :: number,
		hotfix = suffix == "H" or suffix == "h",
	}
end

-- Positive when remote is newer. H is ignored; order is major, minor, patch, build.
local function compareVersions(remote: Parsed, installed: Parsed): number
	local remoteParts = { remote.major, remote.minor, remote.patch, remote.build }
	local installedParts = { installed.major, installed.minor, installed.patch, installed.build }
	for index = 1, 4 do
		if remoteParts[index] ~= installedParts[index] then
			return if remoteParts[index] > installedParts[index] then 1 else -1
		end
	end
	return 0
end

local function isNewer(latestText: string): boolean
	local remote = parseVersion(latestText)
	local installed = parseVersion(CURRENT)
	if remote == nil or installed == nil then
		return false
	end
	return compareVersions(remote, installed) > 0
end

function Updates.current(): string
	return CURRENT
end

function Updates.formatVersion(text: string): string
	if text == "" then
		return "Unknown"
	end
	return "v" .. text
end

function Updates.formatUpdated(text: string): string
	if text == "" then
		return "Not checked"
	end
	local year, month, day, hour, minute = string.match(text, "^(%d%d%d%d)%-(%d%d)%-(%d%d)[T ](%d%d):(%d%d)")
	if year == nil or month == nil or day == nil or hour == nil or minute == nil then
		return text
	end
	local monthIndex = tonumber(month)
	local monthName = if monthIndex ~= nil and MONTHS[monthIndex] ~= nil then MONTHS[monthIndex] else month
	local dayNumber = tonumber(day)
	return string.format("%s %d, %s at %s:%s UTC", monthName, dayNumber or 0, year, hour, minute)
end

function Updates.hasUpdate(use: (any) -> any): boolean
	return isNewer(use(latest))
end

-- Ignores the notification setting. The settings banner uses this.
function Updates.pending(use: (any) -> any): Notice
	local latestText = use(latest) :: string
	if not isNewer(latestText) then
		return "none"
	end
	local remote = parseVersion(latestText)
	if remote ~= nil and remote.hotfix then
		return "hotfix"
	end
	return "release"
end

function Updates.notice(use: (any) -> any): Notice
	local kind = Updates.pending(use)
	if kind == "none" then
		return "none"
	end
	local mode = use(notify)
	if mode == "off" then
		return "none"
	end
	if mode == "hotfixes" and kind ~= "hotfix" then
		return "none"
	end
	return kind
end

function Updates.setNotify(mode: PluginConfig.UpdateNotify)
	if mode ~= "all" and mode ~= "hotfixes" and mode ~= "off" then
		return
	end
	PluginConfig.setUpdateNotify(mode)
	if peek(notify) ~= mode then
		notify:set(mode)
	end
end

local function applyRemote(versionText: string, lastUpdated: string)
	if peek(latest) ~= versionText then
		latest:set(versionText)
	end
	if peek(updated) ~= lastUpdated then
		updated:set(lastUpdated)
	end
	PluginConfig.setVersionCache(versionText, lastUpdated)
end

local function fetchRemote(): (string?, string?)
	local ok, response = pcall(function()
		return TowerLabHttp.request({
			Path = "/api/version",
			Method = "GET",
		})
	end)
	if not ok or typeof(response) ~= "table" or response.Success ~= true or typeof(response.Body) ~= "string" then
		return nil, nil
	end
	local decodedOk, decoded = pcall(function()
		return HttpService:JSONDecode(response.Body)
	end)
	if not decodedOk or typeof(decoded) ~= "table" then
		return nil, nil
	end
	local versionText = decoded.version
	local lastUpdated = decoded.lastUpdated
	if typeof(versionText) ~= "string" or parseVersion(versionText) == nil then
		return nil, nil
	end
	if typeof(lastUpdated) ~= "string" then
		lastUpdated = ""
	end
	return versionText, lastUpdated
end

function Updates.refresh()
	if refreshing then
		return
	end
	refreshing = true
	checking:set(true)
	task.spawn(function()
		local versionText, lastUpdated = fetchRemote()
		if alive and versionText ~= nil and lastUpdated ~= nil then
			applyRemote(versionText, lastUpdated)
		end
		TowerLabHttp.finishStartup()
		refreshing = false
		if alive then
			checking:set(false)
		end
	end)
end

function Updates.start(): () -> ()
	if started then
		return function() end
	end
	started = true
	alive = true

	notify:set(PluginConfig.getUpdateNotify())
	local cachedVersion = PluginConfig.getCachedVersion()
	if parseVersion(cachedVersion) ~= nil then
		latest:set(cachedVersion)
	end
	local cachedUpdated = PluginConfig.getCachedUpdated()
	if cachedUpdated ~= "" then
		updated:set(cachedUpdated)
	end

	Updates.refresh()
	return function()
		alive = false
	end
end

return Updates
