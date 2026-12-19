local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local LP = Services.LP

local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local addCustomFrameOption = UI.addCustomFrameOption

local saveConfig = VH.Config.saveConfig

local teleportToCFrame = Utils.teleportToCFrame
local spectatePlayer = Utils.spectatePlayer
local resetCameraToSelf = Utils.resetCameraToSelf
local enableFreecam = Utils.enableFreecam
local disableFreecam = Utils.disableFreecam

local spectateStatsLabels = State.spectateStatsLabels

local pending, movingTarget, cancelRow, followToggle
local function showCancel(visible)
    if cancelRow and cancelRow.Parent then cancelRow.Visible = visible end
end

local function cancelPending()
    local job = pending
    pending = nil
    if job and job.thread then pcall(task.cancel, job.thread) end
    showCancel(false)
end
local function cancelTeleport()
    cancelPending()
    movingTarget = nil
    if Utils.cancelTeleportTween then
        Utils.cancelTeleportTween()
    elseif State.activeTeleportCleanup then
        State.activeTeleportCleanup(false)
    end
end
Utils.cancelSpectateTeleport = cancelTeleport
Utils.registerCleanup("SpectateTeleport", cancelTeleport)

local function stopFollow()
    if not S.FollowActive then return end
    S.FollowActive, S.FollowTarget = false, nil
    if followToggle then followToggle.Set(false) end
    saveConfig()
end

-- Both freecam shortcuts move directly to the camera, keeping freecam open.
Utils.teleportToCamera = function()
    local camera = Services.Camera
    if not camera or not getHRP() then
        notify("Camera or character unavailable", Color3.fromRGB(218, 38, 38))
        return
    end
    cancelTeleport()
    stopFollow()
    if teleportToCFrame(camera.CFrame, "Normal TP") then
        notify("Teleported character to camera position!", Color3.fromRGB(50, 195, 75))
    end
end

local function loadedRoot(char)
    if not char or not char:IsDescendantOf(workspace) then return nil end
    local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char.PrimaryPart
    if root and root:IsA("BasePart") and root:IsDescendantOf(char) then return root end
    return nil
end

local function readPivot(char)
    if not char then return nil end
    local ok, cf = pcall(char.GetPivot, char)
    if ok and cf and cf.Position.Magnitude > 0.01 and cf.Position.Magnitude < math.huge then
        return cf
    end
    return nil
end

local function requestTeleport(player, label, suffix)
    if pending and pending.target == player then return end
    cancelTeleport()
    local source = LP.Character
    if not source or not getHRP() then
        notify("Self root part not found!", Color3.fromRGB(218, 38, 38))
        return
    end
    local method = S.SpectateTPMethod == "Tween TP" and "Tween TP" or "Normal TP"
    local function move(cf)
        if player.Parent ~= Players or LP.Character ~= source or not getHRP() then return end
        stopFollow()
        if State.isFreecam and method == "Tween TP" then disableFreecam() end
        movingTarget = method == "Tween TP" and player or nil
        showCancel(movingTarget ~= nil)
        if teleportToCFrame(cf + Vector3.new(0, 3, 0), method, S.SpectateTweenSpeed, function()
            movingTarget = nil
            showCancel(false)
        end) then
            local action = method == "Tween TP" and "Tweening to " or "Teleported to "
            notify(action .. label .. player.DisplayName .. (suffix or ""), Color3.fromRGB(50, 195, 75))
        else
            movingTarget = nil
            showCancel(false)
            notify("Teleport unavailable", Color3.fromRGB(218, 38, 38))
        end
    end
    local root = loadedRoot(player.Character)
    if root then
        move(root.CFrame)
        return
    end

    local job = {target = player}
    pending = job
    showCancel(true)
    job.thread = task.defer(function()
        local deadline = os.clock() + 3
        local requested = false
        while pending == job do
            if not State.uiRunning or player.Parent ~= Players or LP.Character ~= source then
                pending = nil
                showCancel(false)
                return
            end
            local char = player.Character
            local part = loadedRoot(char)
            if part then
                pending = nil
                showCancel(false)
                move(part.CFrame)
                return
            end
            local remaining = deadline - os.clock()
            if remaining <= 0 then
                pending = nil
                showCancel(false)
                local pivot = readPivot(char)
                if pivot and char:IsDescendantOf(workspace) and char:FindFirstChildWhichIsA("BasePart") then
                    move(pivot)
                    return
                end
                notify("Target character not loaded", Color3.fromRGB(218, 38, 38))
                return
            end
            local pivot = not requested and workspace.StreamingEnabled and readPivot(char)
            if pivot then
                requested = true
                pcall(function()
                    LP:RequestStreamAroundAsync(pivot.Position, math.min(1, remaining))
                end)
            else
                task.wait(math.min(0.15, remaining))
            end
        end
    end)
end

registerModule("Player", "Spectate & Freecam", 160, 50, false, false, nil, function(drawer)
    local rName = addInfoRowOption(drawer, "Viewing Target Name", State.currentSpectateTarget and State.currentSpectateTarget.DisplayName or "--")
    local rHp = addInfoRowOption(drawer, "Target Health", "--")
    local rTeam = addInfoRowOption(drawer, "Target Team", "--")
    spectateStatsLabels.name = rName.Label
    spectateStatsLabels.hp = rHp.Label
    spectateStatsLabels.team = rTeam.Label

    -- Keep both methods visible, even on small screens or with an old saved method.
    S.SpectateTPMethod = S.SpectateTPMethod == "Tween TP" and "Tween TP" or "Normal TP"
    S.SpectateTweenSpeed = math.clamp(tonumber(S.SpectateTweenSpeed) or 100, 25, 300)
    local selector = addCustomFrameOption(drawer, 40)
    selector.Name = "TeleportMethod"
    local buttons = {}
    local speed = addSliderOption(drawer, "Tween TP Speed", 25, 300, S.SpectateTweenSpeed, function(v)
        S.SpectateTweenSpeed = v
        saveConfig()
    end)
    local function paintMethod()
        if speed.Row then speed.Row.Visible = S.SpectateTPMethod == "Tween TP" end
        for name, control in pairs(buttons) do
            local selected = S.SpectateTPMethod == name
            control.mark.Visible = selected
            control.button.BackgroundColor3 = selected and Color3.fromRGB(54, 47, 85) or Color3.fromRGB(32, 35, 47)
            control.button.TextColor3 = selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(196, 201, 219)
        end
    end
    for index, name in ipairs({"Normal TP", "Tween TP"}) do
        local button = Instance.new("TextButton")
        button.Name = name
        button.Text = name
        button.Size = UDim2.new(0.5, -6, 1, -4)
        button.Position = UDim2.new((index - 1) * 0.5, index == 1 and 4 or 2, 0, 2)
        button.Font = Enum.Font.GothamBold
        button.TextSize = 12
        button.BorderSizePixel = 0
        button.Parent = selector
        Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
        local mark = Instance.new("Frame")
        mark.Name = "Selected"
        mark.BackgroundColor3 = Color3.fromRGB(185, 156, 255)
        mark.BorderSizePixel = 0
        mark.Size = UDim2.new(1, -20, 0, 3)
        mark.Position = UDim2.new(0, 10, 1, -4)
        mark.Parent = button
        Instance.new("UICorner", mark).CornerRadius = UDim.new(1, 0)
        buttons[name] = {button = button, mark = mark}
        button.Activated:Connect(function()
            if S.SpectateTPMethod == name then return end
            cancelTeleport()
            S.SpectateTPMethod = name
            paintMethod()
            UI.playSound("click")
            saveConfig()
        end)
    end
    paintMethod()
    cancelRow = addButtonOption(drawer, "Cancel Teleport", cancelTeleport).Row
    showCancel(false)

    local freecamToggle = addToggleOption(drawer, "Freecam Mode [Scriptable]", State.isFreecam or false, function(v)
        if v then
            enableFreecam()
        else
            disableFreecam()
        end
    end)
    UI.syncFreecamToggle = function(val)
        if freecamToggle and freecamToggle.Set then
            freecamToggle.Set(val == true)
        end
    end

    local freecamSpeed = addSliderOption(drawer, "Freecam Speed", 10, 300, S.FreecamSpeed or 60, function(v)
        S.FreecamSpeed = v
        saveConfig()
    end)

    addButtonOption(drawer, "Teleport Character to Freecam", Utils.teleportToCamera)

    addButtonOption(drawer, "Reset Camera to Character", function()
        cancelTeleport()
        resetCameraToSelf()
        notify("Camera reset to local character", Color3.fromRGB(50, 195, 75))
    end)

    addButtonOption(drawer, "Teleport to Nearest Player", function()
        local myHRP = getHRP()
        if not myHRP then notify("Self root part not found!", Color3.fromRGB(218, 38, 38)); return end
        local nearest, shortestDist = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local target = loadedRoot(p.Character) or readPivot(p.Character)
                if target then
                    local dist = (target.Position - myHRP.Position).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        nearest = p
                    end
                end
            end
        end
        if nearest then
            requestTeleport(nearest, "nearest: ", string.format(" (%.1f studs)", shortestDist))
        else
            notify("No other players found nearby", Color3.fromRGB(218, 38, 38))
        end
    end)

    addButtonOption(drawer, "Teleport to Random Player", function()
        local ready, other = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then table.insert(loadedRoot(p.Character) and ready or other, p) end
        end
        local list = #ready > 0 and ready or other
        if #list > 0 then
            requestTeleport(list[math.random(1, #list)], "random: ")
        else
            notify("No alternative player found to teleport to", Color3.fromRGB(218, 38, 38))
        end
    end)

    followToggle = addToggleOption(drawer, "Auto Follow Target", S.FollowActive, function(v)
        if v then cancelTeleport() end
        S.FollowActive = v
        S.FollowTarget = v and State.currentSpectateTarget or nil
        saveConfig()
    end)

    UI.syncSpectateSettings = function()
        cancelTeleport()
        paintMethod()
        speed.Set(S.SpectateTweenSpeed)
        freecamSpeed.Set(S.FreecamSpeed)
        followToggle.Set(S.FollowActive)
    end

    local frame = addCustomFrameOption(drawer, 240)

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -8, 0, 24)
    box.Position = UDim2.new(0, 4, 0, 2)
    box.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
    box.BorderSizePixel = 0
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 10
    box.TextColor3 = Color3.fromRGB(240, 240, 245)
    box.PlaceholderText = "Search player to view / teleport..."
    box.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
    box.Text = ""
    box.ClearTextOnFocus = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ZIndex = frame.ZIndex + 2
    box.Parent = frame
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
    local bStroke = Instance.new("UIStroke")
    bStroke.Color = Color3.fromRGB(38, 38, 46)
    bStroke.Thickness = 1
    bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    bStroke.Parent = box
    local bPad = Instance.new("UIPadding", box)
    bPad.PaddingLeft = UDim.new(0, 8)
    bPad.PaddingRight = UDim.new(0, 8)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -8, 1, -30)
    scroll.Position = UDim2.new(0, 4, 0, 28)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 70)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ClipsDescendants = true
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    scroll.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local cards = {}
    local empty = Instance.new("TextLabel")
    empty.Size = UDim2.new(1, -4, 0, 36)
    empty.BackgroundTransparency = 1
    empty.TextColor3 = Color3.fromRGB(173, 179, 201)
    empty.Font = Enum.Font.GothamMedium
    empty.TextSize = 11
    empty.Parent = scroll

    local function createCard(p)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, -2, 0, 36)
        card.BorderSizePixel = 0
        card.Parent = scroll
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 4)

        local cStroke = Instance.new("UIStroke")
        cStroke.Thickness = 1
        cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        cStroke.Parent = card

        local pThumb = Instance.new("ImageLabel")
        pThumb.Size = UDim2.new(0, 28, 0, 28)
        pThumb.Position = UDim2.new(0, 4, 0.5, -14)
        pThumb.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
        pThumb.BorderSizePixel = 0
        pThumb.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId) .. "&w=150&h=150"
        pThumb.ScaleType = Enum.ScaleType.Fit
        pThumb.Parent = card
        Instance.new("UICorner", pThumb).CornerRadius = UDim.new(0, 4)

        local info = Instance.new("Frame")
        info.Size = UDim2.new(1, -140, 1, 0)
        info.Position = UDim2.new(0, 36, 0, 0)
        info.BackgroundTransparency = 1
        info.BorderSizePixel = 0
        info.Parent = card

        local nameL = Instance.new("TextLabel")
        nameL.Size = UDim2.new(1, 0, 0, 14)
        nameL.Position = UDim2.new(0, 0, 0, 4)
        nameL.BackgroundTransparency = 1
        nameL.Font = Enum.Font.GothamBold
        nameL.TextSize = 10
        nameL.TextColor3 = Color3.fromRGB(240, 240, 245)
        nameL.TextXAlignment = Enum.TextXAlignment.Left
        nameL.TextTruncate = Enum.TextTruncate.AtEnd
        nameL.Text = p.DisplayName
        nameL.Parent = info

        local userL = Instance.new("TextLabel")
        userL.Size = UDim2.new(1, 0, 0, 12)
        userL.Position = UDim2.new(0, 0, 0, 18)
        userL.BackgroundTransparency = 1
        userL.Font = Enum.Font.Gotham
        userL.TextSize = 8
        userL.TextXAlignment = Enum.TextXAlignment.Left
        userL.TextTruncate = Enum.TextTruncate.AtEnd
        userL.Text = "@" .. p.Name
        userL.Parent = info

        local tp = Instance.new("TextButton")
        tp.Size = UDim2.new(0, 32, 0, 22)
        tp.Position = UDim2.new(1, -88, 0.5, -11)
        tp.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
        tp.BorderSizePixel = 0
        tp.Font = Enum.Font.GothamBold
        tp.TextSize = 9
        tp.TextColor3 = Color3.fromRGB(255, 255, 255)
        tp.Text = "TP"
        tp.Parent = card
        Instance.new("UICorner", tp).CornerRadius = UDim.new(0, 4)

        tp.Activated:Connect(function()
            requestTeleport(p, "")
        end)

        local view = Instance.new("TextButton")
        view.Size = UDim2.new(0, 50, 0, 22)
        view.Position = UDim2.new(1, -52, 0.5, -11)
        view.BorderSizePixel = 0
        view.Font = Enum.Font.GothamBold
        view.TextSize = 9
        view.TextColor3 = Color3.fromRGB(255, 255, 255)
        view.Parent = card
        Instance.new("UICorner", view).CornerRadius = UDim.new(0, 4)

        view.Activated:Connect(function()
            if State.currentSpectateTarget == p then
                spectatePlayer(nil)
            else
                spectatePlayer(p)
            end
        end)
        return {
            card = card, stroke = cStroke, username = userL, view = view,
            search = (p.DisplayName .. " @" .. p.Name):lower(),
        }
    end

    local function filterCards()
        local query = box.Text:lower():match("^%s*(.-)%s*$")
        local any = false
        for _, item in pairs(cards) do
            local visible = query == "" or item.search:find(query, 1, true) ~= nil
            item.card.Visible = visible
            any = any or visible
        end
        empty.Text = query == "" and "No other players" or "No matching players"
        empty.Visible = not any
    end

    local function renderPlayers()
        if not box.Parent or not State.uiRunning then return end
        local accent = State.currentThemeColor or Color3.fromRGB(141, 47, 196)
        for p, item in pairs(cards) do
            local selected = p == State.currentSpectateTarget
            if item.selected ~= selected then
                item.selected = selected
                item.card.BackgroundColor3 = selected and Color3.fromRGB(36, 36, 48) or Color3.fromRGB(24, 24, 28)
                item.stroke.Color = selected and accent or Color3.fromRGB(38, 38, 46)
                item.username.TextColor3 = selected and accent or Color3.fromRGB(150, 150, 160)
                item.view.BackgroundColor3 = selected and Color3.fromRGB(218, 38, 38) or Color3.fromRGB(45, 45, 54)
                item.view.Text = selected and "UNVIEW" or "VIEW"
            end
        end
    end

    UI.refreshSpectateSelector = renderPlayers
    box:GetPropertyChangedSignal("Text"):Connect(function()
        scroll.CanvasPosition = Vector2.zero
        filterCards()
    end)

    local function addPlayer(p)
        if p ~= LP and not cards[p] then cards[p] = createCard(p) end
    end
    local addedCon = Players.PlayerAdded:Connect(function(p)
        addPlayer(p)
        renderPlayers()
        filterCards()
    end)
    local removedCon = Players.PlayerRemoving:Connect(function(p)
        if (pending and pending.target == p) or movingTarget == p then cancelTeleport() end
        if State.currentSpectateTarget == p then spectatePlayer(nil) end
        if cards[p] then
            cards[p].card:Destroy()
            cards[p] = nil
        end
        filterCards()
    end)
    for _, p in ipairs(Players:GetPlayers()) do addPlayer(p) end
    filterCards()

    box.Destroying:Connect(function()
        cancelTeleport()
        addedCon:Disconnect(); removedCon:Disconnect()
        if UI.refreshSpectateSelector == renderPlayers then
            UI.refreshSpectateSelector, UI.syncFreecamToggle, UI.syncSpectateSettings = nil, nil, nil
            spectateStatsLabels.name, spectateStatsLabels.hp, spectateStatsLabels.team = nil, nil, nil
            cancelRow, followToggle = nil, nil
        end
        table.clear(cards)
    end)
    table.insert(S.Connections, addedCon)
    table.insert(S.Connections, removedCon)
    renderPlayers()
end, true, 340, 480)