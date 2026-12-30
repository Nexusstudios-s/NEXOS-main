-- NexOs Player Teleport: lista de jugadores con botones para ir a su posicion, seguirlo
-- o sentarte en su vehiculo (o en un asiento libre del mismo vehiculo).
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local Players = game:GetService("Players")
local RunService = Services.RunService
local LP = Services.LP
local notify = Utils.notify
local saveConfig = VH.Config.saveConfig

if S.TPFollowDistance == nil then S.TPFollowDistance = 4 end
if S.TPFollowSide == nil then S.TPFollowSide = "Detras" end

local selected = nil
local dropdown = nil
local followConn = nil
local following = nil
local SIDES = { "Detras", "Delante", "Arriba", "Izquierda", "Derecha" }

local function listNames()
    local out = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then out[#out + 1] = p.Name end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end

local function refresh()
    if not dropdown then return end
    local list = listNames()
    if #list == 0 then
        dropdown.SetOptions({ "(nadie)" }); dropdown.Set("(nadie)"); selected = nil
        return
    end
    dropdown.SetOptions(list)
    if not selected or not Players:FindFirstChild(selected) then selected = list[1] end
    dropdown.Set(selected)
end

local function targetPlayer()
    if not selected then notify("Elige un jugador primero", Color3.fromRGB(235, 169, 75)); return nil end
    local p = Players:FindFirstChild(selected)
    if not p then notify("Ese jugador ya no esta", Color3.fromRGB(235, 169, 75)); refresh(); return nil end
    return p
end

local function rootOf(plr)
    local c = plr and plr.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart), c and c:FindFirstChildOfClass("Humanoid")
end

local function gotoPlayer()
    local p = targetPlayer(); if not p then return end
    local tr = rootOf(p)
    local hrp = Utils.getHRP()
    if not tr or not hrp then notify("No se pudo teletransportar", Color3.fromRGB(218, 38, 38)); return end
    hrp.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
    hrp.AssemblyLinearVelocity = Vector3.zero
    notify("Teletransportado a " .. p.Name, Color3.fromRGB(50, 195, 75))
end

local function offsetFor()
    local d = tonumber(S.TPFollowDistance) or 4
    local side = S.TPFollowSide
    if side == "Delante" then return CFrame.new(0, 0, -d) end
    if side == "Arriba" then return CFrame.new(0, d, 0) end
    if side == "Izquierda" then return CFrame.new(-d, 0, 0) end
    if side == "Derecha" then return CFrame.new(d, 0, 0) end
    return CFrame.new(0, 0, d)
end

local function stopFollow(silent)
    if followConn then followConn:Disconnect(); followConn = nil end
    if following and not silent then notify("Dejaste de seguir a " .. following.Name, Color3.fromRGB(235, 169, 75)) end
    following = nil
end

local function startFollow()
    local p = targetPlayer(); if not p then return end
    stopFollow(true)
    following = p
    notify("Siguiendo a " .. p.Name, Color3.fromRGB(50, 195, 75))
    followConn = RunService.Heartbeat:Connect(function()
        if not following or not following.Parent then stopFollow(); return end
        local tr = rootOf(following)
        local hrp = Utils.getHRP()
        if tr and hrp then
            hrp.CFrame = tr.CFrame * offsetFor()
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end)
end

local function sitInVehicle()
    local p = targetPlayer(); if not p then return end
    local _, thum = rootOf(p)
    local myHum, hrp = Utils.getHum(), Utils.getHRP()
    if not myHum or not hrp then return end
    local seat = thum and thum.SeatPart
    if not seat then notify(p.Name .. " no esta en un vehiculo", Color3.fromRGB(235, 169, 75)); return end
    -- modelo del vehiculo y primer asiento libre (el del conductor si esta libre, sino otro)
    local model = seat
    while model.Parent and model.Parent ~= workspace do model = model.Parent end
    local free
    for _, d in ipairs(model:GetDescendants()) do
        if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant == nil and not d.Disabled then
            if not free or d:IsA("VehicleSeat") then free = d end
        end
    end
    if not free then notify("No hay asientos libres en ese vehiculo", Color3.fromRGB(235, 169, 75)); return end
    task.spawn(function()
        local t0 = os.clock()
        while os.clock() - t0 < 1.5 and myHum.SeatPart ~= free do
            hrp.CFrame = free.CFrame * CFrame.new(0, 1.2, 0)
            hrp.AssemblyLinearVelocity = Vector3.zero
            pcall(function() myHum.Sit = true end)
            task.wait(0.08)
        end
        if myHum.SeatPart == free then notify("Sentado en el vehiculo de " .. p.Name, Color3.fromRGB(50, 195, 75))
        else notify("No pude sentarme (asiento bloqueado)", Color3.fromRGB(218, 38, 38)) end
    end)
end

UI.registerModule("Player", "Player Teleport", 300, 250, false, false, nil, function(drawer)
    dropdown = UI.addDropdownOption(drawer, "Jugador", #listNames() > 0 and listNames() or { "(nadie)" }, 1, function(_, v)
        selected = (v ~= "(nadie)") and v or nil
    end)
    UI.addButtonOption(drawer, "Actualizar lista", refresh)
    UI.addButtonOption(drawer, "Ir a su posicion", gotoPlayer)
    UI.addButtonOption(drawer, "Sentarme en su vehiculo", sitInVehicle)
    UI.addSectionHeader(drawer, "Seguir")
    UI.addDropdownOption(drawer, "Lado", SIDES, table.find(SIDES, S.TPFollowSide) or 1, function(_, v) S.TPFollowSide = v; saveConfig() end)
    UI.addSliderOption(drawer, "Distancia al seguir (studs)", 2, 20, math.clamp(tonumber(S.TPFollowDistance) or 4, 2, 20), function(v)
        S.TPFollowDistance = v; saveConfig()
    end)
    UI.addToggleOption(drawer, "Seguir jugador", false, function(v)
        if v then startFollow() else stopFollow() end
    end)
    refresh()
end)

Players.PlayerAdded:Connect(function() task.defer(refresh) end)
Players.PlayerRemoving:Connect(function(p)
    if following == p then stopFollow() end
    task.defer(refresh)
end)
Utils.registerCleanup("PlayerTeleport", function() stopFollow(true) end)
