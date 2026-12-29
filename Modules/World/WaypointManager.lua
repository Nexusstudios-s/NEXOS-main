local VH = _G.VoidHub
local State, S, UI, Utils = VH.State, VH.State.S, VH.UI, VH.Utils
local getHRP, notify = Utils.getHRP, Utils.notify
local saveConfig = VH.Config.saveConfig

S.NamedWaypoints = type(S.NamedWaypoints) == "table" and S.NamedWaypoints or {}
local waypointName = "Waypoint"
local renameName = ""
local selectedName = nil
local waypointDropdown = nil

local function cleanName(value, fallback)
    local name = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("[%c]", "")
    if #name > 32 then name = name:sub(1, 32) end
    if name == "" then name = fallback or "Waypoint" end
    return name
end

local function names()
    local out = {}
    for name, data in pairs(S.NamedWaypoints) do
        if type(name) == "string" and type(data) == "table" and typeof(data.CFrame) == "CFrame" then
            table.insert(out, name)
        end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end

local function selectFirstIfNeeded()
    if selectedName and S.NamedWaypoints[selectedName] then return end
    selectedName = names()[1]
end

local function refreshWaypointDropdown()
    if not waypointDropdown then return end
    local list = names()
    if #list == 0 then
        waypointDropdown:SetOptions({"(none)"})
        waypointDropdown:Set("(none)")
        selectedName = nil
        return
    end
    waypointDropdown:SetOptions(list)
    selectFirstIfNeeded()
    waypointDropdown:Set(selectedName or list[1])
end

local function saveWaypoint()
    local root = getHRP()
    if not root then notify("Character unavailable", UI.PALETTE.TextMuted); return end
    local name = cleanName(waypointName, "Waypoint")
    if S.NamedWaypoints[name] then
        notify("That waypoint name already exists", UI.PALETTE.TextMuted)
        return
    end
    S.NamedWaypoints[name] = { CFrame = root.CFrame, PlaceId = game.PlaceId, UpdatedAt = os.time() }
    selectedName = name
    saveConfig()
    refreshWaypointDropdown()
    notify("Saved: " .. name, Color3.fromRGB(50, 195, 75))
end

local function getSelected()
    selectFirstIfNeeded()
    local data = selectedName and S.NamedWaypoints[selectedName]
    if not data then notify("Select a waypoint first", UI.PALETTE.TextMuted); return nil end
    if data.PlaceId ~= game.PlaceId then notify("Waypoint belongs to another game", UI.PALETTE.TextMuted); return nil end
    if typeof(data.CFrame) ~= "CFrame" then notify("Waypoint data is invalid", UI.PALETTE.TextMuted); return nil end
    return data
end

UI.registerModule("World", "Waypoint Manager", 590, 50, false, false, function()
    saveWaypoint()
end, function(drawer)
    UI.addTextboxOption(drawer, "Waypoint name (max 32 chars)", "Enter a name", function(v)
        waypointName = tostring(v or "")
    end)
    UI.addButtonOption(drawer, "Save current position", saveWaypoint)

    waypointDropdown = UI.addDropdownOption(drawer, "Select waypoint", (#names() > 0 and names() or {"(none)"}), 1, function(_, value)
        selectedName = value ~= "(none)" and value or nil
        local data = selectedName and S.NamedWaypoints[selectedName]
        local root = getHRP()
        if data and root and typeof(data.CFrame) == "CFrame" then
            local distance = (root.Position - data.CFrame.Position).Magnitude
            notify(string.format("%s · %.1f studs away", selectedName, distance), Color3.fromRGB(100, 160, 245))
        end
    end)

    UI.addButtonOption(drawer, "Show selected waypoint distance", function()
        local data = getSelected()
        local root = getHRP()
        if not data or not root then return end
        notify(string.format("%s · %.1f studs", selectedName, (root.Position - data.CFrame.Position).Magnitude), Color3.fromRGB(100, 160, 245))
    end)

    UI.addButtonOption(drawer, "Return to selected waypoint", function()
        local data = getSelected()
        local root = getHRP()
        if not data or not root then return end
        root.CFrame = data.CFrame
        notify("Returned to " .. selectedName, Color3.fromRGB(50, 195, 75))
    end)

    UI.addTextboxOption(drawer, "New waypoint name", "Enter new name", function(v)
        renameName = tostring(v or "")
    end)
    UI.addButtonOption(drawer, "Rename selected waypoint", function()
        local data = getSelected()
        if not data then return end
        local newName = cleanName(renameName, "")
        if newName == "" then notify("Enter a new name", UI.PALETTE.TextMuted); return end
        if newName == selectedName then notify("Name is unchanged", UI.PALETTE.TextMuted); return end
        if S.NamedWaypoints[newName] then notify("That name is already in use", UI.PALETTE.TextMuted); return end
        S.NamedWaypoints[newName] = data
        S.NamedWaypoints[selectedName] = nil
        selectedName = newName
        waypointName = newName
        saveConfig()
        refreshWaypointDropdown()
        notify("Renamed to " .. newName, Color3.fromRGB(50, 195, 75))
    end)

    UI.addButtonOption(drawer, "Delete selected waypoint", function()
        if not selectedName or not S.NamedWaypoints[selectedName] then
            notify("Select a waypoint first", UI.PALETTE.TextMuted)
            return
        end
        local removed = selectedName
        S.NamedWaypoints[removed] = nil
        selectedName = nil
        selectFirstIfNeeded()
        saveConfig()
        refreshWaypointDropdown()
        notify("Deleted: " .. removed, Color3.fromRGB(220, 90, 90))
    end)
    refreshWaypointDropdown()
end)
