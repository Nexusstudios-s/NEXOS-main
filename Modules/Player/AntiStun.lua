-- NexOs Anti-Stun / Anti-Ragdoll: te quita el aturdimiento y el ragdoll de los golpes.
-- Quita el estado Ragdoll/FallingDown/PlatformStanding, las constraints de ragdoll
-- (BallSocketConstraint), reactiva los Motor6D desactivados, apaga banderas Stun/Ragdoll del
-- personaje y restaura tu WalkSpeed/JumpPower si el juego los pone a 0.
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local RunService = Services.RunService
local LP = Services.LP
local saveConfig = VH.Config.saveConfig

if S.AntiStunActive == nil then S.AntiStunActive = false end
if S.AntiStunRestoreSpeed == nil then S.AntiStunRestoreSpeed = true end
if S.AntiStunFlags == nil then S.AntiStunFlags = true end

local conn
local lastWS, lastJP = nil, nil
local BAD_STATES = {
    [Enum.HumanoidStateType.Ragdoll] = true, [Enum.HumanoidStateType.FallingDown] = true,
}
local FLAG_PATTERNS = { "ragdoll", "stun", "knock", "paralyz", "freeze", "frozen" }

local function isFlag(name)
    name = name:lower()
    for _, p in ipairs(FLAG_PATTERNS) do if name:find(p, 1, true) then return true end end
    return false
end

local function ownPlatformStand()
    return S.Fly or S.FlyBypass or S.AirSwim or State.wallHum or S.GhostMode or State.vehicleFlying
end

local function step()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    end)

    local st = hum:GetState()
    if BAD_STATES[st] then pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
    if hum.PlatformStand and not ownPlatformStand() then pcall(function() hum.PlatformStand = false end) end

    -- constraints / motores de ragdoll
    local hadRagdoll = false
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BallSocketConstraint") and not (d.Parent and d.Parent:IsA("Accessory")) then
            local acc = d:FindFirstAncestorOfClass("Accessory")
            if not acc then d:Destroy(); hadRagdoll = true end
        elseif d:IsA("Motor6D") and d.Enabled == false then
            d.Enabled = true; hadRagdoll = true
        end
    end
    if hadRagdoll then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then pcall(function() hrp.AssemblyAngularVelocity = Vector3.zero end) end
    end

    if S.AntiStunFlags then
        for name, val in pairs(char:GetAttributes()) do
            if val == true and isFlag(name) then pcall(function() char:SetAttribute(name, false) end) end
        end
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BoolValue") and d.Value and isFlag(d.Name) then d.Value = false end
        end
    end

    if S.AntiStunRestoreSpeed then
        if hum.WalkSpeed > 0 then lastWS = hum.WalkSpeed
        elseif lastWS and lastWS > 0 and not ownPlatformStand() then hum.WalkSpeed = lastWS end
        if hum.UseJumpPower then
            if hum.JumpPower > 0 then lastJP = hum.JumpPower
            elseif lastJP and lastJP > 0 then hum.JumpPower = lastJP end
        end
    end
end

local function start()
    if conn then conn:Disconnect() end
    lastWS, lastJP = nil, nil
    conn = RunService.Heartbeat:Connect(function() pcall(step) end)
end

local function stop()
    if conn then conn:Disconnect(); conn = nil end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
        end)
    end
end

UI.registerModule("Player", "Anti-Stun / Anti-Ragdoll", 300, 200, true, S.AntiStunActive == true, function(v)
    S.AntiStunActive = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    UI.addToggleOption(drawer, "Quitar banderas Stun/Ragdoll del personaje", S.AntiStunFlags ~= false, function(v) S.AntiStunFlags = v; saveConfig() end)
    UI.addToggleOption(drawer, "Restaurar WalkSpeed/JumpPower si los ponen en 0", S.AntiStunRestoreSpeed ~= false, function(v) S.AntiStunRestoreSpeed = v; saveConfig() end)
    UI.addInfoRowOption(drawer, "Nota", "depende de como stunee cada juego")
end)

Utils.registerCleanup("AntiStun", stop)
if S.AntiStunActive == true then task.defer(start) end
