local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local applyTallAnimations = Utils.applyTallAnimations
local revertTallAnimations = Utils.revertTallAnimations

local LP = Services.LP
local registerModule = UI.registerModule
local saveConfig = VH.Config.saveConfig

registerModule("Movement", "Tall Animations R15", 300, 50, true, S.TallAnim, function(v)
    S.TallAnim = v
    if v then
        applyTallAnimations(LP.Character)
    else
        revertTallAnimations()
    end
    saveConfig()
end)
