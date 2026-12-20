local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local moduleButtons = UI.moduleButtons

local getHRP = Utils.getHRP
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

S.FlingAllRadius = S.FlingAllRadius or 0
S.FlingAllPower = S.FlingAllPower or 150000
S.FlingAllInterval = S.FlingAllInterval or 0.1
S.FlingAllTeam = S.FlingAllTeam == true

local lastHit = {}
local loopConn = nil

local function hrpOf(plr)
    local char = plr and plr.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function isValid(plr, myPos)
    if plr == LocalPlayer then return false end
    local char = plr.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if S.FlingAllTeam and plr.Team and plr.Team == LocalPlayer.Team then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp or hrp.Anchored then return false end
    local radius = S.FlingAllRadius or 0
    if radius > 0 and (hrp.Position - myPos).Magnitude > radius then return false end
    return true
end

local function applyFling(hrp)
    local power = S.FlingAllPower or 150000
    local angle = math.rad(math.random(0, 359))
    local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.CFrame = hrp.CFrame * CFrame.Angles(
        math.rad(math.random(-180, 180)),
        math.rad(math.random(-180, 180)),
        math.rad(math.random(-180, 180))
    )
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

local function startLoop()
    if loopConn then return end
    loopConn = RunService.Heartbeat:Connect(function()
        if not S.FlingAllActive then return end
        local hrp = getHRP()
        if not hrp then return end

        if S.FlingNoclip ~= false then hrp.CanCollide = false end

        local myPos = hrp.Position
        local interval = S.FlingAllInterval or 0.1
        local now = os.clock()

        for _, plr in ipairs(Players:GetPlayers()) do
            if isValid(plr, myPos) then
                local last = lastHit[plr] or 0
                if now - last >= interval then
                    lastHit[plr] = now
                    local thrp = hrpOf(plr)
                    if thrp then pcall(applyFling, thrp) end
                end
            end
        end
    end)
end

local function stopLoop()
    if loopConn then
        loopConn:Disconnect()
        loopConn = nil
    end
    table.clear(lastHit)
end

registerModule("Combat", "Fling All", 20, 50, true, S.FlingAllActive, function(v)
    S.FlingAllActive = v
    if v then
        S.FlingActive = false
        S.WalkFling = false
        S.FlingTarget = nil
        for _, name in ipairs({ "Fling Player", "Walk Fling", "Fling Kick" }) do
            local btn = moduleButtons and moduleButtons[name]
            if btn and btn.SetActive then btn.SetActive(false) end
        end
        startLoop()
    else
        stopLoop()
        task.spawn(resetLocal)
    end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        if not S.FlingAllActive then return end
        local hrp = getHRP()
        if hrp then hrp.CanCollide = not v end
        saveConfig()
    end)
    addToggleOption(drawer, "Ignorar aliados", S.FlingAllTeam == true, function(v)
        S.FlingAllTeam = v
        saveConfig()
    end)
    if addSliderOption then
        pcall(addSliderOption, drawer, "Radio (0 = todos)", 0, 300, S.FlingAllRadius or 0, function(v)
            S.FlingAllRadius = v
            saveConfig()
        end)
        pcall(addSliderOption, drawer, "Fuerza", 10000, 600000, S.FlingAllPower or 150000, function(v)
            S.FlingAllPower = v
            saveConfig()
        end)
        pcall(addSliderOption, drawer, "Intervalo", 0.03, 0.5, S.FlingAllInterval or 0.1, function(v)
            S.FlingAllInterval = v
            saveConfig()
        end)
    end
end, false)

LocalPlayer.CharacterAdded:Connect(function(char)
    char:WaitForChild("HumanoidRootPart", 5)
    if S.FlingAllActive and S.FlingNoclip ~= false then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CanCollide = false end
    end
end)