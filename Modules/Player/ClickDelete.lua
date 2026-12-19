local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule
local addDropdownOption = UI.addDropdownOption
local saveConfig = VH.Config.saveConfig

registerModule("Player", "Click-Delete", 160, 50, true, S.ClickDelete, function(v)
    S.ClickDelete = v
    if not v then State.mobileClickDelMode = false end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Local removal")
    local function hint(key)
        local short = {LeftAlt = "Left Alt", RightAlt = "Right Alt", LeftControl = "Left Ctrl", LeftShift = "Left Shift"}
        return (short[key] or "Left Alt") .. " + click"
    end
    local action = UI.addInfoRowOption(drawer, "Shortcut", hint(S.ClickDeleteModifier))
    local modifiers = {"LeftAlt", "RightAlt", "LeftControl", "LeftShift"}
    local defaultIdx = table.find(modifiers, S.ClickDeleteModifier or "LeftAlt") or 1
    addDropdownOption(drawer, "Modifier Key", modifiers, defaultIdx, function(idx, opt)
        S.ClickDeleteModifier = opt
        action:SetValue(hint(opt))
        saveConfig()
    end)
end, false)
