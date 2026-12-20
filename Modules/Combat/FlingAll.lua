local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local moduleButtons = UI.moduleButtons

local getHRP = Utils.getHRP
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption

local saveConfig = VH.Config.saveConfig

local SPIN_SPEED  = 280   -- rad/s, gira durísimo
local PUSH_RADIUS = 34    -- alcance del empuje
local PUSH_FORCE  = 420   -- fuerza con la que los manda al carajo
local PUSH_UP     = 150   -- los levanta un poco

local spinConn = nil
local running  = false

local function getChar()
    local char = LP.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function stopFlingAll()
    running = false
    if spinConn then spinConn:Disconnect(); spinConn = nil end
    local hrp, hum = getChar()
    if hrp then
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.AssemblyLinearVelocity  = Vector3.zero
        pcall(function() hrp.CanCollide = true end)
    end
    if hum then
        pcall(function()
            hum.PlatformStand = false
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
    end
end

local function startFlingAll()
    if running then return end
    running = true

    local hrp0, hum0 = getChar()
    if hrp0 then
        hrp0.AssemblyAngularVelocity = Vector3.zero
        hrp0.AssemblyLinearVelocity  = Vector3.zero
        pcall(function() hrp0.CanCollide = true end)
    end
    if hum0 then
        pcall(function()
            hum0.PlatformStand = true
            hum0:ChangeState(Enum.HumanoidStateType.Physics)
        end)
    end

    spinConn = RunService.RenderStepped:Connect(function()
        if not S.FlingAllActive then return end
        local hrp, hum = getChar()
        if not hrp then return end

        -- gira sobre su propio eje como un trompo
        hrp.AssemblyAngularVelocity = Vector3.new(0, SPIN_SPEED, 0)

        -- frena el deslizamiento horizontal para que gire en el sitio
        local v = hrp.AssemblyLinearVelocity
        hrp.AssemblyLinearVelocity = Vector3.new(v.X * 0.5, v.Y, v.Z * 0.5)

        pcall(function() hrp.CanCollide = true end)

        if hum then
            hum.PlatformStand = true
            if hum:GetState() ~= Enum.HumanoidStateType.Physics then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
            end
        end

        -- empuja a todo el que esté cerca
        local myPos = hrp.Position
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local otherChar = plr.Character
                local otherHrp = otherChar and otherChar:FindFirstChild("HumanoidRootPart")
                if otherHrp then
                    local delta = otherHrp.Position - myPos
                    if delta.Magnitude <= PUSH_RADIUS then
                        local dir = delta.Magnitude > 0.1 and delta.Unit or Vector3.new(1, 0, 0)
                        otherHrp.AssemblyLinearVelocity = dir * PUSH_FORCE + Vector3.new(0, PUSH_UP, 0)
                        otherHrp.AssemblyAngularVelocity = Vector3.new(
                            math.random(-30, 30),
                            math.random(-30, 30),
                            math.random(-30, 30)
                        ) * 12
                    end
                end
            end
        end
    end)
end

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
        startFlingAll()
    else
        stopFlingAll()
    end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        saveConfig()
    end)
end, false)