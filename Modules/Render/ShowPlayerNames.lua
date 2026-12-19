local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local registerModule = UI.registerModule
local addDropdownOption = UI.addDropdownOption
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig
local ESPSync = VH.ESPSync

registerModule("Render", "Show Player Names", 440, 50, true, S.ESPNames, function(v)
    if ESPSync then
        ESPSync:Set("ESPNames", v, "ShowPlayerNamesModule")
    else
        S.ESPNames = v
        saveConfig()
    end
    if Utils and Utils.syncRobloxNametagVisibility then
        pcall(Utils.syncRobloxNametagVisibility)
    end
end, function(drawer)
    local nameModes = {"Both (Display & User)", "Display Name Only", "Username Only"}
    local defaultIdx = 1
    if S.ESPNameFormat == "Display Name Only" then
        defaultIdx = 2
    elseif S.ESPNameFormat == "Username Only" then
        defaultIdx = 3
    end
    addDropdownOption(drawer, "Name Display Format", nameModes, defaultIdx, function(idx, opt)
        S.ESPNameFormat = opt
        saveConfig()
    end)
    addToggleOption(drawer, "Keep Default Roblox Names", S.ShowNamesHideRoblox == false, function(v)
        S.ShowNamesHideRoblox = not v
        if Utils and Utils.syncRobloxNametagVisibility then
            pcall(Utils.syncRobloxNametagVisibility)
        end
        saveConfig()
    end)
end, false)

if ESPSync then
    ESPSync:Register("ESPNames", function(val, source)
        if source ~= "ShowPlayerNamesModule" and UI.moduleButtons and UI.moduleButtons["Show Player Names"] and UI.moduleButtons["Show Player Names"].SetActive then
            local item = UI.moduleButtons["Show Player Names"]
            if item.SyncActive then item.SyncActive(val) else item.SetActive(val) end
        end
        if Utils and Utils.syncRobloxNametagVisibility then
            pcall(Utils.syncRobloxNametagVisibility)
        end
    end)
end
