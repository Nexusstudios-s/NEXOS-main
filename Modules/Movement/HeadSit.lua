local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local LP = Services.LP
local RunService = Services.RunService

local getHRP = Utils.getHRP
local getHum = Utils.getHum
local notify = Utils.notify
local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local addSliderOption = UI.addSliderOption
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig

local headSitSteppedConn = nil
local headSitRenderConn = nil
local headSitCharAddedConn = nil
local headSitCarryConn = nil
local carrySaved = setmetatable({}, {__mode="k"})
local carryNotified = false
local lastSim = 0
local function releaseCarry()
    carryNotified = false
    for part in pairs(carrySaved) do
        if part.Parent then pcall(function() part.CanCollide = true end) end
    end
    table.clear(carrySaved)
end

local savedParts = setmetatable({}, {__mode="k"})
local sitting, wasSeated, generation = nil, false, 0
local states = {}
local function restoreBody()
    for part, collidable in pairs(savedParts) do
        if part.Parent then part.CanCollide = collidable end
    end
    table.clear(savedParts)
    if sitting and sitting.Parent then
        sitting.Sit = wasSeated
        for state, enabled in pairs(states) do sitting:SetStateEnabled(state, enabled) end
    end
    table.clear(states)
    sitting = nil
end

local function applySitStates(hum)
    restoreBody()
    if not hum then return end
    sitting, wasSeated = hum, hum.Sit
    local kind = Enum.HumanoidStateType
    for _, state in ipairs({kind.FallingDown, kind.Ragdoll, kind.Freefall}) do
        states[state] = hum:GetStateEnabled(state)
        hum:SetStateEnabled(state, false)
    end
    hum.Sit = true
end

local function stopHeadSit()
    generation += 1
    if headSitSteppedConn then
        headSitSteppedConn:Disconnect()
        headSitSteppedConn = nil
    end
    if headSitRenderConn then
        headSitRenderConn:Disconnect()
        headSitRenderConn = nil
    end
    if headSitCharAddedConn then
        headSitCharAddedConn:Disconnect()
        headSitCharAddedConn = nil
    end
    if headSitCarryConn then
        headSitCarryConn:Disconnect()
        headSitCarryConn = nil
    end
    releaseCarry()

    restoreBody()
end
Utils.registerCleanup("HeadSit", stopHeadSit)

local function startHeadSit()
    stopHeadSit()

    local targetPlayer = S.HeadSitTargetPlayer
    if not targetPlayer then
        notify("Select a target player in drawer options first!", Color3.fromRGB(218, 170, 42))
        S.HeadSitActive = false
        local mod = UI.moduleButtons["Head Sit"]
        if mod then mod.SetActive(false) end
        return
    end

    applySitStates(getHum())

    local token = generation
    headSitCharAddedConn = LP.CharacterAdded:Connect(function(newChar)
        if not S.HeadSitActive or not State.uiRunning then return end
        local newHum = newChar:WaitForChild("Humanoid", 5) or newChar:FindFirstChildOfClass("Humanoid")
        if newHum and token == generation and S.HeadSitActive and LP.Character == newChar then
            applySitStates(newHum)
        end
    end)

    headSitSteppedConn = RunService.Stepped:Connect(function()
        if not S.HeadSitActive or not State.uiRunning then
            stopHeadSit()
            return
        end

        local myChar = Utils.getChar()
        if myChar then
            for _, part in ipairs(myChar:GetDescendants()) do
                if part:IsA("BasePart") then
                    if savedParts[part] == nil then savedParts[part] = part.CanCollide end
                    part.CanCollide = false
                    if not (S.Fly and S.HeadSitCarry ~= false) then
                        part.AssemblyLinearVelocity = Vector3.zero
                        part.AssemblyAngularVelocity = Vector3.zero
                    end
                end
            end
        end
    end)

    headSitRenderConn = RunService.RenderStepped:Connect(function()
        if not S.HeadSitActive or not State.uiRunning then
            stopHeadSit()
            return
        end

        if not targetPlayer or not targetPlayer:IsDescendantOf(Players) then
            stopHeadSit()
            S.HeadSitActive = false
            local mod = UI.moduleButtons["Head Sit"]
            if mod then mod.SetActive(false) end
            notify("Target left the game! Head Sit ended.", Color3.fromRGB(218, 38, 38))
            return
        end

        local myHRP = getHRP()
        local curHum = getHum()
        local tChar = targetPlayer.Character
        local tHead = tChar and (tChar:FindFirstChild("Head") or tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso"))
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")

        if myHRP and curHum and curHum.Health > 0 and tHead and tHum and tHum.Health > 0 then
            curHum.Sit = true
            if S.Fly and S.HeadSitCarry ~= false then
                -- Modo CARGAR: tu vuelas libre y el objetivo es el que te sigue (lo hace PreSimulation)
                return
            end
            local height = 1.75 + (S.HeadSitHeightOffset or 0)
            myHRP.CFrame = tHead.CFrame * CFrame.new(0, height, 0.25)
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
        end
    end)

    -- CARGAR al objetivo mientras vuelas: el objetivo se coloca debajo de ti cada frame fisico.
    -- Funciona cuando el juego te da ownership de su personaje (o lo sube a ti / lo suelda).
    headSitCarryConn = RunService.PreSimulation:Connect(function()
        if not S.HeadSitActive or not State.uiRunning or token ~= generation then return end
        if not (S.Fly and S.HeadSitCarry ~= false) then
            releaseCarry()
            return
        end
        if not targetPlayer or not targetPlayer:IsDescendantOf(Players) then return end
        local myHRP = getHRP()
        local tChar = targetPlayer.Character
        local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso"))
        local tHead = tChar and tChar:FindFirstChild("Head")
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if not (myHRP and tRoot and tHead and tHum and tHum.Health > 0) then return end

        local now = os.clock()
        if now - lastSim > 1.5 then
            lastSim = now
            pcall(function() if sethiddenproperty then sethiddenproperty(LP, "SimulationRadius", 1e9) end end)
            pcall(function() LP.MaximumSimulationRadius = 1e9 end)
        end

        -- que el objetivo no choque con nosotros (solo local)
        for _, part in ipairs(tChar:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                if carrySaved[part] == nil then carrySaved[part] = true end
                part.CanCollide = false
            end
        end

        local height = 1.75 + (S.HeadSitHeightOffset or 0)
        local headGoalPos = (myHRP.CFrame * CFrame.new(0, -height, -0.25)).Position
        local rel = tRoot.CFrame:ToObjectSpace(tHead.CFrame)
        local yaw = myHRP.CFrame.Rotation
        local headGoal = CFrame.new(headGoalPos) * yaw
        tRoot.CFrame = headGoal * rel:Inverse()
        tRoot.AssemblyLinearVelocity = myHRP.AssemblyLinearVelocity
        tRoot.AssemblyAngularVelocity = Vector3.zero

        if not carryNotified then
            carryNotified = true
            local owner = true
            if type(isnetworkowner) == "function" then
                local ok, res = pcall(isnetworkowner, tRoot)
                owner = ok and res == true
            end
            if owner then
                notify("Cargando a " .. targetPlayer.DisplayName .. " (vuelo con carga)", Color3.fromRGB(50, 195, 75))
            else
                notify("Cargando a " .. targetPlayer.DisplayName .. ": el juego aun no te da su control. Solo se movera para otros si te lo permite (subirlo/soldarlo).", Color3.fromRGB(241, 196, 15))
            end
        end
    end)

    notify("Sitting on " .. targetPlayer.DisplayName .. " (Anti-Fling Active)", Color3.fromRGB(50, 195, 75))
end

registerModule("Movement", "Head Sit", 300, 50, true, S.HeadSitActive, function(v)
    S.HeadSitActive = v
    if v then
        startHeadSit()
    else
        stopHeadSit()
        notify("Head Sit disabled", Color3.fromRGB(218, 170, 42))
    end
    saveConfig()
end, function(drawer)
    addTextboxOption(drawer, "Target Player (Username/Display)", "Type player name...", function(txt)
        if txt == "" then
            S.HeadSitTargetPlayer = nil
            notify("Head Sit target cleared", Color3.fromRGB(218, 170, 42))
            return
        end
        local found = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and (p.Name:lower():find(txt:lower()) or p.DisplayName:lower():find(txt:lower())) then
                found = p
                break
            end
        end
        if found then
            S.HeadSitTargetPlayer = found
            notify("Head Sit target set to: " .. found.DisplayName, Color3.fromRGB(50, 195, 75))
            if S.HeadSitActive then
                startHeadSit()
            end
        else
            S.HeadSitTargetPlayer = nil
            notify("Player not found: " .. txt, Color3.fromRGB(218, 38, 38))
        end
    end)

    addToggleOption(drawer, "Carry target when flying (Fly + Head Sit)", S.HeadSitCarry ~= false, function(v)
        S.HeadSitCarry = v
        saveConfig()
    end)

    if addSliderOption then
        addSliderOption(drawer, "Height (half studs)", -1, 3, math.round((S.HeadSitHeightOffset or 0) * 2), function(val)
            S.HeadSitHeightOffset = val * 0.5
            saveConfig()
        end)
    end
end, false)
