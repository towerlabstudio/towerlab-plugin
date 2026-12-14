--!strict
-- Hollow, frame, cut, distribute, and model-origin tools for the Geometry page.
-- Hollow turns one part into a six-part room. Frame places walls outside one
-- part and leaves the corner edges open. Cut subtracts negates into
-- side-by-side pieces so climbing faces are not split into stacked parts.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Selection = game:GetService("Selection")

local PlaceStore = require(script.Parent.Parent.PlaceStore)

local GeometryTools = {}

local MIN_SIZE = 0.001
local MIN_MOVE = 1e-4
-- Shared faces land on the same coordinate. This only absorbs float error,
-- not a real gap, so a thin cut is not welded back together.
local EPS = 1e-4
local SIGNS = { -1, 1 }

export type HollowLocation = "Inside" | "Outside"
export type FrameDirection = "X" | "Y" | "Z" | "Box"

type Piece = {
	center: Vector3,
	size: Vector3,
}

type Span = {
	lo: number,
	hi: number,
}

type Aabb = {
	lo: { number },
	hi: { number },
}

local pluginRef: Plugin? = nil
local started = false
local wallThickness = 1
local hollowLocation: HollowLocation = "Inside"
local frameDirection: FrameDirection = "Y"

-- X=1, Y=2, Z=3. Box has no open axis.
local FRAME_HOLE: { [FrameDirection]: number } = {
	X = 1,
	Y = 2,
	Z = 3,
	Box = 0,
}

-- One undo step for everything action touches, including Selection:Set.
-- Nothing is edited unless a recording is actually open. A failure cancels
-- that recording so Studio cannot keep a broken history session.
-- Return nil or false to cancel. Any other return commits.
local function withRecording(name: string, display: string, action: () -> any): any
	local recordingId = ChangeHistoryService:TryBeginRecording(name, display)
	if recordingId == nil or recordingId == "" then
		warn("TowerLab: " .. display .. " was not recorded, so nothing was changed")
		return nil
	end

	local ok, result = pcall(action)
	local committed = ok and result ~= nil and result ~= false
	ChangeHistoryService:FinishRecording(
		recordingId,
		if committed then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
	)

	if not ok then
		warn("TowerLab: " .. display .. " failed - " .. tostring(result))
		return nil
	end
	if not committed then
		return nil
	end
	return result
end

local function selectInstances(instances: { any })
	Selection:Set(instances)
end

local function selectedBaseParts(): { BasePart }
	local list: { BasePart } = {}
	for _, inst in ipairs(Selection:Get()) do
		if inst:IsA("BasePart") then
			table.insert(list, inst)
		end
	end
	return list
end

local function selectedModel(): Model?
	local selected = Selection:Get()
	if #selected ~= 1 then
		return nil
	end
	local inst = selected[1]
	if inst:IsA("Model") and inst:FindFirstChildWhichIsA("BasePart", true) ~= nil then
		return inst
	end
	return nil
end

-- At least one solid part and one negate. Anything else in the selection is refused.
local function selectedCutOperands(): ({ BasePart }, { BasePart })
	local sources: { BasePart } = {}
	local negates: { BasePart } = {}
	for _, inst in ipairs(Selection:Get()) do
		if inst:IsA("NegateOperation") then
			table.insert(negates, inst)
		elseif inst:IsA("BasePart") then
			table.insert(sources, inst)
		else
			return {}, {}
		end
	end
	if #sources == 0 or #negates == 0 then
		return {}, {}
	end
	return sources, negates
end

local function shellPieces(outer: Vector3, thickness: number): { Piece }
	local hx, hy, hz = outer.X, outer.Y, outer.Z
	local t = thickness
	local spanX = (hx - t) * 2
	local spanZ = (hz - t) * 2
	local fullY = hy * 2
	local fullZ = hz * 2
	-- Local X walls own every corner. Z walls fill the gaps. Floor and ceiling
	-- sit in the middle, so edges meet without the six parts overlapping.
	return {
		{ center = Vector3.new(-hx + t * 0.5, 0, 0), size = Vector3.new(t, fullY, fullZ) },
		{ center = Vector3.new(hx - t * 0.5, 0, 0), size = Vector3.new(t, fullY, fullZ) },
		{ center = Vector3.new(0, 0, -hz + t * 0.5), size = Vector3.new(spanX, fullY, t) },
		{ center = Vector3.new(0, 0, hz - t * 0.5), size = Vector3.new(spanX, fullY, t) },
		{ center = Vector3.new(0, -hy + t * 0.5, 0), size = Vector3.new(spanX, t, spanZ) },
		{ center = Vector3.new(0, hy - t * 0.5, 0), size = Vector3.new(spanX, t, spanZ) },
	}
end

local function hollowPieces(part: BasePart): { Piece }?
	local thickness = wallThickness
	if thickness ~= thickness or thickness < MIN_SIZE then
		return nil
	end
	local half = part.Size * 0.5
	if half.X ~= half.X or half.Y ~= half.Y or half.Z ~= half.Z then
		return nil
	end
	local outer = half
	if hollowLocation == "Outside" then
		outer = half + Vector3.new(thickness, thickness, thickness)
	else
		local limit = thickness + MIN_SIZE * 0.5
		if half.X < limit or half.Y < limit or half.Z < limit then
			return nil
		end
	end
	return shellPieces(outer, thickness)
end

-- Walls sit just outside the part and cover only that face. They stop at the
-- part's edges, so nothing runs past it and the corners stay open. A hole
-- axis simply has no wall. Box is the same sizing on all six faces.
local function framePieces(part: BasePart): { Piece }?
	local thickness = wallThickness
	if thickness ~= thickness or thickness < MIN_SIZE then
		return nil
	end
	local size = part.Size
	local dims = { size.X, size.Y, size.Z }
	local halves = { size.X * 0.5, size.Y * 0.5, size.Z * 0.5 }
	for axis = 1, 3 do
		if dims[axis] ~= dims[axis] or dims[axis] < MIN_SIZE then
			return nil
		end
	end

	local hole = FRAME_HOLE[frameDirection]
	local pieces: { Piece } = {}
	for axis = 1, 3 do
		if axis == hole then
			continue
		end
		local wall = { 0, 0, 0 }
		wall[axis] = thickness
		for other = 1, 3 do
			if other ~= axis then
				wall[other] = dims[other]
			end
		end
		local wallSize = Vector3.new(wall[1], wall[2], wall[3])
		for _, sign in ipairs(SIGNS) do
			local center = { 0, 0, 0 }
			center[axis] = sign * (halves[axis] + thickness * 0.5)
			table.insert(pieces, {
				center = Vector3.new(center[1], center[2], center[3]),
				size = wallSize,
			})
		end
	end
	return pieces
end

local function replaceWithPieces(
	source: BasePart,
	pieces: { Piece },
	extras: { BasePart },
	deferPark: boolean?
): { BasePart }?
	for _, piece in ipairs(pieces) do
		if piece.size.X < MIN_SIZE or piece.size.Y < MIN_SIZE or piece.size.Z < MIN_SIZE then
			return nil
		end
	end

	local parent = source.Parent
	local moved = true
	while parent ~= nil and moved do
		moved = false
		for _, extra in ipairs(extras) do
			if parent == extra or parent:IsDescendantOf(extra) then
				parent = extra.Parent
				moved = true
				break
			end
		end
	end
	if parent == nil then
		return nil
	end

	-- Clone refuses a part that is not Archivable. Toggle it only for the
	-- copy, and only inside the recording, so undo puts it back.
	local restoreArchivable = not source.Archivable
	if restoreArchivable then
		source.Archivable = true
	end

	local created: { BasePart } = {}
	local base = source.CFrame
	for _, piece in ipairs(pieces) do
		local clone = source:Clone()
		if clone == nil or not clone:IsA("BasePart") then
			return nil
		end
		-- Parent before Size and CFrame. History records property changes
		-- only after the instance is in the place, so redo keeps the new geometry.
		clone.Parent = parent
		clone.Size = piece.size
		clone.CFrame = base * CFrame.new(piece.center)
		table.insert(created, clone)
	end

	if restoreArchivable and source.Parent ~= nil then
		source.Archivable = false
	end

	local removeAfter: { Instance } = {}
	for _, extra in ipairs(extras) do
		if extra ~= source and extra.Parent ~= nil and not extra:IsDescendantOf(source) then
			table.insert(removeAfter, extra)
		end
	end

	-- Park instead of Destroy. A reparent records reliably; a destroy often does not.
	-- Several parts defer parking until every one has been cut, so a parent
	-- part is not moved out from under the parts still waiting.
	if deferPark then
		return created
	end
	PlaceStore.park(source)
	for _, extra in ipairs(removeAfter) do
		PlaceStore.park(extra)
	end
	return created
end

local function boundsOf(part: BasePart, space: CFrame): Aabb
	local half = part.Size * 0.5
	local lo = { math.huge, math.huge, math.huge }
	local hi = { -math.huge, -math.huge, -math.huge }
	for _, sx in ipairs(SIGNS) do
		for _, sy in ipairs(SIGNS) do
			for _, sz in ipairs(SIGNS) do
				local world = part.CFrame:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
				local localPoint = space:PointToObjectSpace(world)
				local comps = { localPoint.X, localPoint.Y, localPoint.Z }
				for index = 1, 3 do
					lo[index] = math.min(lo[index], comps[index])
					hi[index] = math.max(hi[index], comps[index])
				end
			end
		end
	end
	return { lo = lo, hi = hi }
end

-- Height is the part axis closest to world up. Pieces keep that span wherever
-- the cut does not remove it, and sit beside each other on the other two axes.
local function axisOrder(cf: CFrame): (number, number, number)
	local score = {
		math.abs(cf.RightVector.Y),
		math.abs(cf.UpVector.Y),
		math.abs(cf.LookVector.Y),
	}
	local height = 2
	local best = score[2]
	if score[1] > best then
		height = 1
		best = score[1]
	end
	if score[3] > best then
		height = 3
	end
	if height == 1 then
		return 2, 3, 1
	elseif height == 3 then
		return 1, 2, 3
	end
	return 1, 3, 2
end

local function addPlane(planes: { number }, value: number)
	for _, existing in ipairs(planes) do
		if math.abs(existing - value) <= EPS then
			return
		end
	end
	table.insert(planes, value)
end

local function snapPlane(planes: { number }, value: number): number
	for _, plane in ipairs(planes) do
		if math.abs(plane - value) <= EPS then
			return plane
		end
	end
	return value
end

local function subtractSpan(spans: { Span }, cutLo: number, cutHi: number): { Span }
	local nextSpans: { Span } = {}
	for _, span in ipairs(spans) do
		if cutHi <= span.lo + EPS or cutLo >= span.hi - EPS then
			table.insert(nextSpans, span)
		else
			if cutLo > span.lo + EPS then
				table.insert(nextSpans, { lo = span.lo, hi = math.min(cutLo, span.hi) })
			end
			if cutHi < span.hi - EPS then
				table.insert(nextSpans, { lo = math.max(cutHi, span.lo), hi = span.hi })
			end
		end
	end
	return nextSpans
end

local function normalizeSpans(spans: { Span }): { Span }
	table.sort(spans, function(a, b)
		return a.lo < b.lo
	end)
	local result: { Span } = {}
	for _, span in ipairs(spans) do
		if span.hi - span.lo <= EPS then
			continue
		end
		local last = result[#result]
		if last ~= nil and span.lo <= last.hi + EPS then
			last.hi = math.max(last.hi, span.hi)
		else
			table.insert(result, { lo = span.lo, hi = span.hi })
		end
	end
	return result
end

local function intervalsContain(outerLo: number, outerHi: number, innerLo: number, innerHi: number): boolean
	return innerLo >= outerLo - EPS and innerHi <= outerHi + EPS
end

local function aligned(a: Aabb, b: Aabb, axis: number): boolean
	for index = 1, 3 do
		if index ~= axis then
			if math.abs(a.lo[index] - b.lo[index]) > EPS or math.abs(a.hi[index] - b.hi[index]) > EPS then
				return false
			end
		end
	end
	return true
end

local function abuts(a: Aabb, b: Aabb, axis: number): boolean
	return math.abs(a.hi[axis] - b.lo[axis]) <= EPS or math.abs(b.hi[axis] - a.lo[axis]) <= EPS
end

local function copyAabb(box: Aabb): Aabb
	return {
		lo = { box.lo[1], box.lo[2], box.lo[3] },
		hi = { box.hi[1], box.hi[2], box.hi[3] },
	}
end

local function mergeOnce(boxes: { Aabb }, axis: number): ({ Aabb }, boolean)
	local used: { [number]: boolean } = {}
	local result: { Aabb } = {}
	local merged = false
	for i, box in ipairs(boxes) do
		if used[i] then
			continue
		end
		used[i] = true
		local current = copyAabb(box)
		local grew = true
		while grew do
			grew = false
			for j, other in ipairs(boxes) do
				if used[j] or not aligned(current, other, axis) or not abuts(current, other, axis) then
					continue
				end
				current.lo[axis] = math.min(current.lo[axis], other.lo[axis])
				current.hi[axis] = math.max(current.hi[axis], other.hi[axis])
				used[j] = true
				grew = true
				merged = true
			end
		end
		table.insert(result, current)
	end
	return result, merged
end

local function mergeAll(boxes: { Aabb }, axes: { number }): { Aabb }
	local current = boxes
	for _ = 1, 8 do
		local changed = false
		for _, axis in ipairs(axes) do
			local nextBoxes, did = mergeOnce(current, axis)
			current = nextBoxes
			changed = changed or did
		end
		if not changed then
			break
		end
	end
	return current
end

local function pieceFromAabb(box: Aabb): Piece?
	local size = {
		box.hi[1] - box.lo[1],
		box.hi[2] - box.lo[2],
		box.hi[3] - box.lo[3],
	}
	if size[1] < MIN_SIZE or size[2] < MIN_SIZE or size[3] < MIN_SIZE then
		return nil
	end
	return {
		center = Vector3.new(
			(box.lo[1] + box.hi[1]) * 0.5,
			(box.lo[2] + box.hi[2]) * 0.5,
			(box.lo[3] + box.hi[3]) * 0.5
		),
		size = Vector3.new(size[1], size[2], size[3]),
	}
end

local function aabbVolume(box: Aabb): number
	return (box.hi[1] - box.lo[1]) * (box.hi[2] - box.lo[2]) * (box.hi[3] - box.lo[3])
end

-- nil pieces means the negates remove nothing from this part.
-- An empty list means the part is fully removed.
local function planSourceCut(source: BasePart, negates: { BasePart }): ({ Piece }?, { BasePart })
	local halfV = source.Size * 0.5
	local half = { halfV.X, halfV.Y, halfV.Z }
	local originalVolume = source.Size.X * source.Size.Y * source.Size.Z
	if originalVolume <= MIN_SIZE then
		return nil, {}
	end

	local overlapping: { BasePart } = {}
	local cuts: { Aabb } = {}
	for _, negate in ipairs(negates) do
		local bounds = boundsOf(negate, source.CFrame)
		local hits = true
		for index = 1, 3 do
			bounds.lo[index] = math.max(bounds.lo[index], -half[index])
			bounds.hi[index] = math.min(bounds.hi[index], half[index])
			if bounds.hi[index] - bounds.lo[index] <= EPS then
				hits = false
				break
			end
		end
		if hits then
			table.insert(overlapping, negate)
			table.insert(cuts, bounds)
		end
	end
	if #cuts == 0 then
		return nil, {}
	end

	local sideA, sideB, height = axisOrder(source.CFrame)
	local aPlanes = { -half[sideA], half[sideA] }
	local bPlanes = { -half[sideB], half[sideB] }
	for _, cut in ipairs(cuts) do
		addPlane(aPlanes, cut.lo[sideA])
		addPlane(aPlanes, cut.hi[sideA])
		addPlane(bPlanes, cut.lo[sideB])
		addPlane(bPlanes, cut.hi[sideB])
	end
	table.sort(aPlanes)
	table.sort(bPlanes)
	for _, cut in ipairs(cuts) do
		cut.lo[sideA] = snapPlane(aPlanes, cut.lo[sideA])
		cut.hi[sideA] = snapPlane(aPlanes, cut.hi[sideA])
		cut.lo[sideB] = snapPlane(bPlanes, cut.lo[sideB])
		cut.hi[sideB] = snapPlane(bPlanes, cut.hi[sideB])
	end

	local boxes: { Aabb } = {}
	for aIndex = 1, #aPlanes - 1 do
		local a0 = aPlanes[aIndex]
		local a1 = aPlanes[aIndex + 1]
		if a1 - a0 <= EPS then
			continue
		end
		for bIndex = 1, #bPlanes - 1 do
			local b0 = bPlanes[bIndex]
			local b1 = bPlanes[bIndex + 1]
			if b1 - b0 <= EPS then
				continue
			end
			local spans: { Span } = { { lo = -half[height], hi = half[height] } }
			for _, cut in ipairs(cuts) do
				if
					intervalsContain(cut.lo[sideA], cut.hi[sideA], a0, a1)
					and intervalsContain(cut.lo[sideB], cut.hi[sideB], b0, b1)
				then
					spans = subtractSpan(spans, cut.lo[height], cut.hi[height])
				end
			end
			for _, span in ipairs(normalizeSpans(spans)) do
				local lo = { 0, 0, 0 }
				local hi = { 0, 0, 0 }
				lo[sideA] = a0
				hi[sideA] = a1
				lo[sideB] = b0
				hi[sideB] = b1
				lo[height] = span.lo
				hi[height] = span.hi
				table.insert(boxes, { lo = lo, hi = hi })
			end
		end
	end

	boxes = mergeAll(boxes, { sideB, sideA, height })

	local newVolume = 0
	local pieces: { Piece } = {}
	for _, box in ipairs(boxes) do
		newVolume += aabbVolume(box)
		local piece = pieceFromAabb(box)
		if piece ~= nil then
			table.insert(pieces, piece)
		end
	end
	if originalVolume - newVolume <= 1e-4 then
		return nil, {}
	end
	return pieces, overlapping
end

type CutJob = {
	source: BasePart,
	pieces: { Piece },
}

local function planCuts(): ({ CutJob }?, { BasePart }?)
	local sources, negates = selectedCutOperands()
	if #sources == 0 then
		return nil
	end

	local jobs: { CutJob } = {}
	local seen: { [BasePart]: boolean } = {}
	local parked: { BasePart } = {}
	for _, source in ipairs(sources) do
		local pieces, hits = planSourceCut(source, negates)
		if pieces ~= nil then
			table.insert(jobs, { source = source, pieces = pieces })
			for _, hit in ipairs(hits) do
				if not seen[hit] then
					seen[hit] = true
					table.insert(parked, hit)
				end
			end
		end
	end
	if #jobs == 0 then
		return nil
	end
	return jobs, parked
end

local function negatableParts(): { BasePart }
	local list: { BasePart } = {}
	for _, inst in ipairs(Selection:Get()) do
		if inst:IsA("BasePart") and not inst:IsA("NegateOperation") then
			table.insert(list, inst)
		end
	end
	return list
end

function GeometryTools.start(host: Plugin)
	if started then
		return
	end
	started = true
	pluginRef = host
end

function GeometryTools.getThickness(): number
	return wallThickness
end

function GeometryTools.setThickness(thickness: number)
	if typeof(thickness) ~= "number" or thickness ~= thickness or thickness < MIN_SIZE then
		return
	end
	wallThickness = thickness
end

function GeometryTools.getLocation(): HollowLocation
	return hollowLocation
end

function GeometryTools.setLocation(location: HollowLocation)
	if location ~= "Inside" and location ~= "Outside" then
		return
	end
	hollowLocation = location
end

function GeometryTools.getDirection(): FrameDirection
	return frameDirection
end

function GeometryTools.setDirection(direction: FrameDirection)
	if direction ~= "X" and direction ~= "Y" and direction ~= "Z" and direction ~= "Box" then
		return
	end
	frameDirection = direction
end

type ShellJob = {
	source: BasePart,
	pieces: { Piece },
}

-- One job per solid part that can take the shell. Parts that are too small
-- stay in the selection so a mixed selection still converts what it can.
local function planShells(makePieces: (BasePart) -> { Piece }?): ({ ShellJob }?, { BasePart }?)
	local jobs: { ShellJob } = {}
	local skipped: { BasePart } = {}
	for _, part in ipairs(negatableParts()) do
		local pieces = makePieces(part)
		if pieces ~= nil and part.Parent ~= nil then
			table.insert(jobs, { source = part, pieces = pieces })
		else
			table.insert(skipped, part)
		end
	end
	if #jobs == 0 then
		return nil
	end
	return jobs, skipped
end

local function applyShells(name: string, display: string, makePieces: (BasePart) -> { Piece }?)
	local jobs, skipped = planShells(makePieces)
	if jobs == nil or skipped == nil then
		return
	end

	-- New walls must not be parented under a part this action is about to park.
	local keepClear: { BasePart } = {}
	for _, job in ipairs(jobs) do
		table.insert(keepClear, job.source)
	end

	withRecording(name, display, function()
		local created: { Instance } = {}
		for _, job in ipairs(jobs) do
			if job.source.Parent == nil then
				return nil
			end
			local made = replaceWithPieces(job.source, job.pieces, keepClear, true)
			if made == nil then
				return nil
			end
			for _, part in ipairs(made) do
				table.insert(created, part)
			end
		end
		for _, job in ipairs(jobs) do
			PlaceStore.park(job.source)
		end
		for _, part in ipairs(skipped) do
			local parkedWithSource = false
			for _, job in ipairs(jobs) do
				if part:IsDescendantOf(job.source) then
					parkedWithSource = true
					break
				end
			end
			if not parkedWithSource and part.Parent ~= nil then
				table.insert(created, part)
			end
		end
		-- Same undo step as the park: redo selects the walls, undo selects the originals.
		selectInstances(created)
		return created
	end)
end

function GeometryTools.canHollow(): boolean
	return planShells(hollowPieces) ~= nil
end

function GeometryTools.hollow()
	applyShells("MakeHollow", "Make Hollow", hollowPieces)
end

function GeometryTools.canFrame(): boolean
	return planShells(framePieces) ~= nil
end

function GeometryTools.frame()
	applyShells("CreateFrame", "Frame", framePieces)
end

function GeometryTools.canCut(): boolean
	local sources, negates = selectedCutOperands()
	return #sources > 0 and #negates > 0
end

function GeometryTools.cut()
	local sources, negates = selectedCutOperands()
	local jobs, parkedNegates = planCuts()
	if jobs == nil or parkedNegates == nil then
		return
	end

	-- New pieces must not be parented under a part or negate this cut is about to move.
	local keepClear: { BasePart } = {}
	local cutSource: { [BasePart]: boolean } = {}
	for _, job in ipairs(jobs) do
		table.insert(keepClear, job.source)
		cutSource[job.source] = true
	end
	local usedNegate: { [BasePart]: boolean } = {}
	for _, negate in ipairs(parkedNegates) do
		table.insert(keepClear, negate)
		usedNegate[negate] = true
	end

	withRecording("CutPart", "Cut", function()
		local created: { Instance } = {}
		for _, job in ipairs(jobs) do
			if job.source.Parent == nil then
				return nil
			end
			local made = replaceWithPieces(job.source, job.pieces, keepClear, true)
			if made == nil then
				return nil
			end
			for _, part in ipairs(made) do
				table.insert(created, part)
			end
		end
		for _, job in ipairs(jobs) do
			PlaceStore.park(job.source)
		end
		for _, negate in ipairs(parkedNegates) do
			PlaceStore.park(negate)
		end
		for _, source in ipairs(sources) do
			if not cutSource[source] and source.Parent ~= nil then
				table.insert(created, source)
			end
		end
		for _, negate in ipairs(negates) do
			if not usedNegate[negate] and negate.Parent ~= nil then
				table.insert(created, negate)
			end
		end
		selectInstances(created)
		return created
	end)
end

function GeometryTools.canNegate(): boolean
	return #negatableParts() > 0
end

function GeometryTools.negate()
	local plugin = pluginRef
	if plugin == nil then
		return
	end
	local list = negatableParts()
	if #list == 0 then
		return
	end
	-- plugin:Negate does not record history on its own.
	withRecording("NegateParts", "Negate", function()
		local results = (plugin :: any):Negate(list)
		local instances: { Instance } = {}
		if typeof(results) == "Instance" then
			table.insert(instances, results)
		elseif typeof(results) == "table" then
			for _, inst in ipairs(results) do
				if typeof(inst) == "Instance" then
					table.insert(instances, inst)
				end
			end
		end
		if #instances == 0 then
			return nil
		end
		selectInstances(instances)
		return instances
	end)
end

function GeometryTools.canDistribute(): boolean
	return #selectedBaseParts() >= 3
end

function GeometryTools.distribute()
	local parts = selectedBaseParts()
	if #parts < 3 then
		return
	end

	local first: BasePart? = nil
	local second: BasePart? = nil
	local best = -1
	for i = 1, #parts do
		for j = i + 1, #parts do
			local distance = (parts[i].Position - parts[j].Position).Magnitude
			if distance > best then
				best = distance
				first = parts[i]
				second = parts[j]
			end
		end
	end
	if first == nil or second == nil or best <= MIN_SIZE then
		return
	end

	local origin = first.Position
	local offset = second.Position - origin
	local direction = offset.Unit
	local length = offset.Magnitude
	local middles: { { part: BasePart, along: number, index: number } } = {}
	for index, part in ipairs(parts) do
		if part ~= first and part ~= second then
			table.insert(middles, {
				part = part,
				along = (part.Position - origin):Dot(direction),
				index = index,
			})
		end
	end
	table.sort(middles, function(a, b)
		if a.along ~= b.along then
			return a.along < b.along
		end
		return a.index < b.index
	end)

	local moves: { { part: BasePart, delta: Vector3 } } = {}
	local count = #parts
	for slot, entry in ipairs(middles) do
		local target = origin + direction * ((slot / (count - 1)) * length)
		local delta = target - entry.part.Position
		if delta.Magnitude > MIN_MOVE then
			table.insert(moves, { part = entry.part, delta = delta })
		end
	end
	if #moves == 0 then
		return
	end

	withRecording("DistributeParts", "Distribute", function()
		for _, move in ipairs(moves) do
			if move.part.Parent == nil then
				return nil
			end
			move.part.CFrame = move.part.CFrame + move.delta
		end
		return true
	end)
end

function GeometryTools.canEditModel(): boolean
	return selectedModel() ~= nil
end

local function modelShift(model: Model): Vector3?
	local pivot = model:GetPivot()
	local bounds = model:GetBoundingBox()
	local delta = pivot.Position - bounds.Position
	if delta.Magnitude <= MIN_MOVE then
		return nil
	end
	return delta
end

function GeometryTools.recenterOrigin()
	local model = selectedModel()
	if model == nil or modelShift(model) == nil then
		return
	end
	withRecording("RecenterOrigin", "Recenter Origin", function()
		if model.Parent == nil or modelShift(model) == nil then
			return nil
		end
		local pivot = model:GetPivot()
		local bounds = model:GetBoundingBox()
		model.WorldPivot = CFrame.new(bounds.Position) * (pivot - pivot.Position)
		return true
	end)
end

function GeometryTools.partsToOrigin()
	local model = selectedModel()
	if model == nil or modelShift(model) == nil then
		return
	end
	withRecording("PartsToOrigin", "Parts to Origin", function()
		local delta = if model.Parent ~= nil then modelShift(model) else nil
		if delta == nil then
			return nil
		end
		local pivot = model:GetPivot()
		model:TranslateBy(delta)
		model.WorldPivot = pivot
		return true
	end)
end

return GeometryTools
