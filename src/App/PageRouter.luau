--!strict

local Fusion = require(script.Parent.Parent.Fusion)
local Theme = require(script.Parent.Theme)

local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

export type PageBuilder = (scope: Scope) -> Instance

-- Fusion's speed is angular frequency in rad/s. A Flipper frequency of 6 Hz
-- is 6 * 2π, with a damping ratio of 1 (critically damped).
local SPRING_FREQUENCY = 6
local SPRING_DAMPING = 1
local SPRING_SPEED = SPRING_FREQUENCY * math.pi * 2
local SLIDE_PIXELS = 30
local SETTLED = 1e-4
-- A page this close to center is treated as resting. The path swap happens
-- where both formulas meet, so the jump stays under a pixel.
local REST_PIXELS = 0.5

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

	local function beginExit(record: PageRecord)
		-- Swap to the left-hand path only once the page is resting on screen.
		-- Both formulas agree at t = 1, so this does not jump. Cancelling an
		-- entrance keeps the right-hand path and the spring reverses along it.
		local remaining = math.abs(1 - peek(record.progress)) * SLIDE_PIXELS
		if peek(record.fromRight) and remaining <= REST_PIXELS then
			record.fromRight:set(false)
		end
		record.goal:set(0)
	end

	local function mount(pageName: string, atRest: boolean)
		local pageScope = Fusion.innerScope(scope) :: Scope
		local goal = pageScope:Value(if atRest then 1 else 0)
		local progress = pageScope:Spring(goal, SPRING_SPEED, SPRING_DAMPING)
		local fromRight = pageScope:Value(true)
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

		-- CanvasGroup.GroupTransparency does not composite in this dock widget,
		-- so a background-colored veil over the page is what actually fades it.
		-- t = 1 is fully shown, which means the veil is fully transparent.
		local content = props.Pages[pageName](pageScope)
		pageScope:New "Frame" {
			Name = pageName .. "Host",
			Parent = props.Parent,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = pageScope:Computed(function(use)
				return if use(props.CurrentPage) == pageName then 2 else 1
			end),
			Interactable = pageScope:Computed(function(use)
				return use(props.CurrentPage) == pageName
			end),
			Position = pageScope:Computed(function(use)
				local slide = (1 - use(progress)) * SLIDE_PIXELS
				if not use(fromRight) then
					slide = -slide
				end
				return UDim2.fromOffset(slide, 0)
			end),
			[Fusion.Children] = {
				content,
				pageScope:New "Frame" {
					Name = "Fade",
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Theme.Colors.Background,
					BackgroundTransparency = progress,
					BorderSizePixel = 0,
					ZIndex = 10,
					Active = false,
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
		local atRest = not hasShown
		hasShown = true
		activeName = pageName

		if props.Pages[pageName] ~= nil and records[pageName] == nil then
			mount(pageName, atRest)
		end

		for name, record in records do
			if name == pageName then
				record.goal:set(1)
			else
				beginExit(record)
			end
		end
	end

	scope:Observer(props.CurrentPage):onBind(sync)
end

return PageRouter
