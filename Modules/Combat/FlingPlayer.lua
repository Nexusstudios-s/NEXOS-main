local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local moduleButtons = UI.moduleButtons

local Players = Services.Players
local LP = Services.LP

local RunService = game:GetService("RunService")

local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule

local addTextboxOption = UI.addTextboxOption
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

local KICK_ANIM_ID = "rbxassetid://136243915274013"
-- Respaldo igual que el vuelo: si la animacion de arriba no carga (el juego no la permite),
-- se usa una animacion oficial de Roblox, que carga en cualquier juego (R15).
local KICK_FALLBACK_IDS = {
    "rbxassetid://136688645927036", -- Patada voladora
    "rbxassetid://122990265693059", -- Patada de casa redonda
    "rbxassetid://98481111917153",  -- MEJOR patada de casa redonda
    "rbxassetid://107652660092239", -- Triple patada de casa redonda
    "rbxassetid://616006778",       -- Levitation (oficial de Roblox: carga en cualquier juego)
}
local kickResolvedId = nil -- ID que si funciono: la proxima vez se usa directo, sin esperar

S.FlingAnim = S.FlingAnim ~= false
S.FlingContinuous = S.FlingContinuous ~= false
S.FlingInterval = S.FlingInterval or 0.12
S.FlingPower = S.FlingPower or 150000

local kickTrack = nil
local kickAnimation = nil
local kickLoading = false
local kickFailed = false
local kickGeneration = 0
local kickWarned = false
local lastHit = 0

local function stopKick()
    kickGeneration += 1
    kickLoading = false
    if kickTrack then
        pcall(function() kickTrack:Stop(0.12) end)
        pcall(function() kickTrack:Destroy() end)
        kickTrack = nil
    end
    if kickAnimation then
        pcall(function() kickAnimation:Destroy() end)
        kickAnimation = nil
    end
    kickFailed = false
    kickWarned = false
end

local function reportKickFailure(reason)
    warn("[NEXOS] No se pudo cargar la animacion de patada " .. KICK_ANIM_ID .. ": " .. tostring(reason))
    if not kickWarned then
        kickWarned = true
        pcall(notify, "No se pudo cargar la animacion de patada. Revisa permisos, ID y rig R6/R15.", Color3.fromRGB(235, 169, 75))
    end
end

-- Igual que Core/Utils.lua: algunos IDs de catálogo son envoltorios y contienen
-- un objeto Animation con el ID real. Primero probamos el ID directo y luego
-- buscamos el AnimationId interno, igual que hace el cargador de vuelo.
local function resolveCatalogAnimationId(assetId)
    local found
    local ok = pcall(function()
        local objects = game:GetObjects(assetId)
        for _, object in ipairs(objects) do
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

    local ok, track = pcall(function()
        return animator:LoadAnimation(animation)
    end)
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

local function playKick()
    if S.FlingAnim == false or kickTrack or kickLoading or kickFailed then return end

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
            warn("[NEXOS] La animacion de patada no esta permitida en este juego; usando animacion de Roblox.")
            pcall(notify, "Tu animacion de patada no carga en este juego. Usando una de Roblox.", Color3.fromRGB(235, 169, 75))
        end
        kickResolvedId = usedId
        kickTrack = loadedTrack
        kickTrack.Priority = Enum.AnimationPriority.Action4
        kickTrack.Looped = true
        local played, playError = pcall(function()
            kickTrack:Play(0.08, 1, 1)
        end)
        if not played then
            kickFailed = true
            reportKickFailure(playError)
            stopKick()
        end
    end)
end

local function resolveTarget()
    local target = S.FlingTarget
    if not target or target.Parent == nil then return nil end
    local char = target.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp or hrp.Anchored then return nil end
    return hrp
end

local function applyFling(hrp)
    local myHrp = getHRP()
    if not myHrp then return end
    local power = S.FlingPower or 150000
    local delta = hrp.Position - myHrp.Position
    local dir = delta.Magnitude > 0.25 and delta.Unit or Vector3.new(0, 1, 0)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.new(
        math.random(-1, 1) * power,
        math.random(-1, 1) * power,
        math.random(-1, 1) * power
    )
    hrp.AssemblyLinearVelocity = dir * (power * 0.15) + Vector3.new(0, power, 0)
end

local function resetLocal()
    local hrp = getHRP()
    if not hrp then return end
    pcall(function()
        hrp.CanCollide = true
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        if S.LastSafePosition then hrp.CFrame = S.LastSafePosition end
    end)
    task.wait(0.05)
    if hrp:IsDescendantOf(game) then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end

registerModule("Combat", "Fling Player", 20, 50, true, S.FlingActive, function(v)
    S.FlingActive = v
    if v then
        S.FlingAllActive = false
        S.WalkFling = false
        S.FlingKickActive = false
        for _, name in ipairs({ "Fling All", "Walk Fling", "Fling Kick" }) do
            local btn = moduleButtons and moduleButtons[name]
            if btn and btn.SetActive then btn.SetActive(false) end
        end
        if not S.FlingTarget and type(S.LastFlingTargetName) == "string" and S.LastFlingTargetName ~= "" then
            local q = S.LastFlingTargetName:lower()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                    S.FlingTarget = p
                    break
                end
            end
        end
        lastHit = 0
        task.spawn(playKick)
    else
        stopKick()
        S.FlingTarget = nil
        task.spawn(resetLocal)
    end
    saveConfig()
end, function(drawer)
    addTextboxOption(drawer, "Fling Target Player", "Username", function(txt)
        if txt == "" then
            S.FlingTarget = nil
            S.LastFlingTargetName = ""
            stopKick()
            notify("Fling target cleared", Color3.fromRGB(218, 38, 38))
            return
        end
        local q = txt:lower()
        local found = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                found = p
                break
            end
        end
        if found then
            S.FlingTarget = found
            S.LastFlingTargetName = found.Name
            notify("Fling target set to: " .. found.DisplayName, Color3.fromRGB(50, 195, 75))
            if S.FlingActive then task.spawn(playKick) end
        else
            S.FlingTarget = nil
            notify("Player not found: " .. txt, Color3.fromRGB(218, 38, 38))
        end
    end)
    addToggleOption(drawer, "Continuous Fling", S.FlingContinuous ~= false, function(v)
        S.FlingContinuous = v
        saveConfig()
    end)
    addToggleOption(drawer, "Animación de patada", S.FlingAnim ~= false, function(v)
        S.FlingAnim = v
        if not v then stopKick() elseif S.FlingActive then task.spawn(playKick) end
        saveConfig()
    end)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        saveConfig()
    end)
    if addSliderOption then
        pcall(addSliderOption, drawer, "Fuerza", 10000, 600000, S.FlingPower or 150000, function(v)
            S.FlingPower = v
            saveConfig()
        end)
        pcall(addSliderOption, drawer, "Intervalo", 0.03, 0.5, S.FlingInterval or 0.12, function(v)
            S.FlingInterval = v
            saveConfig()
        end)
    end
end, false)

-- Anti-pegado: apaga la colision de TODAS las partes (tuyas y del objetivo, solo en tu cliente).
-- Roblox reactiva CanCollide de las extremidades en cada paso de fisica, por eso va en Stepped.
local function noCollide(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end
end

RunService.Stepped:Connect(function()
    if not S.FlingActive or S.FlingNoclip == false then return end
    noCollide(LP.Character)
    local target = S.FlingTarget
    if target and target.Parent then noCollide(target.Character) end
end)

RunService.Heartbeat:Connect(function()
    if not S.FlingActive then return end
    local myHrp = getHRP()
    if not myHrp then return end

    if S.FlingNoclip ~= false then
        myHrp.CanCollide = false
        -- si el choque te lanza o te arrastra, se corta la velocidad
        if myHrp.AssemblyLinearVelocity.Magnitude > 120 or myHrp.AssemblyAngularVelocity.Magnitude > 60 then
            myHrp.AssemblyLinearVelocity = Vector3.zero
            myHrp.AssemblyAngularVelocity = Vector3.zero
        end
    end

    local hrp = resolveTarget()
    if not hrp then
        stopKick()
        return
    end

    if S.FlingAnim ~= false and not kickTrack then playKick() end

    local interval = S.FlingContinuous ~= false and (S.FlingInterval or 0.12) or math.huge
    local now = os.clock()
    if now - lastHit >= interval then
        lastHit = now
        pcall(applyFling, hrp)
    end
end)

LP.CharacterAdded:Connect(function(char)
    stopKick()
    char:WaitForChild("HumanoidRootPart", 5)
    if S.FlingActive and S.FlingNoclip ~= false then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CanCollide = false end
    end
    if S.FlingActive and S.FlingAnim ~= false then
        task.wait(0.2)
        playKick()
    end
end)