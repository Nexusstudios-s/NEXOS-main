-- NexOs Waypoint Manager: guarda posiciones con nombre, vuelve a ellas, renombra y elimina.
-- Se guardan en disco (JSON en la config) y solo aparecen los del juego actual.
-- Opcional: marcadores 📍 en el mundo con nombre y distancia.
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local getHRP, notify = Utils.getHRP, Utils.notify
local saveConfig = VH.Config.saveConfig

local PLACE = game.PlaceId
local waypoints = {}            -- [name] = { CFrame, PlaceId, UpdatedAt }
local waypointName, renameName = "Waypoint", ""
local selectedName = nil
local dropdown = nil
local markersFolder, markerTags, markerConn = nil, {}, nil
if S.WaypointMarkers == nil then S.WaypointMarkers = false end

-- ---------------------------------------------------------------- persistencia
local function persist()
    local out = {}
    for name, d in pairs(waypoints) do
        out[name] = { c = { d.CFrame:GetComponents() }, p = d.PlaceId, t = d.UpdatedAt }
    end
    local ok, json = pcall(HttpService.JSONEncode, HttpService, out)
    if ok then S.WaypointsJSON = json end
    saveConfig()
end

do
    local json = tostring(S.WaypointsJSON or "")
    if json ~= "" then
        local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
        if ok and type(data) == "table" then
            for name, d in pairs(data) do
                if type(name) == "string" and type(d) == "table" and type(d.c) == "table" and #d.c == 12 then
                    local okc, cf = pcall(function() return CFrame.new(table.unpack(d.c)) end)
                    if okc then waypoints[name] = { CFrame = cf, PlaceId = tonumber(d.p) or PLACE, UpdatedAt = tonumber(d.t) or 0 } end
                end
            end
        end
    end
end

local function cleanName(value, fallback)
    local name = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("[%c]", "")
    if #name > 32 then name = name:sub(1, 32) end
    if name == "" then name = fallback or "Waypoint" end
    return name
end

local function names()
    local out = {}
    for name, d in pairs(waypoints) do
        if d.PlaceId == PLACE then table.insert(out, name) end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end

local function selectFirstIfNeeded()
    if selectedName and waypoints[selectedName] and waypoints[selectedName].PlaceId == PLACE then return end
    selectedName = names()[1]
end

local function refreshDropdown()
    if not dropdown then return end
    local list = names()
    if #list == 0 then
        dropdown.SetOptions({ "(ninguno)" })
        dropdown.Set("(ninguno)")
        selectedName = nil
        return
    end
    dropdown.SetOptions(list)
    selectFirstIfNeeded()
    dropdown.Set(selectedName or list[1])
end

-- ---------------------------------------------------------------- marcadores en el mundo
local function clearMarkers()
    if markerConn then markerConn:Disconnect(); markerConn = nil end
    if markersFolder then pcall(function() markersFolder:Destroy() end) end
    markersFolder, markerTags = nil, {}
end

local function buildMarker(name, d)
    local anchor = Instance.new("Part")
    anchor.Name = "NexOsWP_" .. name
    anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(1, 1, 1)
    anchor.CFrame = d.CFrame
    anchor.Parent = markersFolder
    local gui = Instance.new("BillboardGui")
    gui.Name = "Tag"; gui.Adornee = anchor; gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(150, 40); gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    gui.MaxDistance = 5000; gui.Parent = anchor
    local card = Instance.new("Frame")
    card.Size = UDim2.fromScale(1, 1); card.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
    card.BackgroundTransparency = 0.38; card.BorderSizePixel = 0; card.Parent = gui
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", card); st.Color = Color3.fromRGB(110, 150, 255); st.Transparency = 0.35; st.Thickness = 1.2
    local t1 = Instance.new("TextLabel", card)
    t1.BackgroundTransparency = 1; t1.Position = UDim2.fromOffset(8, 3); t1.Size = UDim2.new(1, -16, 0, 18)
    t1.Font = Enum.Font.GothamBold; t1.TextSize = 13; t1.TextColor3 = Color3.new(1, 1, 1)
    t1.TextXAlignment = Enum.TextXAlignment.Left; t1.TextTruncate = Enum.TextTruncate.AtEnd; t1.Text = "📍 " .. name
    local t2 = Instance.new("TextLabel", card)
    t2.BackgroundTransparency = 1; t2.Position = UDim2.fromOffset(8, 21); t2.Size = UDim2.new(1, -16, 0, 15)
    t2.Font = Enum.Font.GothamMedium; t2.TextSize = 11; t2.TextColor3 = Color3.fromRGB(150, 185, 255)
    t2.TextXAlignment = Enum.TextXAlignment.Left; t2.Text = "..."
    markerTags[name] = { part = anchor, label = t2, pos = d.CFrame.Position }
end

local function rebuildMarkers()
    clearMarkers()
    if not S.WaypointMarkers then return end
    markersFolder = Instance.new("Folder"); markersFolder.Name = "NexOsWaypointMarkers"
    markersFolder.Parent = workspace
    for _, name in ipairs(names()) do buildMarker(name, waypoints[name]) end
    local acc = 0
    markerConn = RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.25 then return end
        acc = 0
        local hrp = getHRP(); if not hrp then return end
        for _, m in pairs(markerTags) do
            m.label.Text = string.format("%.0f studs", (hrp.Position - m.pos).Magnitude)
        end
    end)
end

-- ---------------------------------------------------------------- acciones
local function saveWaypoint()
    local root = getHRP()
    if not root then notify("Personaje no disponible", UI.PALETTE.TextMuted); return end
    local name = cleanName(waypointName, "Waypoint")
    if waypoints[name] and waypoints[name].PlaceId == PLACE then
        notify("Ya existe un waypoint con ese nombre", UI.PALETTE.TextMuted); return
    end
    waypoints[name] = { CFrame = root.CFrame, PlaceId = PLACE, UpdatedAt = os.time() }
    selectedName = name
    persist(); refreshDropdown(); rebuildMarkers()
    notify("Guardado: " .. name, Color3.fromRGB(50, 195, 75))
end

local function getSelected()
    selectFirstIfNeeded()
    local d = selectedName and waypoints[selectedName]
    if not d then notify("Selecciona un waypoint primero", UI.PALETTE.TextMuted); return nil end
    return d
end

local function goToSelected()
    local d, root = getSelected(), getHRP()
    if not d or not root then return end
    root.CFrame = d.CFrame
    root.AssemblyLinearVelocity = Vector3.zero
    notify("Volviste a: " .. selectedName, Color3.fromRGB(50, 195, 75))
end

local function deleteSelected()
    if not selectedName or not waypoints[selectedName] then notify("Selecciona un waypoint primero", UI.PALETTE.TextMuted); return end
    local removed = selectedName
    waypoints[removed] = nil
    selectedName = nil
    selectFirstIfNeeded()
    persist(); refreshDropdown(); rebuildMarkers()
    notify("Eliminado: " .. removed, Color3.fromRGB(220, 90, 90))
end

UI.registerModule("World", "Waypoint Manager", 590, 50, false, false, nil, function(drawer)
    UI.addSectionHeader(drawer, "Guardar")
    UI.addTextboxOption(drawer, "Nombre del waypoint (max 32)", "ej: Base, Spawn, Cofre VIP", function(v) waypointName = tostring(v or "") end)
    UI.addButtonOption(drawer, "Guardar posicion actual", saveWaypoint)

    UI.addSectionHeader(drawer, "Ir / administrar")
    dropdown = UI.addDropdownOption(drawer, "Waypoint", (#names() > 0 and names() or { "(ninguno)" }), 1, function(_, value)
        selectedName = (value ~= "(ninguno)") and value or nil
        local d, root = selectedName and waypoints[selectedName], getHRP()
        if d and root then
            notify(string.format("%s · a %.0f studs", selectedName, (root.Position - d.CFrame.Position).Magnitude), Color3.fromRGB(100, 160, 245))
        end
    end)
    UI.addButtonOption(drawer, "Volver al waypoint", goToSelected)
    UI.addTextboxOption(drawer, "Nuevo nombre", "para renombrar", function(v) renameName = tostring(v or "") end)
    UI.addButtonOption(drawer, "Renombrar seleccionado", function()
        local d = getSelected(); if not d then return end
        local newName = cleanName(renameName, "")
        if newName == "" or newName == selectedName then notify("Escribe un nombre nuevo", UI.PALETTE.TextMuted); return end
        if waypoints[newName] then notify("Ese nombre ya existe", UI.PALETTE.TextMuted); return end
        waypoints[newName] = d; waypoints[selectedName] = nil; selectedName = newName
        persist(); refreshDropdown(); rebuildMarkers()
        notify("Renombrado a " .. newName, Color3.fromRGB(50, 195, 75))
    end)
    UI.addButtonOption(drawer, "Eliminar seleccionado", deleteSelected)
    UI.addToggleOption(drawer, "Mostrar marcadores 📍 en el mundo", S.WaypointMarkers == true, function(v)
        S.WaypointMarkers = v; saveConfig(); rebuildMarkers()
    end)
    refreshDropdown()
end)

Utils.registerCleanup("WaypointMarkers", clearMarkers)
if S.WaypointMarkers then task.defer(rebuildMarkers) end
