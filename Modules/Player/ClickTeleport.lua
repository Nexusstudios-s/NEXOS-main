local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

registerModule("Player", "Click-Teleport", 160, 50, true, S.ClickTeleport, function(v)
    S.ClickTeleport = v
    if not v then State.mobileClickTpMode = false end
    saveConfig()
end, function(drawer)
    UI.addInfoRowOption(drawer, "Desktop", "Left Ctrl + Click")
    UI.addInfoRowOption(drawer, "Touch", "Tap the map")
    UI.addInfoRowOption(drawer, "Click-Delete", "Takes priority")
end, false)
