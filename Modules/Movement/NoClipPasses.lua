local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

registerModule("Movement", "Noclip", 300, 50, true, S.NoClip, function(v)
    if v and S.DriftActive then
        local driftMod = UI.moduleButtons and UI.moduleButtons["Drift"]
        if driftMod and driftMod.SetActive and driftMod.IsActive and driftMod.IsActive() then
            driftMod.SetActive(false)
        else
            S.DriftActive = false
        end
    end
    S.NoClip = v
    saveConfig()
end)
