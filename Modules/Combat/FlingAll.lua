local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local moduleButtons = UI.moduleButtons

local LP = Services.LP
local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

-- ============ Animacion de patada (mismo cargador que Fling Player) ============
local KICK_ANIM_ID = "rbxassetid://136243915274013"
-- Si la animacion no carga (el juego no la permite), se prueban estas en orden.
-- La ultima es oficial de Roblox y carga en cualquier juego (R15).
local KICK_FALLBACK_IDS = {
    "rbxassetid://136688645927036", -- Patada voladora
    "rbxassetid://122990265693059", -- Patada de casa redonda
    "rbxassetid://98481111917153",  -- MEJOR patada de casa redonda
    "rbxassetid://107652660092239", -- Triple patada de casa redonda
    "rbxassetid://616006778",       -- Levitation (oficial de Roblox)
}
local kickResolvedId = nil -- ID que si funciono: la proxima vez se usa directo

if S.FlingAllAnim == nil then S.FlingAllAnim = false end
if S.FlingAllSpinless == nil then S.FlingAllSpinless = false end
if S.FlingReach == nil then S.FlingReach = 9 end
if S.FlingKickPower == nil then S.FlingKickPower = 25000 end
if S.FlingSafeKick == nil then S.FlingSafeKick = true end
if S.FlingShield == nil then S.FlingShield = true end
if S.FlingAutoPower == nil then S.FlingAutoPower = true end

local kickTrack = nil
local kickLoading = false
local kickFailed = false
local kickGeneration = 0
local kickWarned = false

local function stopKick()
    kickGeneration += 1
    kickLoading = false
    if kickTrack then
        pcall(function() kickTrack:Stop(0.12) end)
        pcall(function() kickTrack:Destroy() end)
        kickTrack = nil
    end
    kickFailed = false
    kickWarned = false
end

local function reportKickFailure(reason)
    warn("[NEXOS] No se pudo cargar la animacion de patada: " .. tostring(reason))
    if not kickWarned then
        kickWarned = true
        pcall(notify, "No se pudo cargar la animacion de patada. Revisa permisos, ID y rig R6/R15.", Color3.fromRGB(235, 169, 75))
    end
end

-- Algunos IDs de catalogo son envoltorios que contienen la Animation real.
local function resolveCatalogAnimationId(assetId)
    local found
    local ok = pcall(function()
        for _, object in ipairs(game:GetObjects(assetId)) do
            if object:IsA("Animation") and object.AnimationId ~= "" then
                found = found or object.AnimationId
            end
            for _, descendant in ipairs(object:GetDescendants()) do
                if descendant:IsA("Animation") and descendant.AnimationId ~= "" then
                    found = found or descendant.AnimationId
                end
            end
            pcall(function() object:Destroy() end)
        end
    end)
    if ok then return found end
    return nil
end

local function tryLoadKickTrack(animator, animId, generation, timeout)
    local animation = Instance.new("Animation")
    animation.Name = "NexOsFlingKick"
    animation.AnimationId = animId

    local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
    if not ok or not track then
        pcall(function() animation:Destroy() end)
        return nil, "Animator:LoadAnimation rechazó " .. tostring(animId)
    end

    local preloadOk, preloadError = pcall(function()
        game:GetService("ContentProvider"):PreloadAsync({ animation })
    end)

    local started = os.clock()
    while track.Length <= 0 and os.clock() - started < (timeout or 4) do
        if generation ~= kickGeneration then
            pcall(function() track:Destroy() end)
            pcall(function() animation:Destroy() end)
            return nil, "carga cancelada"
        end
        task.wait(0.05)
    end

    pcall(function() animation:Destroy() end)
    if track.Length <= 0 then
        pcall(function() track:Destroy() end)
        return nil, preloadOk and "AnimationTrack.Length quedó en 0" or tostring(preloadError)
    end
    return track
end

-- Ya no es un loop permanente: se activa (o reinicia) en cada golpe real por cercania.
local function playKick()
    if S.FlingAllAnim ~= true or not S.FlingAllActive then return end
    if kickTrack then
        -- Ya esta cargada: solo reinicia el golpe (una patada por activacion, no un
        -- giro infinito desde que prendes Fling All).
        pcall(function() kickTrack:Play(0.05, 1, 1) end)
        return
    end
    if kickLoading or kickFailed then return end

    local hrp = getHRP()
    local char = hrp and hrp.Parent
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    kickLoading = true
    local generation = kickGeneration
    task.spawn(function()
        local candidates = {}
        if kickResolvedId then
            table.insert(candidates, kickResolvedId)
        else
            table.insert(candidates, KICK_ANIM_ID)
            local innerId = resolveCatalogAnimationId(KICK_ANIM_ID)
            if innerId and innerId ~= KICK_ANIM_ID then
                table.insert(candidates, innerId)
            end
            for _, fallbackId in ipairs(KICK_FALLBACK_IDS) do
                table.insert(candidates, fallbackId)
            end
        end

        local loadedTrack, usedId
        local errors = {}
        for _, animId in ipairs(candidates) do
            if generation ~= kickGeneration then break end
            local track, err = tryLoadKickTrack(animator, animId, generation, animId == KICK_ANIM_ID and 4 or 2)
            if track then
                loadedTrack = track
                usedId = animId
                break
            end
            table.insert(errors, tostring(err))
        end

        if generation ~= kickGeneration or not char.Parent or hum.Health <= 0
            or animator.Parent ~= hum then
            if loadedTrack then pcall(function() loadedTrack:Destroy() end) end
            return
        end

        kickLoading = false
        if not loadedTrack then
            kickFailed = true
            reportKickFailure(table.concat(errors, " | "))
            return
        end

        if usedId ~= KICK_ANIM_ID and kickResolvedId == nil then -- avisa solo la primera vez
            warn("[NEXOS] La animacion de patada no esta permitida en este juego; usando otra.")
            pcall(notify, "Tu animacion de patada no carga en este juego. Usando una de respaldo.", Color3.fromRGB(235, 169, 75))
        end
        kickResolvedId = usedId
        kickTrack = loadedTrack
        kickTrack.Priority = Enum.AnimationPriority.Action4
        kickTrack.Looped = false
        local played, playError = pcall(function() kickTrack:Play(0.08, 1, 1) end)
        if not played then
            kickFailed = true
            reportKickFailure(playError)
            stopKick()
        end
    end)
end

-- ============ Escudo anti-muerte + reporte de muerte ============
local Workspace = game:GetService("Workspace")
local shieldHum, shieldOrig = nil, nil

local function releaseShield()
    local hum, orig = shieldHum, shieldOrig
    shieldHum, shieldOrig = nil, nil
    if hum and orig and hum.Parent then
        pcall(function()
            hum.RequiresNeck = orig.neck
            hum.BreakJointsOnDeath = orig.breakJoints
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, orig.dead)
        end)
    end
end

-- Mientras Fling All esta activo: el cuello no mata, no se rompen las juntas y el cliente no entra en estado "Dead".
local function applyShield(hum)
    if not hum or shieldHum == hum then return end
    releaseShield()
    shieldHum = hum
    local okDead, deadEnabled = pcall(function() return hum:GetStateEnabled(Enum.HumanoidStateType.Dead) end)
    shieldOrig = {
        neck = hum.RequiresNeck,
        breakJoints = hum.BreakJointsOnDeath,
        dead = (not okDead) or deadEnabled,
    }
    pcall(function()
        hum.RequiresNeck = false
        hum.BreakJointsOnDeath = false
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    end)
end

local function lowerKickPower()
    local cur = tonumber(S.FlingKickPower) or 25000
    local new = math.max(5000, math.floor(cur * 0.5 / 1000 + 0.5) * 1000)
    if new < cur then
        S.FlingKickPower = new
        saveConfig()
        pcall(notify, "Bajé la potencia del golpe a " .. (new / 1000) .. " (el slider se actualiza al reabrir). Sube si no te mata.", Color3.fromRGB(235, 169, 75))
    end
end

-- Dice QUE te mato, para dejar de adivinar. Sale en la consola (F9) y como aviso.
local function reportDeath(hum, drops)
    local char = hum.Parent
    local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
    local sinceKick = State.flingKickPulse and (os.clock() - State.flingKickPulse) or nil
    local related = sinceKick ~= nil and sinceKick < 1.5
    local causes = {}

    local last = drops[#drops]
    local oneShot = last and last.to <= 0 and last.from >= math.min(hum.MaxHealth, 100) * 0.5
    if oneShot then
        table.insert(causes, string.format("tu vida bajo de %d a 0 de golpe: lo hizo el SERVIDOR (dano por velocidad/caida, anticheat o zona de muerte)", math.floor(last.from)))
    end
    if hrp and hrp.Position.Y <= Workspace.FallenPartsDestroyHeight + 10 then
        table.insert(causes, string.format("caiste al vacio (Y=%.0f)", hrp.Position.Y))
    end
    if char and (not char:FindFirstChild("Head") or not char:FindFirstChild("Neck", true)) then
        table.insert(causes, "se rompio el cuello/cabeza")
    end
    if related then
        table.insert(causes, string.format("paso %.2fs despues de la patada (objetivo: %s, potencia %s)",
            sinceKick, tostring(State.flingKickTargetName or "?"), tostring(S.FlingKickPower)))
    end
    if #causes == 0 then table.insert(causes, "causa no identificada") end

    local text = table.concat(causes, " | ")
    warn("[NEXOS FlingAll] Moriste: " .. text)
    pcall(notify, "Moriste: " .. text, Color3.fromRGB(218, 38, 38))
    if related and S.FlingAutoPower ~= false then lowerKickPower() end
end

local watchedHum = nil
local function watchDeath(hum)
    if not hum or watchedHum == hum then return end
    watchedHum = hum
    local last = hum.Health
    local drops = {}
    local reported = false
    hum.HealthChanged:Connect(function(h)
        if h < last then
            table.insert(drops, { t = os.clock(), from = last, to = h })
            if #drops > 6 then table.remove(drops, 1) end
        end
        last = h
        if h <= 0 and not reported then
            reported = true
            local recent = State.flingKickPulse and (os.clock() - State.flingKickPulse) < 3
            if S.FlingAllActive or recent then reportDeath(hum, drops) end
        end
    end)
end

-- ============ Modulo ============
registerModule("Combat", "Fling All", 20, 50, true, S.FlingAllActive, function(v)
    S.FlingAllActive = v
    if v then
        S.FlingActive = false
        S.WalkFling = false
        S.FlingTarget = nil
        local modPlayer = moduleButtons and moduleButtons["Fling Player"]
        if modPlayer and modPlayer.SetActive then modPlayer.SetActive(false) end
        local modWalk = moduleButtons and moduleButtons["Walk Fling"]
        if modWalk and modWalk.SetActive then modWalk.SetActive(false) end
        if S.FlingAllAnim == true then task.spawn(playKick) end
        if S.FlingShield ~= false then
            local c = LP.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then applyShield(h); watchDeath(h) end
        end
        State.flingHideOff = nil
        if S.FlingAllFly == true and not S.Fly and not S.FlyBypass then
            local fm = moduleButtons and moduleButtons["Fly Mode"]
            if fm and fm.SetActive then fm.SetActive(true); State.flingAllStartedFly = true end
        end
    else
        if State.flingAllStartedFly then
            State.flingAllStartedFly = nil
            local fm = moduleButtons and moduleButtons["Fly Mode"]
            if fm and fm.SetActive then pcall(fm.SetActive, false) end
        end
        stopKick()
        releaseShield()
        flingAllTarget = nil
        task.spawn(function() local hrp = getHRP(); if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero; if S.LastSafePosition then hrp.CFrame = S.LastSafePosition end; task.wait(0.05); if hrp:IsDescendantOf(game) then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end end end)
    end
    saveConfig()
end, function(drawer)
    do
        local note = UI.addCustomFrameOption and UI.addCustomFrameOption(drawer, 34)
        if note then
            local t = Instance.new("TextLabel")
            t.Size = UDim2.new(1, -12, 1, 0); t.Position = UDim2.fromOffset(6, 0)
            t.BackgroundTransparency = 1; t.Font = Enum.Font.GothamBold; t.TextSize = 11
            t.TextColor3 = Color3.fromRGB(255, 208, 64); t.TextWrapped = true
            t.TextXAlignment = Enum.TextXAlignment.Left
            t.Text = "⚠ En Fly el Fling All funciona mejor (activa la opcion de abajo)"
            t.Parent = note
        end
    end
    addToggleOption(drawer, "Patada: ocultar el giro (apagalo si te teletransporta)", S.FlingAllHideSpin ~= false, function(v)
        S.FlingAllHideSpin = v
        State.flingHideOff = nil
        saveConfig()
    end)
    addToggleOption(drawer, "Activar Fly al usar Fling All (mejor para el giro)", S.FlingAllFly == true, function(v)
        S.FlingAllFly = v
        saveConfig()
    end)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        saveConfig()
    end)
    addToggleOption(drawer, "Impacto sin giro (patada)", S.FlingAllSpinless == true, function(v)
        S.FlingAllSpinless = v
        saveConfig()
    end)
    addToggleOption(drawer, "Anti-muerte (golpe seguro)", S.FlingSafeKick ~= false, function(v)
        S.FlingSafeKick = v
        saveConfig()
    end)
    addToggleOption(drawer, "Escudo anti-muerte", S.FlingShield ~= false, function(v)
        S.FlingShield = v
        if not v then releaseShield() end
        saveConfig()
    end)
    addToggleOption(drawer, "Bajar potencia si muero", S.FlingAutoPower ~= false, function(v)
        S.FlingAutoPower = v
        saveConfig()
    end)
    addSliderOption(drawer, "Alcance (studs)", 4, 20, S.FlingReach or 9, function(v)
        S.FlingReach = v
        saveConfig()
    end)
    addSliderOption(drawer, "Potencia del golpe", 5, 50, math.round((S.FlingKickPower or 25000) / 1000), function(v)
        S.FlingKickPower = v * 1000
        saveConfig()
    end)
    addToggleOption(drawer, "Animación de patada (usa modo patada)", S.FlingAllAnim == true, function(v)
        S.FlingAllAnim = v
        if not v then stopKick() end
        saveConfig()
    end)
end, false)

-- Si otro modulo apaga Fling All (o reapareces), la animacion se detiene / se reinicia.
task.spawn(function()
    while true do
        task.wait(0.5)
        local c = LP.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then watchDeath(h) end
        if not S.FlingAllActive then
            if kickTrack or kickLoading then stopKick() end
            if shieldHum then releaseShield() end
        else
            if h and S.FlingShield ~= false then applyShield(h) end
        end
    end
end)

LP.CharacterAdded:Connect(function()
    stopKick()
end)

-- Runtime llama esto en cada golpe real (cerca de alguien), no solo al activar.
VH.triggerFlingKick = playKick
