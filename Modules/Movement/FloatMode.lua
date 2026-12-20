local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local toggleFloat = Utils.toggleFloat

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

local function removeOwnedPart()
    if S.FloatBody then
        S.FloatBody:Destroy()
        S.FloatBody = nil
    end
    if S.FloatAnimConn then
        pcall(function() S.FloatAnimConn:Disconnect() end)
        S.FloatAnimConn = nil
    end
    if not (S.Fly or S.FlyBypass) and Utils.stopFlightAnimation then pcall(Utils.stopFlightAnimation) end
end
VH.Utils.registerCleanup("FloatMode", removeOwnedPart)

local addToggleOption = UI.addToggleOption

registerModule("Movement", "Float Mode", 300, 50, true, S.Float, function(v) toggleFloat(v); saveConfig() end, function(drawer)
    addToggleOption(drawer, "Float Animation", S.FloatAnimation ~= false, function(v)
        S.FloatAnimation = v
        if not v and not (S.Fly or S.FlyBypass) and Utils.stopFlightAnimation then pcall(Utils.stopFlightAnimation) end
        saveConfig()
    end)
end, false)
