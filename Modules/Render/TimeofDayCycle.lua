local VH = _G.VoidHub
local UI, S = VH.UI, VH.State.S
local lighting = VH.Services.Lighting
local cycleToggle, hour
local function setHour(v)
    S.TimeOfDay = v % 24
    if not S.FullBright then lighting.ClockTime = S.TimeOfDay end
    if hour then hour.Set(S.TimeOfDay) end
    VH.Config.saveConfig()
end

UI.registerModule("Render", "Time of Day Cycle", 440, 50, true, S.TimeCycle, function(v)
    S.TimeCycle = v
    if cycleToggle then cycleToggle.Set(v) end
    if not v and hour then hour.Set(math.floor(S.TimeOfDay)) end
    VH.Config.saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Map clock")
    local presets = {6, 12, 18, 0}
    UI.addDropdownOption(drawer, "Jump to", {"Dawn", "Noon", "Dusk", "Midnight"}, nil, function(i)
        setHour(presets[i])
    end)
    hour = UI.addSliderOption(drawer, "Time of Day (Hours)", 0, 23, math.floor(S.TimeOfDay or 14) % 24, setHour)
    cycleToggle = UI.addToggleOption(drawer, "Auto Cinematic Time Cycle", S.TimeCycle, function(v)
        local mod = UI.moduleButtons["Time of Day Cycle"]
        mod.SetActive(v)
        cycleToggle.Set(S.TimeCycle)
    end)
    UI.addSliderOption(drawer, "Time Cycle speed rate", 1, 10, S.TimeCycleSpeed, function(v)
        S.TimeCycleSpeed = v
        VH.Config.saveConfig()
    end)
end, false)
