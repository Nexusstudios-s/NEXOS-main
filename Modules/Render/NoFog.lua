local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

UI.registerModule("Render", "No Fog", 440, 50, true, S.NoFog or S.ClearVision, function(v)
    Utils.toggleNoFog(v)
    VH.Config.saveConfig()
end)
