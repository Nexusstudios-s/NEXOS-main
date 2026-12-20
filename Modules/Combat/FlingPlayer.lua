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

local function playKick()
    if S.FlingAnim == false or kickTrack or kickLoading or kickFailed then return end
    local hrp = getHRP()
    local char = hrp and hrp.Parent
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    if hum.RigType ~= Enum.HumanoidRigType.R15 then
        kickFailed = true
        reportKickFailure("el personaje no es R15")
        return
    end

    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    kickLoading = true
    local generation = kickGeneration
    task.spawn(function()
        local animation = Instance.new("Animation")
        animation.Name = "NexOsFlingKick"
        animation.AnimationId = KICK_ANIM_ID
        local ok, trackOrError = pcall(function()
            local track = animator:LoadAnimation(animation)
            game:GetService("ContentProvider"):PreloadAsync({ animation })
            local started = os.clock()
            while track.Length <= 0 and os.clock() - started < 5 do
                if generation ~= kickGeneration then break end
                task.wait(0.05)
            end
            if track.Length <= 0 then
                error("AnimationTrack.Length sigue en 0; asset no disponible o no compatible")
            end
            return track
        end)

        if generation ~= kickGeneration or not char.Parent or hum.Health <= 0
            or animator.Parent ~= hum then
            if ok and trackOrError then pcall(function() trackOrError:Destroy() end) end
            pcall(function() animation:Destroy() end)
            return
        end

        kickLoading = false
        if not ok or not trackOrError then
            kickFailed = true
            pcall(function() animation:Destroy() end)
            reportKickFailure(trackOrError)
            return
        end

        kickAnimation = animation
        kickTrack = trackOrError
        kickTrack.Priority = Enum.AnimationPriority.Action4
        kickTrack.Looped = true
        local played, playError = pcall(function() kickTrack:Play(0.12, 1, 1) end)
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

RunService.Heartbeat:Connect(function()
    if not S.FlingActive then return end
    local myHrp = getHRP()
    if not myHrp then return end

    if S.FlingNoclip ~= false then myHrp.CanCollide = false end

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