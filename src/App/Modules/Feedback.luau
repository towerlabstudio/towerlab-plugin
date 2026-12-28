--!strict
-- Sends a bug report or feature idea to POST /api/v1/feedback.
-- installation_id is a plugin-local UUID, not a Roblox user id.

local PluginConfig = require(script.Parent.PluginConfig)
local VersionInfo = require(script.Parent.Parent.Parent.version) :: { Version: string }

local HttpService = game:GetService("HttpService")

local Feedback = {}

local FEEDBACK_URL = "https://towerlab.acdev.app/api/v1/feedback"
local CURRENT = if typeof(VersionInfo.Version) == "string" then VersionInfo.Version else "0.0.0+0"
local MAX_MESSAGE_LENGTH = 4000
local VERSION_PATTERN = "^%d+%.%d+%.%d+%+%d+[Hh]?$"

export type Category = "bug" | "feature"

local sending = false

local function isCategory(value: any): boolean
	return value == "bug" or value == "feature"
end

local function trim(text: string): string
	return (string.gsub(text, "^%s+", ""):gsub("%s+$", ""))
end

function Feedback.maxMessageLength(): number
	return MAX_MESSAGE_LENGTH
end

function Feedback.isCategory(value: any): boolean
	return isCategory(value)
end

function Feedback.validate(message: string, category: any): (boolean, string?)
	if not isCategory(category) then
		return false, "Pick a category first."
	end
	local cleaned = trim(message)
	if cleaned == "" then
		return false, "Write a message first."
	end
	if #cleaned > MAX_MESSAGE_LENGTH then
		return false, "That message is too long."
	end
	if string.match(CURRENT, VERSION_PATTERN) == nil then
		return false, "This plugin version can't send feedback."
	end
	return true, nil
end

local function decodeBody(body: string): { [string]: any }?
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not ok or typeof(decoded) ~= "table" then
		return nil
	end
	return decoded
end

-- Returns success and a short user-facing error. Never surfaces raw HTTP
-- or decode failures.
function Feedback.submit(message: string, category: Category): (boolean, string?)
	if sending then
		return false, "Feedback is already sending."
	end

	local valid, reason = Feedback.validate(message, category)
	if not valid then
		return false, reason
	end

	local installationId = PluginConfig.getInstallationId()
	if typeof(installationId) ~= "string" or installationId == "" then
		return false, "Couldn't prepare this install for feedback."
	end

	local encodeOk, body = pcall(function()
		return HttpService:JSONEncode({
			message = trim(message),
			category = category,
			installation_id = installationId,
			plugin_version = CURRENT,
		})
	end)
	if not encodeOk or typeof(body) ~= "string" then
		return false, "Couldn't send feedback. Try again."
	end

	sending = true
	local requestOk, response = pcall(function()
		return HttpService:RequestAsync({
			Url = FEEDBACK_URL,
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json",
			},
			Body = body,
			Timeout = 15,
		})
	end)
	sending = false

	if not requestOk or typeof(response) ~= "table" then
		return false, "Couldn't send feedback. Check the connection and try again."
	end

	local status = response.StatusCode
	local responseBody = if typeof(response.Body) == "string" then response.Body else ""

	if response.Success ~= true or typeof(status) ~= "number" or status < 200 or status > 299 then
		if status == 400 or status == 413 then
			return false, "That feedback couldn't be sent. Check the message and try again."
		end
		return false, "The server couldn't save your feedback. Try again."
	end

	local decoded = decodeBody(responseBody)
	if decoded == nil or decoded.success ~= true then
		return false, "The server couldn't save your feedback. Try again."
	end

	return true, nil
end

return Feedback
