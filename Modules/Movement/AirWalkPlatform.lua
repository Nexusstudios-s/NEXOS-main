local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local function removeOwnedPart()
    if S.AirWalkPlat then
        S.AirWalkPlat:Destroy()
        S.AirWalkPlat = nil
    end
end
VH.Utils.registerCleanup("AirWalkPlatform", removeOwnedPart)

registerModule("Movement", "Air Walk Platform", 300, 50, true, S.AirWalk, function(v)
    S.AirWalk = v
    if not v then removeOwnedPart() end
    saveConfig()
end, function(drawer)
    addSliderOption(drawer, "Vertical Speed", 1, 50, S.AirWalkVerticalSpeed or 10, function(v)
        S.AirWalkVerticalSpeed = v
        saveConfig()
    end, 10)
end, false)
