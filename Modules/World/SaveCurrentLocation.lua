local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule

registerModule("World", "Save Current Location", 580, 50, false, false, function()
    local root = getHRP()
    if not root then
        notify("Character unavailable", UI.PALETTE.TextMuted)
        return
    end
    S.SavedWaypointCF = root.CFrame
    State.waypointPlace = game.PlaceId
    local pos = root.Position
    notify(string.format("Saved  %.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z), Color3.fromRGB(50, 195, 75))
end)
