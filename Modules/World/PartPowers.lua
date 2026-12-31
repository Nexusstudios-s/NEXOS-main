-- NexOS | Part Powers
-- Client-side physics effects on nearby, unanchored parts the client currently owns.
-- Replication is controlled by Roblox/server network ownership; this module does not bypass it.

local VH = _G.VoidHub
if not VH then return end

local Services, State, Utils, UI = VH.Services, VH.State, VH.Utils, VH.UI
local S = State.S
local Workspace, Players, RunService = Services.Workspace, Services.Players, Services.RunService
local getHRP, notify = Utils.getHRP, Utils.notify
local saveConfig = VH.Config.saveConfig

local function default(key, value)
    if S[key] == nil then S[key] = value end
end

default("PartPowersActive", false)
default("PartPowersRadius", 35)
default("PartPowersHeight", 8)
default("PartPowersSpeed", 55)
default("PartPowersMaxParts", 30)

local heartbeat, mode = nil, "tornado"
local angle, scanClock = 0, 0
local snapshots, cached = {}, {}

local function isCharacterPart(part)
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character and part:IsDescendantOf(character) then return true end
    end
    return false
end

local function isOwned(part)
    if type(isnetworkowner) ~= "function" then return false end
    local ok, result = pcall(isnetworkowner, part)
    return ok and result == true
end

local function isCandidate(part, origin, radius)
    if not part or not part.Parent or not part:IsA("BasePart") then return false end
    if part.Anchored or part.AssemblyRootPart ~= part then return false end
    if isCharacterPart(part) then return false end
    if part:FindFirstAncestorOfClass("Tool") then return false end
    if not isOwned(part) then return false end
    return (part.Position - origin).Magnitude <= radius
end

local function scanParts()
    local root = getHRP()
    if not root then return {} end

    local radius = math.clamp(tonumber(S.PartPowersRadius) or 35, 8, 100)
    local limit = math.clamp(tonumber(S.PartPowersMaxParts) or 30, 1, 60)
    local result = {}
    local seen = {}

    -- Optional opt-in folder lets a game expose a safe set of movable props.
    -- Otherwise scan nearby workspace parts, never requiring a server script.
    local folder = Workspace:FindFirstChild("NexOS_MovableParts")
    local source = folder or Workspace

    for _, item in ipairs(source:GetDescendants()) do
        if #result >= limit then break end
        if item:IsA("BasePart") and not seen[item] and isCandidate(item, root.Position, radius) then
            seen[item] = true
            result[#result + 1] = item
        end
    end
    return result
end

local function remember(part)
    if snapshots[part] then return end
    local ok, data = pcall(function()
        return {
            Anchored = part.Anchored,
            CanCollide = part.CanCollide,
            Linear = part.AssemblyLinearVelocity,
            Angular = part.AssemblyAngularVelocity,
        }
    end)
    if ok then snapshots[part] = data end
end

local function restorePart(part, restoreVelocity)
    local old = snapshots[part]
    if not old then return end
    if part and part.Parent then
        pcall(function()
            part.Anchored = old.Anchored
            part.CanCollide = old.CanCollide
            if restoreVelocity then
                part.AssemblyLinearVelocity = old.Linear
                part.AssemblyAngularVelocity = old.Angular
            end
        end)
    end
    snapshots[part] = nil
end

local function stopHeartbeat()
    if heartbeat then
        pcall(function() heartbeat:Disconnect() end)
        heartbeat = nil
    end
end

local function restoreAll()
    stopHeartbeat()
    for part in pairs(snapshots) do restorePart(part, true) end
    cached = {}
end

local function setMode(nextMode)
    stopHeartbeat()
    mode = nextMode
    cached = scanParts()
    if #cached == 0 then
        S.PartPowersActive = false
        notify("Part Powers: no encontré piezas móviles con autoridad física disponible cerca.", Color3.fromRGB(235, 175, 60))
        return
    end

    for _, part in ipairs(cached) do remember(part) end
    S.PartPowersActive = true
    scanClock = 0

    heartbeat = RunService.Heartbeat:Connect(function(dt)
        if not S.PartPowersActive or State.uiRunning == false then
            restoreAll()
            return
        end

        local root = getHRP()
        if not root then return end

        scanClock = scanClock + dt
        if scanClock >= 1.25 then
            scanClock = 0
            local refreshed = scanParts()
            for _, part in ipairs(refreshed) do
                if not snapshots[part] then remember(part) end
            end
            cached = refreshed
        end

        local radius = math.clamp(tonumber(S.PartPowersRadius) or 35, 8, 100)
        local speed = math.clamp(tonumber(S.PartPowersSpeed) or 55, 5, 120)
        local center = root.Position + Vector3.new(0, tonumber(S.PartPowersHeight) or 8, 0)
        angle = angle + dt * speed / 10

        for index, part in ipairs(cached) do
            if part and part.Parent and not part.Anchored and isOwned(part) then
                local targetVelocity
                if mode == "tornado" then
                    local theta = angle + (index / math.max(#cached, 1)) * math.pi * 2
                    local target = center + Vector3.new(
                        math.cos(theta) * radius * 0.45,
                        math.sin(theta * 2) * 2,
                        math.sin(theta) * radius * 0.45
                    )
                    targetVelocity = (target - part.Position) * 2.2 + Vector3.new(0, 8, 0)
                elseif mode == "scatter" then
                    local offset = part.Position - center
                    if offset.Magnitude < 0.1 then
                        offset = Vector3.new(math.random() - 0.5, 1, math.random() - 0.5)
                    end
                    targetVelocity = offset.Unit * speed + Vector3.new(0, 12, 0)
                end

                if targetVelocity then
                    pcall(function() part.AssemblyLinearVelocity = targetVelocity end)
                end
            end
        end
    end)

    notify("Part Powers: " .. (mode == "tornado" and "tornado" or "dispersión") .. " · " .. #cached .. " piezas detectadas", Color3.fromRGB(70, 190, 120))
end

local function freezeFormation()
    stopHeartbeat()
    cached = scanParts()
    if #cached == 0 then
        notify("Part Powers: no hay piezas manipulables para congelar.", Color3.fromRGB(235, 175, 60))
        return
    end
    for _, part in ipairs(cached) do
        remember(part)
        pcall(function()
            part.AssemblyLinearVelocity = Vector3.zero
            part.AssemblyAngularVelocity = Vector3.zero
            part.Anchored = true
        end)
    end
    S.PartPowersActive = true
    notify("Formación congelada localmente: " .. #cached .. " piezas. Desactiva el módulo o pulsa Soltar para restaurar.", Color3.fromRGB(90, 160, 235))
end

local function releaseObjects()
    stopHeartbeat()
    local count = 0
    for part in pairs(snapshots) do
        if snapshots[part] then count = count + 1 end
        restorePart(part, true)
    end
    cached = {}
    S.PartPowersActive = false
    notify("Objetos liberados/restaurados: " .. count, Color3.fromRGB(70, 190, 120))
end

local function disable()
    S.PartPowersActive = false
    restoreAll()
end

UI.registerModule("World", "Part Powers", 585, 50, true, S.PartPowersActive, function(value)
    S.PartPowersActive = value
    if value then
        setMode("tornado")
    else
        disable()
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Control de objetos")
    UI.addButtonOption(drawer, "Tornado de objetos", function()
        setMode("tornado")
        saveConfig()
    end)
    UI.addButtonOption(drawer, "Congelar formación", function()
        freezeFormation()
        saveConfig()
    end)
    UI.addButtonOption(drawer, "Dispersar objetos", function()
        setMode("scatter")
        saveConfig()
    end)
    UI.addButtonOption(drawer, "Soltar / restaurar objetos", function()
        releaseObjects()
        saveConfig()
    end)

    UI.addSectionHeader(drawer, "Ajustes")
    UI.addSliderOption(drawer, "Radio de detección", 8, 100, S.PartPowersRadius, function(value)
        S.PartPowersRadius = value
        saveConfig()
    end)
    UI.addSliderOption(drawer, "Altura", 0, 40, S.PartPowersHeight, function(value)
        S.PartPowersHeight = value
        saveConfig()
    end)
    UI.addSliderOption(drawer, "Velocidad", 5, 120, S.PartPowersSpeed, function(value)
        S.PartPowersSpeed = value
        saveConfig()
    end)
    UI.addSliderOption(drawer, "Máximo de piezas", 1, 60, S.PartPowersMaxParts, function(value)
        S.PartPowersMaxParts = value
        saveConfig()
    end)
end, false)

Utils.registerCleanup("PartPowers", disable)
