local VH = _G.VoidHub

local function emptySeat(obj)
    return (obj:IsA("Seat") or obj:IsA("VehicleSeat")) and obj.Occupant == nil
end

VH.UI.registerModule("World", "Destroy Seats", 580, 50, false, false, function()
    VH.Utils.runLocalCleanup("Empty seats", emptySeat)
end)
