local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local UI = VH.UI

local LP = Services.LP

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

local previous
local function restore()
    if previous == nil then return end
    pcall(function() LP.DevEnableMouseLock = previous end)
    previous = nil
end
VH.Utils.registerCleanup("ShiftLock", restore)

registerModule("Player", "Force Shift Lock", 160, 50, true, S.ForceShiftLock, function(v)
    S.ForceShiftLock = v
    if v then
        local ok = pcall(function()
            if previous == nil then previous = LP.DevEnableMouseLock end
            LP.DevEnableMouseLock = true
        end)
        if not ok then
            S.ForceShiftLock = false
            UI.moduleButtons["Force Shift Lock"].SetActive(false)
            VH.Utils.notify("Shift lock unavailable", UI.PALETTE.TextMuted)
        end
    else
        restore()
    end
    saveConfig()
end)
