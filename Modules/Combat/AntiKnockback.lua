local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService
local getHRP = Utils.getHRP
local getHum = Utils.getHum
local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local akbConn = nil

local function hasActiveMover(root)
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("BodyMover") or child:IsA("LinearVelocity") or child:IsA("VectorForce") or child:IsA("AlignPosition") then
            return true
        end
    end
    return false
end

local function stopAntiKnockback()
    if akbConn then
        pcall(function() akbConn:Disconnect() end)
        akbConn = nil
    end
end

local function startAntiKnockback()
    stopAntiKnockback()
    akbConn = RunService.Heartbeat:Connect(function()
        if not S.AntiKnockbackActive or not State.uiRunning then
            stopAntiKnockback()
            return
        end
        local hum = getHum()
        local root = getHRP()
        if not hum or not root then return end
        if hum.PlatformStand or hum.Sit then return end
        if S.FlingActive or S.FlingAllActive or S.WalkFling then return end
        if hasActiveMover(root) then return end

        local v = root.AssemblyLinearVelocity
        local flat = Vector3.new(v.X, 0, v.Z)
        local capMult = S.AntiKnockbackCapMult or 1.6
        local cap = math.max(hum.WalkSpeed * capMult, 30)
        local maxY = S.AntiKnockbackMaxY or 90

        if flat.Magnitude > cap or v.Y > maxY then
            local walk = hum.MoveDirection * hum.WalkSpeed
            root.AssemblyLinearVelocity = Vector3.new(walk.X, math.min(v.Y, 50), walk.Z)
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end)
end

Utils.registerCleanup("AntiKnockback", stopAntiKnockback)

registerModule("Combat", "Anti-Knockback", 20, 50, true, S.AntiKnockbackActive, function(v)
    S.AntiKnockbackActive = v
    if v then
        startAntiKnockback()
        notify("Anti-Knockback enabled!", Color3.fromRGB(50, 195, 75))
    else
        stopAntiKnockback()
    end
    saveConfig()
end, function(drawer)
    addSliderOption(drawer, "Speed Threshold (x10)", 12, 30, math.round((S.AntiKnockbackCapMult or 1.6) * 10), function(v)
        S.AntiKnockbackCapMult = v / 10
        saveConfig()
    end)
    addSliderOption(drawer, "Vertical Cap (studs/s)", 40, 200, S.AntiKnockbackMaxY or 90, function(v)
        S.AntiKnockbackMaxY = v
        saveConfig()
    end)
end, false)
