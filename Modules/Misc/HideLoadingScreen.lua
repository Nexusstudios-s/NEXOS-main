local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule
local addDropdownOption = UI.addDropdownOption
local saveConfig = VH.Config.saveConfig

local MODES = {
    "Normal",
    "Transparent",
    "No Image",
    "Fully Hidden"
}

local function saveLoadingMode(mode)
    S.LoadingScreenMode = mode
    S.HideLoadingScreen = mode == "Fully Hidden"
    pcall(function()
        if writefile then
            if makefolder and (not isfolder or not isfolder("NexOs_Cache")) then
                pcall(makefolder, "NexOs_Cache")
            end
            writefile("NexOs_Cache/loading_mode.txt", mode)
        end
    end)
    saveConfig()
end

local mode = S.LoadingScreenMode or "Normal"
if S.HideLoadingScreen then mode = "Fully Hidden" end
local previous = mode ~= "Fully Hidden" and mode or "Normal"
local picker, summary
local function selectMode(value)
    mode = value
    if mode ~= "Fully Hidden" then previous = mode end
    saveLoadingMode(mode)
    if summary then summary:SetValue(mode) end
    if picker then picker.Set(mode) end
    local button = UI.moduleButtons["Hide Loading Screen"]
    if button and button.IsActive() ~= S.HideLoadingScreen then button.SetActive(S.HideLoadingScreen) end
end

registerModule("Misc", "Hide Loading Screen", 720, 50, true, mode == "Fully Hidden", function(v)
    if v ~= (mode == "Fully Hidden") then selectMode(v and "Fully Hidden" or previous) end
end, function(drawer)
    UI.addSectionHeader(drawer, "Startup")
    picker = addDropdownOption(drawer, "Loading Screen Style", MODES, table.find(MODES, mode) or 1, function(_, opt)
        selectMode(opt)
    end)
    summary = UI.addInfoRowOption(drawer, "Next launch", mode)
end, false)
