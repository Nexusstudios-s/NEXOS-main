local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local applyCustomIdle = Utils.applyCustomIdle
local animPresets = State.animPresets

local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule

local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption

local saveConfig = VH.Config.saveConfig

registerModule("Player", "Custom Idle Animation", 160, 50, true, S.CustomIdleAnim, function(v) S.CustomIdleAnim = v; applyCustomIdle(LP.Character); saveConfig() end, function(drawer)
    UI.addSectionHeader(drawer, "Idle animation")
    local idBox
    idBox = addTextboxOption(drawer, "Animation ID", "rbxassetid://507766666", function(txt)
        local cleaned = tostring(txt or ""):gsub("%s+", "")
        if cleaned:match("^%d+$") then cleaned = "rbxassetid://" .. cleaned end
        if cleaned ~= "" and not cleaned:match("^rbxassetid://%d+$") then
            idBox.Set(S.CustomIdleID or "")
            notify("Enter an animation ID", Color3.fromRGB(235, 170, 90))
            return
        end
        S.CustomIdleID = cleaned
        if S.CustomIdleAnim and LP.Character then applyCustomIdle(LP.Character) end
        saveConfig()
    end, S.CustomIdleID or "")
    local options = {}
    for i, id in ipairs(animPresets) do options[i] = "Preset " .. i .. "  /  " .. id:match("%d+") end
    UI.addDropdownOption(drawer, "Built-in animations", options, table.find(animPresets, S.CustomIdleID) or 1, function(i)
        S.CustomIdleID = animPresets[i]
        idBox.Set(S.CustomIdleID)
        if S.CustomIdleAnim then applyCustomIdle(LP.Character) end
        saveConfig()
    end)
    addButtonOption(drawer, "Load Random Preset", function()
        S.CustomIdleID = animPresets[math.random(1, #animPresets)]
        if idBox and idBox.Set then idBox.Set(S.CustomIdleID) end
        if S.CustomIdleAnim and LP.Character then applyCustomIdle(LP.Character) end
        saveConfig()
        notify("Loaded random animation preset!", Color3.fromRGB(50, 195, 75))
    end)
end, false)
