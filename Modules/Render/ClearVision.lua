local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

UI.registerModule("Render", "No Blur", 440, 50, true, S.NoBlur, function(v)
    Utils.toggleNoBlur(v)
    VH.Config.saveConfig()
end)
