local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig

registerModule("Render", "Out-of-View Indicators", 440, 50, true, S.OutOfViewIndicators, function(v)
    S.OutOfViewIndicators = v
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Appearance")
    addToggleOption(drawer, "Solid arrow", S.OutOfViewFilled ~= false, function(v)
        S.OutOfViewFilled = v
        saveConfig()
    end)
    addToggleOption(drawer, "Indicator Team Check", S.OutOfViewTeamCheck, function(v) S.OutOfViewTeamCheck = v; saveConfig() end)
    addSliderOption(drawer, "Radius (px)", 50, 400, S.OutOfViewIndicatorRadius or 200, function(v) S.OutOfViewIndicatorRadius = v; saveConfig() end)
    addSliderOption(drawer, "Max Distance (studs)", 50, 1000, S.OutOfViewMaxDistance or 300, function(v) S.OutOfViewMaxDistance = v; saveConfig() end)
    addSliderOption(drawer, "Arrow size (px)", 5, 30, S.OutOfViewSize or 10, function(v) S.OutOfViewSize = v; saveConfig() end)
end, false)
