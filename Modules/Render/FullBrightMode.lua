local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local UI = VH.UI

local Lighting = Services.Lighting
local snapshot
local function restore()
    if not snapshot then return end
    Lighting.Ambient = snapshot.ambient
    Lighting.OutdoorAmbient = snapshot.outdoor
    Lighting.ClockTime = S.TimeCycle and S.TimeOfDay or snapshot.time
    snapshot = nil
end
VH.Utils.registerCleanup("FullBright", restore)
UI.registerModule("Render", "FullBright Mode", 440, 50, true, S.FullBright, function(v)
    S.FullBright = v
    if v then
        snapshot = snapshot or {ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, time = Lighting.ClockTime}
    else
        restore()
    end
    VH.Config.saveConfig()
end)
