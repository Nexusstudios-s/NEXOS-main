local VH = _G.VoidHub
local UI, State = VH.UI, VH.State
local S, world = State.S, VH.Services.Workspace
local original, last

function State.applyGravity()
    if original == nil then original = world.Gravity end
    local value = math.clamp(tonumber(S.CustomGravity) or original, 0, 500)
    if world.Gravity ~= value then world.Gravity = value end
    last = world.Gravity
end

local function restore()
    if original ~= nil and world.Gravity == last then world.Gravity = original end
    original, last = nil, nil
end
VH.Utils.registerCleanup("GravityModifier", restore)

UI.registerModule("Movement", "Gravity Modifier", 300, 50, true, S.GravityEnabled, function(v)
    S.GravityEnabled = v
    if v then State.applyGravity() else restore() end
    VH.Config.saveConfig()
end, function(drawer)
    local baseline = original or world.Gravity
    UI.addInfoRowOption(drawer, "Map gravity", string.format("%.1f", baseline))
    UI.addSliderOption(drawer, "Gravity Level", 0, 500, S.CustomGravity or baseline, function(v)
        S.CustomGravity = v
        VH.Config.saveConfig()
    end, baseline)
end, false)
