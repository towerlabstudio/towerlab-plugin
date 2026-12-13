--!strict

local Fusion = require(script.Parent.Parent.Fusion)
local Theme = require(script.Parent.Utils.Theme)

local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

export type PageBuilder = (scope: Scope) -> Instance

-- Fusion's speed is angular frequency in rad/s. A Flipper frequency of 6 Hz
-- is 6 * 2π, with a damping ratio of 1 (critically damped).
local SPRING_FREQUENCY = 6
local SPRING_DAMPING = 1
local SPRING_SPEED = SPRING_FREQUENCY * math.pi * 2
-- Full page width. 1 is off to the right, -1 is off to the left, 0 is centered.
local SLIDE_SCALE = 1
local SETTLED = 1e-4
-- Remaining travel this small counts as resting, so a finished page exits left
-- without a visible jump. An in-progress entrance reverses along the same path.
local REST = 1e-3

type PageRecord = {
	alive: boolean,
	scope: Scope,
	goal: Fusion.Value<number, any>,
	progress: Fusion.Spring<number>,
	fromRight: Fusion.Value<boolean, any>,
}

local function PageRouter(scope: Scope, props: {
	Parent: GuiObject,
	CurrentPage: Fusion.Value<string, any>,
	Backward: Fusion.Value<boolean, any>,
	Pages: { [string]: PageBuilder },
})
	local records: { [string]: PageRecord } = {}
	local activeName = peek(props.CurrentPage)
	local hasShown = false

	local function unmount(pageName: string, record: PageRecord)
		if not record.alive or records[pageName] ~= record then
			return
		end
		if pageName == activeName or peek(record.goal) ~= 0 then
			return
		end
		if math.abs(peek(record.progress)) > SETTLED then
			return
		end
		record.alive = false
		records[pageName] = nil
		Fusion.doCleanup(record.scope)
	end

	local function beginExit(record: PageRecord, backward: boolean)
		-- At rest both sides meet at the center, so the exit direction can
		-- change without a jump. Forward leaves to the left (fromRight false).
		-- Backward leaves to the right. A page still in motion keeps its path.
		if math.abs(1 - peek(record.progress)) <= REST then
			record.fromRight:set(backward)
		end
		record.goal:set(0)
	end

	local function mount(pageName: string, atRest: boolean, backward: boolean)
		local pageScope = Fusion.innerScope(scope) :: Scope
		local goal = pageScope:Value(if atRest then 1 else 0)
		local progress = pageScope:Spring(goal, SPRING_SPEED, SPRING_DAMPING)
		-- Forward entrances start off the right edge. Backward ones start off the left.
		local fromRight = pageScope:Value(if atRest then true else not backward)
		local record: PageRecord = {
			alive = true,
			scope = pageScope,
			goal = goal,
			progress = progress,
			fromRight = fromRight,
		}
		records[pageName] = record
		table.insert(pageScope, function()
			record.alive = false
			if records[pageName] == record then
				records[pageName] = nil
			end
		end)

		local restingOut = pageScope:Computed(function(use)
			return use(goal) == 0 and math.abs(use(progress)) <= SETTLED
		end)

		local content = props.Pages[pageName](pageScope)
		local active = pageScope:Computed(function(use)
			return use(props.CurrentPage) == pageName
		end)
		pageScope:New "Frame" {
			Name = pageName .. "Host",
			Parent = props.Parent,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = pageScope:Computed(function(use)
				return if use(active) then 2 else 1
			end),
			Interactable = active,
			Position = pageScope:Computed(function(use)
				local slide = (1 - use(progress)) * SLIDE_SCALE
				if not use(fromRight) then
					slide = -slide
				end
				return UDim2.fromScale(slide, 0)
			end),
			[Fusion.Children] = {
				pageScope:New "ScrollingFrame" {
					Name = "Scroll",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					CanvasSize = UDim2.fromScale(0, 0),
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					ScrollingDirection = Enum.ScrollingDirection.Y,
					ScrollBarThickness = 4,
					ScrollBarImageColor3 = Theme.Colors.Muted,
					ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
					ScrollingEnabled = active,
					[Fusion.Children] = { content },
				},
			},
		}

		pageScope:Observer(restingOut):onChange(function()
			if not peek(restingOut) then
				return
			end
			task.defer(function()
				unmount(pageName, record)
			end)
		end)
	end

	local function sync()
		local pageName = peek(props.CurrentPage)
		local backward = peek(props.Backward)
		local atRest = not hasShown
		hasShown = true
		activeName = pageName

		if props.Pages[pageName] ~= nil and records[pageName] == nil then
			mount(pageName, atRest, backward)
		end

		for name, record in records do
			if name == pageName then
				record.goal:set(1)
			else
				beginExit(record, backward)
			end
		end
	end

	scope:Observer(props.CurrentPage):onBind(sync)
end

return PageRouter
