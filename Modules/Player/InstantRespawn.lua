local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

local observed
function VH.Utils.requestRespawnOnce(hum)
    if not State.uiRunning or not S.InstantRespawn or not hum or hum.Health > 0 or observed == hum then return end
    observed = hum
    task.defer(function()
        if observed ~= hum or not State.uiRunning or not S.InstantRespawn then return end
        if not hum.Parent or VH.Utils.getHum() ~= hum or hum.Health > 0 then return end
        local ok = pcall(function() VH.Services.LP:LoadCharacter() end)
        if not ok and State.uiRunning and observed == hum then
            VH.Utils.notify("Waiting for the game's respawn", Color3.fromRGB(224,184,107))
        end
    end)
end
VH.Utils.registerCleanup("InstantRespawn", function() observed = nil end)

registerModule("Player", "Instant Respawn", 160, 50, true, S.InstantRespawn, function(v)
    S.InstantRespawn = v
    if not v then observed = nil end
    saveConfig()
end)
