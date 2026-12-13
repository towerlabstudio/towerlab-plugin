--!strict

local Fusion = require(script.Parent.Parent.Parent.Fusion)
local Theme = require(script.Parent.Parent.Utils.Theme)
local Icons = require(script.Parent.Parent.Icons)
local Layout = require(script.Parent.Parent.Utils.Layout)
local Style = require(script.Parent.Parent.Utils.Style)
local Icon = require(script.Parent.Icon)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local function Spacer(scope: Scope, props: {
	LayoutOrder: number?,
})
    return scope:New "Frame" {
        Name = "Spacer",
        LayoutOrder = props.LayoutOrder or 0,
        Size = UDim2.fromScale(0, 1),
        BackgroundTransparency = 1,
        [Children] = Layout.Flex(scope, { Mode = "Fill" }),
    }
end

return Spacer