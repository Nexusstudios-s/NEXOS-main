local VH = _G.VoidHub

-- Color alone is not a hazard signal. Keep unrelated triggers and the parts themselves.
local function hazardTouch(obj)
    if not obj:IsA("TouchTransmitter") then return false end
    local part = obj.Parent
    if not part or not part:IsA("BasePart") or part:IsA("Seat") or part:IsA("VehicleSeat") then return false end
    local name = part.Name:gsub("(%l)(%u)", "%1 %2"):lower()
    for word in name:gmatch("%a+") do
        if word == "kill" or word == "killbrick" or word == "killpart" or word == "lava" then return true end
    end
    return false
end

VH.UI.registerModule("World", "Destroy Killbricks", 580, 50, false, false, function()
    VH.Utils.runLocalCleanup("Hazard touch triggers", hazardTouch)
end)
