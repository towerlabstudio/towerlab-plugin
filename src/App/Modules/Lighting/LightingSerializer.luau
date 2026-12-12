--!strict
-- Snapshot, parse, and apply layer for EToH lighting changers (v5.5 and v6).
-- Ported from LightingChangerPreview. The page calls this; it does not own UI.
local Lighting = game:GetService("Lighting")

local LightingSerializer = {}

export type ChildSnapshot = {
	className: string,
	name: string,
	props: { [string]: any },
}
export type LightingSnapshot = {
	lightingProps: { [string]: any },
	children: { ChildSnapshot },
}
export type ParsedEntry = {
	target: string,
	config: any,
	tweenInfo: TweenInfo?,
	setDefault: string?,
	useDefault: string?,
}
export type ParsedConfig = {
	entries: { ParsedEntry },
	setDefault: string?,
	useDefault: string?,
}

local LIGHTING_PROPS = {
	"Ambient",
	"OutdoorAmbient",
	"Brightness",
	"ClockTime",
	"TimeOfDay",
	"ExposureCompensation",
	"GlobalShadows",
	"FogColor",
	"FogStart",
	"FogEnd",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
	"GeographicLatitude",
	"ShadowSoftness",
}

local CHILD_PROP_MAP: { [string]: { string } } = {
	Atmosphere = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" },
	ColorCorrectionEffect = { "Enabled", "Brightness", "Contrast", "Saturation", "TintColor" },
	BloomEffect = { "Enabled", "Intensity", "Size", "Threshold" },
	BlurEffect = { "Enabled", "Size" },
	DepthOfFieldEffect = { "Enabled", "FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity" },
	SunRaysEffect = { "Enabled", "Intensity", "Spread" },
	Sky = {
		"SkyboxBk",
		"SkyboxDn",
		"SkyboxFt",
		"SkyboxLf",
		"SkyboxRt",
		"SkyboxUp",
		"MoonAngularSize",
		"MoonTextureId",
		"SunAngularSize",
		"SunTextureId",
		"StarCount",
		"SkyboxOrientation",
	},
}

local function serializeValue(val: any): any
	local t = typeof(val)
	if t == "Color3" then
		return { __type = "Color3", r = val.R, g = val.G, b = val.B }
	elseif t == "Vector3" then
		return { __type = "Vector3", x = val.X, y = val.Y, z = val.Z }
	elseif t == "number" or t == "string" or t == "boolean" then
		return val
	end
	return nil
end

local function deserializeValue(val: any): any
	if typeof(val) == "table" then
		if val.__type == "Color3" then
			return Color3.new(val.r, val.g, val.b)
		elseif val.__type == "Vector3" then
			return Vector3.new(val.x, val.y, val.z)
		end
	end
	return val
end

local function readPropsSafe(inst: Instance, propNames: { string }): { [string]: any }
	local out: { [string]: any } = {}
	for _, propName in ipairs(propNames) do
		local ok, val = pcall(function()
			return (inst :: any)[propName]
		end)
		if ok then
			local serialized = serializeValue(val)
			if serialized ~= nil then
				out[propName] = serialized
			end
		end
	end
	return out
end

local function writePropsSafe(inst: Instance, props: { [string]: any })
	for propName, rawVal in pairs(props) do
		local val = deserializeValue(rawVal)
		pcall(function()
			(inst :: any)[propName] = val
		end)
	end
end

local function resolveModulePointer(inst: Instance?): ModuleScript?
	if not inst then
		return nil
	end
	if inst:IsA("ModuleScript") then
		return inst
	end
	if inst:IsA("ObjectValue") and inst.Value and inst.Value:IsA("ModuleScript") then
		return inst.Value
	end
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("ModuleScript") then
			return child
		end
		if child:IsA("ObjectValue") and child.Value and child.Value:IsA("ModuleScript") then
			return child.Value
		end
	end
	return nil
end

function LightingSerializer.resolveLightingModule(selectedRoot: Instance): ModuleScript?
	if selectedRoot:IsA("ModuleScript") then
		return selectedRoot
	end

	local configFolder = selectedRoot:FindFirstChild("LightingChangerConfiguration")
	if configFolder then
		local pointed = resolveModulePointer(configFolder:FindFirstChild("Lighting"))
		if pointed then
			return pointed
		end
	end

	for _, desc in ipairs(selectedRoot:GetDescendants()) do
		if desc:IsA("ModuleScript") then
			return desc
		end
	end

	return nil
end

function LightingSerializer.captureLightingSnapshot(): LightingSnapshot
	local children: { ChildSnapshot } = {}

	for _, child in ipairs(Lighting:GetChildren()) do
		local propList = CHILD_PROP_MAP[child.ClassName]
		if propList then
			table.insert(children, {
				className = child.ClassName,
				name = child.Name,
				props = readPropsSafe(child, propList),
			})
		end
	end

	return {
		lightingProps = readPropsSafe(Lighting, LIGHTING_PROPS),
		children = children,
	}
end

function LightingSerializer.restoreLightingSnapshot(snapshot: LightingSnapshot)
	if typeof(snapshot.lightingProps) == "table" then
		writePropsSafe(Lighting, snapshot.lightingProps)
	end

	for _, child in ipairs(Lighting:GetChildren()) do
		if CHILD_PROP_MAP[child.ClassName] then
			child:Destroy()
		end
	end

	if typeof(snapshot.children) == "table" then
		for _, entry in ipairs(snapshot.children) do
			local ok, inst = pcall(function()
				return Instance.new(entry.className)
			end)
			if ok and inst then
				inst.Name = entry.name
				if typeof(entry.props) == "table" then
					writePropsSafe(inst, entry.props)
				end
				inst.Parent = Lighting
			end
		end
	end
end

function LightingSerializer.parseLightingModule(moduleScript: ModuleScript): ParsedConfig?
	local clone = moduleScript:Clone()
	clone.Parent = nil
	local ok, rawResult = pcall(require, clone)
	clone:Destroy()
	if not ok or typeof(rawResult) ~= "table" then
		warn("TowerLab: Failed requiring module - " .. tostring(rawResult))
		return nil
	end

	local topTweenInfo = if typeof(rawResult.TweenInfo) == "TweenInfo" then rawResult.TweenInfo else nil
	local topSetDefault = if typeof(rawResult.SetDefault) == "string" then rawResult.SetDefault else nil
	local topUseDefault = if typeof(rawResult.UseDefault) == "string" then rawResult.UseDefault else nil

	local rawList: { any } = if rawResult[1] == nil then { rawResult } else rawResult
	local entries: { ParsedEntry } = {}

	for _, item in ipairs(rawList) do
		if typeof(item) == "table" and typeof(item.Type) == "string" then
			if typeof(item.Configuration) ~= "table" and typeof(item.Configuration) ~= "Instance" then
				warn("TowerLab: Skipped '" .. item.Type .. "' with no usable Configuration (reverter?)")
			else
				table.insert(entries, {
					target = item.Type,
					config = item.Configuration,
					tweenInfo = if item.TweenInfo ~= nil then item.TweenInfo else topTweenInfo,
					setDefault = if item.SetDefault ~= nil then item.SetDefault else topSetDefault,
					useDefault = if item.UseDefault ~= nil then item.UseDefault else topUseDefault,
				})
			end
		end
	end

	return {
		entries = entries,
		setDefault = topSetDefault,
		useDefault = topUseDefault,
	}
end

local function getOrCreateChild(className: string): Instance?
	for _, child in ipairs(Lighting:GetChildren()) do
		if child.ClassName == className then
			return child
		end
	end
	local ok, inst = pcall(function()
		return Instance.new(className)
	end)
	if ok and inst then
		inst.Parent = Lighting
		return inst
	end
	return nil
end

local function applyConfigToInstance(inst: Instance, cfg: any)
	if typeof(cfg) == "Instance" then
		-- Copy matching writable properties from a referenced instance
		for key, val in pairs(cfg:GetAttributes()) do
			pcall(function()
				inst:SetAttribute(key, val)
			end)
		end
		local propList = if inst == Lighting then LIGHTING_PROPS else CHILD_PROP_MAP[inst.ClassName]
		if propList then
			for _, propName in ipairs(propList) do
				pcall(function()
					(inst :: any)[propName] = (cfg :: any)[propName]
				end)
			end
		end
	elseif typeof(cfg) == "table" then
		for propName, val in pairs(cfg) do
			if not (inst:IsA("Atmosphere") and propName == "Enabled") then
				pcall(function()
					(inst :: any)[propName] = val
				end)
			end
		end
	end
end

function LightingSerializer.applyParsedConfig(parsed: ParsedConfig)
	for _, entry in ipairs(parsed.entries) do
		if entry.target == "Lighting" then
			applyConfigToInstance(Lighting, entry.config)
		elseif entry.target == "Atmosphere" then
			local atmo = getOrCreateChild("Atmosphere")
			if atmo then
				if typeof(entry.config) == "table" then
					if entry.config.Enabled == false then
						atmo.Parent = nil
					elseif entry.config.Enabled == true then
						atmo.Parent = Lighting
					end
				end
				applyConfigToInstance(atmo, entry.config)
			end
		else
			local allowedProps = CHILD_PROP_MAP[entry.target]
			if allowedProps then
				local targetInst = getOrCreateChild(entry.target)
				if targetInst then
					applyConfigToInstance(targetInst, entry.config)
				end
			end
		end
	end
end

LightingSerializer.LIGHTING_PROPS = LIGHTING_PROPS
LightingSerializer.CHILD_PROP_MAP = CHILD_PROP_MAP
return LightingSerializer
