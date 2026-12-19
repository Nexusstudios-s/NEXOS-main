local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService
local UserInputService = Services.UserInputService
local LP = Services.LP
local getChar = Utils.getChar
local getHRP = Utils.getHRP
local getHum = Utils.getHum
local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local driftState = {
    on = false,
    stopping = false,
    hb = nil,
    stepped = nil,
    died = nil,
    charAdded = nil,
    charRemoving = nil,
    ancestry = nil,
    bgConn = nil,
    bvConn = nil,
    char = nil,
    hum = nil,
    root = nil,
    bg = nil,
    bv = nil,
    walkSpeed = nil,
    origCanCollide = {},
    max = 78,
    accel = 52
}

local function isExternalNoclipActive()
    if S.NoClip then return true end
    if S.FlyBypass and S.FlyBypassVersion ~= "V1" and S.FlyBypassAutoNoclip ~= false then return true end
    if S.HeadSitActive then return true end
    if State.activeTeleportTween ~= nil then return true end
    if (S.WalkFling or S.FlingActive or S.FlingAllActive) and (S.FlingNoclip ~= false) then return true end
    return false
end

local function enforceCoreCollisions(char)
    if not char or not char.Parent then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if part.Name == "HumanoidRootPart" then
                if part.CanCollide then
                    part.CanCollide = false
                end
            elseif not part:IsA("Accessory") and not part:FindFirstAncestorOfClass("Accessory") and not part:FindFirstAncestorOfClass("Tool") then
                if part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Head" then
                    if not part.CanCollide then
                        part.CanCollide = true
                    end
                end
            end
        end
    end
end

local function restoreDriftCollisions(char)
    if not char or not char.Parent then return end
    if isExternalNoclipActive() then return end

    for part, wasCollide in pairs(driftState.origCanCollide) do
        if part and part.Parent and part:IsDescendantOf(char) then
            pcall(function() part.CanCollide = wasCollide end)
        end
    end
end

local function destroyDriftMovers(targetRoot, targetChar)
    if driftState.bg then
        pcall(function() driftState.bg:Destroy() end)
        driftState.bg = nil
    end
    if driftState.bv then
        pcall(function() driftState.bv:Destroy() end)
        driftState.bv = nil
    end
    local roots = { targetRoot, driftState.root, getHRP() }
    for _, r in ipairs(roots) do
        if r and r.Parent then
            local g = r:FindFirstChild("_nexosDriftGyro")
            local v = r:FindFirstChild("_nexosDriftVel")
            if g then pcall(function() g:Destroy() end) end
            if v then pcall(function() v:Destroy() end) end
        end
    end
    local chars = { targetChar, driftState.char, getChar and getChar() }
    for _, c in ipairs(chars) do
        if c and c.Parent then
            for _, desc in ipairs(c:GetDescendants()) do
                if desc.Name == "_nexosDriftGyro" or desc.Name == "_nexosDriftVel" then
                    pcall(function() desc:Destroy() end)
                end
            end
        end
    end
end

local function disconnectDriftConns()
    local connKeys = { "hb", "stepped", "died", "charAdded", "charRemoving", "ancestry", "bgConn", "bvConn" }
    for _, key in ipairs(connKeys) do
        local conn = driftState[key]
        if conn then
            pcall(function() conn:Disconnect() end)
            driftState[key] = nil
        end
    end
end

local function syncDriftButtonOff()
    local mod = UI.moduleButtons and UI.moduleButtons["Drift"]
    if mod and mod.IsActive and mod.IsActive() then
        local prevStopping = driftState.stopping
        driftState.stopping = true
        pcall(mod.SetActive, false)
        driftState.stopping = prevStopping
    end
end

local function deactivateModuleIfActive(modName, stateKey, cleanupFn)
    if S[stateKey] then
        S[stateKey] = false
        if cleanupFn then pcall(cleanupFn) end
        local mod = UI.moduleButtons and UI.moduleButtons[modName]
        if mod and mod.IsActive and mod.IsActive() then
            mod.SetActive(false)
        end
        return true
    end
    return false
end

local function stopDrift(silent, skipButtonSync)
    if driftState.stopping then return end
    driftState.stopping = true

    local wasOn = driftState.on
    local trackedChar = driftState.char
    local trackedHum = driftState.hum
    local trackedRoot = driftState.root
    local savedSpeed = driftState.walkSpeed

    driftState.on = false
    if not skipButtonSync then
        S.DriftActive = false
    end
    disconnectDriftConns()
    destroyDriftMovers(trackedRoot, trackedChar)

    if trackedRoot and trackedRoot.Parent then
        pcall(function()
            trackedRoot.AssemblyLinearVelocity = Vector3.zero
            trackedRoot.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    if trackedHum and trackedHum.Parent then
        pcall(function()
            if not trackedHum.SeatPart then
                trackedHum.Sit = false
            end
            trackedHum.PlatformStand = driftState.platformStand == true
            trackedHum.AutoRotate = driftState.autoRotate ~= false
            if savedSpeed ~= nil then trackedHum.WalkSpeed = savedSpeed end
            if trackedHum.Health > 0 and not trackedHum.SeatPart and not trackedHum.PlatformStand then
                trackedHum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end)
    end

    restoreDriftCollisions(trackedChar)
    driftState.origCanCollide = {}
    driftState.walkSpeed = nil
    driftState.char = nil
    driftState.hum = nil
    driftState.root = nil

    if not skipButtonSync then
        syncDriftButtonOff()
    end
    driftState.stopping = false

    if wasOn and not silent then
        notify("Drift disabled.", Color3.fromRGB(241, 196, 15))
    end
end

local function startDrift()
    stopDrift(true, true)

    local char = getChar and getChar()
    local hum = getHum()
    local root = getHRP()
    if not char or not char.Parent or not hum or not hum.Parent or not root or not root.Parent or hum.Health <= 0 then
        S.DriftActive = false
        syncDriftButtonOff()
        return
    end

    if State.activeTeleportCleanup then
        pcall(State.activeTeleportCleanup, false)
    end

    local disabledAny = false
    disabledAny = deactivateModuleIfActive("Fly Mode", "Fly", Utils.flyOff) or disabledAny
    disabledAny = deactivateModuleIfActive("Fly Bypass", "FlyBypass", VH.FlyBypassCleanup) or disabledAny
    disabledAny = deactivateModuleIfActive("Noclip", "NoClip", nil) or disabledAny
    disabledAny = deactivateModuleIfActive("Head Sit", "HeadSitActive", nil) or disabledAny
    disabledAny = deactivateModuleIfActive("Backpack Ride", "BackpackCarryActive", function() Utils.stopWeldRide("backpack2") end) or disabledAny
    disabledAny = deactivateModuleIfActive("Shoulder Sit", "ShoulderSit2Active", function() Utils.stopWeldRide("shouldersit2") end) or disabledAny
    disabledAny = deactivateModuleIfActive("Air Swim", "AirSwim", nil) or disabledAny
    disabledAny = deactivateModuleIfActive("Ghost Mode", "GhostMode", Utils.disableGhostMode) or disabledAny
    disabledAny = deactivateModuleIfActive("Walk Fling", "WalkFling", Utils.stopWalkFling) or disabledAny
    disabledAny = deactivateModuleIfActive("Fling Player", "FlingActive", nil) or disabledAny
    disabledAny = deactivateModuleIfActive("Fling All", "FlingAllActive", nil) or disabledAny
    if disabledAny then
        saveConfig()
    end

    if hum.SeatPart then
        pcall(function() hum.Sit = false end)
        if hum.SeatPart then
            S.DriftActive = false
            syncDriftButtonOff()
            notify("Exit your seat before enabling Drift!", Color3.fromRGB(241, 196, 15))
            return
        end
    end

    -- Restore clean baseline character collisions before recording pre-drift CanCollide state.
    if Utils.restoreCharacterCollisions then
        Utils.restoreCharacterCollisions(char)
    else
        enforceCoreCollisions(char)
    end

    local savedCollisions = {}
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and not part:IsA("Accessory") and not part:FindFirstAncestorOfClass("Accessory") and not part:FindFirstAncestorOfClass("Tool") then
            savedCollisions[part] = part.CanCollide
        end
    end

    local spdMul = math.clamp(S.DriftSpeed or 1.0, 0.2, 8.0)
    driftState.origCanCollide = savedCollisions
    driftState.char = char
    driftState.hum = hum
    driftState.root = root
    driftState.walkSpeed = hum.WalkSpeed
    driftState.autoRotate, driftState.platformStand = hum.AutoRotate, hum.PlatformStand
    driftState.on = true
    S.DriftActive = true
    driftState.max = 78 * spdMul
    driftState.accel = 52 * spdMul

    hum.PlatformStand = false
    hum.Sit = true
    hum.AutoRotate = false
    hum.WalkSpeed = 0

    local _, yaw, _ = root.CFrame:ToOrientation()
    local bg = Instance.new("BodyGyro")
    bg.Name = "_nexosDriftGyro"
    bg.MaxTorque = Vector3.new(8e5, 8e5, 8e5)
    bg.P = 2e4
    bg.D = 800
    bg.CFrame = CFrame.Angles(0, yaw, 0)
    bg.Parent = root
    driftState.bg = bg

    local initV = root.AssemblyLinearVelocity
    local vel = Vector3.new(initV.X, 0, initV.Z)
    local bv = Instance.new("BodyVelocity")
    bv.Name = "_nexosDriftVel"
    bv.MaxForce = Vector3.new(6e4, 0, 6e4)
    bv.Velocity = vel
    bv.Parent = root
    driftState.bv = bv

    driftState.died = hum.Died:Connect(function()
        stopDrift(true)
    end)

    driftState.ancestry = char.AncestryChanged:Connect(function(_, parent)
        if not parent then
            stopDrift(true)
        end
    end)

    driftState.bgConn = bg.AncestryChanged:Connect(function(_, parent)
        if driftState.on and not parent then
            stopDrift(true)
        end
    end)

    driftState.bvConn = bv.AncestryChanged:Connect(function(_, parent)
        if driftState.on and not parent then
            stopDrift(true)
        end
    end)

    if LP then
        driftState.charRemoving = LP.CharacterRemoving:Connect(function()
            stopDrift(true)
        end)
        driftState.charAdded = LP.CharacterAdded:Connect(function()
            stopDrift(true)
        end)
    end

    driftState.stepped = RunService.Stepped:Connect(function()
        if not driftState.on or not S.DriftActive or not State.uiRunning then
            stopDrift(true)
            return
        end
        if isExternalNoclipActive() or S.Fly or S.AirSwim or S.GhostMode then
            stopDrift(true)
            return
        end
        local curChar = getChar and getChar()
        local curHum = getHum()
        local curRoot = getHRP()
        if not curChar or curChar ~= char or not curHum or curHum ~= hum or not curRoot or curRoot ~= root or curHum.Health <= 0 or curHum.SeatPart ~= nil or not bg.Parent or not bv.Parent then
            stopDrift(true)
            return
        end
        -- Prevent Roblox Seated physics from leaving core body parts non-collidable.
        enforceCoreCollisions(curChar)
    end)

    driftState.hb = RunService.Heartbeat:Connect(function(dt)
        if not driftState.on or not S.DriftActive or not State.uiRunning then
            stopDrift(true)
            return
        end
        if isExternalNoclipActive() or S.Fly or S.AirSwim or S.GhostMode then
            stopDrift(true)
            return
        end
        local curChar = getChar and getChar()
        local curHum = getHum()
        local curRoot = getHRP()
        if not curChar or curChar ~= char or not curHum or curHum ~= hum or not curRoot or curRoot ~= root or curHum.Health <= 0 or curHum.SeatPart ~= nil or not bg.Parent or not bv.Parent then
            stopDrift(true)
            return
        end

        local curMul = math.clamp(S.DriftSpeed or 1.0, 0.2, 8.0)
        driftState.max = 78 * curMul
        driftState.accel = 52 * curMul

        curHum.PlatformStand = false
        curHum.Sit = true
        curHum.AutoRotate = false
        curHum.WalkSpeed = 0
        dt = math.clamp(dt, 0.001, 0.05)

        local throttle, steer = 0, 0
        if not UserInputService:GetFocusedTextBox() then
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then throttle = throttle + 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then throttle = throttle - 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then steer = steer + 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then steer = steer - 1 end

            if throttle == 0 and steer == 0 and curHum.MoveDirection.Magnitude > 0.1 then
                local fwdTmp = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
                local rightTmp = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
                local md = Vector3.new(curHum.MoveDirection.X, 0, curHum.MoveDirection.Z).Unit
                throttle = md:Dot(fwdTmp)
                steer = -md:Dot(rightTmp)
            end
        end

        local speed = vel.Magnitude
        local turn = 2.35 * (0.32 + 0.68 * (1 - math.clamp(speed / math.max(driftState.max, 1), 0, 1)))
        yaw = yaw + steer * turn * dt

        local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
        if throttle > 0.05 then
            vel = vel + fwd * (driftState.accel * throttle * dt)
        elseif throttle < -0.05 then
            vel = vel + fwd * (driftState.accel * 0.55 * throttle * dt)
        end

        local along = fwd * vel:Dot(fwd)
        local side = (vel - along) * math.exp(-1.05 * dt)
        vel = (along + side) * math.exp(-0.16 * dt)
        if vel.Magnitude > driftState.max then
            vel = vel.Unit * driftState.max
        end

        bv.Velocity = Vector3.new(vel.X, 0, vel.Z)
        bg.CFrame = CFrame.Angles(0, yaw, 0)
    end)

    notify("Drift enabled! WASD / Stick to ice-slide.", Color3.fromRGB(50, 195, 75))
end

Utils.registerCleanup("Drift", function() stopDrift(true) end)

S.DriftActive = false

registerModule("Movement", "Drift", 300, 50, true, S.DriftActive, function(v)
    S.DriftActive = v
    if v then
        startDrift()
    else
        stopDrift(false)
    end
    saveConfig()
end, function(drawer)
    addSliderOption(drawer, "Drift Speed (x10)", 2, 80, math.round((S.DriftSpeed or 1.0) * 10), function(v)
        S.DriftSpeed = v / 10
        saveConfig()
    end)
end, false)
