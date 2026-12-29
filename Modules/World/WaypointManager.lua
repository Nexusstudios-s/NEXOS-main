local VH = _G.VoidHub
local State, S, UI, Utils = VH.State, VH.State.S, VH.UI, VH.Utils
local getHRP, notify = Utils.getHRP, Utils.notify
local saveConfig = VH.Config.saveConfig

S.NamedWaypoints = type(S.NamedWaypoints) == "table" and S.NamedWaypoints or {}
local waypointName = "Waypoint"
local selectedName = nil

local function names()
    local out = {}
    for name in pairs(S.NamedWaypoints) do table.insert(out, name) end
    table.sort(out)
    return out
end

UI.registerModule("World", "Waypoint Manager", 590, 50, false, false, function()
    local root = getHRP()
    if not root then notify("Character unavailable", UI.PALETTE.TextMuted); return end
    local name = tostring(waypointName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = "Waypoint" end
    S.NamedWaypoints[name] = { CFrame = root.CFrame, PlaceId = game.PlaceId }
    selectedName = name
    saveConfig()
    notify("Waypoint saved: " .. name, Color3.fromRGB(50, 195, 75))
end, function(drawer)
    UI.addTextboxOption(drawer, "Waypoint name", "Enter a name", function(v)
        waypointName = tostring(v or "")
    end)
    UI.addButtonOption(drawer, "Save current position", function()
        local root = getHRP()
        if not root then return notify("Character unavailable", UI.PALETTE.TextMuted) end
        local name = tostring(waypointName or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if name == "" then name = "Waypoint" end
        S.NamedWaypoints[name] = { CFrame = root.CFrame, PlaceId = game.PlaceId }
        selectedName = name
        saveConfig()
        notify("Saved: " .. name, Color3.fromRGB(50, 195, 75))
    end)
    UI.addDropdownOption(drawer, "Select waypoint", names(), 1, function(_, value)
        selectedName = value
    end)
    UI.addButtonOption(drawer, "Return to selected waypoint", function()
        local data = selectedName and S.NamedWaypoints[selectedName]
        local root = getHRP()
        if not data or typeof(data.CFrame) ~= "CFrame" then return notify("Select a valid waypoint", UI.PALETTE.TextMuted) end
        if data.PlaceId ~= game.PlaceId then return notify("Waypoint belongs to another game", UI.PALETTE.TextMuted) end
        if not root then return notify("Character unavailable", UI.PALETTE.TextMuted) end
        root.CFrame = data.CFrame
        notify("Returned to " .. selectedName, Color3.fromRGB(50, 195, 75))
    end)
    UI.addButtonOption(drawer, "Delete selected waypoint", function()
        if not selectedName or not S.NamedWaypoints[selectedName] then return notify("Select a waypoint first", UI.PALETTE.TextMuted) end
        S.NamedWaypoints[selectedName] = nil
        selectedName = nil
        saveConfig()
        notify("Waypoint deleted", Color3.fromRGB(220, 90, 90))
    end)
end)
