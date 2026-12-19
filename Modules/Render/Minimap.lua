local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule
local addKeybindOption = UI.addKeybindOption
local saveConfig = VH.Config.saveConfig

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

local CONFIG = {
    SizeSmall = UDim2.new(0, 260, 0, 260),
    SizeLarge = UDim2.new(0, 480, 0, 480),
    SizeFull = UDim2.new(0, 850, 0, 850),

    PosNormal = UDim2.new(1, -30, 0, 30),
    PosFull = UDim2.new(0.5, 0, 0.5, 0),

    MinZoomScale = 40,
    MaxZoomScale = 1200,
    ZoomIncrement = 30,

    UI_BackgroundColor = Color3.fromRGB(18, 20, 26),
    UI_StrokeColor = Color3.fromRGB(55, 60, 75),
    UI_ZIndex_Map = 1,
    UI_ZIndex_Controls = 100,

    ShowOtherPlayers = true,
    ScanFolder = Workspace,
}

local currentMapState = "Small"
local mapPerspectiveMode = "2D"
local targetScale = 180
local actualLerpedScale = 180
local orbitAngleX = 0
local orbitAngleY = 45
local isDraggingAxis = false

local mapFrame = nil
local viewport = nil
local mapWorld = nil
local entitiesFolder = nil
local mapCamera = nil
local nameLabel = nil
local controlFrame = nil
local toggleBtn = nil
local maxBtn = nil
local perspectiveBtn = nil

local activeCharacterClones = {}
local minimapInitialized = false
local mapGui
local session, connections, mirrors, localPose = 0, {}, {}, {}
local function watch(signal, fn)
    local token = session
    local conn = signal:Connect(function(...)
        if token == session then fn(...) end
    end)
    table.insert(connections, conn)
    return conn
end

local function stopMap()
    session = session + 1
    minimapInitialized, isDraggingAxis = false, false
    for _, conn in ipairs(connections) do conn:Disconnect() end
    table.clear(connections)
    table.clear(mirrors)
    table.clear(localPose)
    table.clear(activeCharacterClones)
    if mapFrame then mapFrame:Destroy() end
    if mapGui then mapGui:Destroy() end
    mapGui = nil
    mapFrame, viewport, mapWorld, entitiesFolder = nil, nil, nil, nil
end
Utils.registerCleanup("Minimap", stopMap)

local materialColors = {
    [Enum.Material.Grass] = Color3.fromRGB(75, 145, 90),
    [Enum.Material.Sand] = Color3.fromRGB(225, 195, 150),
    [Enum.Material.Concrete] = Color3.fromRGB(140, 140, 145),
    [Enum.Material.Rock] = Color3.fromRGB(115, 105, 100),
    [Enum.Material.Asphalt] = Color3.fromRGB(55, 55, 65),
    [Enum.Material.Water] = Color3.fromRGB(50, 130, 210),
}

local function deepSanitizeAndClone(object)
    if object:IsA("BasePart") then
        if object.Transparency >= 1 or object.Name == "Terrain" then return end
        if object:FindFirstAncestorOfClass("Accessory") or object:FindFirstAncestorOfClass("Tool")
            or object:FindFirstAncestorOfClass("Camera") then return end
        if object:IsDescendantOf(Workspace) and object:FindFirstAncestorOfClass("Model") and Players:GetPlayerFromCharacter(object:FindFirstAncestorOfClass("Model")) then return end

        if not object.Archivable or mirrors[object] then return end
        local shadowCopy = object:Clone()
        if not shadowCopy then return end
        mirrors[object] = shadowCopy
        shadowCopy:ClearAllChildren()
        shadowCopy.LocalTransparencyModifier = 0
        shadowCopy.Anchored = true
        shadowCopy.CanCollide = false
        shadowCopy.CanTouch = false
        shadowCopy.CanQuery = false
        shadowCopy.CastShadow = false

        if not object:IsA("MeshPart") and not object:IsA("UnionOperation") then
            shadowCopy.Material = Enum.Material.SmoothPlastic
            shadowCopy.Color = materialColors[object.Material] or object.Color
        end

        shadowCopy.Parent = mapWorld


    elseif object:IsA("Model") or object:IsA("Folder") or object == CONFIG.ScanFolder then
        for _, node in ipairs(object:GetChildren()) do
            deepSanitizeAndClone(node)
        end
    end
end

local function cleanAndMirrorCharacter(player, character)
    if activeCharacterClones[player] then activeCharacterClones[player]:Destroy(); activeCharacterClones[player] = nil end
    if player == localPlayer then table.clear(localPose) end

    local wasArchivable = character.Archivable
    character.Archivable = true
    local ok, charClone = pcall(function() return character:Clone() end)
    character.Archivable = wasArchivable
    if not ok or not charClone then return end
    if player == localPlayer then
        Utils.linkAvatarParts(character, charClone, localPose)
    end
    charClone.Name = "RenderEntity_" .. player.Name

    for _, desc in ipairs(charClone:GetDescendants()) do
        if desc:IsA("LocalScript") or desc:IsA("Script") or desc:IsA("Sound") then
            desc:Destroy()
        elseif desc:IsA("BasePart") then
            desc.Anchored = true
            desc.CanCollide = false
            desc.CanTouch = false
            desc.CanQuery = false
        end
    end

    charClone.Parent = entitiesFolder
    activeCharacterClones[player] = charClone
end

local function updateLayoutVisuals()
    local targetSize, targetPos, targetAnchor
    if currentMapState == "Small" then
        targetSize = CONFIG.SizeSmall; targetPos = CONFIG.PosNormal; targetAnchor = Vector2.new(1, 0); targetScale = 180
        toggleBtn.Text = "[+]"; maxBtn.Text = "[M]"
    elseif currentMapState == "Large" then
        targetSize = CONFIG.SizeLarge; targetPos = CONFIG.PosNormal; targetAnchor = Vector2.new(1, 0); targetScale = 360
        toggleBtn.Text = "[-]"; maxBtn.Text = "[M]"
    elseif currentMapState == "Full" then
        targetSize = CONFIG.SizeFull; targetPos = CONFIG.PosFull; targetAnchor = Vector2.new(0.5, 0.5); targetScale = 800
        toggleBtn.Text = "[+]"; maxBtn.Text = "[X]"
    end

    if not mapFrame then return end
    local camera = Workspace.CurrentCamera
    if camera then
        local size = camera.ViewportSize
        local side = math.max(80, math.min(targetSize.X.Offset, size.X - (currentMapState == "Full" and 136 or 104), size.Y - 60))
        targetSize = UDim2.fromOffset(side, side)
    end
    UI.Design.motion(mapFrame, 0.2, {Size = targetSize, Position = targetPos, AnchorPoint = targetAnchor})
end

local function styleButton(btn, text, order)
    btn.Size = UDim2.new(0, 44, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
    btn.TextColor3 = Color3.fromRGB(240, 245, 255)
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.LayoutOrder = order
    btn.ZIndex = CONFIG.UI_ZIndex_Controls
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    local line = Instance.new("UIStroke", btn)
    line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    line.Color = UI.PALETTE.Border
    btn.AutoButtonColor = false
    UI.Design.button(btn, btn.BackgroundColor3, UI.PALETTE.BgHover)
    btn.Parent = controlFrame
end

local function initMinimap()
    if minimapInitialized then return end
    minimapInitialized = true

    local token = session
    local playerGui = localPlayer:WaitForChild("PlayerGui", 10)
    if session ~= token then return end
    if not playerGui then minimapInitialized = false; return end
    local parentGui = Instance.new("ScreenGui", playerGui)
    mapGui = parentGui
    parentGui.Name = "NexOs_MinimapGui"
    parentGui.ResetOnSpawn = false

    mapFrame = Instance.new("Frame")
    mapFrame.Name = "MinimapContainer"
    mapFrame.Size = CONFIG.SizeSmall
    mapFrame.Position = CONFIG.PosNormal
    mapFrame.AnchorPoint = Vector2.new(1, 0)
    mapFrame.BackgroundColor3 = CONFIG.UI_BackgroundColor
    mapFrame.BorderSizePixel = 0
    mapFrame.Visible = false
    mapFrame.Parent = parentGui

    Instance.new("UICorner", mapFrame).CornerRadius = UDim.new(0, 6)
    local mainStroke = Instance.new("UIStroke", mapFrame); mainStroke.Color = CONFIG.UI_StrokeColor; mainStroke.Thickness = 1

    viewport = Instance.new("ViewportFrame")
    viewport.Size = UDim2.new(1, -12, 1, -12)
    viewport.Position = UDim2.new(0, 6, 0, 6)
    viewport.BackgroundTransparency = 1
    viewport.BorderSizePixel = 0
    viewport.ClipsDescendants = true
    viewport.ZIndex = CONFIG.UI_ZIndex_Map
    viewport.Parent = mapFrame
    Instance.new("UICorner", viewport).CornerRadius = UDim.new(0, 4)

    mapWorld = Instance.new("Folder", viewport)
    mapWorld.Name = "MapWorld"

    entitiesFolder = Instance.new("Folder", viewport)
    entitiesFolder.Name = "RenderedEntities"

    mapCamera = Instance.new("Camera")
    mapCamera.CameraType = Enum.CameraType.Scriptable
    mapCamera.FieldOfView = 50
    viewport.CurrentCamera = mapCamera
    mapCamera.Parent = mapWorld

    nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, -20, 0, 30)
    nameLabel.Position = UDim2.new(0, 16, 1, -40)
    nameLabel.BackgroundTransparency = 1
    nameLabel.TextColor3 = Color3.fromRGB(255, 235, 60)
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Font = Enum.Font.GothamMedium
    nameLabel.TextSize = 14
    nameLabel.TextStrokeTransparency = 0.5
    nameLabel.Text = localPlayer.DisplayName or localPlayer.Name
    nameLabel.ZIndex = CONFIG.UI_ZIndex_Controls
    nameLabel.Parent = mapFrame

    controlFrame = Instance.new("Frame")
    controlFrame.Size = UDim2.new(0, 50, 0, 160)
    controlFrame.Position = UDim2.new(0, -65, 0, 0)
    controlFrame.BackgroundTransparency = 1
    controlFrame.Parent = mapFrame

    local controlLayout = Instance.new("UIListLayout", controlFrame)
    controlLayout.Padding = UDim.new(0, 4)
    controlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

    toggleBtn = Instance.new("TextButton"); styleButton(toggleBtn, "[+]", 1)
    maxBtn = Instance.new("TextButton"); styleButton(maxBtn, "[M]", 2)
    perspectiveBtn = Instance.new("TextButton"); styleButton(perspectiveBtn, "2D", 3)

    updateLayoutVisuals()
    if Workspace.CurrentCamera then watch(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateLayoutVisuals) end
    watch(CONFIG.ScanFolder.DescendantRemoving, function(obj)
        if mirrors[obj] then mirrors[obj]:Destroy(); mirrors[obj] = nil end
    end)
    watch(CONFIG.ScanFolder.DescendantAdded, function(obj)
        if obj:IsA("BasePart") then deepSanitizeAndClone(obj) end
    end)
    Utils.visitScene(CONFIG.ScanFolder, function()
        return session == token and State.uiRunning and S.MinimapActive
    end, function(obj)
        if obj:IsA("Camera") or obj:IsA("Accessory") or obj:IsA("Tool") then return false end
        if obj:IsA("BasePart") then deepSanitizeAndClone(obj) end
    end)

    toggleBtn.Activated:Connect(function()
        currentMapState = (currentMapState == "Large") and "Small" or "Large"
        updateLayoutVisuals()
    end)

    maxBtn.Activated:Connect(function()
        currentMapState = (currentMapState == "Full") and "Small" or "Full"
        updateLayoutVisuals()
    end)

    perspectiveBtn.Activated:Connect(function()
        mapPerspectiveMode = (mapPerspectiveMode == "2D") and "3D" or "2D"
        perspectiveBtn.Text = mapPerspectiveMode
        orbitAngleX = 0
    end)

    viewport.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            if input.Position.Z > 0 then
                targetScale = math.clamp(targetScale - CONFIG.ZoomIncrement, CONFIG.MinZoomScale, CONFIG.MaxZoomScale)
            else
                targetScale = math.clamp(targetScale + CONFIG.ZoomIncrement, CONFIG.MinZoomScale, CONFIG.MaxZoomScale)
            end
        elseif isDraggingAxis and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if mapPerspectiveMode == "3D" then
                orbitAngleX = orbitAngleX - (input.Delta.X * 0.4)
                orbitAngleY = math.clamp(orbitAngleY + (input.Delta.Y * 0.4), 10, 80)
            end
        end
    end)

    viewport.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
            isDraggingAxis = true
        end
    end)

    watch(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
            isDraggingAxis = false
        end
    end)

    local function onPlayerAdded(player)
        local function refresh(char)
            if char and char == player.Character and player.Parent then cleanAndMirrorCharacter(player, char) end
        end
        watch(player.CharacterRemoving, function()
            if player == localPlayer then table.clear(localPose) end
            if activeCharacterClones[player] then
                activeCharacterClones[player]:Destroy()
                activeCharacterClones[player] = nil
            end
        end)
        watch(player.CharacterAdded, refresh)
        watch(player.CharacterAppearanceLoaded, refresh)
        refresh(player.Character)
    end

    for _, p in ipairs(Players:GetPlayers()) do onPlayerAdded(p) end
    watch(Players.PlayerAdded, onPlayerAdded)
    watch(Players.PlayerRemoving, function(p)
        if activeCharacterClones[p] then activeCharacterClones[p]:Destroy(); activeCharacterClones[p] = nil end
    end)

    local elapsed, budget = 0, 0
    watch(RunService.RenderStepped, function(deltaTime)
        if not S.MinimapActive or not mapFrame or not mapFrame.Visible then return end
        elapsed += deltaTime
        budget += deltaTime
        local interval = 1 / math.clamp(tonumber(S.MinimapFPS) or 60, 15, 60)
        if budget + 0.000001 < interval then return end
        budget = math.clamp(budget - interval, 0, interval)
        deltaTime = elapsed
        elapsed = 0

        local localCharacter = localPlayer.Character
        local localRootPart = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
        if not localRootPart then return end

        local currentFocusPosition = localRootPart.Position
        local mainCamera = Workspace.CurrentCamera
        if not mainCamera then return end

        actualLerpedScale = actualLerpedScale + (targetScale - actualLerpedScale) * (S.UIAnimations == false and 1 or 1 - math.exp(-12 * deltaTime))

        if mapPerspectiveMode == "2D" then
            local cameraHeight = (actualLerpedScale / 2) / math.tan(math.rad(mapCamera.FieldOfView / 2))
            mapCamera.CFrame = CFrame.new(currentFocusPosition + Vector3.new(0, cameraHeight, 0), currentFocusPosition)
        else
            local _, mainCamYaw, _ = mainCamera.CFrame:ToOrientation()
            local combinedYaw = mainCamYaw + math.rad(orbitAngleX)
            local radY = math.rad(orbitAngleY)
            local cameraDistance = (actualLerpedScale / 1.6)

            local offsetVector = Vector3.new(
                cameraDistance * math.cos(radY) * math.sin(combinedYaw),
                cameraDistance * math.sin(radY),
                cameraDistance * math.cos(radY) * math.cos(combinedYaw)
            )

            mapCamera.CFrame = CFrame.new(currentFocusPosition + offsetVector, currentFocusPosition)
        end

        for player, clonedModel in pairs(activeCharacterClones) do
            local realCharacter = player.Character
            local realRoot = realCharacter and realCharacter:FindFirstChild("HumanoidRootPart")
            local realHumanoid = realCharacter and realCharacter:FindFirstChildOfClass("Humanoid")

            if player == localPlayer then
                for part, copy in pairs(localPose) do
                    if part.Parent and copy.Parent then
                        copy.CFrame = part.CFrame
                        copy.Transparency = part.Transparency
                    else
                        localPose[part] = nil
                    end
                end
            elseif realRoot and realHumanoid and realHumanoid.Health > 0 then
                clonedModel.PrimaryPart = clonedModel:FindFirstChild("HumanoidRootPart")

                if clonedModel.PrimaryPart then
                    clonedModel:SetPrimaryPartCFrame(realRoot.CFrame)
                    for _, limb in ipairs(clonedModel:GetChildren()) do
                        if limb:IsA("BasePart") then limb.Transparency = 0 end
                    end
                end
            else
                for _, limb in ipairs(clonedModel:GetChildren()) do
                    if limb:IsA("BasePart") then limb.Transparency = 1 end
                end
            end
        end
    end)
end

registerModule("Render", "Minimap", 440, 50, true, S.MinimapActive, function(v)
    S.MinimapActive = v
    saveConfig()
    if v then
        initMinimap()
        if mapFrame then mapFrame.Visible = true end
    else
        stopMap()
    end
end, function(drawer)
    UI.addSliderOption(drawer, "Refresh limit (FPS)", 15, 60, S.MinimapFPS or 60, function(v)
        S.MinimapFPS = v
        saveConfig()
    end)
    addKeybindOption(drawer, "Minimap Bind", S.MinimapKey or Enum.KeyCode.Unknown, function(k) S.MinimapKey = k; saveConfig() end)
end, false)
