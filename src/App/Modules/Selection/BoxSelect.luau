--!strict
-- Select parts that fall inside a box built from the current selection.
-- Mode chooses the box. Inside chooses how a part has to sit in that box.
-- Ported from BoxSelect. Majority stays the default inside test.
local Selection = game:GetService("Selection")

local BoxSelect = {}

local INSIDE_KEY = "TowerLab_BoxSelect_Inside"
local BOX_MODE_KEY = "TowerLab_BoxSelect_Mode"

-- Hard limit on selection-box mode, where each object is its own box
local MAX_BOXES = 16

-- Above this, BoxSelect still selects but warns that the box may be too big
local SOFT_PART_NOTE = 2000
local FLOOR_PART_LIMIT = 750

-- Tolerance so parts sitting exactly on the box edge count as inside
local EPSILON = 0.01

-- Sample points per axis for majority (3 gives a 3x3x3 grid)
local SAMPLE_OFFSETS = { -1 / 3, 0, 1 / 3 }
local SIGNS = { -1, 1 }

export type BoxMode = "BoundingBox" | "SelectionBox"
export type InsideMode = "Majority" | "FullyInside" | "Touching"

export type Result = {
	ok: boolean,
	message: string,
}

type Box = { cframe: CFrame, size: Vector3 }

local pluginRef: Plugin? = nil
local boxMode: BoxMode = "SelectionBox"
local insideMode: InsideMode = "Majority"
local started = false

local function isInsideMode(value: any): boolean
	return value == "Majority" or value == "FullyInside" or value == "Touching"
end

local function isBoxMode(value: any): boolean
	return value == "BoundingBox" or value == "SelectionBox"
end

function BoxSelect.start(host: Plugin)
	if started then
		return
	end
	started = true
	pluginRef = host

	local savedInside = host:GetSetting(INSIDE_KEY)
	if isInsideMode(savedInside) then
		insideMode = savedInside :: InsideMode
	end

	local savedBox = host:GetSetting(BOX_MODE_KEY)
	if isBoxMode(savedBox) then
		boxMode = savedBox :: BoxMode
	end
end

function BoxSelect.getBoxMode(): BoxMode
	return boxMode
end

function BoxSelect.getInsideMode(): InsideMode
	return insideMode
end

function BoxSelect.setBoxMode(mode: BoxMode): Result
	boxMode = mode
	local host = pluginRef
	if host then
		host:SetSetting(BOX_MODE_KEY, mode)
	end
	local message = "Mode set to " .. BoxSelect.boxModeLabel(mode)
	print("TowerLab: " .. message)
	return { ok = true, message = message }
end

function BoxSelect.setInsideMode(mode: InsideMode): Result
	insideMode = mode
	local host = pluginRef
	if host then
		host:SetSetting(INSIDE_KEY, mode)
	end
	local message = "Inside set to " .. BoxSelect.insideLabel(mode)
	print("TowerLab: " .. message)
	return { ok = true, message = message }
end

function BoxSelect.boxModeLabel(mode: BoxMode): string
	if mode == "BoundingBox" then
		return "Bounding box"
	end
	return "Selection box"
end

function BoxSelect.insideLabel(mode: InsideMode): string
	if mode == "FullyInside" then
		return "Fully inside"
	elseif mode == "Touching" then
		return "Touching"
	end
	return "Majority"
end

-- Shallow check only: runs on every selection change
function BoxSelect.selectionCanUse(): boolean
	for _, inst in ipairs(Selection:Get()) do
		if inst:IsA("BasePart") then
			return true
		end
		if inst:IsA("Model") or inst:IsA("Folder") then
			if inst:FindFirstChildWhichIsA("BasePart") ~= nil or inst:FindFirstChildWhichIsA("Model") ~= nil then
				return true
			end
		end
	end
	return false
end

local function addSelectionBox(inst: Instance, boxes: { Box }, excluded: { Instance })
	if inst:IsA("BasePart") then
		table.insert(boxes, { cframe = inst.CFrame, size = inst.Size })
		table.insert(excluded, inst)
	elseif inst:IsA("Model") then
		local ok, cframe, size = pcall(function()
			return inst:GetBoundingBox()
		end)
		if ok then
			table.insert(boxes, { cframe = cframe, size = size })
			-- Every part in the model is part of the box, so none of them can be selected
			for _, desc in ipairs(inst:GetDescendants()) do
				if desc:IsA("BasePart") then
					table.insert(excluded, desc)
				end
			end
		end
	end
end

-- Each selected part is a box. A model or folder uses each direct child as a box.
local function collectSelectionBoxes(selected: { Instance }): ({ Box }, { Instance })
	local boxes: { Box } = {}
	local excluded: { Instance } = {}

	for _, inst in ipairs(selected) do
		if inst:IsA("BasePart") then
			addSelectionBox(inst, boxes, excluded)
		elseif inst:IsA("Model") or inst:IsA("Folder") then
			for _, child in ipairs(inst:GetChildren()) do
				addSelectionBox(child, boxes, excluded)
			end
		end
	end

	return boxes, excluded
end

local function collectDefiningParts(selected: { Instance }): { BasePart }
	local parts: { BasePart } = {}
	local seen: { [BasePart]: boolean } = {}

	local function add(part: BasePart)
		if seen[part] then
			return
		end
		seen[part] = true
		table.insert(parts, part)
	end

	for _, inst in ipairs(selected) do
		if inst:IsA("BasePart") then
			add(inst)
		elseif inst:IsA("Model") or inst:IsA("Folder") then
			for _, desc in ipairs(inst:GetDescendants()) do
				if desc:IsA("BasePart") then
					add(desc)
				end
			end
		end
	end

	return parts
end

-- One box around every selected part. A single part keeps its own oriented box.
local function boundingBox(parts: { BasePart }): (Box, { Instance })
	local excluded: { Instance } = {}
	for _, part in ipairs(parts) do
		table.insert(excluded, part)
	end

	if #parts == 1 then
		local part = parts[1]
		return { cframe = part.CFrame, size = part.Size }, excluded
	end

	local minV = Vector3.new(math.huge, math.huge, math.huge)
	local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, part in ipairs(parts) do
		local half = part.Size / 2
		for _, sx in ipairs(SIGNS) do
			for _, sy in ipairs(SIGNS) do
				for _, sz in ipairs(SIGNS) do
					local corner = part.CFrame:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
					minV = Vector3.new(math.min(minV.X, corner.X), math.min(minV.Y, corner.Y), math.min(minV.Z, corner.Z))
					maxV = Vector3.new(math.max(maxV.X, corner.X), math.max(maxV.Y, corner.Y), math.max(maxV.Z, corner.Z))
				end
			end
		end
	end

	return {
		cframe = CFrame.new((minV + maxV) / 2),
		size = maxV - minV,
	}, excluded
end

-- Fully inside: all 8 corners of the part are in the box's local space
local function isFullyInside(part: BasePart, box: Box): boolean
	local half = part.Size / 2
	local boxHalf = box.size / 2

	for _, sx in ipairs(SIGNS) do
		for _, sy in ipairs(SIGNS) do
			for _, sz in ipairs(SIGNS) do
				local corner = part.CFrame:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
				local p = box.cframe:PointToObjectSpace(corner)
				if math.abs(p.X) > boxHalf.X + EPSILON
					or math.abs(p.Y) > boxHalf.Y + EPSILON
					or math.abs(p.Z) > boxHalf.Z + EPSILON then
					return false
				end
			end
		end
	end

	return true
end

-- Majority: more than half of a 3x3x3 sample grid inside the part lies in the box
local function isMajorityInside(part: BasePart, box: Box): boolean
	local boxHalf = box.size / 2
	local size = part.Size
	local inside = 0
	local total = 0

	for _, ox in ipairs(SAMPLE_OFFSETS) do
		for _, oy in ipairs(SAMPLE_OFFSETS) do
			for _, oz in ipairs(SAMPLE_OFFSETS) do
				local world = part.CFrame:PointToWorldSpace(Vector3.new(ox * size.X, oy * size.Y, oz * size.Z))
				local p = box.cframe:PointToObjectSpace(world)
				total += 1
				if math.abs(p.X) <= boxHalf.X and math.abs(p.Y) <= boxHalf.Y and math.abs(p.Z) <= boxHalf.Z then
					inside += 1
				end
			end
		end
	end

	return inside / total > 0.5
end

local function passesInside(part: BasePart, box: Box, mode: InsideMode): boolean
	if mode == "FullyInside" then
		return isFullyInside(part, box)
	elseif mode == "Majority" then
		return isMajorityInside(part, box)
	end
	-- Touching: the overlap query already did the work
	return true
end

function BoxSelect.select(): Result
	local selected = Selection:Get()
	local boxes: { Box }
	local excluded: { Instance }

	if boxMode == "BoundingBox" then
		local parts = collectDefiningParts(selected)
		if #parts == 0 then
			boxes = {}
			excluded = {}
		else
			local box, boxParts = boundingBox(parts)
			boxes = { box }
			excluded = boxParts
		end
	else
		boxes, excluded = collectSelectionBoxes(selected)
	end

	if #boxes == 0 then
		local message = "Select a part, model, or folder to use as the box"
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	if #boxes > MAX_BOXES then
		local message = string.format("%d boxes selected, limit is %d. Selection unchanged.", #boxes, MAX_BOXES)
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded

	local seen: { [BasePart]: boolean } = {}
	local result: { Instance } = {}
	local activeInside = insideMode

	for _, box in ipairs(boxes) do
		local found = workspace:GetPartBoundsInBox(box.cframe, box.size, params)
		for _, part in ipairs(found) do
			if not seen[part] and not part.Locked and passesInside(part, box, activeInside) then
				seen[part] = true
				table.insert(result, part)
			end
		end
	end

	if #result == 0 then
		-- Unselect the boxes so the user isn't left with an invisible result
		Selection:Set({})
		local message = "No parts found inside the box. The box was unselected."
		warn("TowerLab: " .. message)
		return { ok = false, message = message }
	end

	Selection:Set(result)
	local message = string.format(
		"Selected %d parts (%s, %s)",
		#result,
		BoxSelect.insideLabel(activeInside),
		BoxSelect.boxModeLabel(boxMode)
	)
	print("TowerLab: " .. message)

	if #result > SOFT_PART_NOTE then
		local caution = string.format(
			"%d parts is more than a single floor usually has (%d). Check that your box isn't too big.",
			#result,
			FLOOR_PART_LIMIT
		)
		warn("TowerLab: " .. caution)
		message ..= " " .. caution
	end

	return { ok = true, message = message }
end

return BoxSelect
