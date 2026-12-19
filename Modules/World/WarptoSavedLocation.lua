local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule

registerModule("World", "Warp to Saved Location", 580, 50, false, false, function()
    if typeof(S.SavedWaypointCF) ~= "CFrame" or (State.waypointPlace and State.waypointPlace ~= game.PlaceId) then
        notify("No saved location on this map", UI.PALETTE.TextMuted)
        return
    end
    local root = getHRP()
    if not root then
        notify("Character unavailable", UI.PALETTE.TextMuted)
        return
    end
    root.CFrame = S.SavedWaypointCF
    notify("Returned to saved location", Color3.fromRGB(50, 195, 75))
end)
