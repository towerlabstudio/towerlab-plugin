--!strict
-- ServerStorage._TowerLab holds place data for this plugin.
-- Settings and Backups are saved with the place. Volatile is emptied when
-- Studio starts, because ChangeHistoryService does not survive a restart.
-- The session id is an attribute on StudioService. Those attributes are not
-- written into the place, so a missing id means this Studio process is new.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local StudioService = game:GetService("StudioService")

local PlaceStore = {}

local ROOT_NAME = "_TowerLab"
local SESSION_ATTRIBUTE = "TowerLabSessionId"
local FOLDER_NAMES = { "Settings", "Backups", "Volatile" }

export type FolderName = "Settings" | "Backups" | "Volatile"

local started = false

local function findFolder(parent: Instance, name: string): Folder?
	for _, child in ipairs(parent:GetChildren()) do
		if child.Name == name and child:IsA("Folder") then
			return child
		end
	end
	return nil
end

local function makeFolder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function commit(display: string, apply: () -> ()): boolean
	local recordingId = ChangeHistoryService:TryBeginRecording("TowerLabSession", display)
	if recordingId == nil or recordingId == "" then
		local ok, err = pcall(apply)
		if not ok then
			warn("TowerLab: " .. display .. " failed - " .. tostring(err))
			return false
		end
		warn("TowerLab: " .. display .. " was not recorded")
		return true
	end
	local ok, err = pcall(apply)
	ChangeHistoryService:FinishRecording(
		recordingId,
		if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
	)
	if not ok then
		warn("TowerLab: " .. display .. " failed - " .. tostring(err))
		return false
	end
	return true
end

-- Creates anything missing. Safe to call during another recording: the new
-- instances join that recording instead of starting a second one.
local function ensure(): { [string]: Folder }
	local root = findFolder(ServerStorage, ROOT_NAME)
	if root == nil then
		root = makeFolder(ServerStorage, ROOT_NAME)
	end
	local folders: { [string]: Folder } = {}
	for _, name in ipairs(FOLDER_NAMES) do
		local folder = findFolder(root, name)
		if folder == nil then
			folder = makeFolder(root, name)
		end
		folders[name] = folder
	end
	return folders
end

function PlaceStore.getSessionId(): string?
	local sessionId = StudioService:GetAttribute(SESSION_ATTRIBUTE)
	if typeof(sessionId) ~= "string" or sessionId == "" then
		return nil
	end
	return string.lower(sessionId)
end

function PlaceStore.start()
	if started then
		return
	end
	started = true

	local sessionId = StudioService:GetAttribute(SESSION_ATTRIBUTE)
	local freshSession = typeof(sessionId) ~= "string" or sessionId == ""
	if freshSession then
		StudioService:SetAttribute(SESSION_ATTRIBUTE, HttpService:GenerateGUID(false))
	end

	local root = findFolder(ServerStorage, ROOT_NAME)
	local volatile = if root ~= nil then findFolder(root, "Volatile") else nil
	local missing = root == nil or volatile == nil
	if not missing then
		for _, name in ipairs(FOLDER_NAMES) do
			if findFolder(root :: Folder, name) == nil then
				missing = true
				break
			end
		end
	end
	local stale = freshSession and volatile ~= nil and #volatile:GetChildren() > 0
	if not missing and not stale then
		return
	end

	local applied = commit("TowerLab session", function()
		local folders = ensure()
		if freshSession then
			for _, child in ipairs(folders.Volatile:GetChildren()) do
				child:Destroy()
			end
		end
	end)
	if freshSession and not applied then
		StudioService:SetAttribute(SESSION_ATTRIBUTE, nil)
	end
end

function PlaceStore.folder(name: FolderName): Folder
	local folders = ensure()
	return folders[name]
end

function PlaceStore.volatile(): Folder
	return PlaceStore.folder("Volatile")
end

function PlaceStore.backups(): Folder
	return PlaceStore.folder("Backups")
end

-- Reparent instead of Destroy so the change stays on the undo stack.
function PlaceStore.park(instance: Instance)
	local bin = PlaceStore.volatile()
	if instance == bin or instance:IsDescendantOf(bin) or instance.Parent == nil then
		return
	end
	instance.Parent = bin
end

return PlaceStore
