local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local applyGodMode = Utils.applyGodMode
local disableGodMode = Utils.disableGodMode

local LP = Services.LP

local registerModule = UI.registerModule

local addInfoRowOption = UI.addInfoRowOption
local addToggleOption = UI.addToggleOption

local saveConfig = VH.Config.saveConfig

local function reapply()
    if S.GodMode and LP.Character then
        task.spawn(applyGodMode, LP.Character)
    end
end

registerModule("Combat", "God Mode", 20, 50, true, S.GodMode, function(v)
    S.GodMode = v
    if v then
        if LP.Character then task.spawn(applyGodMode, LP.Character) end
    else
        disableGodMode()
    end
    saveConfig()
end, function(drawer)
    local status = addInfoRowOption(drawer, "Status", "CLIENT-SIDE")
    status:SetColor(Color3.fromRGB(255, 190, 60))
    addInfoRowOption(drawer, "Works vs", "Fall dmg / local dmg")
    addInfoRowOption(drawer, "Server dmg", "Can't be blocked")
    addToggleOption(drawer, "Block Ragdoll States", S.GodBlockRagdoll ~= false, function(v)
        S.GodBlockRagdoll = v
        saveConfig()
        reapply()
    end)
    addToggleOption(drawer, "Local ForceField", S.GodForceField ~= false, function(v)
        S.GodForceField = v
        saveConfig()
        reapply()
    end)
end, false)
