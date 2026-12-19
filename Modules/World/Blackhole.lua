local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace
local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local bhConn = nil

local function isPartOwned(part)
    if type(isnetworkowner) == "function" then
        local ok, res = pcall(isnetworkowner, part)
        return ok and res == true
    end
    return true
end

local function isInAnyCharacter(part)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and part:IsDescendantOf(p.Character) then
            return true
        end
    end
    return false
end

local function gatherLooseParts()
    local list = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") and not d.Anchored and d.AssemblyRootPart == d and not d:IsGrounded() and not isInAnyCharacter(d) and isPartOwned(d) then
            list[#list + 1] = d
        end
    end
    return list
end

local function stopBlackhole()
    if bhConn then
        pcall(function() bhConn:Disconnect() end)
        bhConn = nil
    end
end

local function startBlackhole()
    stopBlackhole()
    local parts = gatherLooseParts()
    if #parts == 0 then
        notify("Part Orbit: No loose network-owned parts nearby!", Color3.fromRGB(241, 196, 15))
        S.BlackholeActive = false
        local mod = UI.moduleButtons and UI.moduleButtons["Part Orbit"]
        if mod then mod.SetActive(false) end
        return
    end

    local scanClock = 0
    notify(string.format("Part Orbit active! Orbiting %d loose part(s).", #parts), Color3.fromRGB(50, 195, 75))

    bhConn = RunService.Heartbeat:Connect(function(dt)
        if not S.BlackholeActive or not State.uiRunning then
            stopBlackhole()
            return
        end
        local root = getHRP()
        if not root then return end

        scanClock = scanClock + dt
        if scanClock > 2 then
            scanClock = 0
            parts = gatherLooseParts()
        end

        local height = S.BlackholeHeight or 10
        local spinSpeed = S.BlackholeSpinSpeed or 45
        local pullStrength = S.BlackholePullStrength or 4
        local center = root.Position + Vector3.new(0, height, 0)

        for _, part in ipairs(parts) do
            if part and part.Parent and not part.Anchored then
                local off = part.Position - center
                local flat = Vector3.new(off.X, 0, off.Z)
                local spin = (flat.Magnitude > 0.1) and (Vector3.yAxis:Cross(flat).Unit * spinSpeed) or (Vector3.xAxis * spinSpeed)
                part.AssemblyLinearVelocity = (-off * pullStrength) + spin
            end
        end
    end)
end

Utils.registerCleanup("Blackhole", stopBlackhole)

registerModule("World", "Part Orbit", 580, 50, true, S.BlackholeActive, function(v)
    S.BlackholeActive = v
    if v then
        startBlackhole()
    else
        stopBlackhole()
    end
    saveConfig()
end, function(drawer)
    addSliderOption(drawer, "Orbit Height (studs)", 4, 40, S.BlackholeHeight or 10, function(v)
        S.BlackholeHeight = v
        saveConfig()
    end)
    addSliderOption(drawer, "Spin Speed", 10, 120, S.BlackholeSpinSpeed or 45, function(v)
        S.BlackholeSpinSpeed = v
        saveConfig()
    end)
    addSliderOption(drawer, "Pull Strength", 1, 15, S.BlackholePullStrength or 4, function(v)
        S.BlackholePullStrength = v
        saveConfig()
    end)
end, false)
