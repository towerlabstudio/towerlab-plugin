--!strict
-- Fire-and-forget product analytics through POST /api/v1/events.

local PluginConfig = require(script.Parent.PluginConfig)
local PlaceStore = require(script.Parent.PlaceStore)
local TowerLabHttp = require(script.Parent.TowerLabHttp)
local VersionInfo = require(script.Parent.Parent.Parent.version) :: { Version: string }

local HttpService = game:GetService("HttpService")

local Analytics = {}

local CURRENT = if typeof(VersionInfo.Version) == "string" then VersionInfo.Version else "0.0.0+0"
local VERSION_PATTERN = "^%d+%.%d+%.%d+%+%d+[Hh]?$"

export type EventName =
	"plugin_initialized"
	| "plugin_opened"
	| "plugin_closed"
	| "plugin_unloaded"
	| "module_opened"
	| "feature_used"
	| "feedback_submitted"
	| "feedback_opened"

export type ModuleName = "geometry_tools" | "box_selector" | "lighting_preview" | "utility_tools"

local STARTUP_EVENTS: { [EventName]: boolean } = {
	plugin_initialized = true,
	plugin_opened = true,
}

local function utcTimestamp(): string
	return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function canSend(): boolean
	if not PluginConfig.getUsageAnalytics() then
		return false
	end
	if string.match(CURRENT, VERSION_PATTERN) == nil then
		return false
	end
	local installationId = PluginConfig.getInstallationId()
	local sessionId = PlaceStore.getSessionId()
	return typeof(installationId) == "string"
		and installationId ~= ""
		and typeof(sessionId) == "string"
		and sessionId ~= ""
end

local function send(payload: { [string]: any })
	if not canSend() then
		return
	end

	payload.installation_id = PluginConfig.getInstallationId()
	payload.plugin_version = CURRENT
	payload.session_id = PlaceStore.getSessionId()
	payload.timestamp = utcTimestamp()

	task.spawn(function()
		local encodeOk, body = pcall(function()
			return HttpService:JSONEncode(payload)
		end)
		if not encodeOk or typeof(body) ~= "string" then
			return
		end

		pcall(function()
			TowerLabHttp.request({
				Path = "/api/v1/events",
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json",
				},
				Body = body,
				Timeout = 10,
			})
		end)
	end)
end

local function sendEvent(payload: { [string]: any })
	local event = payload.event
	if typeof(event) == "string" and STARTUP_EVENTS[event :: EventName] then
		TowerLabHttp.whenStartupReady(function()
			send(payload)
		end)
		return
	end
	send(payload)
end

function Analytics.track(event: EventName)
	sendEvent({ event = event })
end

function Analytics.moduleOpened(moduleName: ModuleName)
	sendEvent({
		event = "module_opened",
		module = moduleName,
	})
end

function Analytics.featureUsed(moduleName: ModuleName, feature: string)
	sendEvent({
		event = "feature_used",
		module = moduleName,
		feature = feature,
	})
end

function Analytics.feedbackSubmitted(message: string, category: string)
	sendEvent({
		event = "feedback_submitted",
		message = message,
		category = category,
	})
end

return Analytics