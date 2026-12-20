--[[
    VoidHub | Combat / Fling All  (Spin Fling)
    - Tu personaje gira muchísimo (no flingea el mapa entero)
    - Al acercarte a otro jugador lo manda volando
    - Ajusta las constantes de abajo a tu gusto
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local moduleButtons = UI.moduleButtons
local getHRP = Utils.getHRP
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig

-- ================= CONFIG =================
local SPIN_SPEED     = 130    -- que tanto giras (sube/baja esto)
local DETECT_RADIUS  = 9      -- studs de detección para flingear
local FLING_POWER    = 340    -- fuerza horizontal que recibe la víctima
local FLING_UP       = 75     -- empuje hacia arriba
local FLING_COOLDOWN = 0.15   -- seg entre re-flings al mismo jugador
local APPLY_FRAMES   = 3      -- repeticiones para que el fling pegue de verdad
-- =========================================

local loopConn
local lastHit = {}
local restoreCollide = {}

local function clearVel(hrp)
    if not hrp then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

local function flingTarget(myHRP, thrp)
    local dir = thrp.Position - myHRP.Position
    dir = Vector3.new(dir.X, 0, dir.Z)
    dir = (dir.Magnitude > 0.1) and dir.Unit or myHRP.CFrame.LookVector
    local spin = myHRP.AssemblyAngularVelocity

    task.spawn(function()
        for _ = 1, APPLY_FRAMES do
            if not thrp or not thrp.Parent then break end
            thrp.AssemblyLinearVelocity = dir * FLING_POWER + Vector3.new(0, FLING_UP, 0)
            thrp.AssemblyAngularVelocity = Vector3.new(
                math.random(-600, 600) + spin.X * 2,
                math.random(-600, 600),
                math.random(-600, 600) + spin.Z * 2
            )
            task.wait(1 / 30)
        end
    end)
end

local function noclipStep(char)
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            if restoreCollide[p] == nil then restoreCollide[p] = p.CanCollide end
            p.CanCollide = false
        end
    end
end

local function restoreCollisions()
    for part, state in pairs(restoreCollide) do
        if part and part.Parent then part.CanCollide = state end
    end
    restoreCollide = {}
end

local function startFling()
    if loopConn then loopConn:Disconnect() end
    lastHit = {}

    loopConn = RunService.Heartbeat:Connect(function()
        if not S.FlingAllActive then return end

        local char = LocalPlayer.Character
        local hrp = getHRP()
        if not char or not hrp or not hrp.Parent then return end

        if S.FlingNoclip ~= false then noclipStep(char) end

        -- girar como trompo
        hrp.AssemblyAngularVelocity = Vector3.new(SPIN_SPEED, SPIN_SPEED * 0.5, SPIN_SPEED)

        local myPos = hrp.Position
        local now = os.clock()

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local tChar = plr.Character
                local thrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
                local hum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                if thrp and not thrp.Anchored and hum and hum.Health > 0 then
                    if (thrp.Position - myPos).Magnitude <= DETECT_RADIUS then
                        local last = lastHit[plr] or 0
                        if now - last >= FLING_COOLDOWN then
                            lastHit[plr] = now
                            flingTarget(hrp, thrp)
                        end
                    end
                end
            end
        end
    end)
end

local function stopFling()
    if loopConn then loopConn:Disconnect(); loopConn = nil end
    lastHit = {}
    restoreCollisions()

    local hrp = getHRP()
    clearVel(hrp)
    if hrp and S.LastSafePosition then hrp.CFrame = S.LastSafePosition end
    task.wait(0.05)
    if hrp and hrp:IsDescendantOf(game) then clearVel(hrp) end
end

registerModule("Combat", "Fling All", 20, 50, true, S.FlingAllActive, function(v)
    S.FlingAllActive = v
    if v then
        S.FlingActive = false
        S.WalkFling = false
        S.FlingAllTarget = nil

        local modPlayer = moduleButtons and moduleButtons["Fling Player"]
        if modPlayer and modPlayer.SetActive then modPlayer.SetActive(false) end
        local modWalk = moduleButtons and moduleButtons["Walk Fling"]
        if modWalk and modWalk.SetActive then modWalk.SetActive(false) end

        startFling()
    else
        stopFling()
    end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        if not v then restoreCollisions() end
        saveConfig()
    end)
end, false)