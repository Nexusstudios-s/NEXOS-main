-- NexOs Vehicle Hub: mejoras de conduccion para cualquier vehiculo (Seat / VehicleSeat):
--  * Velocidad maxima (boost de aceleracion)       * Nitro (mantener tecla)
--  * Enderezar / voltear el vehiculo (boton, tecla, auto)  * Traer mi vehiculo
--  * Modo fantasma: el vehiculo atraviesa paredes y flota (noclip)
-- Funciona porque, siendo el conductor, tu cliente controla la fisica del vehiculo.
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local UIS = Services.UserInputService
local RunService = Services.RunService
local LP = Services.LP
local notify = Utils.notify
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("VehHubActive", false); default("VehBoost", false); default("VehMaxSpeed", 140)
default("VehNitro", true); default("VehNitroPower", 160); default("VehNitroKey", "E")
default("VehFlipKey", "Y"); default("VehAutoRight", false); default("VehGhost", false)
default("VehGhostSpeed", 90); default("VehBringSit", true); default("VehBringNearest", true)

local function keyOf(name, fallback)
    local ok, k = pcall(function() return Enum.KeyCode[name] end)
    return (ok and k) or fallback
end

local conn, steppedConn, inputConn
local ghostParts = setmetatable({}, { __mode = "k" })   -- [part] = CanCollide original
local ghostModel = nil
local flippedAt = 0
local upsideSince = nil

-- ---------------------------------------------------------------- utilidades
local function mySeat()
    local hum = Utils.getHum()
    local seat = hum and hum.SeatPart
    if seat and seat:IsA("BasePart") and (seat:IsA("Seat") or seat:IsA("VehicleSeat")) then return seat, hum end
end

local function modelOf(seat)
    local m = seat
    while m.Parent and m.Parent ~= workspace do m = m.Parent end
    return m
end

local function flatLook(cf)
    local l = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if l.Magnitude < 0.05 then return Vector3.new(0, 0, -1) end
    return l.Unit
end

local function zeroModel(model)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            pcall(function() d.AssemblyLinearVelocity = Vector3.zero; d.AssemblyAngularVelocity = Vector3.zero end)
        end
    end
end

-- ---------------------------------------------------------------- enderezar
local function flipCar(silent)
    local seat = mySeat()
    if not seat then if not silent then notify("Sientate en un vehiculo primero", Color3.fromRGB(235, 169, 75)) end return end
    local model = modelOf(seat)
    local root = seat.AssemblyRootPart or seat
    local pos = root.Position + Vector3.new(0, 4, 0)
    local look = flatLook(seat.CFrame)
    local target = CFrame.lookAt(pos, pos + look)
    -- mueve todo el vehiculo conservando la forma (se pivota el modelo respecto a la pieza raiz)
    local ok = pcall(function()
        local offset = root.CFrame:ToObjectSpace(model:GetPivot())
        model:PivotTo(target * offset)
    end)
    if not ok then root.CFrame = target end
    zeroModel(model)
    flippedAt = os.clock()
    if not silent then notify("Vehiculo enderezado", Color3.fromRGB(50, 195, 75)) end
end

-- ---------------------------------------------------------------- traer mi vehiculo
local function ownerMatches(model)
    local name, disp, uid = LP.Name:lower(), LP.DisplayName:lower(), LP.UserId
    for _, attr in ipairs({ "Owner", "OwnerId", "OwnerName", "Player", "PlayerName", "UserId", "owner" }) do
        local v = model:GetAttribute(attr)
        if v ~= nil and (tostring(v):lower() == name or tostring(v):lower() == disp or tonumber(v) == uid) then return true end
    end
    for _, c in ipairs(model:GetChildren()) do
        local lname = c.Name:lower()
        if lname == "owner" or lname == "player" or lname == "ownerid" or lname == "playername" then
            local v = c:IsA("ValueBase") and c.Value
            if v == LP or v == uid or (type(v) == "string" and (v:lower() == name or v:lower() == disp)) then return true end
        end
    end
    local mn = model.Name:lower()
    if mn:find(name, 1, true) or (#disp > 2 and mn:find(disp, 1, true)) then return true end
    local p = model.Parent
    while p and p ~= workspace do
        if p.Name:lower() == name or p.Name:lower() == disp then return true end
        p = p.Parent
    end
    return false
end

local function findVehicle()
    local hrp = Utils.getHRP(); if not hrp then return nil end
    local nearest, nd
    local seen = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("VehicleSeat") or d:IsA("Seat") then
            local model = modelOf(d)
            if model and not seen[model] and not model:FindFirstChildOfClass("Humanoid") then
                seen[model] = true
                if ownerMatches(model) then return model, d, "owner" end
                if d.Occupant == nil then
                    local dist = (d.Position - hrp.Position).Magnitude
                    if not nd or dist < nd then nearest, nd = { model, d }, dist end
                end
            end
        end
    end
    if S.VehBringNearest and nearest then return nearest[1], nearest[2], "nearest" end
    return nil
end

local function bringVehicle()
    local hrp, hum = Utils.getHRP(), Utils.getHum()
    if not hrp or not hum then return end
    local model, seat, how = findVehicle()
    if not model then notify("No encontre tu vehiculo (activa 'usar el mas cercano libre')", Color3.fromRGB(235, 169, 75)); return end
    local prev = mySeat()
    if prev and modelOf(prev) == model then notify("Ya estas en ese vehiculo", Color3.fromRGB(235, 169, 75)); return end
    local target = hrp.CFrame * CFrame.new(0, 3, -14)
    pcall(function() model:PivotTo(CFrame.lookAt(target.Position, target.Position + flatLook(hrp.CFrame))) end)
    zeroModel(model)
    notify(how == "owner" and "Vehiculo traido" or "Vehiculo libre mas cercano traido", Color3.fromRGB(50, 195, 75))
    if S.VehBringSit then
        local driver
        for _, d in ipairs(model:GetDescendants()) do
            if (d:IsA("VehicleSeat") or d:IsA("Seat")) and d.Occupant == nil and not d.Disabled then
                if not driver or d:IsA("VehicleSeat") then driver = d end
            end
        end
        if driver then
            task.spawn(function()
                local t0 = os.clock()
                while os.clock() - t0 < 1.5 and hum.SeatPart ~= driver do
                    hrp.CFrame = driver.CFrame * CFrame.new(0, 1.2, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    pcall(function() hum.Sit = true end)
                    task.wait(0.08)
                end
            end)
        end
    end
end

-- ---------------------------------------------------------------- modo fantasma (noclip)
local function ghostRelease()
    for part, original in pairs(ghostParts) do
        pcall(function() if part.Parent then part.CanCollide = original end end)
    end
    table.clear(ghostParts)
    ghostModel = nil
end

local function ghostApply(model)
    if ghostModel ~= model then ghostRelease(); ghostModel = model end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            if ghostParts[d] == nil then ghostParts[d] = d.CanCollide end
            d.CanCollide = false
        end
    end
    -- tambien tu personaje, para no engancharte con las puertas del propio vehiculo
    local char = LP.Character
    if char then
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") and ghostParts[d] == nil then ghostParts[d] = d.CanCollide; d.CanCollide = false end
        end
    end
end

-- ---------------------------------------------------------------- bucle principal
local function heartbeat(dt)
    if State.vehicleFlying then return end
    local seat, hum = mySeat()
    if not seat then
        if ghostModel then ghostRelease() end
        upsideSince = nil
        return
    end
    local root = seat.AssemblyRootPart or seat
    local look = flatLook(seat.CFrame)
    local cur = root.AssemblyLinearVelocity

    local w = UIS:IsKeyDown(Enum.KeyCode.W)
    local s = UIS:IsKeyDown(Enum.KeyCode.S)
    local a = UIS:IsKeyDown(Enum.KeyCode.A)
    local d = UIS:IsKeyDown(Enum.KeyCode.D)
    local throttle = (w and 1 or 0) - (s and 1 or 0)
    if throttle == 0 and seat:IsA("VehicleSeat") then throttle = seat.ThrottleFloat or seat.Throttle end

    if S.VehGhost then
        -- fantasma: atraviesa todo y flota; conduce con W/S/A/D, Espacio sube, Ctrl baja
        ghostApply(modelOf(seat))
        local steer = (d and 1 or 0) - (a and 1 or 0)
        local vert = (UIS:IsKeyDown(Enum.KeyCode.Space) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
        local speed = tonumber(S.VehGhostSpeed) or 90
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then speed = speed * 1.8 end
        if steer ~= 0 then
            pcall(function() root.CFrame = root.CFrame * CFrame.Angles(0, -steer * dt * 1.9, 0) end)
        end
        root.AssemblyLinearVelocity = look * (throttle * speed) + Vector3.new(0, vert * speed * 0.7, 0)
        root.AssemblyAngularVelocity = Vector3.zero
        return
    elseif ghostModel then
        ghostRelease()
    end

    -- boost de velocidad maxima (solo empuja si vas mas lento que el objetivo)
    if S.VehBoost and throttle ~= 0 then
        local maxSpeed = tonumber(S.VehMaxSpeed) or 140
        local dir = look * (throttle > 0 and 1 or -1)
        local along = cur:Dot(dir)
        if along < maxSpeed then
            local add = math.min(maxSpeed - along, maxSpeed * 3 * dt)
            root.AssemblyLinearVelocity = cur + dir * add
            cur = root.AssemblyLinearVelocity
        end
    end

    -- nitro (mantener tecla)
    if S.VehNitro and UIS:IsKeyDown(keyOf(S.VehNitroKey, Enum.KeyCode.E)) and not UIS:GetFocusedTextBox() then
        root.AssemblyLinearVelocity = cur + look * ((tonumber(S.VehNitroPower) or 160) * dt)
    end

    -- auto-enderezar si llevas mas de 1 s boca abajo / de lado
    if S.VehAutoRight then
        if seat.CFrame.UpVector.Y < 0.25 then
            upsideSince = upsideSince or os.clock()
            if os.clock() - upsideSince > 1 and os.clock() - flippedAt > 2 then flipCar(true); upsideSince = nil end
        else
            upsideSince = nil
        end
    end
end

local function start()
    if conn then return end
    conn = RunService.Heartbeat:Connect(function(dt) pcall(heartbeat, dt) end)
    inputConn = UIS.InputBegan:Connect(function(input, processed)
        if processed or UIS:GetFocusedTextBox() then return end
        if input.KeyCode == keyOf(S.VehFlipKey, Enum.KeyCode.Y) then flipCar(false) end
    end)
end

local function stop()
    if conn then conn:Disconnect(); conn = nil end
    if inputConn then inputConn:Disconnect(); inputConn = nil end
    ghostRelease()
end

-- ---------------------------------------------------------------- UI
UI.registerModule("Movement", "Vehicle Hub", 300, 300, true, S.VehHubActive == true, function(v)
    S.VehHubActive = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "VELOCIDAD")
    UI.addToggleOption(drawer, "Boost de velocidad maxima", S.VehBoost == true, function(v) S.VehBoost = v; saveConfig() end)
    UI.addSliderOption(drawer, "Velocidad maxima (studs/s)", 40, 600, math.clamp(tonumber(S.VehMaxSpeed) or 140, 40, 600), function(v) S.VehMaxSpeed = v; saveConfig() end)
    UI.addSectionHeader(drawer, "NITRO")
    UI.addToggleOption(drawer, "Nitro (mantener la tecla)", S.VehNitro ~= false, function(v) S.VehNitro = v; saveConfig() end)
    UI.addKeybindOption(drawer, "Tecla de nitro", keyOf(S.VehNitroKey, Enum.KeyCode.E), function(k) S.VehNitroKey = (k or Enum.KeyCode.E).Name; saveConfig() end)
    UI.addSliderOption(drawer, "Potencia del nitro", 40, 500, math.clamp(tonumber(S.VehNitroPower) or 160, 40, 500), function(v) S.VehNitroPower = v; saveConfig() end)
    UI.addSectionHeader(drawer, "RECUPERACION")
    UI.addButtonOption(drawer, "Enderezar vehiculo ahora", function() flipCar(false) end)
    UI.addKeybindOption(drawer, "Tecla para enderezar", keyOf(S.VehFlipKey, Enum.KeyCode.Y), function(k) S.VehFlipKey = (k or Enum.KeyCode.Y).Name; saveConfig() end)
    UI.addToggleOption(drawer, "Enderezar automaticamente si vuelcas", S.VehAutoRight == true, function(v) S.VehAutoRight = v; saveConfig() end)
    UI.addSectionHeader(drawer, "MI VEHICULO")
    UI.addButtonOption(drawer, "Traer mi vehiculo", bringVehicle)
    UI.addToggleOption(drawer, "Sentarme al traerlo", S.VehBringSit ~= false, function(v) S.VehBringSit = v; saveConfig() end)
    UI.addToggleOption(drawer, "Si no encuentro el mio, usar el mas cercano libre", S.VehBringNearest ~= false, function(v) S.VehBringNearest = v; saveConfig() end)
    UI.addSectionHeader(drawer, "MODO FANTASMA (NOCLIP)")
    UI.addToggleOption(drawer, "Atravesar paredes y flotar", S.VehGhost == true, function(v)
        S.VehGhost = v; saveConfig()
        if not v then ghostRelease() end
    end)
    UI.addSliderOption(drawer, "Velocidad fantasma", 20, 400, math.clamp(tonumber(S.VehGhostSpeed) or 90, 20, 400), function(v) S.VehGhostSpeed = v; saveConfig() end)
    UI.addInfoRowOption(drawer, "Fantasma", "W/S/A/D + Espacio/Ctrl")
end)

Utils.registerCleanup("VehicleHub", stop)
if S.VehHubActive == true then task.defer(start) end
