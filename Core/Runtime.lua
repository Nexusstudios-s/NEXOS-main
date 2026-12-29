local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local applyGodMode = Utils.applyGodMode
local applyCustomIdle = Utils.applyCustomIdle
local updateLocalNametag = Utils.updateLocalNametag
local toggleFloat = Utils.toggleFloat
local enableGhostMode = Utils.enableGhostMode
local disableGhostMode = Utils.disableGhostMode
local applyTallAnimations = Utils.applyTallAnimations
local toggleNoFog = Utils.toggleNoFog or Utils.toggleClearVision
local toggleClearVision = toggleNoFog
local Lighting = Services.Lighting
local Workspace = Services.Workspace

local toggleGraphicsReducer = Utils.toggleGraphicsReducer
local toggleMapXray = Utils.toggleMapXray
local moduleButtons = UI.moduleButtons
local setupAutoReinject = Utils.setupAutoReinject
local TeleportService = Services.TeleportService
local HttpService = Services.HttpService
local UserInputService = Services.UserInputService
local MarketplaceService = Services.MarketplaceService
local VirtualUser = Services.VirtualUser
local RunService = Services.RunService

local hudCoords = UI.hudCoords
local hudServerAge = UI.hudServerAge

local rowHomeFPS = State.rowHomeFPS
local rowHomePing = State.rowHomePing

local Players = Services.Players
local LP = Services.LP or Players.LocalPlayer
local Mouse = Services.Mouse
local Camera = Services.Camera

local getChar = Utils.getChar
local getHRP = Utils.getHRP
local getHum = Utils.getHum
local notify = Utils.notify
local updateHUDArrayList = UI.updateHUDArrayList

local saveConfig = VH.Config.saveConfig
local logMessage = VH.Logger.logMessage

local checkFriendship = Utils.checkFriendship
local teleportToHRP = Utils.teleportToHRP
local spectatePlayer = Utils.spectatePlayer
local teleportToPlace = Utils.teleportToPlace

local rowPing = State.rowPing
local rowPlayers = State.rowPlayers
local rowAge = State.rowAge

local specNameRow = State.specNameRow
local specHpRow = State.specHpRow
local specTeamRow = State.specTeamRow

-- FOV circle + aim debug overlay are created lazily by updateAim() (Roblox GUI, no Drawing library needed).

local bonesR15 = {
    { {"Head", nil}, {"UpperTorso", "NeckAttachment"} },
    { {"UpperTorso", "NeckAttachment"}, {"UpperTorso", "WaistAttachment"} },
    { {"UpperTorso", "NeckAttachment"}, {"UpperTorso", "LeftShoulderAttachment"} },
    { {"UpperTorso", "LeftShoulderAttachment"}, {"LeftUpperArm", "LeftElbowAttachment"} },
    { {"LeftUpperArm", "LeftElbowAttachment"}, {"LeftLowerArm", "LeftWristAttachment"} },
    { {"LeftLowerArm", "LeftWristAttachment"}, {"LeftHand", nil} },
    { {"UpperTorso", "NeckAttachment"}, {"UpperTorso", "RightShoulderAttachment"} },
    { {"UpperTorso", "RightShoulderAttachment"}, {"RightUpperArm", "RightElbowAttachment"} },
    { {"RightUpperArm", "RightElbowAttachment"}, {"RightLowerArm", "RightWristAttachment"} },
    { {"RightLowerArm", "RightWristAttachment"}, {"RightHand", nil} },
    { {"UpperTorso", "WaistAttachment"}, {"LowerTorso", "WaistAttachment"} },
    { {"LowerTorso", "WaistAttachment"}, {"LowerTorso", "LeftHipAttachment"} },
    { {"LowerTorso", "LeftHipAttachment"}, {"LeftUpperLeg", "LeftKneeAttachment"} },
    { {"LeftUpperLeg", "LeftKneeAttachment"}, {"LeftLowerLeg", "LeftAnkleAttachment"} },
    { {"LeftLowerLeg", "LeftAnkleAttachment"}, {"LeftFoot", nil} },
    { {"LowerTorso", "WaistAttachment"}, {"LowerTorso", "RightHipAttachment"} },
    { {"LowerTorso", "RightHipAttachment"}, {"RightUpperLeg", "RightKneeAttachment"} },
    { {"RightUpperLeg", "RightKneeAttachment"}, {"RightLowerLeg", "RightAnkleAttachment"} },
    { {"RightLowerLeg", "RightAnkleAttachment"}, {"RightFoot", nil} }
}
local bonesR6 = {
    { {"Head", nil}, {"Torso", "NeckAttachment"} },
    { {"Torso", "NeckAttachment"}, {"Left Arm", nil} },
    { {"Torso", "NeckAttachment"}, {"Right Arm", nil} },
    { {"Torso", "NeckAttachment"}, {"Left Leg", nil} },
    { {"Torso", "NeckAttachment"}, {"Right Leg", nil} }
}

local rigAttachmentNames = {
    ["NeckAttachment"] = "NeckRigAttachment",
    ["WaistAttachment"] = "WaistRigAttachment",
    ["LeftShoulderAttachment"] = "LeftShoulderRigAttachment",
    ["LeftElbowAttachment"] = "LeftElbowRigAttachment",
    ["LeftWristAttachment"] = "LeftWristRigAttachment",
    ["RightShoulderAttachment"] = "RightShoulderRigAttachment",
    ["RightElbowAttachment"] = "RightElbowRigAttachment",
    ["RightWristAttachment"] = "RightWristRigAttachment",
    ["LeftHipAttachment"] = "LeftHipRigAttachment",
    ["LeftKneeAttachment"] = "LeftKneeRigAttachment",
    ["LeftAnkleAttachment"] = "LeftAnkleRigAttachment",
    ["RightHipAttachment"] = "RightHipRigAttachment",
    ["RightKneeAttachment"] = "RightKneeRigAttachment",
    ["RightAnkleAttachment"] = "RightAnkleRigAttachment"
}

local function getNodePosition(char, node)
    if not char or not char.Parent or not char:IsDescendantOf(Workspace) then return nil end
    local partName, attachmentName = node[1], node[2]
    local part = char:FindFirstChild(partName)
    if not part or not part:IsDescendantOf(char) or not part:IsDescendantOf(Workspace) then return nil end
    if attachmentName then
        local attach = part:FindFirstChild(attachmentName)
        if not attach then
            local rigName = rigAttachmentNames[attachmentName]
            if rigName then attach = part:FindFirstChild(rigName) end
        end
        if attach and attach:IsA("Attachment") then
            -- Attachment.WorldPosition se actualiza con un frame de retraso respecto a la parte
            -- (el esqueleto quedaba "detras" del jugador al caminar). Se calcula a mano con el
            -- CFrame actual de la parte, que siempre esta al dia.
            return part.CFrame:PointToWorldSpace(attach.Position)
        end
    end
    return part.Position
end

if not _G.NexOs_ActiveDrawings then
    _G.NexOs_ActiveDrawings = {}
end

local function newDrawing(dtype)
    local ok, d = pcall(function() return Drawing.new(dtype) end)
    if not ok or not d then return nil end
    if not _G.NexOs_ActiveDrawings then
        _G.NexOs_ActiveDrawings = {}
    end
    _G.NexOs_ActiveDrawings[d] = true
    return d
end

local function checkDrawingVisible(d)
    local _ = d.Visible
end

local function isDrawingValid(d)
    if not d then return false end
    return pcall(checkDrawingVisible, d)
end

local function setInvisible(d)
    if d.Visible then
        d.Visible = false
    end
end

local function safeHideDrawing(d)
    if d then
        pcall(setInvisible, d)
    end
end

local lastTriggerFire = 0

local bhopBaseSpeed = 16
local bhopSpeedCap = 100
local bhopDecelRate = 50
local bhopLowFriction = 0.01
local bhopCurrSpeed = bhopBaseSpeed
local bhopLastHzSpeed = 0
local bhopLastDir = Vector3.new(0, 0, 0)
local bhopSliding = false

local bhopJumpBoostWeights = {
    [2.3] = 30, [2.4] = 30, [2.5] = 30,
    [2.6] = 5, [2.7] = 5
}
local bhopWeightedJumpBoosts = {}
for boost, weight in pairs(bhopJumpBoostWeights) do
    for i = 1, weight do
        table.insert(bhopWeightedJumpBoosts, boost)
    end
end

local bhopOrigProps, bhopRoot
local function resetBHopSurface()
    if bhopRoot and bhopRoot.Parent and bhopSliding then
        bhopRoot.CustomPhysicalProperties = bhopOrigProps
    end
    bhopSliding = false
    bhopRoot = nil
    bhopCurrSpeed, bhopLastHzSpeed = bhopBaseSpeed, 0
end
State.resetBHopSurface = resetBHopSurface
Utils.registerCleanup("BHopSurface", resetBHopSurface)
local bhopSlipProps

local function getBoundingBox(char)
    return Utils.getBoundingBox(char)
end

local function getAimbotTarget()
    return Utils.getAimbotTarget()
end

local function destroyESP(p)
    return VH.Cleanup.destroyESP(p)
end

local function hideESP(p)
    return VH.Cleanup.hideESP(p)
end

local function hideAllESP()
    return VH.Cleanup.hideAllESP()
end

local function updateFlyVelocity()
    return Utils.updateFlyVelocity()
end

local function flyOn()
    return Utils.flyOn()
end

local function flyOff()
    return Utils.flyOff()
end

local function enableGhostMode()
    return Utils.enableGhostMode()
end

local function disableGhostMode()
    return Utils.disableGhostMode()
end

local function checkFriendship(userId)
    return Utils.checkFriendship(userId)
end

local function connectConsoleLogger()
    return VH.Logger.connectConsoleLogger()
end

local function connectChatLogger()
    return VH.Logger.connectChatLogger()
end

local function applyThemeColor(col)
    return UI.applyThemeColor(col)
end

local function toggleMapXray(v)
    return Utils.toggleMapXray(v)
end

local function toggleNoFog(v)
    if Utils.toggleNoFog then return Utils.toggleNoFog(v) end
    return Utils.toggleClearVision(v)
end
local function toggleClearVision(v)
    return toggleNoFog(v)
end

local function toggleGraphicsReducer(v)
    return Utils.toggleGraphicsReducer(v)
end

local function setupAutoReinject()
    return Utils.setupAutoReinject()
end

local function teleportToPlace(placeId)
    return Utils.teleportToPlace(placeId)
end

local function runNetworkTagsSync()
    return VH.State.runNetworkTagsSync()
end

local networkTagsPool = State.networkTagsPool

-- ===== Aim core =====
-- Two ways to turn the view:
--   Camera: write Camera.CFrame (works with Roblox's own camera, even in first person).
--   Mouse : mousemoverel (works in games with a custom first-person camera that rebuilds the
--           CFrame from its own mouse state every frame).
-- "Auto" starts with Camera and automatically switches to Mouse (and back) if the view is not
-- getting closer to the target, so it adapts to each game by itself.
local aimState = { method = nil, lastErr = nil, stuck = 0, model = nil, accX = 0, accY = 0,
    active = "-", err = 0, target = "-", hold = false, firstPerson = false }

local function aimSmoothAlpha(smooth, dt)
    local sm = math.max(tonumber(smooth) or 1, 1)
    if sm <= 1 then return 1 end
    dt = math.clamp(tonumber(dt) or (1 / 60), 1 / 240, 0.1)
    -- Same feel as the old Lerp(1/sm) at 60 FPS, but independent of the frame rate.
    return 1 - (1 - 1 / sm) ^ (dt * 60)
end

local function aimIsFirstPerson(cam)
    local ok, dist = pcall(function() return (cam.CFrame.Position - cam.Focus.Position).Magnitude end)
    return ok and dist < 1.6
end

local function aimWorldPosition(part)
    local pos = part.Position
    local prediction = tonumber(S.AimbotPrediction) or 0
    if prediction > 0 then
        local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
        if ok and vel then pos = pos + vel * (prediction / 1000) end
    end
    return pos
end

local function aimReset()
    aimState.accX, aimState.accY = 0, 0
    aimState.lastErr, aimState.stuck = nil, 0
    aimState.outRot, aimState.prevRaw = nil, nil
    aimState.mismatch, aimState.match, aimState.rebuilt = 0, 0, false
end

-- mousemoverel solo gira la camara si el raton esta bloqueado (primera persona / shift lock)
-- o si se mantiene el click derecho. Sin eso el cursor se mueve pero la camara NO gira, por
-- eso antes "solo funcionaba" al mantener el click derecho.
local function mouseCanRotateCamera()
    local ok, res = pcall(function()
        return UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default
            or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end)
    return ok and res == true
end

local function aimAt(part, smooth, dt)
    local cam = Camera
    if not (part and part.Parent and cam) then return false end
    local pos = aimWorldPosition(part)
    local camCF = cam.CFrame
    local camPos = camCF.Position
    local toTarget = pos - camPos
    if toTarget.Magnitude < 0.01 then return false end

    -- Rotacion que muestra la camara ahora (lo que dejo el juego) ...
    local rawRot = camCF - camPos
    -- ... y deteccion de "camara reconstruida por el juego": si la camara NO conserva lo que
    -- escribimos el frame anterior, el juego la recalcula desde sus propios angulos cada frame.
    -- En ese caso hay que llevar nuestra propia rotacion y sumarle solo el movimiento del juego
    -- (tu input); si no, el aimbot solo recorre una fraccion del camino y "no da".
    if aimState.outRot then
        local d = math.acos(math.clamp(rawRot.LookVector:Dot(aimState.outRot.LookVector), -1, 1))
        if d > math.rad(2.5) then
            aimState.mismatch = (aimState.mismatch or 0) + 1
            aimState.match = 0
        else
            aimState.match = (aimState.match or 0) + 1
            aimState.mismatch = 0
        end
        if aimState.mismatch >= 6 then aimState.rebuilt = true
        elseif aimState.match >= 3 then aimState.rebuilt = false end
    end

    local baseRot = rawRot
    if aimState.rebuilt and aimState.outRot and aimState.prevRaw then
        local delta = aimState.prevRaw:Inverse() * rawRot
        local _, ang = delta:ToAxisAngle()
        if math.abs(ang) <= math.rad(40) then
            baseRot = aimState.outRot * delta
        end
    end
    aimState.prevRaw = rawRot

    local err = math.acos(math.clamp(baseRot.LookVector:Dot(toTarget.Unit), -1, 1))
    aimState.err = err
    aimState.target = part.Parent and part.Parent.Name or "?"

    local setting = S.AimbotMethod or "Auto"
    local canMouse = type(mousemoverel) == "function" and mouseCanRotateCamera()
    local method
    if setting == "Camera" or not canMouse then
        method = "Camera"
    elseif setting == "Mouse" then
        method = "Mouse"
    else
        method = aimState.method or "Camera"
        -- Auto-detect: if the error stays above 2 degrees and does not shrink, this method is
        -- being overwritten by the game, so try the other one.
        if aimState.model ~= part.Parent then
            aimState.model = part.Parent
            aimState.lastErr, aimState.stuck = nil, 0
        end
        if aimState.lastErr and err > math.rad(2) and err >= aimState.lastErr - math.rad(0.05) then
            aimState.stuck = aimState.stuck + 1
        else
            aimState.stuck = 0
        end
        aimState.lastErr = err
        if aimState.stuck >= 25 then
            method = (method == "Camera") and "Mouse" or "Camera"
            aimState.method = method
            aimState.stuck, aimState.lastErr = 0, nil
            pcall(Utils.notify, "Aimbot auto: using " .. method .. " method", Color3.fromRGB(218, 170, 42))
        end
    end
    aimState.active = method .. (setting == "Auto" and " (auto)" or "") .. (aimState.rebuilt and " [game camera]" or "")

    local alpha = aimSmoothAlpha(smooth, dt)
    if method == "Mouse" then
        aimState.outRot, aimState.rebuilt = nil, false
        local sp = cam:WorldToViewportPoint(pos)
        if sp.Z <= 0 then return false end
        local vp = cam.ViewportSize
        local dx, dy = sp.X - vp.X * 0.5, sp.Y - vp.Y * 0.5
        if math.abs(dx) < 1 and math.abs(dy) < 1 then return true end
        -- Screen pixels -> mouse pixels using Roblox's own camera sensitivity.
        local focal = (vp.Y * 0.5) / math.tan(math.rad(cam.FieldOfView) * 0.5)
        local sens = 1
        pcall(function() sens = tonumber(UserInputService.MouseDeltaSensitivity) or 1 end)
        if sens <= 0 then sens = 1 end
        local invertY = 1
        pcall(function()
            invertY = UserSettings():GetService("UserGameSettings"):GetCameraYInvertValue()
        end)
        local mx = dx * alpha / (focal * 0.002 * math.pi * sens)
        local my = dy * alpha / (focal * 0.0015 * math.pi * sens) * invertY
        mx, my = math.clamp(mx, -300, 300), math.clamp(my, -300, 300)
        -- mousemoverel only takes whole pixels: keep the remainder for the next frame.
        aimState.accX = aimState.accX + mx
        aimState.accY = aimState.accY + my
        local ix = aimState.accX >= 0 and math.floor(aimState.accX) or math.ceil(aimState.accX)
        local iy = aimState.accY >= 0 and math.floor(aimState.accY) or math.ceil(aimState.accY)
        aimState.accX, aimState.accY = aimState.accX - ix, aimState.accY - iy
        if ix ~= 0 or iy ~= 0 then pcall(mousemoverel, ix, iy) end
    else
        local goalRot = CFrame.new(camPos, pos) - camPos
        local newRot = baseRot:Lerp(goalRot, alpha)
        aimState.outRot = newRot
        cam.CFrame = CFrame.new(camPos) * newRot
    end
    return true
end

-- FOV circle + debug text: a normal ScreenGui (does not depend on the Drawing library).
local function aimGuiParent()
    local parent
    pcall(function() if gethui then parent = gethui() end end)
    if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
    if not parent and LP then parent = LP:FindFirstChildOfClass("PlayerGui") end
    return parent
end

local function ensureAimGui()
    local gui, circle = State.fovGui, State.fovGuiCircle
    if gui and gui.Parent and circle and circle.Parent then return gui, circle, State.aimDebugLabel end
    if gui then pcall(function() gui:Destroy() end) end
    local parent = aimGuiParent()
    if not parent then return nil end
    local screen = Instance.new("ScreenGui")
    screen.Name = "NEXOSAimbotFOV"
    screen.ResetOnSpawn = false
    screen.IgnoreGuiInset = true
    screen.DisplayOrder = 2147483000
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(screen) end end)

    circle = Instance.new("Frame")
    circle.Name = "Circle"
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Position = UDim2.fromScale(0.5, 0.5)
    circle.Size = UDim2.fromOffset(440, 440)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 0
    circle.Visible = false
    circle.Parent = screen
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = circle
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = 1.5
    stroke.Parent = circle

    local label = Instance.new("TextLabel")
    label.Name = "Debug"
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 12, 1, -110)
    label.Size = UDim2.fromOffset(420, 100)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Bottom
    label.Font = Enum.Font.Code
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.Visible = false
    label.Text = ""
    label.Parent = screen

    screen.Parent = parent
    State.fovGui, State.fovGuiCircle, State.aimDebugLabel = screen, circle, label
    return screen, circle, label
end

if Utils.registerCleanup then
    Utils.registerCleanup("AimbotFOVGui", function()
        if State.fovGui then pcall(function() State.fovGui:Destroy() end) end
        State.fovGui, State.fovGuiCircle, State.aimDebugLabel = nil, nil, nil
    end)
end

local function updateAim(dt)
    if not State.uiRunning then return end
    Camera = (Workspace and Workspace.CurrentCamera) or Services.Camera or Camera
    if not Camera then return end

    -- Overlay (FOV circle / debug text)
    local showFov = S.AimbotActive == true and S.AimbotShowFOV == true
    local showDebug = (S.AimbotActive == true or S.AimlockActive == true) and S.AimbotDebug == true
    if showFov or showDebug or State.fovGuiCircle then
        local _, circle, label = ensureAimGui()
        if circle then
            local radius = math.clamp(tonumber(S.AimbotFOV) or 220, 20, 600)
            circle.Visible = showFov
            circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
            circle.Position = UDim2.fromScale(0.5, 0.5)
        end
        if label then label.Visible = showDebug end
    end

    -- Hold detection
    local isMobileTouchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local pressed = State.mobileAimbotHold == true
    if not pressed then
        if S.AimbotHoldMode == "Always" then
            pressed = true
        elseif isMobileTouchOnly and S.AimbotActive and S.AimbotHoldMode ~= "Keyboard" and S.AimbotMobileAutoLock ~= false then
            pressed = true
        elseif S.AimbotHoldMode == "Keyboard" then
            if S.AimbotHoldKey and S.AimbotHoldKey ~= Enum.KeyCode.Unknown then pressed = UserInputService:IsKeyDown(S.AimbotHoldKey) end
        else
            pressed = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        end
    end

    local aimed = false
    local hasTarget = false
    if (S.AimbotActive and pressed) or S.AimlockActive then
        local targetPart = getAimbotTarget()
        if targetPart then
            hasTarget = true
            if S.AimbotActive and pressed and aimAt(targetPart, S.AimbotSmooth, dt) then aimed = true end
            if S.AimlockActive and aimAt(targetPart, S.AimlockSmooth, dt) then aimed = true end
        end
    end
    if not aimed then aimReset() end

    if showDebug and State.aimDebugLabel then
        aimState.firstPerson = aimIsFirstPerson(Camera)
        State.aimDebugLabel.Text = string.format(
            "AIM DEBUG\nHold: %s | 1st person: %s | mousemoverel: %s\nMethod: %s\nTarget: %s | error: %.1f deg\nWall check: %s",
            tostring(pressed), tostring(aimState.firstPerson), tostring(type(mousemoverel) == "function"),
            hasTarget and aimState.active or "-", hasTarget and aimState.target or "none (outside FOV / no enemy)",
            hasTarget and math.deg(aimState.err) or 0,
            S.AimbotVisibility and ("ON | last blocked by: " .. tostring(Utils.visDebug and Utils.visDebug.by or "-")
                .. (Utils.visDebug and Utils.visDebug.by and string.format(" (%.1fs ago)", os.clock() - Utils.visDebug.at) or "")) or "OFF")
    end
end

local function updateESPAndAimbot(dt)
    if not State.uiRunning then return end
    -- CurrentCamera changes on respawn/camera mode switches; always use the live camera.
    Camera = (Workspace and Workspace.CurrentCamera) or Services.Camera or Camera
    if S.NoFog or S.ClearVision then Lighting.FogStart = 9e9; Lighting.FogEnd = 9e9 end
    local isMobileTouchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

    pcall(function()
        if S.TriggerbotActive and not UserInputService:GetFocusedTextBox() and not Utils.isMouseOverHubUI() then
            local target = Mouse and Mouse.Target or nil
            if isMobileTouchOnly and Camera then
                local vp = Camera.ViewportSize
                local ray = Camera:ViewportPointToRay(vp.X * 0.5, vp.Y * 0.5)
                local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
                if LP and LP.Character then rp.FilterDescendantsInstances = {LP.Character} end
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1200, rp)
                target = hit and hit.Instance or nil
            end
            if target then
                local current = target; local char, hum = nil, nil
                while current and current ~= game do if current:IsA("Model") then local h = current:FindFirstChildOfClass("Humanoid"); if h then char = current; hum = h; break end end; current = current.Parent end
                if hum and hum.Health > 0 and char then
                    local p = Players:GetPlayerFromCharacter(char)
                    if p and p ~= LP then
                        if (not S.TriggerbotTeamCheck or not Utils.isAlly(p)) and (not S.TriggerbotIgnoreFriends or not checkFriendship(p.UserId)) then
                            local now = tick()
                            if not lastTriggerFire or (now - lastTriggerFire) >= (S.TriggerbotDelay or 0.05) then
                                lastTriggerFire = now
                                pcall(function()
                                    if mouse1press and mouse1release then task.spawn(function() mouse1press(); task.wait(0.01); mouse1release() end)
                                    elseif mouse1click then mouse1click()
                                    else VirtualUser:CaptureController(); VirtualUser:ClickButton1(Vector2.new(Mouse.X, Mouse.Y)) end
                                end)
                            end
                        end
                    end
                end
            end
        end
    end)

    local espColorMapping = {
        ["Red"] = Color3.fromRGB(220, 40, 40), ["Green"] = Color3.fromRGB(55, 200, 80), ["Blue"] = Color3.fromRGB(40, 120, 220),
        ["Yellow"] = Color3.fromRGB(220, 175, 45), ["Cyan"] = Color3.fromRGB(45, 200, 220), ["White"] = Color3.fromRGB(255, 255, 255)
    }
    local localPlayer = Services.LP or Players.LocalPlayer
    local activePlayers = Players:GetPlayers()
    local activeSet = {}
    for _, ap in ipairs(activePlayers) do
        activeSet[ap] = true
    end

    local toClean = {}
    for p, _ in pairs(S.ESPPool) do
        local inServer = activeSet[p]
        if not inServer and type(p) == "userdata" then
            pcall(function()
                for _, ap in ipairs(activePlayers) do
                    if (p.UserId and ap.UserId and p.UserId == ap.UserId) or (p.Name and ap.Name and p.Name == ap.Name) then
                        inServer = true
                        break
                    end
                end
            end)
        end
        local isLocal = false
        pcall(function()
            if p == localPlayer or (localPlayer and p.UserId and localPlayer.UserId and p.UserId == localPlayer.UserId) or (localPlayer and p.Name and localPlayer.Name and p.Name == localPlayer.Name) then
                isLocal = true
            end
        end)
        local isDescendant = false
        pcall(function()
            if type(p) == "userdata" and p.IsDescendantOf and p:IsDescendantOf(Players) then
                isDescendant = true
            end
        end)
        if not inServer or isLocal or not isDescendant then
            table.insert(toClean, p)
        end
    end
    for _, p in ipairs(toClean) do
        destroyESP(p)
    end

    if S.Chams and State.chamsByPlayer then
        State.chamsActive = true
        for _, p in ipairs(activePlayers) do
            local char = p.Character
            local hl = State.chamsByPlayer[p]
            if hl and (not char or hl.Parent ~= char) then
                VH.releaseChams(p)
                hl = nil
            end
            if p ~= LP and char then
                local color = p.Team and p.Team.TeamColor.Color or Color3.fromRGB(218, 38, 38)
                local opt = S.ChamsColor
                if opt == "Red" then color = Color3.fromRGB(218, 38, 38)
                elseif opt == "Green" then color = Color3.fromRGB(38, 218, 38)
                elseif opt == "Blue" then color = Color3.fromRGB(38, 38, 218)
                elseif opt == "Yellow" then color = Color3.fromRGB(218, 218, 38)
                elseif opt == "Cyan" then color = Color3.fromRGB(38, 218, 218)
                elseif opt == "White" then color = Color3.fromRGB(255, 255, 255)
                end
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "VoidChams"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.5
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.Parent = char
                    State.chamsByPlayer[p] = hl
                end
                if hl.FillColor ~= color then hl.FillColor = color end
            end
        end
    elseif State.chamsActive then
        VH.clearChams()
    end

    if State.updateCameraFOV then State.updateCameraFOV() end

    local espEnabled = (S.ESPBoxes or S.ESPTracers or S.ESPNames or S.ESPHealth or S.ESPDistances or S.SkeletonESP or S.LineOfSight or S.OutOfViewIndicators)
    if espEnabled then
        for _, p in ipairs(activePlayers) do
            if p == localPlayer or (localPlayer and p.UserId and localPlayer.UserId and p.UserId == localPlayer.UserId) or (localPlayer and p.Name and localPlayer.Name and p.Name == localPlayer.Name) then
                if S.ESPPool[p] then
                    destroyESP(p)
                end
                continue
            end
            local success, err = pcall(function()
                local char = p.Character
                local inWs = char and char.Parent and char:IsDescendantOf(Workspace)
                local hrp = inWs and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
                local hum = inWs and char:FindFirstChildOfClass("Humanoid")
                local head = inWs and char:FindFirstChild("Head")
                local valid = inWs and hrp and hum and head and hrp:IsDescendantOf(Workspace) and head:IsDescendantOf(char) and hum:IsDescendantOf(char) and hum.Health > 0 and (hum:GetState() ~= Enum.HumanoidStateType.Dead)
                if valid then
                    local isTeammate = localPlayer and Utils.isAlly(p)
                    local isFriend = checkFriendship(p.UserId)

                    local espAllowed = true
                    if S.ESPTeamCheck and isTeammate then espAllowed = false end
                    if S.ESPIgnoreFriends and isFriend then espAllowed = false end

                    local dist = math.round((hrp.Position - Camera.CFrame.Position).Magnitude)

                    local oodAllowed = S.OutOfViewIndicators
                    if S.OutOfViewTeamCheck and isTeammate then oodAllowed = false end
                    if S.ESPIgnoreFriends and isFriend then oodAllowed = false end
                    if oodAllowed and dist > (S.OutOfViewMaxDistance or 300) then oodAllowed = false end

                    local losAllowed = S.LineOfSight
                    if losAllowed then
                        if S.LineOfSightTeamCheck and isTeammate then losAllowed = false end
                        if S.LineOfSightFriendCheck and isFriend then losAllowed = false end
                    end

                    if not espAllowed and not losAllowed and not oodAllowed then
                        hideESP(p)
                        return
                    end

                    local teamCol = p.Team and p.Team.TeamColor.Color or Color3.fromRGB(218, 38, 38)
                    local espDrawCol = espColorMapping[S.ESPColor] or teamCol
                    if S.ESPDistanceColor then local pct = math.clamp(dist / 500, 0, 1); espDrawCol = Color3.fromRGB(255 * pct, 255 * (1 - pct), 0) end

                    if not S.ESPPool[p] or not isDrawingValid(S.ESPPool[p].boxOutline) then
                        if S.ESPPool[p] then
                            destroyESP(p)
                        end
                        S.ESPPool[p] = {
                            boxOutline = newDrawing("Square"), boxFill = newDrawing("Square"), tracer = newDrawing("Line"),
                            nameTag = newDrawing("Text"), healthText = newDrawing("Text"), distText = newDrawing("Text"),
                            healthBarOutline = newDrawing("Square"), healthBarFill = newDrawing("Square"), skeleton = {},
                            corners = {}, lines3D = {}, losLine = newDrawing("Line"), indicator = newDrawing("Triangle")
                        }
                    end
                    local pool = S.ESPPool[p]
                    if not isDrawingValid(pool.losLine) then
                        pool.losLine = newDrawing("Line")
                    end
                    if not isDrawingValid(pool.indicator) then
                        pool.indicator = newDrawing("Triangle")
                    end

                    local box = getBoundingBox(char)
                    local sp, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    local showIndicator = oodAllowed and (not onScreen or sp.Z <= 0)

                    if showIndicator then
                        safeHideDrawing(pool.boxOutline)
                        safeHideDrawing(pool.boxFill)
                        safeHideDrawing(pool.tracer)
                        safeHideDrawing(pool.nameTag)
                        safeHideDrawing(pool.healthText)
                        safeHideDrawing(pool.distText)
                        safeHideDrawing(pool.healthBarOutline)
                        safeHideDrawing(pool.healthBarFill)
                        for _, line in ipairs(pool.skeleton) do safeHideDrawing(line) end
                        for _, line in ipairs(pool.corners) do safeHideDrawing(line) end
                        if pool.lines3D then for _, line in ipairs(pool.lines3D) do safeHideDrawing(line) end end
                        if pool.losLine then safeHideDrawing(pool.losLine) end

                        local dir = (hrp.Position - Camera.CFrame.Position).Unit
                        local camSpaceDir = Camera.CFrame:VectorToObjectSpace(dir)
                        local angle = math.atan2(camSpaceDir.Y, camSpaceDir.X)

                        local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                        local radius = S.OutOfViewIndicatorRadius or 200
                        local size = S.OutOfViewSize or 10

                        local pointA = center + Vector2.new(math.cos(angle), -math.sin(angle)) * (radius + size)
                        local pointB = center + Vector2.new(math.cos(angle + 0.15), -math.sin(angle + 0.15)) * radius
                        local pointC = center + Vector2.new(math.cos(angle - 0.15), -math.sin(angle - 0.15)) * radius

                        if pool.indicator then
                            pool.indicator.PointA = pointA
                            pool.indicator.PointB = pointB
                            pool.indicator.PointC = pointC
                            pool.indicator.Color = espDrawCol
                            pool.indicator.Filled = S.OutOfViewFilled ~= false
                            pool.indicator.Transparency = 1
                            pool.indicator.Visible = true
                        end
                    else
                        if pool.indicator then pool.indicator.Visible = false end

                        if box and sp.Z > 0 then
                            local topLeft, bottomRight = box[1], box[2]
                            local width, height = bottomRight.X - topLeft.X, bottomRight.Y - topLeft.Y

                            local boxStyle = S.ESPBoxStyle or "Full"
                            local isBrackets = (boxStyle == "Bracket" or boxStyle == "Brackets")
                            local isTechHex = (boxStyle == "Tech Hex" or boxStyle == "Diamond")
                            local showFull = espAllowed and S.ESPBoxes and boxStyle == "Full"
                            local showCorners = espAllowed and S.ESPBoxes and boxStyle == "Corners"
                            local show3D = espAllowed and S.ESPBoxes and boxStyle == "3D Box"
                            local showBracket = espAllowed and S.ESPBoxes and isBrackets
                            local showTechHex = espAllowed and S.ESPBoxes and isTechHex
                            local showTopBottom = espAllowed and S.ESPBoxes and boxStyle == "Top-Bottom"

                            local outline = pool.boxOutline; outline.Visible = showFull; outline.Position = topLeft; outline.Size = Vector2.new(width, height)
                            outline.Color = espDrawCol; outline.Thickness = 1.5; outline.Transparency = 1; outline.Filled = false

                            local fill = pool.boxFill; fill.Visible = espAllowed and S.ESPBoxes and (S.ESPTransparency < 0.99) and (showFull or showCorners or showBracket or showTechHex or showTopBottom); fill.Position = topLeft; fill.Size = Vector2.new(width, height)
                            fill.Color = espDrawCol; fill.Transparency = math.clamp(1 - S.ESPTransparency, 0, 1); fill.Filled = true

                            local customFrame = espAllowed and S.ESPBoxes and VH.boxFrames and VH.boxFrames.custom[boxStyle]
                            if customFrame or showCorners or showBracket or showTechHex or showTopBottom then
                                if not pool.corners then pool.corners = {} end
                                if #pool.corners < 8 then
                                    for i = #pool.corners + 1, 8 do table.insert(pool.corners, newDrawing("Line")) end
                                end
                            end

                            if customFrame then
                                VH.boxFrames.draw(boxStyle, topLeft.X, topLeft.Y, width, height, espDrawCol, pool.corners, VH.boxFrames.paintStroke)
                            elseif showCorners then
                                local len = math.clamp(math.min(width, height) * 0.22, 6, 18)
                                local c = pool.corners
                                local tr = Vector2.new(bottomRight.X, topLeft.Y)
                                local bl = Vector2.new(topLeft.X, bottomRight.Y)
                                local br = bottomRight

                                c[1].From = topLeft; c[1].To = topLeft + Vector2.new(len, 0)
                                c[2].From = topLeft; c[2].To = topLeft + Vector2.new(0, len)

                                c[3].From = tr; c[3].To = tr - Vector2.new(len, 0)
                                c[4].From = tr; c[4].To = tr + Vector2.new(0, len)

                                c[5].From = bl; c[5].To = bl + Vector2.new(len, 0)
                                c[6].From = bl; c[6].To = bl - Vector2.new(0, len)

                                c[7].From = br; c[7].To = br - Vector2.new(len, 0)
                                c[8].From = br; c[8].To = br - Vector2.new(0, len)

                                for i = 1, 8 do
                                    c[i].Color = espDrawCol; c[i].Thickness = 1.5; c[i].Transparency = 1; c[i].Visible = true
                                end
                            elseif showBracket then
                                local capLen = math.clamp(width * 0.18, 4, 14)
                                local c = pool.corners
                                local tr = Vector2.new(bottomRight.X, topLeft.Y)
                                local bl = Vector2.new(topLeft.X, bottomRight.Y)
                                local br = bottomRight

                                c[1].From = topLeft; c[1].To = bl
                                c[2].From = topLeft; c[2].To = topLeft + Vector2.new(capLen, 0)
                                c[3].From = bl; c[3].To = bl + Vector2.new(capLen, 0)

                                c[4].From = tr; c[4].To = br
                                c[5].From = tr; c[5].To = tr - Vector2.new(capLen, 0)
                                c[6].From = br; c[6].To = br - Vector2.new(capLen, 0)
                                c[7].Visible = false; c[8].Visible = false
                                for i = 1, 6 do
                                    c[i].Color = espDrawCol; c[i].Thickness = 1.5; c[i].Transparency = 1; c[i].Visible = true
                                end
                            elseif showTechHex then
                                local chamfer = math.clamp(math.min(width, height) * 0.16, 4, 14)
                                local c = pool.corners
                                local tr = Vector2.new(bottomRight.X, topLeft.Y)
                                local bl = Vector2.new(topLeft.X, bottomRight.Y)
                                local br = bottomRight

                                c[1].From = topLeft + Vector2.new(chamfer, 0); c[1].To = tr - Vector2.new(chamfer, 0)
                                c[2].From = tr - Vector2.new(chamfer, 0); c[2].To = tr + Vector2.new(0, chamfer)
                                c[3].From = tr + Vector2.new(0, chamfer); c[3].To = br - Vector2.new(0, chamfer)
                                c[4].From = br - Vector2.new(0, chamfer); c[4].To = br - Vector2.new(chamfer, 0)
                                c[5].From = br - Vector2.new(chamfer, 0); c[5].To = bl + Vector2.new(chamfer, 0)
                                c[6].From = bl + Vector2.new(chamfer, 0); c[6].To = bl - Vector2.new(0, chamfer)
                                c[7].From = bl - Vector2.new(0, chamfer); c[7].To = topLeft + Vector2.new(0, chamfer)
                                c[8].From = topLeft + Vector2.new(0, chamfer); c[8].To = topLeft + Vector2.new(chamfer, 0)
                                for i = 1, 8 do
                                    c[i].Color = espDrawCol; c[i].Thickness = 1.5; c[i].Transparency = 1; c[i].Visible = true
                                end
                            elseif showTopBottom then
                                local tickLen = math.clamp(height * 0.12, 3, 10)
                                local c = pool.corners
                                local tr = Vector2.new(bottomRight.X, topLeft.Y)
                                local bl = Vector2.new(topLeft.X, bottomRight.Y)
                                local br = bottomRight

                                c[1].From = topLeft; c[1].To = tr
                                c[2].From = topLeft; c[2].To = topLeft + Vector2.new(0, tickLen)
                                c[3].From = tr; c[3].To = tr + Vector2.new(0, tickLen)

                                c[4].From = bl; c[4].To = br
                                c[5].From = bl; c[5].To = bl - Vector2.new(0, tickLen)
                                c[6].From = br; c[6].To = br - Vector2.new(0, tickLen)
                                c[7].Visible = false; c[8].Visible = false
                                for i = 1, 6 do
                                    c[i].Color = espDrawCol; c[i].Thickness = 1.5; c[i].Transparency = 1; c[i].Visible = true
                                end
                            else
                                for _, line in ipairs(pool.corners) do
                                    line.Visible = false
                                end
                            end

                            if show3D then
                                if not pool.lines3D then pool.lines3D = {} end
                                if #pool.lines3D < 12 then
                                    for i = #pool.lines3D + 1, 12 do table.insert(pool.lines3D, newDrawing("Line")) end
                                end
                                local rootPart = char:FindFirstChild("HumanoidRootPart") or hrp
                                local cf = rootPart.CFrame
                                local sz = Vector3.new(4, 5, 2)
                                local hw, hh, hd = sz.X / 2, sz.Y / 2, sz.Z / 2
                                local v3D = {
                                    cf * Vector3.new(-hw, hh, -hd),  cf * Vector3.new(hw, hh, -hd),
                                    cf * Vector3.new(hw, -hh, -hd), cf * Vector3.new(-hw, -hh, -hd),
                                    cf * Vector3.new(-hw, hh, hd),   cf * Vector3.new(hw, hh, hd),
                                    cf * Vector3.new(hw, -hh, hd),  cf * Vector3.new(-hw, -hh, hd)
                                }
                                local sPoints = {}
                                local ok3D = true
                                for i = 1, 8 do
                                    local pScreen, onS = Camera:WorldToViewportPoint(v3D[i])
                                    if pScreen.Z <= 0 then ok3D = false break end
                                    sPoints[i] = Vector2.new(pScreen.X, pScreen.Y)
                                end
                                if ok3D then
                                    local edges = {
                                        {1, 2}, {2, 3}, {3, 4}, {4, 1},
                                        {5, 6}, {6, 7}, {7, 8}, {8, 5},
                                        {1, 5}, {2, 6}, {3, 7}, {4, 8}
                                    }
                                    for idx, edge in ipairs(edges) do
                                        local l = pool.lines3D[idx]
                                        if l then
                                            l.From = sPoints[edge[1]]
                                            l.To = sPoints[edge[2]]
                                            l.Color = espDrawCol
                                            l.Thickness = 1.5
                                            l.Transparency = 1
                                            l.Visible = true
                                        end
                                    end
                                else
                                    for _, l in ipairs(pool.lines3D) do l.Visible = false end
                                end
                            else
                                if pool.lines3D then
                                    for _, l in ipairs(pool.lines3D) do l.Visible = false end
                                end
                            end

                            local tracer = pool.tracer; tracer.Visible = espAllowed and S.ESPTracers
                            local vp = Camera.ViewportSize; local originX, originY = vp.X / 2, vp.Y
                            if S.TracerOrigin == "Center" then
                                originY = vp.Y / 2
                            elseif S.TracerOrigin == "Top" then
                                originY = 0
                            elseif S.TracerOrigin == "Mouse" then
                                local mouseLoc = UserInputService:GetMouseLocation()
                                originX = mouseLoc.X; originY = mouseLoc.Y
                            end
                            tracer.From = Vector2.new(originX, originY); tracer.To = Vector2.new(sp.X, sp.Y); tracer.Color = espDrawCol; tracer.Thickness = 1.5; tracer.Transparency = 0.8
                            local hpPct = hum.Health / math.max(hum.MaxHealth, 1)
                            local healthBarOutline = pool.healthBarOutline; healthBarOutline.Visible = espAllowed and S.ESPHealth; healthBarOutline.Position = Vector2.new(topLeft.X - 5, topLeft.Y)
                            healthBarOutline.Size = Vector2.new(2, height); healthBarOutline.Color = Color3.new(0, 0, 0); healthBarOutline.Thickness = 1; healthBarOutline.Filled = true
                            local healthBarFill = pool.healthBarFill; healthBarFill.Visible = espAllowed and S.ESPHealth; healthBarFill.Position = Vector2.new(topLeft.X - 4, topLeft.Y + 1)
                            healthBarFill.Size = Vector2.new(1, (height - 2) * hpPct); healthBarFill.Color = Color3.fromRGB(255 * (1 - hpPct), 255 * hpPct, 0); healthBarFill.Filled = true
                            local formatMode = S.ESPNameFormat or "Both"
                            local nameText = p.DisplayName
                            if formatMode == "Both" or formatMode == "Both (Display & User)" then
                                if p.DisplayName ~= p.Name then
                                    nameText = string.format("%s (@%s)", p.DisplayName, p.Name)
                                else
                                    nameText = "@" .. p.Name
                                end
                            elseif formatMode == "Username Only" then
                                nameText = "@" .. p.Name
                            else
                                nameText = p.DisplayName
                            end
                            local nameTag = pool.nameTag; nameTag.Visible = espAllowed and S.ESPNames; nameTag.Text = nameText; nameTag.Size = 13; nameTag.Font = 2
                            nameTag.Center = true; nameTag.Outline = true; nameTag.Color = Color3.new(1, 1, 1); nameTag.Position = Vector2.new(topLeft.X + width / 2, topLeft.Y - 16)
                            local healthText = pool.healthText; healthText.Visible = espAllowed and S.ESPHealth; healthText.Text = string.format("%d HP", math.floor(hum.Health))
                            healthText.Size = 11; healthText.Font = 3; healthText.Center = true; healthText.Outline = true
                            healthText.Color = Color3.fromRGB(255 * (1 - hpPct), 255 * hpPct, 0); healthText.Position = Vector2.new(topLeft.X + width / 2, bottomRight.Y + 2)
                            local distText = pool.distText; distText.Visible = espAllowed and S.ESPDistances; distText.Text = string.format("%d studs", dist); distText.Size = 10; distText.Font = 3
                            distText.Center = true; distText.Outline = true; distText.Color = Color3.fromRGB(200, 200, 200); distText.Position = Vector2.new(topLeft.X + width / 2, bottomRight.Y + (S.ESPHealth and 15 or 2))
                            if S.SkeletonESP and espAllowed then
                                local useBones = char:FindFirstChild("UpperTorso") and bonesR15 or bonesR6
                                if not pool.skeleton then pool.skeleton = {} end
                                if #pool.skeleton < #useBones then
                                    for i = #pool.skeleton + 1, #useBones do table.insert(pool.skeleton, newDrawing("Line")) end
                                end
                                for i, bone in ipairs(useBones) do
                                    local line = pool.skeleton[i]
                                    if line then
                                        local pos1 = getNodePosition(char, bone[1])
                                        local pos2 = getNodePosition(char, bone[2])
                                        if pos1 and pos2 then
                                            local sp1, on1 = Camera:WorldToViewportPoint(pos1)
                                            local sp2, on2 = Camera:WorldToViewportPoint(pos2)
                                            if sp1.Z > 0 and sp2.Z > 0 and (on1 or on2) then
                                                line.Visible = true
                                                line.From = Vector2.new(sp1.X, sp1.Y)
                                                line.To = Vector2.new(sp2.X, sp2.Y)
                                                line.Color = espDrawCol
                                                line.Thickness = 1
                                            else
                                                line.Visible = false
                                            end
                                        else
                                            line.Visible = false
                                        end
                                    end
                                end
                                for i = #useBones + 1, #pool.skeleton do
                                    pool.skeleton[i].Visible = false
                                end
                            else
                                if pool.skeleton then
                                    for _, line in ipairs(pool.skeleton) do line.Visible = false end
                                end
                            end

                            local losLine = pool.losLine
                            if losAllowed then
                                local head = char:FindFirstChild("Head") or hrp
                                local startPos = head.Position
                                local endPos = startPos + (head.CFrame.LookVector * (S.LineOfSightLength or 30))

                                local startScreen, startOnScreen = Camera:WorldToViewportPoint(startPos)
                                local endScreen, endOnScreen = Camera:WorldToViewportPoint(endPos)

                                if startOnScreen and endOnScreen and startScreen.Z > 0 and endScreen.Z > 0 then
                                    losLine.From = Vector2.new(startScreen.X, startScreen.Y)
                                    losLine.To = Vector2.new(endScreen.X, endScreen.Y)
                                    losLine.Color = espDrawCol
                                    losLine.Thickness = 1.5
                                    losLine.Transparency = 0.8
                                    losLine.Visible = true
                                else
                                    losLine.Visible = false
                                end
                            else
                                losLine.Visible = false
                            end
                        else
                            hideESP(p)
                        end
                    end
                else
                    hideESP(p)
                end
            end)
            if not success then
                hideESP(p)
            end
        end
    else
        if next(S.ESPPool) ~= nil then
            if VH.Cleanup and VH.Cleanup.destroyAllESP then
                VH.Cleanup.destroyAllESP()
            else
                hideAllESP()
            end
        end
    end

    if S.OverheadInfo and Utils.createOverhead then
        for _, p in ipairs(activePlayers) do
            if p ~= localPlayer then
                pcall(Utils.createOverhead, p)
            end
        end
    end
end
pcall(function() RunService:UnbindFromRenderStep("VoidESPUpdate") end)
-- El ESP se dibuja DESPUES de la camara del juego y del aimbot (que corre en Last), para proyectar
-- con la camara final de este frame. Antes iba en Camera+1 y todo el ESP se veia un frame atrasado.
RunService:BindToRenderStep("VoidESPUpdate", Enum.RenderPriority.Last.Value + 10, updateESPAndAimbot)
RunService:BindToRenderStep("VoidAimbotUpdate", Enum.RenderPriority.Last.Value, updateAim)

-- Sample rendered frames separately from the simulation heartbeat.
do
    local frames, elapsed = 0, 0
    table.insert(S.Connections, RunService.RenderStepped:Connect(function(dt)
        if not State.uiRunning then return end
        frames, elapsed = frames + 1, elapsed + dt
        if elapsed < 1 then return end
        local fps = math.floor(frames / elapsed + 0.5)
        frames, elapsed = 0, 0
        local ok, seconds = pcall(function() return Players.LocalPlayer:GetNetworkPing() end)
        local ping = ok and type(seconds) == "number" and seconds > 0 and seconds < math.huge
            and (tostring(math.floor(seconds * 1000 + 0.5)) .. " ms") or "—"
        if UI.HUDLabel then UI.HUDLabel.Text = string.format("FPS: %d | PING: %s", fps, (ping:gsub(" ms", "ms"))) end
        local age = math.floor(workspace.DistributedGameTime)
        if S.ServerAgeHUD and hudServerAge then
            hudServerAge.Text = string.format("Server Age: %dh %02dm %02ds", math.floor(age / 3600), math.floor(age / 60) % 60, age % 60)
        end
        if rowHomeFPS then rowHomeFPS:SetValue(tostring(fps)) end
        if rowHomePing then rowHomePing:SetValue(ping) end
        if rowPing then rowPing:SetValue(ping) end
        if rowPlayers then rowPlayers:SetValue(string.format("%d / %d", #Players:GetPlayers(), Players.MaxPlayers)) end
        if rowAge then rowAge:SetValue(string.format("%.2f hours", age / 3600)) end
    end))
end
local flingAllTarget, flingAllTime = nil, 0

-- Estado del golpe por cercanía (Fling All sin giro)
local flingKickHome, flingKickTarget, flingKickStart = nil, nil, 0
local flingKickCooldown = setmetatable({}, { __mode = "k" })   -- [Player] = os.clock() hasta el que se ignora

-- Patada de Fling All: el empuje real lo da el giro fisico, pero se OCULTA: antes de dibujar cada
-- frame se restaura tu orientacion (solo rotacion, misma posicion), asi en pantalla ves la
-- animacion de patada y no el giro.
table.insert(S.Connections, RunService.RenderStepped:Connect(function()
    local face = State.flingKickFace
    if not face then return end
    if not S.FlingAllActive or not flingKickTarget or State.flingHideOff or S.FlingAllHideSpin == false then State.flingKickFace = nil; return end
    local hrp = getHRP()
    if hrp then hrp.CFrame = CFrame.new(hrp.Position) * face end
end))

-- Golpe "sin giro": te pega al objetivo SOLO en posición (no copia su rotación), mirando hacia él y
-- siempre derecho. El impacto sale de la velocidad LINEAL (hacia el objetivo y hacia arriba); la
-- velocidad angular queda en 0 para que tu personaje no gire y se vea la animación de patada.
-- Una posicion es segura si es un numero real, no esta absurdamente lejos y no esta cerca del vacio.
-- (Teletransportarte a un objetivo que ya salio volando / cayo al vacio / tiene NaN te mata al instante.)
local function flingPosIsSafe(p)
    if p ~= p or p.Magnitude > 100000 then return false end
    return p.Y > (Workspace.FallenPartsDestroyHeight + 80)
end

local function flingKickAt(myHRP, targetHRP, behindStuds)
    local power = tonumber(S.FlingKickPower) or 25000
    local tp = targetHRP.Position
    local pos = (targetHRP.CFrame * CFrame.new(0, 0, behindStuds)).Position
    if not flingPosIsSafe(pos) or not flingPosIsSafe(tp) then return end
    State.flingKickTargetName = targetHRP.Parent and targetHRP.Parent.Name or "?"
    local flatDir = Vector3.new(tp.X - pos.X, 0, tp.Z - pos.Z)
    if flatDir.Magnitude < 0.05 then
        local lv = myHRP.CFrame.LookVector
        flatDir = Vector3.new(lv.X, 0, lv.Z)
        if flatDir.Magnitude < 0.05 then flatDir = Vector3.new(0, 0, -1) end
    end
    flatDir = flatDir.Unit
    myHRP.CFrame = CFrame.lookAt(pos, pos + flatDir)   -- solo yaw, nunca inclinado
    myHRP.AssemblyLinearVelocity = flatDir * (power * 0.5) + Vector3.new(0, power, 0)
    myHRP.AssemblyAngularVelocity = Vector3.zero
    State.flingKickPulse = os.clock()   -- marca el pulso: el RenderStepped de abajo lo anula antes de que la fisica te mueva
end

-- Golpe de Fling All: UN SOLO impacto real por acercamiento (no un bucle de varios frames
-- como antes). El lanzamiento de verdad en Roblox necesita que, por un instante, tu HRP se
-- solape con el del objetivo a mucha velocidad (asi el motor de fisica los separa a los dos
-- de golpe); por eso SI se solapa un instante, pero solo UNA vez y se deshace solo enseguida:
-- se guarda tu sitio, se hace el golpe, y a los ~0.12s vuelves exactamente a donde estabas con
-- tu velocidad en cero, pase lo que pase. Asi no te quedas acumulando velocidad ni cayendo.
local function flingAllProximityKick(myHRP, targetHRP)
    local power = math.clamp(tonumber(S.FlingKickPower) or 25000, 4000, 60000)
    local tp = targetHRP.Position
    local flat = Vector3.new(tp.X - myHRP.Position.X, 0, tp.Z - myHRP.Position.Z)
    if flat.Magnitude < 0.05 then flat = myHRP.CFrame.LookVector end
    flat = Vector3.new(flat.X, 0, flat.Z)
    if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
    flat = flat.Unit

    local home = myHRP.CFrame
    local pos = (targetHRP.CFrame * CFrame.new(0, 0, 0.6)).Position
    if not flingPosIsSafe(pos) or not flingPosIsSafe(tp) then return end

    myHRP.CFrame = CFrame.lookAt(pos, pos + flat)
    myHRP.AssemblyLinearVelocity = flat * (power * 0.5) + Vector3.new(0, power, 0)
    myHRP.AssemblyAngularVelocity = Vector3.zero
    pcall(function()
        targetHRP.AssemblyLinearVelocity = flat * (power * 0.9) + Vector3.new(0, power * 1.1, 0)
    end)
    State.flingKickPulse = os.clock()
    State.flingKickTargetName = targetHRP.Parent and targetHRP.Parent.Name or "?"
    if VH.triggerFlingKick then pcall(VH.triggerFlingKick) end

    -- Pase lo que pase (anti-cheat, caida, lo que sea), a los ~0.12s te devuelve a tu sitio
    -- con la velocidad en cero. Esto es lo que evita que te quedes volando/cayendo.
    task.delay(0.12, function()
        if not myHRP or not myHRP.Parent then return end
        pcall(function()
            myHRP.CFrame = home
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
        end)
    end)
end

-- Anti-muerte del golpe: el impacto sale de la velocidad que se ENVIA (como en Walk Fling), pero tu personaje
-- no debe integrarla. Se anula antes del siguiente paso de fisica, asi no sales disparado ni acumulas
-- velocidad enorme (lo que dispara muertes por caida/anticheat). Se puede apagar en las opciones de Fling All.
table.insert(S.Connections, RunService.RenderStepped:Connect(function()
    if S.FlingSafeKick == false then return end
    local pulse = State.flingKickPulse
    if not pulse or (os.clock() - pulse) > 0.1 then return end
    if not (S.FlingAllActive or S.FlingActive) then return end
    local hrp = getHRP()
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end))
local lastFireTouchTime = 0
local wasSelfFling = false
local function releaseSelfFling()
    wasSelfFling = false
    local hrp = getHRP()
    if hrp then
        if flingKickHome then
            -- Estabas en medio de un golpe: vuelve a donde estabas y quita TODA la velocidad.
            hrp.CFrame = flingKickHome
            flingKickHome, flingKickTarget = nil, nil
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            return
        end
        hrp.AssemblyAngularVelocity = Vector3.zero
        local v = hrp.AssemblyLinearVelocity
        hrp.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
    end
end
Utils.registerCleanup("SelfFling", releaseSelfFling)

function State.releaseWallRun()
    local hum = State.wallHum
    State.wasWallRunning, State.wallHum = false, nil
    if hum and hum.Parent and hum.PlatformStand and not S.Fly and not S.FlyBypass and not S.AirSwim and not S.HeadSitActive then
        hum.PlatformStand = State.wallPrevious
    end
end
Utils.registerCleanup("WallRun", State.releaseWallRun)

State.changedAnchors = setmetatable({}, {__mode = "k"})
function State.releaseAnchors()
    for part in pairs(State.changedAnchors) do
        if State.anchorCharacter and part:IsDescendantOf(State.anchorCharacter) then part.Anchored = true end
    end
    table.clear(State.changedAnchors)
    State.anchorCharacter = nil
end
Utils.registerCleanup("AntiAnchor", State.releaseAnchors)

local autoInteractPrompts = setmetatable({}, { __mode = "k" })
local autoInteractConn = nil
local autoInteractToken = 0
local autoInteractActive = false

local function stopAutoInteractCache()
    autoInteractActive = false
    autoInteractToken = autoInteractToken + 1
    if autoInteractConn then
        pcall(function() autoInteractConn:Disconnect() end)
        autoInteractConn = nil
    end
    autoInteractPrompts = setmetatable({}, { __mode = "k" })
end

local function startAutoInteractCache()
    stopAutoInteractCache()
    autoInteractActive = true
    local myToken = autoInteractToken
    if Workspace then
        autoInteractConn = Workspace.DescendantAdded:Connect(function(desc)
            if autoInteractActive and autoInteractToken == myToken and desc.ClassName == "ProximityPrompt" then
                autoInteractPrompts[desc] = true
            end
        end)
        task.spawn(function()
            local stack = Workspace:GetChildren()
            local sp = #stack
            local steps = 0
            local sliceStart = os.clock()
            while sp > 0 do
                if not autoInteractActive or autoInteractToken ~= myToken or not State.uiRunning then return end
                local node = stack[sp]
                stack[sp] = nil
                sp = sp - 1
                if node and node.Parent and not node:IsA("Terrain") then
                    if node.ClassName == "ProximityPrompt" then
                        autoInteractPrompts[node] = true
                    else
                        local children = node:GetChildren()
                        for i = 1, #children do
                            sp = sp + 1
                            stack[sp] = children[i]
                        end
                    end
                end
                steps = steps + 1
                if steps % 128 == 0 and (os.clock() - sliceStart) >= 0.0015 then
                    RunService.Heartbeat:Wait()
                    sliceStart = os.clock()
                end
            end
        end)
    end
end
if Utils.registerCleanup then
    Utils.registerCleanup("AutoInteractCache", stopAutoInteractCache)
end

local function getNextFlingAllTarget(currentTarget)
    local candidates = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso") or p.Character.PrimaryPart
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then table.insert(candidates, p) end
        end
    end
    if #candidates == 0 then return nil end
    local currentIndex = 0
    if currentTarget then for idx, p in ipairs(candidates) do if p == currentTarget then currentIndex = idx; break end end end
    local nextIndex = currentIndex + 1
    if nextIndex > #candidates then nextIndex = 1 end
    return candidates[nextIndex]
end

local lastCameraYaw = nil

local lastSpectateUpdate, lastSpectateTarget = 0, nil
table.insert(S.Connections, RunService.Heartbeat:Connect(function(dt)
    if not State.uiRunning then return end
    pcall(function()
        if Utils and Utils.syncRobloxNametagVisibility then
            pcall(Utils.syncRobloxNametagVisibility)
        end
    end)

    local myChar = getChar(); local myHRP = getHRP(); local myHum = getHum()

    local currentCameraCFrame = Camera.CFrame
    local _, currentYaw, _ = currentCameraCFrame:ToEulerAnglesYXZ()
    local deltaYaw = 0
    if lastCameraYaw then
        deltaYaw = currentYaw - lastCameraYaw
        if deltaYaw > math.pi then deltaYaw = deltaYaw - 2 * math.pi
        elseif deltaYaw < -math.pi then deltaYaw = deltaYaw + 2 * math.pi
        end
    end
    lastCameraYaw = currentYaw

    if not S.AntiAnchor or State.anchorCharacter ~= myChar or S.GhostMode then
        if State.anchorCharacter then State.releaseAnchors() end
    end
    if S.AntiAnchor and not S.GhostMode and myChar then
        State.anchorCharacter = myChar
        for _, part in ipairs(myChar:GetDescendants()) do
            if part:IsA("BasePart") and part.Anchored then
                State.changedAnchors[part] = true
                part.Anchored = false
            end
        end
    end
    if S.AntiSit and not S.DriftActive and myHum and myHum.Sit then pcall(function() myHum.Sit = false end) end
    if S.NoRecoil and myHum then pcall(function() myHum.CameraOffset = Vector3.zero end) end
    if S.Fly then pcall(updateFlyVelocity) end
    if Utils.flyCarryHeartbeat then pcall(Utils.flyCarryHeartbeat) end
    if Utils.vehicleFlyStep then pcall(Utils.vehicleFlyStep) end

    if S.InstantRespawn and myHum and myHum.Health <= 0 and Utils.requestRespawnOnce then Utils.requestRespawnOnce(myHum) end

    if S.FlyBypass and (S.FlyBypassVersion == "V1") and myHum and myHRP then
        myHum.PlatformStand = true
        pcall(function()
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
        end)
        if myHRP:FindFirstChild("VoidBypassFly") then myHRP.VoidBypassFly:Destroy() end
        if myHRP:FindFirstChild("VoidBypassBG") then myHRP.VoidBypassBG:Destroy() end

        local speed = S.FlySpeed or 60
        local moveDir = Vector3.zero
        local cameraCF = Camera.CFrame
        local lookVec = cameraCF.LookVector
        local rightVec = cameraCF.RightVector

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + lookVec end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - lookVec end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - rightVec end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + rightVec end
        if moveDir.Magnitude == 0 and myHum and myHum.MoveDirection.Magnitude > 0.05 then
            local flatLook = Vector3.new(lookVec.X, 0, lookVec.Z)
            local flatRight = Vector3.new(rightVec.X, 0, rightVec.Z)
            if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
                moveDir = (lookVec * myHum.MoveDirection:Dot(flatLook.Unit)) + (rightVec * myHum.MoveDirection:Dot(flatRight.Unit))
            end
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or State.mobileFlyUp then moveDir = moveDir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or State.mobileFlyDown then moveDir = moveDir - Vector3.new(0, 1, 0) end
        if Utils.setFlightAnimationState then
            Utils.setFlightAnimationState(myChar, myHum, moveDir.Magnitude > 0.05, UserInputService:IsKeyDown(Enum.KeyCode.LeftShift))
        end

        local frameDelta = dt or 0.016
        if moveDir.Magnitude > 0 then
            moveDir = moveDir.Unit
            local newPos = myHRP.Position + (moveDir * (speed * frameDelta))
            myHRP.CFrame = CFrame.new(newPos, newPos + lookVec)
        else
            myHRP.CFrame = CFrame.new(myHRP.Position, myHRP.Position + lookVec)
        end
    elseif not S.FlyBypass and myHRP then
        if myHRP:FindFirstChild("VoidBypassFly") then myHRP.VoidBypassFly:Destroy() end
        if myHRP:FindFirstChild("VoidBypassBG") then myHRP.VoidBypassBG:Destroy() end
        if not S.Fly then
            if myHRP:FindFirstChild("VoidFlyBV") then myHRP.VoidFlyBV:Destroy() end
            if myHRP:FindFirstChild("VoidFlyBG") then myHRP.VoidFlyBG:Destroy() end
        end
    end

    pcall(function()
        if State.updateClimb and (S.Climb or State.wasClimbing) then
            State.updateClimb(myChar, myHRP, myHum)
        end
    end)

    pcall(function()
        if State.wallHum and State.wallHum ~= myHum then State.releaseWallRun() end
        if S.WallRun and myChar and myHRP and myHum and not S.Fly and not S.FlyBypass
            and not State.isBindingKey and not UserInputService:GetFocusedTextBox() then
            local flatMove = Vector3.new(myHum.MoveDirection.X, 0, myHum.MoveDirection.Z)
            local stickForward = (flatMove.Magnitude > 0.15) and (myHRP.CFrame.LookVector:Dot(flatMove.Unit) > 0.20)
            if (UserInputService:IsKeyDown(Enum.KeyCode.W) or stickForward) and myHum.FloorMaterial == Enum.Material.Air then
                local rayParams = RaycastParams.new(); rayParams.FilterType = Enum.RaycastFilterType.Exclude; rayParams.FilterDescendantsInstances = {myChar}
                local rightRay = Workspace:Raycast(myHRP.Position, myHRP.CFrame.RightVector * 3, rayParams)
                local leftRay = Workspace:Raycast(myHRP.Position, -myHRP.CFrame.RightVector * 3, rayParams)
                if rightRay or leftRay then
                    if not State.wallHum then State.wallHum, State.wallPrevious = myHum, myHum.PlatformStand end
                    myHum.PlatformStand = true
                    local upVel = Vector3.new(0, 5, 0)
                    local fwdVel = myHRP.CFrame.LookVector * 25
                    myHRP.AssemblyLinearVelocity = Vector3.new(fwdVel.X, upVel.Y, fwdVel.Z)
                    State.wasWallRunning = true
                else
                    if State.wasWallRunning then
                        State.releaseWallRun()
                        myHRP.AssemblyLinearVelocity = (myHRP.CFrame.LookVector * 15) + Vector3.new(0, 40, 0)
                        myHum:ChangeState(Enum.HumanoidStateType.Jumping)
                    end
                end
            elseif State.wallHum then
                State.releaseWallRun()
            end
        elseif State.wallHum then
            State.releaseWallRun()
        end
    end)

    pcall(function()
        if myHum then
            if not S.DriftActive then
                local isSprinting = (S.SprintEnabled and State.shiftSprintHeld) or State.mobileSprintHold
                if isSprinting then
                    Utils.updateSprint(myHum)
                else
                    Utils.releaseSprint()
                    if S.ForceWalkSpeed then myHum.WalkSpeed = S.WalkSpeed end
                end
            end
            if S.ForceJumpPower then myHum.UseJumpPower = true; myHum.JumpPower = S.JumpPower end
        end
    end)

    pcall(function()
        if S.BHop and myHRP and myHum then
            if bhopRoot ~= myHRP then
                resetBHopSurface()
                bhopRoot = myHRP
                bhopOrigProps = myHRP.CustomPhysicalProperties
                local props = bhopOrigProps or myHRP.CurrentPhysicalProperties
                bhopSlipProps = PhysicalProperties.new(props.Density, bhopLowFriction, props.Elasticity, 100, props.ElasticityWeight)
            end
            local horizVel = myHRP.Velocity * Vector3.new(1, 0, 1)
            local hzSpeedNow = horizVel.Magnitude

            if hzSpeedNow < bhopLastHzSpeed * 0.5 and bhopLastHzSpeed > bhopBaseSpeed * 1.5 then
                bhopCurrSpeed = bhopBaseSpeed
                myHum.WalkSpeed = bhopBaseSpeed
                bhopSliding = false
                myHRP.CustomPhysicalProperties = bhopOrigProps
            end
            bhopLastHzSpeed = hzSpeedNow

            if S.BHopAutoStrafe and myHum.FloorMaterial == Enum.Material.Air and myHum.MoveDirection.Magnitude > 0 then
                local airAccel = 20
                local wishDir = myHum.MoveDirection.Unit
                local projSpeed = horizVel:Dot(wishDir)
                local addSpeed = airAccel - projSpeed
                if addSpeed > 0 then
                    local accelSpeed = math.min(addSpeed, airAccel * dt)
                    horizVel = horizVel + wishDir * accelSpeed
                end
                myHRP.Velocity = Vector3.new(horizVel.X, myHRP.Velocity.Y, horizVel.Z)
            end

            if myHum.MoveDirection.Magnitude > 0 then
                bhopLastDir = myHum.MoveDirection.Unit
                bhopSliding = false
                myHRP.CustomPhysicalProperties = bhopOrigProps
            elseif myHum.MoveDirection.Magnitude == 0 and bhopCurrSpeed > bhopBaseSpeed then
                if not bhopSliding then
                    bhopSliding = true
                    myHRP.CustomPhysicalProperties = bhopSlipProps
                    myHRP.Velocity = Vector3.new(bhopLastDir.X * bhopCurrSpeed, myHRP.Velocity.Y, bhopLastDir.Z * bhopCurrSpeed)
                end

                bhopCurrSpeed = math.max(bhopBaseSpeed, bhopCurrSpeed - bhopDecelRate * dt)
                myHum.WalkSpeed = bhopCurrSpeed

                local velHz = myHRP.Velocity * Vector3.new(1, 0, 1)
                if velHz.Magnitude > bhopBaseSpeed then
                    myHRP.Velocity = Vector3.new(bhopLastDir.X * bhopCurrSpeed, myHRP.Velocity.Y, bhopLastDir.Z * bhopCurrSpeed)
                else
                    bhopSliding = false
                    myHRP.CustomPhysicalProperties = bhopOrigProps
                    myHum.WalkSpeed = bhopBaseSpeed
                    bhopCurrSpeed = bhopBaseSpeed
                end
            else
                myHum.WalkSpeed = bhopCurrSpeed
            end
        else
            if bhopRoot then resetBHopSurface() end
        end
    end)

    pcall(function()
        if S.AirWalk then
            if myHRP then
                local vSpeed = S.AirWalkVerticalSpeed or 10
                local deltaY = vSpeed * (dt or (1 / 60))
                if not S.AirWalkPlat or not S.AirWalkPlat.Parent then
                    local plat = Instance.new("Part")
                    plat.Name = "VoidAirWalkPlat"
                    plat.Size = Vector3.new(10, 1, 10)
                    plat.Anchored = true
                    plat.CanCollide = true
                    plat.Transparency = 1
                    plat.Parent = Workspace
                    local initY = myHRP.Position.Y - 3.5
                    plat.CFrame = CFrame.new(myHRP.Position.X, initY, myHRP.Position.Z)
                    S.AirWalkPlat = plat
                else
                    local targetY = S.AirWalkPlat.Position.Y
                    local airUp = UserInputService:IsKeyDown(Enum.KeyCode.Space) or State.mobileFlyUp
                    local airDn = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or State.mobileFlyDown
                    if airUp then
                        targetY = targetY + deltaY
                    elseif airDn then
                        targetY = targetY - deltaY
                    end
                    if math.abs(myHRP.Position.Y - targetY) > 50 and not airUp and not airDn then
                        targetY = myHRP.Position.Y - 3.5
                    end
                    S.AirWalkPlat.CFrame = CFrame.new(myHRP.Position.X, targetY, myHRP.Position.Z)
                end
            end
        else
            if S.AirWalkPlat then
                pcall(function() S.AirWalkPlat:Destroy() end)
                S.AirWalkPlat = nil
            end
        end
    end)

    pcall(function()
        if S.WaterWalk and myHRP and myChar then
            if not S.WaterRaycastParams then S.WaterRaycastParams = RaycastParams.new(); S.WaterRaycastParams.FilterType = Enum.RaycastFilterType.Exclude; S.WaterRaycastParams.IgnoreWater = false end
            S.WaterRaycastParams.FilterDescendantsInstances = {myChar, S.WaterPlat}
            local raycastResult = Workspace:Raycast(myHRP.Position + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), S.WaterRaycastParams)
            if raycastResult and raycastResult.Material == Enum.Material.Water then
                if not S.WaterPlat then local plat = Instance.new("Part"); plat.Name = "VoidWaterPlat"; plat.Size = Vector3.new(100, 1, 100); plat.Anchored = true; plat.Transparency = 1; plat.CanCollide = true; plat.Parent = Workspace; S.WaterPlat = plat end
                S.WaterPlat.CFrame = CFrame.new(myHRP.Position.X, raycastResult.Position.Y - 0.5, myHRP.Position.Z)
            else
                if S.WaterPlat then S.WaterPlat:Destroy(); S.WaterPlat = nil end
            end
        else
            if S.WaterPlat then S.WaterPlat:Destroy(); S.WaterPlat = nil end
        end
    end)

    pcall(function()
        if S.AntiVoid and myHRP and myHum and myHum.Health > 0 then
            local isGrounded = (myHum.FloorMaterial ~= Enum.Material.Air) and math.abs(myHRP.AssemblyLinearVelocity.Y) < 3
            if isGrounded and myHRP.Position.Y > (S.AntiVoidY or -500) then
                S.LastSafePosition = myHRP.CFrame
            elseif myHRP.Position.Y <= (S.AntiVoidY or -500) then
                if not S.LastAntiVoidTime or (tick() - S.LastAntiVoidTime) > 1.2 then
                    S.LastAntiVoidTime = tick()
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    myHRP.AssemblyAngularVelocity = Vector3.zero
                    if typeof(S.LastSafePosition) == "CFrame" and S.LastSafePosition.Position.Y > (S.AntiVoidY or -500) then
                        myHRP.CFrame = S.LastSafePosition + Vector3.new(0, 3, 0)
                    else
                        myHRP.CFrame = CFrame.new(myHRP.Position.X, (S.AntiVoidY or -500) + 40, myHRP.Position.Z)
                    end
                    notify("Anti-Void pulled you back to safety!", Color3.fromRGB(218, 170, 42))
                end
            end
        end
    end)

    pcall(function()
        if S.FollowActive and S.FollowTarget and S.FollowTarget == State.currentSpectateTarget and not State.activeTeleportTween then
            local tgtHRP = S.FollowTarget.Character and (S.FollowTarget.Character:FindFirstChild("HumanoidRootPart") or S.FollowTarget.Character:FindFirstChild("Torso") or S.FollowTarget.Character.PrimaryPart)
            if tgtHRP then teleportToHRP(tgtHRP) end
        end
    end)

    if S.GravityEnabled and State.applyGravity then State.applyGravity() end

    pcall(function()
        if S.FullBright then
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            Lighting.ClockTime = 14
        elseif S.TimeCycle then
            S.TimeOfDay = ((S.TimeOfDay or Lighting.ClockTime) + dt * S.TimeCycleSpeed * 0.1) % 24
            Lighting.ClockTime = S.TimeOfDay
        end
    end)

    pcall(function() if S.Spin and myHRP then myHRP.CFrame = myHRP.CFrame * CFrame.Angles(0, math.rad(S.SpinSpeed) * math.min(dt, 0.1) * 60, 0) end end)

    pcall(function()
        if S.AutoInteract and myHRP then
            if State.isBindingKey or UserInputService:GetFocusedTextBox() then return end
            if not autoInteractActive then
                startAutoInteractCache()
            end
            local now = tick()
            if not State.lastAutoInteractTick or (now - State.lastAutoInteractTick) >= 0.1 then
                State.lastAutoInteractTick = now
                local radius = S.AutoInteractRadius or 15
                local myPos = myHRP.Position
                for prompt, _ in pairs(autoInteractPrompts) do
                    if not prompt or not prompt.Parent then
                        autoInteractPrompts[prompt] = nil
                    elseif prompt.Enabled then
                        local pParent = prompt.Parent
                        local pos = nil
                        if pParent:IsA("BasePart") then
                            pos = pParent.Position
                        elseif pParent:IsA("Attachment") then
                            pos = pParent.WorldPosition
                        end
                        if pos and (myPos - pos).Magnitude <= radius then
                            pcall(fireproximityprompt, prompt)
                        end
                    end
                end
            end
        elseif autoInteractActive then
            stopAutoInteractCache()
        end
    end)

    pcall(function()
        if S.FireTouchinterestsActive and myHRP then
            local now = tick()
            if now - lastFireTouchTime >= 0.3 then
                lastFireTouchTime = now
                local filter = (S.FireTouchFilter or ""):lower()
                local maxDist = S.FireTouchDistance or 100
                for _, descendant in ipairs(Workspace:GetDescendants()) do
                    if descendant:IsA("TouchTransmitter") then
                        local part = descendant.Parent
                        if part and part:IsA("BasePart") then
                            local matches = (filter == "") or part.Name:lower():find(filter, 1, true)
                            if matches then
                                local dist = (part.Position - myHRP.Position).Magnitude
                                if dist <= maxDist then
                                    task.spawn(function()
                                        firetouchinterest(myHRP, part, 0)
                                        task.wait(0.01)
                                        firetouchinterest(myHRP, part, 1)
                                    end)
                                end
                            end
                        end
                    end
                end
            end
        end
    end)

    pcall(function()
        if S.ToolMagnet and myHRP and not State.isBindingKey and not UserInputService:GetFocusedTextBox() then
            local now = tick()
            if not State.lastToolMagnetTick or (now - State.lastToolMagnetTick) >= 0.2 then
                State.lastToolMagnetTick = now
                for _, item in ipairs(Workspace:GetDescendants()) do
                    if item:IsA("Tool") and item.Parent == Workspace and item:FindFirstChild("Handle") then item.Handle.CFrame = myHRP.CFrame end
                end
            end
        end
    end)

    pcall(function()
        if S.AutoJump and myHum and myHRP and not State.isBindingKey and not UserInputService:GetFocusedTextBox() and myHum.FloorMaterial ~= Enum.Material.Air then
            local edgeRay = Ray.new(myHRP.Position + (myHRP.CFrame.LookVector * 2), Vector3.new(0, -5, 0))
            local hit = Workspace:FindPartOnRay(edgeRay, myChar)
            if not hit then myHum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end)

    pcall(function()
        if S.KillAura and myChar and myHRP then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool and tool:FindFirstChild("Handle") then
                for _, p in ipairs(Players:GetPlayers()) do
                    local root = p.Character and (p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso") or p.Character.PrimaryPart)
                    if p ~= LP and p.Character and root and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
                        if (root.Position - myHRP.Position).Magnitude <= S.KillAuraRange then
                            firetouchinterest(tool.Handle, root, 0); firetouchinterest(tool.Handle, root, 1)
                        end
                    end
                end
            end
        end
    end)

    pcall(function()
        local targetPlayer = State.currentSpectateTarget
        if targetPlayer == lastSpectateTarget and (not targetPlayer or os.clock() - lastSpectateUpdate < 0.15) then return end
        lastSpectateTarget, lastSpectateUpdate = targetPlayer, os.clock()
        if targetPlayer then
            if not targetPlayer.Parent then
                if Utils.resetCameraToSelf then Utils.resetCameraToSelf() end
                specNameRow:SetValue("--"); specHpRow:SetValue("--"); specTeamRow:SetValue("--")
            else
                local targetChar = targetPlayer.Character
                local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
                local teamCol = targetPlayer.Team and targetPlayer.Team.TeamColor.Color or Color3.fromRGB(200, 200, 200)
                local teamName = (targetPlayer.Team and targetPlayer.Team.Name) or "Neutral"
                specNameRow:SetValue(targetPlayer.DisplayName); specNameRow:SetColor(teamCol)
                if targetHum then
                    specHpRow:SetValue(string.format("%d HP / %d", math.floor(targetHum.Health), math.floor(targetHum.MaxHealth)))
                    if State.spectateHudSubLabel and State.spectateHudSubLabel.Parent then
                        State.spectateHudSubLabel.Text = string.format("@%s • %d/%d HP • %s", targetPlayer.Name, math.floor(targetHum.Health), math.floor(targetHum.MaxHealth), teamName)
                    end
                else
                    specHpRow:SetValue("Spawning...")
                end
                specTeamRow:SetValue(teamName)
            end
        else
            specNameRow:SetColor(Color3.new(1, 1, 1))
            specNameRow:SetValue("--"); specHpRow:SetValue("--"); specTeamRow:SetValue("--")
        end
    end)

    pcall(function() if S.HUDCoords and myHRP then local pos = myHRP.Position; hudCoords.Text = string.format("XYZ: %.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z) end end)

    pcall(function()
        if S.FlingActive and S.FlingTarget and myHRP then
            wasSelfFling = false
            if not S.FlingTarget:IsDescendantOf(Players) then
                S.FlingActive = false
                local mod = moduleButtons and moduleButtons["Fling Player"]
                if mod and mod.SetActive then mod.SetActive(false) end
                notify("Fling target left the game!", Color3.fromRGB(218, 38, 38))
            else
                local targetChar = S.FlingTarget.Character
                local targetHRP = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Torso") or targetChar.PrimaryPart)
                local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
                if targetHRP and targetHum and targetHum.Health > 0 then
                    if S.FlingSpinless ~= false then
                        flingKickAt(myHRP, targetHRP, 0.5)
                    else
                        myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 0, 0.5)
                        myHRP.AssemblyLinearVelocity = Vector3.new(0, 25000, 0)
                        myHRP.AssemblyAngularVelocity = Vector3.new(0, 75000, 0)
                    end
                else
                    if S.FlingContinuous ~= false then
                        myHRP.AssemblyLinearVelocity = Vector3.zero
                        myHRP.AssemblyAngularVelocity = Vector3.zero
                    else
                        S.FlingActive = false
                        local mod = moduleButtons and moduleButtons["Fling Player"]
                        if mod and mod.SetActive then mod.SetActive(false) end
                        notify("Fling target lost or dead!", Color3.fromRGB(218, 38, 38))
                    end
                end
            end
        elseif S.FlingAllActive and myHRP then
            -- Fling All por cercania. Al acercarte a alguien (dentro del alcance) te pegas a el unos
            -- ~0.4s (solapando su HRP, que es lo que de verdad lo lanza), y luego VUELVES a tu sitio.
            --  * Modo giro (por defecto): tu personaje gira a toda velocidad.
            --  * Modo patada (Impacto sin giro / Animacion de patada): sin giro, con la animacion.
            local now = os.clock()
            local kickMode = S.FlingAllSpinless == true or S.FlingAllAnim == true
            local reach = tonumber(S.FlingReach) or 9
            local function getHRPOf(plr)
                local c = plr and plr.Character
                return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart), c and c:FindFirstChildOfClass("Humanoid")
            end
            local function endHit(cooldown)
                -- Ya NO te devuelve a ningun sitio: te quedas donde estas (tu te acercaste).
                if flingKickTarget then flingKickCooldown[flingKickTarget] = now + cooldown end
                flingKickHome, flingKickTarget = nil, nil
                State.flingKickFace = nil
                wasSelfFling = false
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
            end
            -- SIN teletransporte ni lunge: tu te acercas caminando; el golpe solo se activa cuando
            -- ya estas pegado (CONTACT studs) y nunca mueve tu CFrame.
            local CONTACT = 4.5
            local function groundSpring()
                local rp = RaycastParams.new()
                rp.FilterType = Enum.RaycastFilterType.Exclude
                rp.FilterDescendantsInstances = {myChar}
                local floorHit = Workspace:Raycast(myHRP.Position + Vector3.new(0, 3, 0), Vector3.new(0, -80, 0), rp)
                if floorHit then
                    return math.clamp(((floorHit.Position.Y + 3) - myHRP.Position.Y) * 25, -80, 80)
                end
                return -25
            end
            local function limitedHoriz(vy)
                if S.Fly or S.FlyBypass then return end   -- volando: el fly maneja tu movimiento
                local v = myHRP.AssemblyLinearVelocity
                local h = Vector3.new(v.X, 0, v.Z)
                local maxH = math.max((myHum and myHum.WalkSpeed or 16) * 1.5, 30)
                if h.Magnitude > maxH then h = h.Unit * maxH end
                myHRP.AssemblyLinearVelocity = Vector3.new(h.X, vy, h.Z)
            end
            local function hit(tHRP)
                local tp, mp = tHRP.Position, myHRP.Position
                local flat = Vector3.new(tp.X - mp.X, 0, tp.Z - mp.Z)
                if flat.Magnitude < 0.05 then flat = myHRP.CFrame.LookVector; flat = Vector3.new(flat.X, 0, flat.Z) end
                if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
                flat = flat.Unit
                State.flingKickTargetName = tHRP.Parent and tHRP.Parent.Name or "?"
                local power = math.clamp(tonumber(S.FlingKickPower) or 25000, 4000, 60000)
                -- Patada y giro usan la MISMA fisica (giro real pegado al piso, sin tocar tu velocidad
                -- al caminar: lo de antes te mataba). La patada solo la aplica durante el golpe
                -- (~0.5s) mientras suena la animacion; el giro, mientras alguien se acerca.
                limitedHoriz(groundSpring())
                myHRP.AssemblyAngularVelocity = Vector3.new(0, S.FlingAllSpin or 60000, 0)
                if kickMode and not State.flingHideOff and S.FlingAllHideSpin ~= false then
                    State.flingKickFace = CFrame.lookAt(Vector3.zero, flat)
                    -- tambien aqui (despues de la fisica): lo que se replica sale mirando al objetivo
                    myHRP.CFrame = CFrame.new(myHRP.Position) * State.flingKickFace
                end
                State.flingLastPos = myHRP.Position
            end

            -- Si el juego te teletransporta mientras ocultamos el giro (anti-tp, mapas de lobby...),
            -- se desactiva solo el ocultar-giro y la patada sigue como giro normal con animacion.
            if flingKickTarget and State.flingLastPos and (myHRP.Position - State.flingLastPos).Magnitude > 25 then
                State.flingHideOff = true
                State.flingKickFace = nil
                endHit(3)
                State.flingLastPos = nil
            end
            if flingKickTarget then
                local tHRP, tHum = getHRPOf(flingKickTarget)
                local alive = tHRP and tHum and tHum.Health > 0 and flingKickTarget.Parent
                if not alive or (now - flingKickStart) > (tonumber(S.FlingKickTime) or 0.5) or tHRP.AssemblyLinearVelocity.Magnitude > 140
                    or (tHRP.Position - myHRP.Position).Magnitude > CONTACT + 4 then
                    endHit(2)
                else
                    hit(tHRP)
                end
            else
                local bestPlayer, bestHRP, bestDist
                local anyNear = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP then
                        local hrp2, hum2 = getHRPOf(p)
                        if hrp2 and hum2 and hum2.Health > 0 then
                            local d = (hrp2.Position - myHRP.Position).Magnitude
                            if d <= reach * 3 then anyNear = true end
                            if d <= CONTACT and (flingKickCooldown[p] or 0) <= now and flingPosIsSafe(hrp2.Position)
                                and (not bestDist or d < bestDist) then
                                bestPlayer, bestHRP, bestDist = p, hrp2, d
                            end
                        end
                    end
                end
                if bestPlayer then
                    flingKickHome = nil
                    flingKickTarget, flingKickStart = bestPlayer, now
                    wasSelfFling = true
                    if kickMode and S.FlingAllAnim == true and VH.triggerFlingKick then pcall(VH.triggerFlingKick) end
                    hit(bestHRP)
                elseif not kickMode and anyNear then
                    -- Alguien se acerca: gira a tope (sin ganar altura) para estar listo.
                    wasSelfFling = true
                    limitedHoriz(groundSpring())
                    myHRP.AssemblyAngularVelocity = Vector3.new(0, S.FlingAllSpin or 60000, 0)
                elseif wasSelfFling then
                    releaseSelfFling()
                end
            end
        elseif wasSelfFling then
            releaseSelfFling()
        end
    end)
end))

task.spawn(function()
    local movelFling = 0.1
    local wasWalkFling = false
    while State.uiRunning do
        RunService.Heartbeat:Wait()
        if S.WalkFling and State.uiRunning then
            local character = LP.Character
            local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character.PrimaryPart)
            local hum = character and character:FindFirstChildOfClass("Humanoid")

            while State.uiRunning and S.WalkFling and not (character and character.Parent and root and root.Parent and hum and hum.Health > 0) do
                RunService.Heartbeat:Wait()
                character = LP.Character
                root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character.PrimaryPart)
                hum = character and character:FindFirstChildOfClass("Humanoid")
            end

            if S.WalkFling and State.uiRunning and character and character.Parent and root and root.Parent and hum and hum.Health > 0 then
                if not wasWalkFling then
                    wasWalkFling = true
                    if not State.walkFlingPreviousSpeed and not S.ForceWalkSpeed and not S.TallAnim and not S.SprintEnabled and not S.BHop and not S.DriftActive and hum.WalkSpeed > 0 then
                        State.walkFlingPreviousSpeed = hum.WalkSpeed
                    end
                end

                local oldGyro = root:FindFirstChild("_nexosWalkFlingGyro")
                if oldGyro then pcall(function() oldGyro:Destroy() end) end

                if not S.ForceWalkSpeed and not S.TallAnim and not S.DriftActive and not (S.SprintEnabled and State.shiftSprintHeld) then
                    if S.WalkFlingSpeed and hum.WalkSpeed ~= S.WalkFlingSpeed then
                        hum.WalkSpeed = S.WalkFlingSpeed
                    end
                end

                -- Keep character upright and non-spinning (damping collision-induced angular recoil).
                if root.AssemblyAngularVelocity.Magnitude > 25 then
                    root.AssemblyAngularVelocity = Vector3.zero
                end

                local vel = root.AssemblyLinearVelocity
                if vel.Magnitude > 500 or vel.X ~= vel.X or vel.Y ~= vel.Y or vel.Z ~= vel.Z then
                    vel = Vector3.zero
                end

                root.AssemblyLinearVelocity = vel * 10000 + Vector3.new(0, 10000, 0)

                RunService.RenderStepped:Wait()
                if S.WalkFling and State.uiRunning then
                    if character and character.Parent and root and root.Parent then
                        root.AssemblyLinearVelocity = vel
                        if root.AssemblyAngularVelocity.Magnitude > 25 then
                            root.AssemblyAngularVelocity = Vector3.zero
                        end
                    end

                    RunService.Stepped:Wait()
                    if S.WalkFling and State.uiRunning then
                        if character and character.Parent and root and root.Parent then
                            root.AssemblyLinearVelocity = vel + Vector3.new(0, movelFling, 0)
                            movelFling = movelFling * -1
                        end
                    else
                        wasWalkFling = false
                        if Utils.stopWalkFling then pcall(Utils.stopWalkFling) end
                    end
                else
                    wasWalkFling = false
                    if Utils.stopWalkFling then pcall(Utils.stopWalkFling) end
                end
            end
        else
            if wasWalkFling then
                wasWalkFling = false
                if Utils.stopWalkFling then
                    pcall(Utils.stopWalkFling)
                else
                    local root = getHRP()
                    if root then
                        local g = root:FindFirstChild("_nexosWalkFlingGyro")
                        if g then pcall(function() g:Destroy() end) end
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.AssemblyAngularVelocity = Vector3.zero
                    end
                end
            end
        end
    end
end)

local wasNoclipping = false
local noclipOrigCanCollide = setmetatable({}, {__mode = "k"})
local function releaseCollisions()
    for part, original in pairs(noclipOrigCanCollide) do
        if part.Parent and not part.CanCollide then part.CanCollide = original end
    end
    table.clear(noclipOrigCanCollide)
    wasNoclipping = false
end
Utils.registerCleanup("NoclipCollision", releaseCollisions)
local lastNoclipChar = nil

table.insert(S.Connections, RunService.Stepped:Connect(function()
    if not State.uiRunning then return end
    local char = getChar()
    if char ~= lastNoclipChar then
        releaseCollisions()
        lastNoclipChar = char
    end

    local menuNoclip = (S.NoClip == true) and not S.DriftActive
    local isFlingActive = (S.WalkFling == true or S.FlingActive == true or S.FlingAllActive == true)
    local flingNoclip = isFlingActive and (S.FlingNoclip ~= false) and not S.DriftActive
    local isNoclipping = menuNoclip or flingNoclip or State.activeTeleportTween ~= nil

    if isNoclipping then
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    if noclipOrigCanCollide[p] == nil then
                        noclipOrigCanCollide[p] = p.CanCollide
                    end
                    p.CanCollide = false
                end
            end
        end
        wasNoclipping = true
    elseif wasNoclipping then
        local otherNoclipHolding = (S.FlyBypass and S.FlyBypassVersion ~= "V1" and S.FlyBypassAutoNoclip ~= false)
            or S.HeadSitActive
        if not otherNoclipHolding then releaseCollisions() end
    end
end))

local function toggleUIVisibility()
    State.uiVisible = not State.uiVisible
    if UI and UI.animateToggleUI then
        UI.animateToggleUI(State.uiVisible)
    else
        local container = UI and UI.GetMainContainer and UI.GetMainContainer()
        if not container or not container.Parent then
            local sg = UI and UI.GetScreenGui and UI.GetScreenGui()
            if sg and sg.Parent then
                container = sg:FindFirstChild("MainUIContainer")
            end
        end
        if container then
            container.Visible = State.uiVisible
            local animScale = container:FindFirstChild("AnimScale")
            if animScale then animScale.Scale = 1.0 end
        end
    end
    updateHUDArrayList()
    if UI and UI.updateMenuBlur then
        pcall(UI.updateMenuBlur)
    end
end

local function isModDisabled(...)
    if not UI or not UI.isModuleDisabled then return false end
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        if UI.isModuleDisabled(name) then return true end
    end
    return false
end

local function performClickDeletePart(target)
    if not target or isModDisabled("Click-Delete", "Click Delete") then return end
    if target.Parent and not target.Parent:FindFirstChildOfClass("Humanoid") and (not LP.Character or not target:IsDescendantOf(LP.Character)) then
        local delName = target.Name
        local s = pcall(function() target:Destroy() end)
        if not s or (target and target.Parent) then
            pcall(function() target.Parent = nil end)
        end
        if not target.Parent then
            notify("Deleted: " .. delName, Color3.fromRGB(50, 195, 75))
        else
            notify("Could not remove " .. delName, UI.PALETTE.TextMuted)
        end
    end
end

local function performClickTeleportPos(pos)
    if not pos or isModDisabled("Click-Teleport", "Click Teleport") then return end
    local hrp = getHRP(); local hum = getHum()
    if hrp then
        if hum then hum.Sit = false end
        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * hrp.CFrame.Rotation
        hrp.AssemblyLinearVelocity = Vector3.zero
        notify("Teleported!", Color3.fromRGB(50, 195, 75))
    end
end

State.triggerToggleMenu = toggleUIVisibility

State.triggerBlinkNow = function()
    if isModDisabled("Blink Teleport", "Blink") then return end
    local hrp = getHRP(); local hum = getHum()
    if hrp and hum and Camera then
        local dir
        if S.BlinkDirection == "Camera Look" then dir = Camera.CFrame.LookVector else dir = hum.MoveDirection.Magnitude > 0 and hum.MoveDirection or hrp.CFrame.LookVector end
        local targetPos = hrp.Position + dir.Unit * (S.BlinkDistance or 25)
        if not S.Fly then
            local raycastParams = RaycastParams.new(); raycastParams.FilterType = Enum.RaycastFilterType.Exclude; raycastParams.FilterDescendantsInstances = {LP.Character}
            local rayResult = Workspace:Raycast(targetPos + Vector3.new(0, 2, 0), Vector3.new(0, -15, 0), raycastParams)
            if rayResult then targetPos = Vector3.new(targetPos.X, rayResult.Position.Y + 3.0, targetPos.Z) end
        end
        hrp.CFrame = CFrame.new(targetPos) * hrp.CFrame.Rotation
        notify("Blinked forward safely!", Color3.fromRGB(50, 195, 75))
    end
end

State.triggerToggleFreecam = function()
    if State.isFreecam then
        if Utils.disableFreecam then Utils.disableFreecam() end
    elseif Utils.enableFreecam then
        Utils.enableFreecam()
    end
    notify("Freecam " .. (State.isFreecam and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
end

State.triggerToggleGhost = function()
    if isModDisabled("Ghost Mode") then return end
    local mod = moduleButtons["Ghost Mode"]
    if mod and mod.SetActive then
        mod.SetActive(not S.GhostMode)
    else
        S.GhostMode = not S.GhostMode
        if S.GhostMode then enableGhostMode() else disableGhostMode() end
    end
end

State.triggerChatMacro = function()
    if S.MacroText and S.MacroText ~= "" then
        pcall(function()
            local chatService = game:GetService("TextChatService")
            if chatService and chatService.ChatVersion == Enum.ChatVersion.TextChatService then
                local textChannel = chatService.TextChannels:FindFirstChild("RBXGeneral")
                if textChannel then textChannel:SendAsync(S.MacroText) end
            else
                local sayMsg = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
                sayMsg = sayMsg and sayMsg:FindFirstChild("SayMessageRequest")
                if sayMsg then sayMsg:FireServer(S.MacroText, "All") end
            end
        end)
        notify("Chat macro sent!", Color3.fromRGB(50, 195, 75))
    else
        notify("Set Macro Text in Settings first!", Color3.fromRGB(241, 196, 15))
    end
end

State.triggerPanicDisableAll = function()
    if UI and UI.ResetAllToggles then UI:ResetAllToggles() end
    State.mobileFlyUp = false; State.mobileFlyDown = false
    State.mobileSprintHold = false; State.mobileAimbotHold = false
    State.mobileClickTpMode = false; State.mobileClickDelMode = false
    updateHUDArrayList()
    notify("PANIC! All modules disabled.", Color3.fromRGB(218, 38, 38))
end

State.triggerGrabUserIdCrosshair = function()
    local targetPart = Mouse and Mouse.Target
    if not targetPart and Camera then
        local vp = Camera.ViewportSize
        local ray = Camera:ViewportPointToRay(vp.X * 0.5, vp.Y * 0.5)
        local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {LP.Character}
        local res = Workspace:Raycast(ray.Origin, ray.Direction * 500, rp)
        if res then targetPart = res.Instance end
    end
    local model = targetPart and targetPart:FindFirstAncestorOfClass("Model")
    local p = model and Players:GetPlayerFromCharacter(model)
    if p then
        if setclipboard then pcall(setclipboard, tostring(p.UserId)) end
        notify("Copied UserID: " .. p.UserId .. " (" .. p.DisplayName .. ")", Color3.fromRGB(50, 195, 75))
    else
        notify("Look/hover at a player first.", Color3.fromRGB(218, 38, 38))
    end
end

if UserInputService.TouchTapInWorld then
    table.insert(S.Connections, UserInputService.TouchTapInWorld:Connect(function(touchPosList, processedByUI)
        if not State.uiRunning or processedByUI or not Camera then return end
        if S.SilentAim and not isModDisabled("Silent Aim") then
            local target = getAimbotTarget()
            if target then
                task.spawn(function()
                    local oldCF = Camera.CFrame
                    Camera.CFrame = CFrame.new(oldCF.Position, target.Position)
                    RunService.RenderStepped:Wait()
                    Camera.CFrame = oldCF
                end)
            end
        end
        local isTouchMobile = UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or State.S.MobileFloatingBindsEnabled)
        local delActive = State.mobileClickDelMode or (S.ClickDelete and (S.ClickDeleteModifier == "None" or isTouchMobile))
        local tpActive = State.mobileClickTpMode or (S.ClickTeleport and isTouchMobile)
        if not (delActive or tpActive) then return end
        local tapPos = touchPosList and touchPosList[1]
        if not tapPos then return end
        local unitRay = Camera:ViewportPointToRay(tapPos.X, tapPos.Y)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        if LP and LP.Character then rp.FilterDescendantsInstances = {LP.Character} end
        local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 1200, rp)
        if hit then
            if delActive then
                performClickDeletePart(hit.Instance)
            elseif tpActive then
                performClickTeleportPos(hit.Position)
            end
        end
    end))
end

table.insert(S.Connections, UserInputService.InputBegan:Connect(function(inp, gpe)
    if not State.uiRunning then return end
    if S.SilentAim and inp.UserInputType == Enum.UserInputType.MouseButton1 and not UserInputService:GetFocusedTextBox() then
        if not isModDisabled("Silent Aim") then
            local target = getAimbotTarget()
            if target then
                task.spawn(function()
                    local oldCF = Camera.CFrame
                    Camera.CFrame = CFrame.new(oldCF.Position, target.Position)
                    RunService.RenderStepped:Wait()
                    Camera.CFrame = oldCF
                end)
            end
        end
    end
    if State.isBindingKey or (State.lastKeybindCaptureTick and (tick() - State.lastKeybindCaptureTick) < 0.25) then
        return
    end
    local activeToggleKey = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey or Enum.KeyCode.RightControl
    if inp.KeyCode == activeToggleKey then toggleUIVisibility(); return end
    if S.PanicKey and inp.KeyCode == S.PanicKey then
        UI:ResetAllToggles()
        State.uiVisible = false
        if UI and UI.animateToggleUI then
            UI.animateToggleUI(false)
        else
            local container = UI.GetMainContainer()
            if container then container.Visible = false end
        end
        updateHUDArrayList()
        if UI.updateMenuBlur then UI.updateMenuBlur() end
        notify("PANIC! All modules disabled.", Color3.fromRGB(218, 38, 38))
        return
    end
    if S.UserIDGrabKey and inp.KeyCode == S.UserIDGrabKey then
        local mouseHit = Mouse.Target; local char = mouseHit and mouseHit.Parent; local p = char and Players:GetPlayerFromCharacter(char)
        if p then if setclipboard then setclipboard(tostring(p.UserId)) end; notify("Copied UserID: " .. p.UserId .. " (" .. p.DisplayName .. ")", Color3.fromRGB(50, 195, 75))
        else notify("No player found under mouse.", Color3.fromRGB(218, 38, 38)) end
        return
    end
    if gpe then return end
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        local modKey = S.ClickDeleteModifier or "LeftAlt"
        local altDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)
        if modKey == "LeftControl" then
            altDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
        elseif modKey == "LeftShift" then
            altDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
        elseif modKey == "None" then
            altDown = true
        end
        if (S.ClickDelete and altDown) or State.mobileClickDelMode then
            performClickDeletePart(Mouse.Target)
        elseif (S.ClickTeleport and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) or State.mobileClickTpMode then
            if Mouse.Hit then performClickTeleportPos(Mouse.Hit.Position) end
        end
    end
    if UserInputService:GetFocusedTextBox() then return end
    if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local k = inp.KeyCode; if k == Enum.KeyCode.Unknown then return end

    if S.MacroKey and S.MacroKey ~= Enum.KeyCode.Unknown and k == S.MacroKey and S.MacroText and S.MacroText ~= "" then
        pcall(function()
            local chatService = game:GetService("TextChatService")
            if chatService and chatService.ChatVersion == Enum.ChatVersion.TextChatService then local textChannel = chatService.TextChannels:FindFirstChild("RBXGeneral"); if textChannel then textChannel:SendAsync(S.MacroText) end
            else local sayMsg = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents"); sayMsg = sayMsg and sayMsg:FindFirstChild("SayMessageRequest"); if sayMsg then sayMsg:FireServer(S.MacroText, "All") end end
        end)
    end

    local handledByKey = false
    if k ~= Enum.KeyCode.Unknown and k == S.SprintKey then
        handledByKey = true
        Utils.beginSprintHold(k)
    elseif S.FlyKey and S.FlyKey ~= Enum.KeyCode.Unknown and k == S.FlyKey then
        handledByKey = true
        if not isModDisabled("Fly Mode", "Fly") then
            S.Fly = not S.Fly; if S.Fly then flyOn() else flyOff() end; notify("Fly Mode " .. (S.Fly and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Fly Mode"]; if mod then mod.SetActive(S.Fly) end
        end
    elseif S.NoClipKey and S.NoClipKey ~= Enum.KeyCode.Unknown and k == S.NoClipKey then
        handledByKey = true
        if not isModDisabled("Noclip", "NoClip") then
            if not S.NoClip and S.DriftActive then
                local driftMod = moduleButtons["Drift"]
                if driftMod and driftMod.SetActive and driftMod.IsActive and driftMod.IsActive() then
                    driftMod.SetActive(false)
                else
                    S.DriftActive = false
                end
            end
            S.NoClip = not S.NoClip; notify("NoClip " .. (S.NoClip and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Noclip"]; if mod then mod.SetActive(S.NoClip) end
        end
    elseif S.BHopKey and S.BHopKey ~= Enum.KeyCode.Unknown and k == S.BHopKey then
        handledByKey = true
        if not isModDisabled("Auto Bunnyhop", "Bunnyhop") then
            S.BHop = not S.BHop; notify("Bunnyhop " .. (S.BHop and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Auto Bunnyhop"]; if mod then mod.SetActive(S.BHop) end
        end
    elseif S.InfJumpKey and S.InfJumpKey ~= Enum.KeyCode.Unknown and k == S.InfJumpKey then
        handledByKey = true
        if not isModDisabled("Infinite Jump") then
            S.InfJump = not S.InfJump; notify("Infinite Jump " .. (S.InfJump and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Infinite Jump"]; if mod then mod.SetActive(S.InfJump) end
        end
    elseif S.JumpStrengthKey and S.JumpStrengthKey ~= Enum.KeyCode.Unknown and k == S.JumpStrengthKey then
        handledByKey = true
        if not isModDisabled("Jump Power") then
            S.ForceJumpPower = not S.ForceJumpPower; local hum = getHum()
            if hum then if S.ForceJumpPower then hum.UseJumpPower = true; hum.JumpPower = S.JumpPower else hum.UseJumpPower = State.gameDefaultUseJumpPower ~= false; hum.JumpPower = State.gameDefaultJumpPower or 50 end end
            notify("Jump Power " .. (S.ForceJumpPower and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Jump Power"]; if mod then mod.SetActive(S.ForceJumpPower) end; saveConfig()
        end
    elseif S.GhostKey and S.GhostKey ~= Enum.KeyCode.Unknown and k == S.GhostKey then
        handledByKey = true
        State.triggerToggleGhost()
    elseif S.BlinkKey and S.BlinkKey ~= Enum.KeyCode.Unknown and k == S.BlinkKey then
        handledByKey = true
        if not isModDisabled("Blink Teleport", "Blink") then
            local hrp = getHRP(); local hum = getHum()
            if hrp and hum then
                local dir
                if S.BlinkDirection == "Camera Look" then dir = Camera.CFrame.LookVector else dir = hum.MoveDirection.Magnitude > 0 and hum.MoveDirection or hrp.CFrame.LookVector end
                local targetPos = hrp.Position + dir.Unit * S.BlinkDistance
                if not S.Fly then
                    local raycastParams = RaycastParams.new(); raycastParams.FilterType = Enum.RaycastFilterType.Exclude; raycastParams.FilterDescendantsInstances = {LP.Character}
                    local rayResult = Workspace:Raycast(targetPos + Vector3.new(0, 2, 0), Vector3.new(0, -15, 0), raycastParams)
                    if rayResult then targetPos = Vector3.new(targetPos.X, rayResult.Position.Y + 3.0, targetPos.Z) end
                end
                hrp.CFrame = CFrame.new(targetPos) * hrp.CFrame.Rotation; notify("Blinked forward safely!", Color3.fromRGB(50, 195, 75))
            end
        end
    elseif S.AutoClickerKey and S.AutoClickerKey ~= Enum.KeyCode.Unknown and k == S.AutoClickerKey then
        handledByKey = true
        if not isModDisabled("Auto Clicker") then
            S.AutoClicker = not S.AutoClicker; notify("Auto Clicker " .. (S.AutoClicker and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Auto Clicker"]; if mod then mod.SetActive(S.AutoClicker) end
        end
    elseif S.WalkFlingKey and S.WalkFlingKey ~= Enum.KeyCode.Unknown and k == S.WalkFlingKey then
        handledByKey = true
        if not isModDisabled("Walk Fling") then
            local mod = moduleButtons["Walk Fling"]
            if mod and mod.SetActive then
                mod.SetActive(not S.WalkFling)
            else
                S.WalkFling = not S.WalkFling
                if not S.WalkFling then
                    if Utils.stopWalkFling then
                        pcall(Utils.stopWalkFling)
                    else
                        local root = getHRP()
                        if root then
                            local g = root:FindFirstChild("_nexosWalkFlingGyro")
                            if g then pcall(function() g:Destroy() end) end
                            root.AssemblyLinearVelocity = Vector3.zero
                            root.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end
            end
            notify("Walk Fling " .. (S.WalkFling and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
        end
    elseif S.MinimapKey and S.MinimapKey ~= Enum.KeyCode.Unknown and k == S.MinimapKey then
        handledByKey = true
        if not isModDisabled("Minimap") then
            S.MinimapActive = not S.MinimapActive; notify("Minimap " .. (S.MinimapActive and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Minimap"]; if mod then mod.SetActive(S.MinimapActive) end
        end
    elseif S.AutoplayBotKey and S.AutoplayBotKey ~= Enum.KeyCode.Unknown and k == S.AutoplayBotKey then
        handledByKey = true
        if not isModDisabled("Autoplay Bot") then
            S.AutoplayBot = not S.AutoplayBot; notify("Autoplay Bot " .. (S.AutoplayBot and "ON" or "OFF"), Color3.fromRGB(218, 170, 42)); local mod = moduleButtons["Autoplay Bot"]; if mod then mod.SetActive(S.AutoplayBot) end
        end
    elseif S.ViewportESPKey and S.ViewportESPKey ~= Enum.KeyCode.Unknown and k == S.ViewportESPKey then
        handledByKey = true
        if not isModDisabled("Viewport ESP") then
            S.ViewportESP = not S.ViewportESP
            notify("Viewport ESP " .. (S.ViewportESP and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
            local mod = moduleButtons["Viewport ESP"]
            if mod and mod.SetActive then mod.SetActive(S.ViewportESP) end
        end
    elseif S.WallWalkKey and S.WallWalkKey ~= Enum.KeyCode.Unknown and k == S.WallWalkKey then
        handledByKey = true
        if not isModDisabled("Wall Walk") then
            local mod = moduleButtons["Wall Walk"]
            if mod and mod.SetActive then
                mod.SetActive(not S.WallWalk)
            else
                S.WallWalk = not S.WallWalk
            end
            notify("Wall Walk " .. (S.WallWalk and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
        end
    elseif S.FreecamKey and S.FreecamKey ~= Enum.KeyCode.Unknown and k == S.FreecamKey then
        handledByKey = true
        if State.isFreecam then
            if Utils.disableFreecam then Utils.disableFreecam() end
        elseif Utils.enableFreecam then
            Utils.enableFreecam()
        end
        notify("Freecam " .. (State.isFreecam and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
    elseif S.FlyBypassKey and S.FlyBypassKey ~= Enum.KeyCode.Unknown and k == S.FlyBypassKey then
        handledByKey = true
        if not isModDisabled("Fly Bypass") then
            local mod = moduleButtons["Fly Bypass"]
            if mod and mod.SetActive then
                mod.SetActive(not S.FlyBypass)
            else
                S.FlyBypass = not S.FlyBypass
                if S.FlyBypass then
                    if S.FlyBypassVersion ~= "V1" and VH.startFlyBypass then
                        pcall(VH.startFlyBypass)
                    end
                else
                    if VH.FlyBypassCleanup then
                        pcall(VH.FlyBypassCleanup)
                    end
                end
            end
            notify("Fly Bypass " .. (S.FlyBypass and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
        end
    elseif S.KillAuraKey and S.KillAuraKey ~= Enum.KeyCode.Unknown and k == S.KillAuraKey then
        handledByKey = true
        if not isModDisabled("Tool Kill Aura", "Kill Aura") then
            local mod = moduleButtons["Tool Kill Aura"]
            if mod and mod.SetActive then
                mod.SetActive(not S.KillAura)
            else
                S.KillAura = not S.KillAura
            end
            notify("Tool Kill Aura " .. (S.KillAura and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
        end
    end

    if not handledByKey and S.ModuleBinds and type(S.ModuleBinds) == "table" then
        for modName, bindKeyName in pairs(S.ModuleBinds) do
            if bindKeyName and k.Name == bindKeyName then
                local btn = UI.moduleButtons and UI.moduleButtons[modName]
                if btn and btn.SetActive and btn.IsActive then
                    local newState = not btn.IsActive()
                    btn.SetActive(newState)
                    notify(modName .. " " .. (newState and "ON" or "OFF"), Color3.fromRGB(218, 170, 42))
                end
            end
        end
    end
end))

table.insert(S.Connections, UserInputService.InputEnded:Connect(function(inp)
    if inp.KeyCode == State.sprintHeldKey then Utils.endSprintHold() end
end))

table.insert(S.Connections, UserInputService.WindowFocusReleased:Connect(function()
    State.mobileSprintHold = false
    Utils.endSprintHold()
end))

table.insert(S.Connections, UserInputService.JumpRequest:Connect(function()
    if not State.uiRunning or State.isBindingKey or UserInputService:GetFocusedTextBox() then return end
    if S.InfJump and not isModDisabled("Infinite Jump") then local hum = getHum(); if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end end
    if S.AirWalk and S.AirWalkPlat then S.AirWalkPlat:Destroy(); S.AirWalkPlat = nil end
end))

local bhopJumpConn
local function disconnectJump()
    if bhopJumpConn then bhopJumpConn:Disconnect(); bhopJumpConn = nil end
end
Utils.registerCleanup("LocalJumpListener", disconnectJump)
table.insert(S.Connections, LP.CharacterRemoving:Connect(function()
    disconnectJump()
    if Utils.cancelSpectateTeleport then Utils.cancelSpectateTeleport() end
    if State.isFreecam then Utils.disableFreecam() end
    if S.AirWalkPlat then S.AirWalkPlat:Destroy(); S.AirWalkPlat = nil end
    if S.FloatBody then S.FloatBody:Destroy(); S.FloatBody = nil end
    if S.WaterPlat then S.WaterPlat:Destroy(); S.WaterPlat = nil end
    S.LastSafePosition, S.LastAntiVoidTime = nil, nil
    Utils.stopCustomIdle()
end))

local function onCharSpawn(char)
    local function current()
        return State.uiRunning and char.Parent and LP.Character == char
    end
    task.wait(0.5)
    if not current() then return end
    local hum = char:WaitForChild("Humanoid", 5)
    local hrp = char:WaitForChild("HumanoidRootPart", 5)
    if not current() then return end
    if hum then
        if not S.ForceWalkSpeed and not S.TallAnim and not S.SprintEnabled and not S.BHop and not S.WalkFling and not S.DriftActive then
            State.gameDefaultSpeed = hum.WalkSpeed
        end
        if not S.ForceJumpPower and not S.TallAnim then
            State.gameDefaultJumpPower = hum.JumpPower
            State.gameDefaultUseJumpPower = hum.UseJumpPower
        end
        local gDefSpeed = State.gameDefaultSpeed or hum.WalkSpeed or 16
        local gDefJumpPower = State.gameDefaultJumpPower or hum.JumpPower or 50
        local gDefUseJumpPower = State.gameDefaultUseJumpPower
        if gDefUseJumpPower == nil then gDefUseJumpPower = hum.UseJumpPower end
        hum.UseJumpPower = S.ForceJumpPower and true or gDefUseJumpPower
        hum.WalkSpeed = (S.ForceWalkSpeed and S.WalkSpeed) or gDefSpeed
        hum.JumpPower = (S.ForceJumpPower and S.JumpPower) or gDefJumpPower

        disconnectJump()
        bhopJumpConn = hum.Jumping:Connect(function()
            if not S.BHop or not State.uiRunning or char ~= LP.Character then return end
            local chosenBoost = bhopWeightedJumpBoosts[math.random(1, #bhopWeightedJumpBoosts)]
            bhopCurrSpeed = math.min(bhopCurrSpeed + chosenBoost, bhopSpeedCap)
            hum.WalkSpeed = bhopCurrSpeed
            bhopSliding = false
            local curHrp = getHRP()
            if curHrp and curHrp == bhopRoot then
                curHrp.CustomPhysicalProperties = bhopOrigProps
                if not S.BHopAutoStrafe then return end
                local airAccel = 25
                local horizVel = curHrp.Velocity * Vector3.new(1, 0, 1)
                if hum.MoveDirection.Magnitude > 0 then
                    local wishDir = hum.MoveDirection.Unit
                    local projSpeed = horizVel:Dot(wishDir)
                    local addSpeed = airAccel - projSpeed
                    if addSpeed > 0 then
                        local accelSpeed = math.min(addSpeed, airAccel)
                        horizVel = horizVel + wishDir * accelSpeed
                    end
                    curHrp.Velocity = Vector3.new(horizVel.X, curHrp.Velocity.Y, horizVel.Z)
                end
            end
        end)
    end
    if S.Fly then
        task.wait(0.1)
        if not current() then return end
        if S.Fly then flyOn() end
    end
    if S.Float then
        task.wait(0.1)
        if not current() then return end
        if S.Float then toggleFloat(true) end
    end
    if S.TallAnim then applyTallAnimations(char) end
    if S.CustomIdleAnim then applyCustomIdle(char) end
    if S.GodMode then applyGodMode(char) end
    if S.ForceShiftLock then pcall(function() LP.DevEnableMouseLock = true end) end
    updateLocalNametag()
end

if LP.Character then task.spawn(onCharSpawn, LP.Character) end
table.insert(S.Connections, LP.CharacterAdded:Connect(onCharSpawn))

local playerHooks = {}
local function unhookPlayer(p)
    local hooks = playerHooks[p]
    if not hooks then return end
    playerHooks[p] = nil
    for _, connection in pairs(hooks) do connection:Disconnect() end
end
Utils.registerCleanup("PlayerCharacterEvents", function()
    for p in pairs(playerHooks) do unhookPlayer(p) end
end)

local function hookPlayerCharacter(p)
    if p == LP or playerHooks[p] then return end
    local hooks = {}
    playerHooks[p] = hooks
    local function clearDeath()
        if hooks.died then hooks.died:Disconnect(); hooks.died = nil end
    end
    local function setupChar(char)
        clearDeath()
        task.spawn(function()
            local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
            if not hum or not State.uiRunning or playerHooks[p] ~= hooks or p.Character ~= char or not char.Parent then return end
            if State.currentSpectateTarget == p and not State.isFreecam then
                Utils.spectatePlayer(p)
            end
            hooks.died = hum.Died:Connect(function()
                hideESP(p)
                destroyESP(p)
            end)
        end)
    end
    hooks.removing = p.CharacterRemoving:Connect(function()
        clearDeath()
        hideESP(p)
        destroyESP(p)
        if Utils.removeOverhead then pcall(Utils.removeOverhead, p) end
    end)
    local function createPlayerOverheadWhenReady(char)
        if not S.OverheadInfo or not Utils.createOverhead then return end
        task.spawn(function()
            local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 8)
            local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 8)
            if not head or not hum then return end
            if not State.uiRunning or playerHooks[p] ~= hooks or p.Character ~= char or not char.Parent then return end
            if S.OverheadInfo then pcall(Utils.createOverhead, p) end
        end)
    end
    hooks.added = p.CharacterAdded:Connect(function(char)
        hideESP(p)
        destroyESP(p)
        if Utils.removeOverhead then pcall(Utils.removeOverhead, p) end
        setupChar(char)
        createPlayerOverheadWhenReady(char)
    end)
    if p.Character then
        setupChar(p.Character)
        createPlayerOverheadWhenReady(p.Character)
    end
end

for _, p in ipairs(Players:GetPlayers()) do
    hookPlayerCharacter(p)
end

table.insert(S.Connections, Players.PlayerAdded:Connect(function(p)
    hookPlayerCharacter(p)
    if S.JoinLeaveToasts then notify(p.DisplayName .. " joined the server.", Color3.fromRGB(50, 195, 75), p.UserId) end
end))

table.insert(S.Connections, Players.PlayerRemoving:Connect(function(p)
    if p == LP then
        pcall(function()
            if VH.Config and VH.Config.saveTeleportSession and State.uiRunning then
                VH.Config.saveTeleportSession("player_leaving", State.isTeleporting == true)
            end
        end)
        return
    end
    unhookPlayer(p)
    if S.JoinLeaveToasts then notify(p.DisplayName .. " left the server.", Color3.fromRGB(218, 38, 38), p.UserId) end
    pcall(function()
        hideESP(p)
        destroyESP(p)
        if VH.Utils and VH.Utils.removeOverhead then
            pcall(VH.Utils.removeOverhead, p)
        end
        if S.ChatConnections[p] then pcall(function() S.ChatConnections[p]:Disconnect() end); S.ChatConnections[p] = nil end
        if State.playerCards and State.playerCards[p] then
            if State.playerCards[p].HPConn then State.playerCards[p].HPConn:Disconnect() end
            if State.playerCards[p].CharConn then State.playerCards[p].CharConn:Disconnect() end
            State.playerCards[p] = nil
        end
        if State.currentSpectateTarget == p then spectatePlayer(nil) end
    end)
end))

table.insert(S.Connections, LP.Idled:Connect(function()
    if State.uiRunning and S.AntiAFK then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end
end))

pcall(connectConsoleLogger)
pcall(connectChatLogger)
pcall(function() applyThemeColor(S.ThemeColor or "Purple"); updateHUDArrayList() end)

local toggleKeyName = S.UIToggleKey and S.UIToggleKey.Name or "RCtrl"
logMessage("System", "WeAreSkidding loaded successfully. Keybind: [" .. toggleKeyName .. "] to toggle UI", Color3.fromRGB(50, 195, 75))
notify("WeAreSkidding loaded! [" .. toggleKeyName .. "] to toggle UI", Color3.fromRGB(50, 195, 75))
print("자유롭게 스스로 선택을 내리십시오(현명한 판단을 내리는 것 또한 그중 하나입니다). 그리고 인내심이야말로 우리 삶의 핵심이라는 사실을 기억하십시오.")

    local request = (http and http.request) or http_request or (syn and syn.request)

    local networkTagDisplayState = {}

    local function restoreNetworkDisplay(username)
        local saved = networkTagDisplayState[username]
        if not saved then return end
        local hum = saved.humanoid
        if hum and hum.Parent then
            pcall(function() hum.DisplayDistanceType = saved.displayType end)
        end
        networkTagDisplayState[username] = nil
    end

    local function hideDefaultPlayerName(username, character)
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local saved = networkTagDisplayState[username]
        if saved and saved.humanoid ~= hum then
            restoreNetworkDisplay(username)
            saved = nil
        end
        if not saved then
            local previous
            pcall(function() previous = hum.DisplayDistanceType end)
            networkTagDisplayState[username] = { humanoid = hum, displayType = previous or Enum.HumanoidDisplayDistanceType.Viewer }
        end
        pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
    end

    -- ===== Cargador de logo NEXOS (compartido, con descarga y respaldo) =====
    -- Roblox NO soporta .webp en getcustomasset: hay que usar PNG.
    -- 1) Busca el PNG en la carpeta del executor  2) si no esta, lo descarga y lo guarda
    -- 3) si todo falla, muestra una "N" dibujada para que nunca quede un hueco vacio.
    if not VH.applyNexOsLogo then
        local LOGO_URL = "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/NexOs_Assets/logo_web.png"
        local LOGO_SAVE = "NexOs_Assets/logo_web.png"
        local LOGO_PATHS = {
            "NexOs_Assets/logo_web.png", "NEXOS-main/NexOs_Assets/logo_web.png",
            "NEXOS/NexOs_Assets/logo_web.png", "logo_web.png",
            "NexOs_Assets/NEXOS-logo.png", "NEXOS-logo.png",
        }
        local function findLocal()
            local loader = getcustomasset or getsynasset
            if type(loader) ~= "function" then return nil end
            for _, path in ipairs(LOGO_PATHS) do
                local exists = true
                if type(isfile) == "function" then
                    local okF, ex = pcall(isfile, path)
                    exists = okF and ex == true
                end
                if exists then
                    local ok, uri = pcall(loader, path)
                    if ok and type(uri) == "string" and uri ~= "" then return uri end
                end
            end
            return nil
        end
        local function download()
            if type(writefile) ~= "function" then return nil end
            local ok, data = pcall(function() return game:HttpGet(LOGO_URL, true) end)
            -- un PNG valido empieza con \137PNG
            if not ok or type(data) ~= "string" or data:sub(2, 4) ~= "PNG" then return nil end
            if type(makefolder) == "function" and type(isfolder) == "function" then
                pcall(function() if not isfolder("NexOs_Assets") then makefolder("NexOs_Assets") end end)
            end
            if not pcall(writefile, LOGO_SAVE, data) then return nil end
            return findLocal()
        end
        local lastTry = 0
        local pending = {}      -- imagenes (de cualquier tag) esperando el logo
        local downloading = false
        VH.applyNexOsLogo = function(img, fallbackLabel)
            local function show(uri, target, fb)
                pcall(function()
                    target.Image = uri
                    target.Visible = true
                    if fb then fb.Visible = false end
                end)
            end
            if VH.NexOsLogoUri then return show(VH.NexOsLogoUri, img, fallbackLabel) end
            local uri = findLocal()
            if uri then VH.NexOsLogoUri = uri; return show(uri, img, fallbackLabel) end
            if fallbackLabel then fallbackLabel.Visible = true end
            -- TODAS las imagenes que lleguen mientras se descarga quedan en cola y reciben el logo al terminar
            -- (antes solo la primera lo recibia: un tag reconstruido como admin dentro de los 30 s se quedaba con la "N")
            table.insert(pending, {img, fallbackLabel})
            if downloading or os.clock() - lastTry < 30 then return end
            lastTry = os.clock()
            downloading = true
            task.spawn(function()
                local u = download()
                downloading = false
                if u then
                    VH.NexOsLogoUri = u
                    for _, p in ipairs(pending) do
                        if p[1] and p[1].Parent then show(u, p[1], p[2]) end
                    end
                    table.clear(pending)
                else
                    warn("[NEXOS] No se pudo cargar el logo. Pon logo_web.png (PNG, no webp) en la carpeta workspace/NexOs_Assets/.")
                    -- reintenta pronto para las que sigan esperando
                    task.delay(31, function()
                        if VH.NexOsLogoUri then return end
                        for i = #pending, 1, -1 do
                            local p = pending[i]
                            if p[1] and p[1].Parent then VH.applyNexOsLogo(p[1], p[2]) end
                            table.remove(pending, i)
                        end
                    end)
                end
            end)
        end
    end
    -- ========================================================================

    -- Distancia maxima (studs) a la que se ve el tag sobre la cabeza. Configurable en Network User Tags.
    -- Slider al maximo (5000) = sin limite.
    local function networkTagDistance()
        local d = tonumber(S.NetworkTagDistance) or 2000
        if d >= 5000 then return math.huge end
        return math.max(d, 10)
    end
    VH.applyNetworkTagDistance = function()
        for _, b in pairs(networkTagsPool) do
            pcall(function() b.MaxDistance = networkTagDistance() end)
        end
    end

    -- ===== Tag NexOs v3 (premium) =====
    -- Usuario: cristal oscuro con borde de degradado que gira, logo en anillo con punto online, chip EXECUTOR y brillo que barre.
    -- Admin / Sub-admin: dorado/amarillo con insignia, brillo pulsante, destellos y barrido de luz mas intenso.
    local function nexTagPalette(userData)
        local theme = State.currentThemeColor or Color3.fromRGB(80, 205, 225)
        if userData.is_admin == true then
            return {rank = "admin", a = Color3.fromRGB(255, 208, 64), b = Color3.fromRGB(255, 242, 170), c = Color3.fromRGB(196, 128, 8),
                bg1 = Color3.fromRGB(52, 38, 10), bg2 = Color3.fromRGB(13, 9, 2), badge = "👑 ADMIN", badgeW = 62}
        elseif userData.is_sub_admin == true then
            return {rank = "mod", a = Color3.fromRGB(255, 186, 52), b = Color3.fromRGB(255, 228, 140), c = Color3.fromRGB(205, 118, 0),
                bg1 = Color3.fromRGB(44, 30, 8), bg2 = Color3.fromRGB(12, 8, 2), badge = "🛡 SUB-ADMIN", badgeW = 86}
        end
        return {rank = nil, a = theme, b = theme:Lerp(Color3.new(1, 1, 1), 0.55), c = theme:Lerp(Color3.new(0, 0, 0), 0.45),
            bg1 = Color3.fromRGB(26, 38, 56), bg2 = Color3.fromRGB(6, 10, 18)}
    end

    local function nexTagKey(userData)
        return table.concat({tostring(userData.is_admin == true), tostring(userData.is_sub_admin == true)}, "/")
    end

    local function createNexOsNetworkTag(head, userData, nameOverride)
        local pal = nexTagPalette(userData)
        local rank = pal.rank
        local TS = game:GetService("TweenService")
        local executor = type(userData.executor) == "string" and userData.executor ~= ""
            and userData.executor:sub(1, 22) or "NEXOS USER"

        local W, H = rank and 248 or 218, rank and 66 or 58
        local bill = Instance.new("BillboardGui")
        bill.Name = nameOverride or "NetworkUserTag"
        bill:SetAttribute("NexKey", nexTagKey(userData))
        bill.Adornee = head
        bill.Size = UDim2.fromOffset(W, H)
        bill.StudsOffsetWorldSpace = Vector3.new(0, rank and 3.75 or 3.5, 0)
        bill.MaxDistance = networkTagDistance()
        bill.AlwaysOnTop = true
        bill.LightInfluence = 0
        bill.ResetOnSpawn = false

        local function mk(class, props, parent)
            local o = Instance.new(class)
            for k, v in pairs(props) do o[k] = v end
            o.Parent = parent
            return o
        end
        local function loop(inst, info, goal)
            pcall(function() TS:Create(inst, TweenInfo.new(info[1], info[2] or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, info[3] ~= false), goal):Play() end)
        end

        local card = mk("Frame", {
            Name = "NexOsCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.06, BorderSizePixel = 0, ClipsDescendants = true,
        }, bill)
        mk("UICorner", {CornerRadius = UDim.new(0, 15)}, card)
        mk("UIGradient", {Rotation = 100, Color = ColorSequence.new(pal.bg1, pal.bg2)}, card)
        local scale = mk("UIScale", {Scale = 0.82}, card)
        pcall(function() TS:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play() end)

        -- borde con degradado que gira lento
        local stroke = mk("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = rank and 2 or 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, card)
        local sg = mk("UIGradient", {Rotation = 0, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, pal.a), ColorSequenceKeypoint.new(0.35, pal.b),
            ColorSequenceKeypoint.new(0.65, pal.c), ColorSequenceKeypoint.new(1, pal.a)})}, stroke)
        pcall(function() TS:Create(sg, TweenInfo.new(rank and 3.5 or 6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360}):Play() end)

        -- resplandor pulsante (solo rangos)
        if rank then
            local glow = mk("UIStroke", {Color = pal.a, Thickness = 4.5, Transparency = 0.72, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, card)
            loop(glow, {1.2}, {Transparency = 0.93})
        end

        -- logo en anillo + punto online
        local ring = mk("Frame", {Name = "LogoRing", Size = UDim2.fromOffset(42, 42), Position = UDim2.new(0, 10, 0.5, -21),
            BackgroundColor3 = pal.b, BackgroundTransparency = 0.72, BorderSizePixel = 0}, card)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, ring)
        local rs = mk("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.8}, ring)
        local rg = mk("UIGradient", {Rotation = 45, Color = ColorSequence.new(pal.b, pal.c)}, rs)
        local logo = mk("ImageLabel", {Name = "Logo", Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(5, 5),
            BackgroundTransparency = 1, BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Fit}, ring)
        local mono = mk("TextLabel", {Name = "LogoFallback", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
            Font = Enum.Font.GothamBlack, Text = "N", TextSize = 24, TextColor3 = pal.a, Visible = false}, ring)
        VH.applyNexOsLogo(logo, mono)
        -- El logo pesa ~2 MB (1536x1024): puede tardar o fallar en alguna instancia (sobre todo en movil) y el anillo
        -- se quedaba VACIO porque la "N" de respaldo se ocultaba en cuanto se asignaba la imagen, aunque no hubiera cargado.
        -- Ahora la "N" solo se oculta cuando la imagen REALMENTE cargo, y si tarda se reasigna.
        task.spawn(function()
            local t0 = os.clock()
            local nudged = 0
            while logo.Parent and os.clock() - t0 < 20 do
                local uri = logo.Image
                if uri ~= "" and logo.IsLoaded then mono.Visible = false; return end
                if uri == "" and VH.NexOsLogoUri then
                    pcall(function() logo.Image = VH.NexOsLogoUri; logo.Visible = true end)
                elseif uri ~= "" and os.clock() - t0 > 2.5 * (nudged + 1) and nudged < 5 then
                    nudged += 1
                    pcall(function() logo.Image = ""; task.wait(); logo.Image = uri end)
                end
                mono.Visible = true
                task.wait(0.4)
            end
        end)
        local dot = mk("Frame", {Name = "OnlineDot", Size = UDim2.fromOffset(11, 11), Position = UDim2.new(1, -9, 1, -9),
            BackgroundColor3 = Color3.fromRGB(70, 230, 150), BorderSizePixel = 0}, ring)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
        mk("UIStroke", {Color = Color3.fromRGB(8, 11, 18), Thickness = 2}, dot)
        loop(dot, {1.0}, {BackgroundColor3 = Color3.fromRGB(150, 255, 200)})

        -- titulo con degradado
        local title = mk("TextLabel", {Name = "Brand", BackgroundTransparency = 1, Position = UDim2.fromOffset(62, rank and 9 or 8),
            Size = UDim2.fromOffset(80, 22), Font = Enum.Font.GothamBlack, Text = "NEXOS", TextSize = 18,
            TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left}, card)
        mk("UIGradient", {Color = ColorSequence.new(Color3.new(1, 1, 1), pal.b)}, title)

        -- insignia de rango
        if rank then
            local badge = mk("Frame", {Name = "RankBadge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10),
                Size = UDim2.fromOffset(pal.badgeW, 18), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, card)
            mk("UICorner", {CornerRadius = UDim.new(1, 0)}, badge)
            mk("UIGradient", {Rotation = 20, Color = ColorSequence.new(pal.b, pal.a, pal.c)}, badge)
            mk("TextLabel", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack,
                Text = pal.badge, TextSize = 9, TextColor3 = Color3.fromRGB(38, 24, 0)}, badge)
        end

        -- chip EXECUTOR + nombre
        local chip = mk("Frame", {Name = "Chip", Position = UDim2.fromOffset(62, rank and 37 or 34), Size = UDim2.fromOffset(54, 16),
            BackgroundColor3 = pal.a, BackgroundTransparency = 0.82, BorderSizePixel = 0}, card)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, chip)
        mk("UIStroke", {Color = pal.a, Thickness = 1, Transparency = 0.55}, chip)
        mk("TextLabel", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold,
            Text = "EXECUTOR", TextSize = 8, TextColor3 = pal.b}, chip)
        mk("TextLabel", {Name = "Executor", BackgroundTransparency = 1, Position = UDim2.fromOffset(122, rank and 37 or 34),
            Size = UDim2.new(1, -132, 0, 16), Font = Enum.Font.GothamBold, Text = executor, TextSize = 11,
            TextColor3 = Color3.fromRGB(222, 230, 242), TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd}, card)

        -- destellos (solo rangos)
        if rank then
            local spots = {{0.52, 0.16, 0}, {0.86, 0.66, 0.7}, {0.30, 0.84, 1.3}}
            for _, sp in ipairs(spots) do
                local star = mk("Frame", {BackgroundColor3 = pal.b, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(sp[1], sp[2]), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundTransparency = 1}, card)
                task.delay(sp[3], function()
                    if star.Parent then loop(star, {1.1}, {BackgroundTransparency = 0.1, Size = UDim2.fromOffset(8, 8)}) end
                end)
            end
        end

        -- barrido de brillo
        local shine = mk("Frame", {Name = "Shine", Size = UDim2.new(0, 46, 1.8, 0), Position = UDim2.new(0, -70, -0.4, 0),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Rotation = 18, ZIndex = 5}, card)
        mk("UIGradient", {Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, rank and 0.62 or 0.8), NumberSequenceKeypoint.new(1, 1)})}, shine)
        task.spawn(function()
            task.wait(math.random() * 2)
            while bill.Parent and shine.Parent do
                shine.Position = UDim2.new(0, -70, -0.4, 0)
                pcall(function() TS:Create(shine, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {Position = UDim2.new(1, 30, -0.4, 0)}):Play() end)
                task.wait(rank and 3.2 or 4.8)
            end
        end)

        bill.Parent = head
        return bill
    end
    VH.createNexOsNetworkTag = createNexOsNetworkTag

    VH.clearNetworkTags = function()
        for username, bill in pairs(networkTagsPool) do
            pcall(function() bill:Destroy() end)
            restoreNetworkDisplay(username)
        end
        for username in pairs(networkTagDisplayState) do
            restoreNetworkDisplay(username)
        end
        table.clear(networkTagsPool)
        State.activeNetworkUsersInServer = {}
        pcall(function() UI.updateNetworkUsersHUD({}) end)
        pcall(function() if UI.refreshChatPanelUsers then UI.refreshChatPanelUsers() end end)
    end

    local function updateNetworkTags(activeUsers)
        local JobId = game.JobId
        local Username = LP.Name
        local activeInServer = {}

        for _, u in ipairs(activeUsers) do
            if u.job_id == JobId and type(u.username) == "string" and u.username ~= Username then
                activeInServer[u.username] = u
            end
        end

        State.activeNetworkUsersInServer = activeInServer
        pcall(function() UI.updateNetworkUsersHUD(activeInServer) end)
        pcall(function() if UI.refreshChatPanelUsers then UI.refreshChatPanelUsers() end end)

        -- gracia: un usuario que falta UN instante en la lista (peticion lenta/fallida) no pierde su tag;
        -- solo se quita si lleva >30 s ausente o si el jugador ya no esta en el servidor.
        State.networkTagLastSeen = State.networkTagLastSeen or {}
        local lastSeen = State.networkTagLastSeen
        local now = os.clock()
        for username in pairs(activeInServer) do lastSeen[username] = now end
        for username, bill in pairs(networkTagsPool) do
            local missing = not activeInServer[username]
            local keep = missing and Players:FindFirstChild(username) ~= nil and (now - (lastSeen[username] or 0)) < 30
            if (missing and not keep) or not S.NetworkTags or not S.ShowNetworkHeadTags then
                pcall(function() bill:Destroy() end)
                networkTagsPool[username] = nil
                restoreNetworkDisplay(username)
            end
        end

        if not S.NetworkTags or not S.ShowNetworkHeadTags then
            for username in pairs(networkTagDisplayState) do restoreNetworkDisplay(username) end
            return
        end

        for username, userData in pairs(activeInServer) do
            local p = Players:FindFirstChild(username)
            local character = p and p.Character
            local head = character and character:FindFirstChild("Head")
            if head then
                hideDefaultPlayerName(username, character)
                local bill = networkTagsPool[username]
                if not bill or bill.Parent ~= head or bill:GetAttribute("NexKey") ~= nexTagKey(userData) then
                    if bill then pcall(function() bill:Destroy() end) end
                    bill = createNexOsNetworkTag(head, userData)
                    networkTagsPool[username] = bill
                else
                    bill.MaxDistance = networkTagDistance()
                    local sub = bill:FindFirstChild("Executor", true)
                    if sub then
                        local executor = type(userData.executor) == "string" and userData.executor ~= ""
                            and userData.executor:sub(1, 22) or "NEXOS USER"
                        sub.Text = executor
                    end
                end
            end
        end
    end

    -- ChatHub owns the network snapshot. Tags only consume the local cache.
    runNetworkTagsSync = function()
        if State.networkPaused or not State.uiRunning or not S.NetworkTags or not S.EulaAccepted then
            VH.clearNetworkTags()
            return
        end
        local reader = VH.getCachedNetworkUsers or _G.ChatHub_GetOnlineUsers
        updateNetworkTags(reader and reader() or {})
    end
    VH.forceRefreshNetworkUsers = runNetworkTagsSync
    VH.runNetworkTagsSync = runNetworkTagsSync

    -- El tag se dibuja sobre la cabeza (Head). Al morir/reaparecer el personaje es OTRA cabeza y antes el tag solo
    -- volvia en la siguiente consulta de presencia (podia tardar o no llegar). Ahora se repara al instante:
    --  1) cuando un jugador genera personaje nuevo, 2) un vigilante liviano cada 1 s (solo lee la cache local).
    do
        local resyncQueued = false
        local function resyncSoon(delay)
            if resyncQueued then return end
            resyncQueued = true
            task.delay(delay or 0.15, function()
                resyncQueued = false
                if State.uiRunning and S.NetworkTags and S.EulaAccepted and VH.runNetworkTagsSync then
                    pcall(VH.runNetworkTagsSync)
                end
            end)
        end
        local function hookPlayer(p)
            if p == LP then return end
            table.insert(S.Connections, p.CharacterAdded:Connect(function(char)
                -- la cabeza puede tardar unos instantes en existir: reintenta hasta que aparezca
                task.spawn(function()
                    local head = char:WaitForChild("Head", 6)
                    if head and State.uiRunning then
                        resyncSoon(0.05)
                        task.wait(1.2)   -- por si el personaje se reemplaza otra vez al cargar la ropa
                        resyncSoon(0.05)
                    end
                end)
            end))
        end
        for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
        table.insert(S.Connections, Players.PlayerAdded:Connect(hookPlayer))

        task.spawn(function()
            while State.uiRunning do
                task.wait(1)
                if S.NetworkTags and S.ShowNetworkHeadTags and S.EulaAccepted then
                    for username in pairs(State.activeNetworkUsersInServer or {}) do
                        local pl = Players:FindFirstChild(username)
                        local head = pl and pl.Character and pl.Character:FindFirstChild("Head")
                        local bill = networkTagsPool[username]
                        if head and (not bill or bill.Parent ~= head) then resyncSoon(0.05) break end
                    end
                end
            end
        end)
    end

    local cg = game:GetService("CoreGui")
    local pg = LP:FindFirstChild("PlayerGui")

    local function monitorChatHub(gui)
        local conn
        conn = gui.Destroying:Connect(function()
            conn:Disconnect()
            if not State.uiRunning then return end
            S.NetworkChat = false
            saveConfig()
            local mod = moduleButtons["Network Chat Hub"]
            if mod then mod.SetActive(false) end
        end)
        table.insert(S.Connections, conn)
    end

    local function onChildAdded(child)
        if child.Name == "DiscordNetworkHub" then
            monitorChatHub(child)
        end
    end

    table.insert(S.Connections, cg.ChildAdded:Connect(onChildAdded))
    if pg then
        table.insert(S.Connections, pg.ChildAdded:Connect(onChildAdded))
    else
        task.spawn(function()
            local waitedPg = LP:WaitForChild("PlayerGui", 5)
            if waitedPg and State.uiRunning then
                table.insert(S.Connections, waitedPg.ChildAdded:Connect(onChildAdded))
            end
        end)
    end

    State.networkTagsRunning = not State.networkPaused
    if S.EulaAccepted then
        runNetworkTagsSync()
    end

    pcall(setupAutoReinject)
    pcall(function() Utils.setupAutoRejoin() end)

    if UI and UI.updateAllModuleVisuals then
        pcall(UI.updateAllModuleVisuals)
    end

    task.spawn(function()
        task.wait(1.5)
        local disabledList = {}
        if S.DisabledModules then
            for modName, isDisabled in pairs(S.DisabledModules) do
                if isDisabled then
                    table.insert(disabledList, tostring(modName))
                end
            end
        end
        if #disabledList > 0 then
            table.sort(disabledList)
            local count = #disabledList
            local fullNames = table.concat(disabledList, ", ")
            warn("[NexOs] ⚠️ Warning: " .. count .. " module(s) currently disabled: " .. fullNames)

            local toastMsg
            if count <= 3 then
                toastMsg = "⚠️ Disabled: " .. fullNames
            else
                toastMsg = "⚠️ " .. count .. " modules disabled: " .. table.concat({disabledList[1], disabledList[2], disabledList[3]}, ", ") .. " (+" .. (count - 3) .. " more)"
            end
            if notify then
                notify(toastMsg, Color3.fromRGB(241, 196, 15))
            elseif UI and UI.showToast then
                UI.showToast(toastMsg, Color3.fromRGB(241, 196, 15))
            end
        end
    end)
