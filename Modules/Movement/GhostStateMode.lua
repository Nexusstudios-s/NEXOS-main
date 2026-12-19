local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local enableGhostMode = Utils.enableGhostMode
local disableGhostMode = Utils.disableGhostMode

local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

registerModule("Movement", "Ghost Mode", 300, 50, true, S.GhostMode, function(v)
    S.GhostMode = v
    if v then
        enableGhostMode()
    else
        disableGhostMode()
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Full-body avatar")
    addSliderOption(drawer, "Opacity (%)", 10, 100, S.GhostOpacity or 55, function(v)
        S.GhostOpacity = v
        Utils.setGhostOpacity(v)
        saveConfig()
    end)
    UI.addSectionHeader(drawer, "Movement")
    addToggleOption(drawer, "Teleport to Ghost End", S.GhostTeleportToEnd ~= false, function(v)
        S.GhostTeleportToEnd = v
        saveConfig()
    end)
    addSliderOption(drawer, "Ghost Flight Speed", 15, 150, S.GhostSpeed or 60, function(v)
        S.GhostSpeed = v
        saveConfig()
    end)
end, false)
