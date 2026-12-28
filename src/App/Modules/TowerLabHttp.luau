--!strict
-- Shared API host and HTTP helper. One base URL keeps plugin HTTP permissions
-- to a single domain entry, and startup gating avoids duplicate permission
-- prompts when version check and analytics fire back to back.

local HttpService = game:GetService("HttpService")

local TowerLabHttp = {}

export type RequestOptions = {
	Path: string,
	Method: "GET" | "POST",
	Headers: { [string]: string }?,
	Body: string?,
	Timeout: number?,
}

TowerLabHttp.BASE = "https://towerlab.acdev.app"

local startupDone = false
local startupWaiters: { () -> () } = {}

function TowerLabHttp.url(path: string): string
	return TowerLabHttp.BASE .. path
end

function TowerLabHttp.whenStartupReady(callback: () -> ())
	if startupDone then
		task.spawn(callback)
		return
	end
	table.insert(startupWaiters, callback)
end

function TowerLabHttp.finishStartup()
	if startupDone then
		return
	end
	startupDone = true
	local waiters = startupWaiters
	startupWaiters = {}
	for _, callback in ipairs(waiters) do
		task.spawn(callback)
	end
end

function TowerLabHttp.request(options: RequestOptions)
	local headers = options.Headers or {}
	return HttpService:RequestAsync({
		Url = TowerLabHttp.url(options.Path),
		Method = options.Method,
		Headers = headers,
		Body = options.Body,
		Timeout = options.Timeout,
	})
end

return TowerLabHttp