-- Part Powers: efectos locales sobre piezas fisicas manipulables.
-- Para control replicado/autoridad real del servidor, instala PoderPiezas.server.lua
-- en ServerScriptService de TU propio juego y conecta una interfaz autorizada.
local VH = _G.VoidHub
local Services, State, Utils, UI = VH.Services, VH.State, VH.Utils, VH.UI
local S = State.S
local Workspace, Players, RunService = Services.Workspace, Services.Players, Services.RunService
local getHRP, notify = Utils.getHRP, Utils.notify
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("PartPowersActive", false)
default("PartPowersRadius", 35)
default("PartPowersHeight", 8)
default("PartPowersSpeed", 55)

local connection, angle = nil, 0
local snapshots = {}
local mode = "tornado"
local scanClock, cached = 0, {}

local function inCharacter(part)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and part:IsDescendantOf(plr.Character) then return true end
    end
    return false
end

local function owned(part)
    if type(isnetworkowner) ~= "function" then return false end
    local ok, result = pcall(isnetworkowner, part)
    return ok and result == true
end

local function getParts()
    local folder = Workspace:FindFirstChild("PiezasPoder")
    local source = folder or Workspace
    local root = getHRP()
    if not root then return {} end
    local out, seen = {}, {}
    for _, obj in ipairs(source:GetDescendants()) do
        if obj:IsA("BasePart") and obj.AssemblyRootPart == obj and not obj.Anchored
            and not inCharacter(obj) and owned(obj)
            and (obj.Position - root.Position).Magnitude <= (S.PartPowersRadius or 35) then
            if not seen[obj] then seen[obj] = true; out[#out + 1] = obj end
        end
    end
    return out
end

local function remember(part)
    if snapshots[part] then return end
    snapshots[part] = { Anchored = part.Anchored, CanCollide = part.CanCollide,
        Linear = part.AssemblyLinearVelocity, Angular = part.AssemblyAngularVelocity }
end

local function restorePart(part, velocity)
    local old = snapshots[part]
    if not old or not part or not part.Parent then return end
    pcall(function()
        part.Anchored = old.Anchored
        part.CanCollide = old.CanCollide
        if velocity then
            part.AssemblyLinearVelocity = old.Linear
            part.AssemblyAngularVelocity = old.Angular
        end
    end)
    snapshots[part] = nil
end

local function stopLoop()
    if connection then connection:Disconnect(); connection = nil end
end

local function restoreAll()
    stopLoop()
    for part in pairs(snapshots) do restorePart(part, true) end
    cached = {}
end

local function runMode(nextMode)
    stopLoop()
    mode = nextMode
    cached = getParts()
    if #cached == 0 then
        notify("Part Powers: no hay piezas manipulables cerca. En tu juego, usa Workspace/PiezasPoder.", Color3.fromRGB(235, 175, 60))
        return
    end
    for _, part in ipairs(cached) do remember(part) end
    scanClock = 0
    connection = RunService.Heartbeat:Connect(function(dt)
        if not S.PartPowersActive or not State.uiRunning then restoreAll(); return end
        local root = getHRP(); if not root then return end
        scanClock += dt
        if scanClock >= 1.5 then scanClock = 0; cached = getParts() end
        local center = root.Position + Vector3.new(0, S.PartPowersHeight or 8, 0)
        angle += dt * (S.PartPowersSpeed or 55) / 10
        for i, part in ipairs(cached) do
            if part and part.Parent and not part.Anchored then
                remember(part)
                if mode == "tornado" then
                    local a = angle + (i / math.max(#cached, 1)) * math.pi * 2
                    local target = center + Vector3.new(math.cos(a) * (S.PartPowersRadius or 35) * 0.45, math.sin(a * 2) * 2, math.sin(a) * (S.PartPowersRadius or 35) * 0.45)
                    local delta = target - part.Position
                    part.AssemblyLinearVelocity = delta * 2.2 + Vector3.new(0, 8, 0)
                elseif mode == "scatter" then
                    local delta = part.Position - center
                    if delta.Magnitude < 0.1 then delta = Vector3.new(math.random() - .5, 1, math.random() - .5) end
                    part.AssemblyLinearVelocity = delta.Unit * (S.PartPowersSpeed or 55) + Vector3.new(0, 12, 0)
                end
            end
        end
    end)
    notify("Part Powers: " .. (mode == "tornado" and "tornado activo" or "dispersión activa") .. " · " .. #cached .. " piezas", Color3.fromRGB(70, 190, 120))
end

local function freeze()
    stopLoop(); cached = getParts()
    for _, part in ipairs(cached) do remember(part); part.AssemblyLinearVelocity = Vector3.zero; part.AssemblyAngularVelocity = Vector3.zero; part.Anchored = true end
    notify("Formación congelada: " .. #cached .. " piezas", Color3.fromRGB(90, 160, 235))
end

local function release()
    stopLoop()
    local count = 0
    for part in pairs(snapshots) do
        if part and part.Parent then
            local old = snapshots[part]
            pcall(function() part.Anchored = old.Anchored; part.CanCollide = old.CanCollide end)
            snapshots[part] = nil; count += 1
        end
    end
    cached = {}
    notify("Piezas liberadas/restauradas: " .. count, Color3.fromRGB(70, 190, 120))
end

local function disable()
    S.PartPowersActive = false
    restoreAll()
end

UI.registerModule("World", "Part Powers", 585, 50, true, S.PartPowersActive, function(v)
    S.PartPowersActive = v
    if v then runMode("tornado") else disable() end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Control de objetos")
    UI.addButtonOption(drawer, "Tornado de objetos", function() S.PartPowersActive = true; runMode("tornado"); saveConfig() end)
    UI.addButtonOption(drawer, "Congelar formación", freeze)
    UI.addButtonOption(drawer, "Dispersar objetos", function() S.PartPowersActive = true; runMode("scatter"); saveConfig() end)
    UI.addButtonOption(drawer, "Soltar / restaurar objetos", release)
    UI.addSectionHeader(drawer, "Ajustes")
    UI.addSliderOption(drawer, "Radio de detección", 8, 100, S.PartPowersRadius, function(v) S.PartPowersRadius = v; saveConfig() end)
    UI.addSliderOption(drawer, "Altura", 0, 40, S.PartPowersHeight, function(v) S.PartPowersHeight = v; saveConfig() end)
    UI.addSliderOption(drawer, "Velocidad", 5, 120, S.PartPowersSpeed, function(v) S.PartPowersSpeed = v; saveConfig() end)
end, false)

Utils.registerCleanup("PartPowers", function() disable() end)
