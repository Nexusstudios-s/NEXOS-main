local VH = _G.VoidHub
local Utils = {}

local Services = VH.Services
local State = VH.State

Utils.getChar = function() return Services.LP.Character end
Utils.getHRP = function() local c = Utils.getChar(); return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart) end
Utils.getHum = function() local c = Utils.getChar(); return c and c:FindFirstChildOfClass("Humanoid") end

Utils.restoreCharacterCollisions = function(char)
    char = char or Utils.getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if part.Name == "HumanoidRootPart" then
                part.CanCollide = false
            elseif not part:IsA("Accessory") and not part:FindFirstAncestorOfClass("Accessory") and not part:FindFirstAncestorOfClass("Tool") then
                if part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Head" then
                    part.CanCollide = true
                end
            end
        end
    end
end

Utils.registerCleanup = function(key, fn)
    VH.CleanupCallbacks = VH.CleanupCallbacks or {}
    VH.CleanupCallbacks[key] = fn
end

-- Shared by the two local, one-shot cleanup actions. Never touch an avatar or its gear.
do
    local running = {}
    local function protected(node, world)
        local player = Services.LP
        local character = player and player.Character
        while node and node ~= world do
            if node == character or node:IsA("Tool") or node:IsA("Accessory") then return true end
            if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then return true end
            node = node.Parent
        end
        return node ~= world
    end

    function Utils.runLocalCleanup(label, accepts)
        local world = Services.Workspace
        if not world or not State.uiRunning or running[label] then return end
        running[label] = true
        local count, failed = 0, 0
        local ok = pcall(function()
            local deadline = os.clock() + 0.002
            for i, obj in ipairs(world:GetDescendants()) do
                if not State.uiRunning then return end
                if obj.Parent and accepts(obj) and not protected(obj, world) then
                    local removed = pcall(function() obj:Destroy() end)
                    if removed and not obj.Parent then count += 1 else failed += 1 end
                end
                if i % 64 == 0 and os.clock() >= deadline then
                    task.wait()
                    deadline = os.clock() + 0.002
                end
            end
        end)
        running[label] = nil
        if not State.uiRunning then return end
        local result = string.format("%s  /  %d removed locally", label, count)
        if not ok then result ..= "  /  scan interrupted" end
        if failed > 0 then result ..= string.format("  /  %d failed", failed) end
        Utils.notify(result, (not ok or failed > 0) and Color3.fromRGB(235, 169, 75)
            or (count > 0 and Color3.fromRGB(50, 195, 75) or Color3.fromRGB(175, 182, 202)))
    end
end

Utils.getClosestPlayer = function(maxDist)
    local myHRP = Utils.getHRP()
    if not myHRP then return nil end
    local best, bestDist = nil, maxDist or math.huge
    for _, p in ipairs(Services.Players:GetPlayers()) do
        if p ~= Services.LP and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso") or p.Character.PrimaryPart
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local d = (hrp.Position - myHRP.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = p
                end
            end
        end
    end
    return best
end

Utils.findPlayer = function(query, allowClosestFallback)
    if type(query) ~= "string" then
        return allowClosestFallback and Utils.getClosestPlayer() or nil
    end
    local q = query:gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if q == "" then
        return allowClosestFallback and Utils.getClosestPlayer() or nil
    end
    for _, p in ipairs(Services.Players:GetPlayers()) do
        if p ~= Services.LP then
            if p.Name:lower() == q or p.DisplayName:lower() == q then
                return p
            end
        end
    end
    for _, p in ipairs(Services.Players:GetPlayers()) do
        if p ~= Services.LP then
            if p.Name:lower():sub(1, #q) == q or p.DisplayName:lower():sub(1, #q) == q then
                return p
            end
        end
    end
    for _, p in ipairs(Services.Players:GetPlayers()) do
        if p ~= Services.LP then
            if p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then
                return p
            end
        end
    end
    return allowClosestFallback and Utils.getClosestPlayer() or nil
end

local repHolder = nil
local function getRepHolder()
    if repHolder and repHolder.Parent then return repHolder end
    local p = Instance.new("Part")
    p.Name = "NexOs_RepHolder"
    p.Size = Vector3.new(0.2, 0.2, 0.2)
    p.Transparency = 1
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CFrame = CFrame.new(0, -1e6, 0)
    p.Parent = Services.Workspace
    repHolder = p
    return p
end

Utils.setRepRoot = function(root, target)
    if not root or type(sethiddenproperty) ~= "function" then return false end
    if target ~= nil then
        local okHandle, handle = pcall(function()
            local box = getRepHolder()
            box:SetAttribute("r", target)
            return box:GetAttribute("r")
        end)
        if okHandle and handle ~= nil then
            local okRef = pcall(sethiddenproperty, root, "PhysicsRepRootRef", handle)
            if okRef then return true end
        end
    else
        pcall(sethiddenproperty, root, "PhysicsRepRootRef", nil)
    end
    local okPart = pcall(sethiddenproperty, root, "PhysicsRepRootPart", target)
    return okPart
end

local activeWeldRide = nil
Utils.stopWeldRide = function(key)
    if not activeWeldRide then return end
    if key and activeWeldRide.key ~= key then return end
    local ride = activeWeldRide
    activeWeldRide = nil
    if ride.jumpConn then pcall(function() ride.jumpConn:Disconnect() end) end
    if ride.physConn then pcall(function() ride.physConn:Disconnect() end) end
    if ride.followConn then pcall(function() ride.followConn:Disconnect() end) end
    if ride.root.Parent then pcall(Utils.setRepRoot, ride.root, nil) end
    if ride.hum.Parent and ride.hum.Sit then ride.hum.Sit = ride.wasSeated end
    if ride.onStop then pcall(ride.onStop) end
end

Utils.startWeldRide = function(opts)
    Utils.stopWeldRide()
    local target = opts and opts.target
    if not target or target == Services.LP or not target.Character then return false end
    local hum = Utils.getHum()
    local root = Utils.getHRP()
    if not hum or not root then return false end

    local ride = { key = opts.key, onStop = opts.onStop, root = root, hum = hum, wasSeated = hum.Sit }
    hum.Sit = true
    local function stopIfCurrent()
        if activeWeldRide == ride then Utils.stopWeldRide(ride.key) end
    end
    activeWeldRide = ride

    ride.physConn = Services.RunService.Heartbeat:Connect(function()
        if activeWeldRide ~= ride or not State.uiRunning then return end
        local myR = Utils.getHRP()
        local tChar = target.Parent == Services.Players and target.Character
        if myR == root and tChar then
            local repTarget = opts.getRepTarget and opts.getRepTarget(tChar) or (tChar:FindFirstChild("HumanoidRootPart") or tChar.PrimaryPart)
            if repTarget then
                Utils.setRepRoot(myR, repTarget)
            end
        end
    end)

    ride.followConn = Services.RunService.PreSimulation:Connect(function()
        if activeWeldRide ~= ride or not State.uiRunning then return end
        local curHum = Utils.getHum()
        local curRoot = Utils.getHRP()
        local tChar = target.Parent == Services.Players and target.Character
        if curHum ~= hum or not curHum.Sit or curRoot ~= root or not tChar then
            task.defer(stopIfCurrent)
            return
        end
        local goalCF = opts.getGoalCFrame and opts.getGoalCFrame(tChar)
        if not goalCF then
            task.defer(stopIfCurrent)
            return
        end
        curRoot.CFrame = goalCF
        curRoot.AssemblyLinearVelocity = Vector3.zero
        curRoot.AssemblyAngularVelocity = Vector3.zero
    end)

    ride.jumpConn = Services.UserInputService.JumpRequest:Connect(function()
        if activeWeldRide == ride then
            Utils.stopWeldRide(ride.key)
        end
    end)

    return true
end

Utils.notify = function(msg, color, iconOrUserId)
    if VH.UI and VH.UI.showToast then
        VH.UI.showToast(msg, color, iconOrUserId)
    else
        print("[NexOs] Notification:", tostring(msg))
    end
end

function Utils.nametagColor(colorStyle)
    local baseColor = State.currentThemeColor or Color3.fromRGB(141, 47, 196)
    if colorStyle == "Gold Luxury" or colorStyle == "Gold" then
        baseColor = Color3.fromRGB(255, 215, 0)
    elseif colorStyle == "Neon Crimson" or colorStyle == "Crimson" then
        baseColor = Color3.fromRGB(255, 60, 70)
    elseif colorStyle == "Cyan Neon" or colorStyle == "Cyan" then
        baseColor = Color3.fromRGB(0, 230, 255)
    elseif colorStyle == "Emerald Neon" or colorStyle == "Emerald" then
        baseColor = Color3.fromRGB(50, 255, 120)
    elseif colorStyle == "Pure White" or colorStyle == "White" then
        baseColor = Color3.fromRGB(255, 255, 255)
    end
    if colorStyle == "Rainbow / Chroma" then return Color3.fromHSV((tick() * 0.4) % 1, 0.85, 1) end
    return baseColor
end

local function stopNametagColor()
    if State.nametagRainbowConn then State.nametagRainbowConn:Disconnect() end
    State.nametagRainbowConn, State.nametagHead = nil, nil
end
Utils.registerCleanup("NametagColor", stopNametagColor)
Utils.updateLocalNametag = function()
    local char = Services.LP.Character; if not char then return end
    local head = char:FindFirstChild("Head"); if not head then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local bill = head:FindFirstChild("VoidCustomNametag")
    local S = State.S

    if S.HideDefaultNametag then
        if hum then pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end) end
    else
        if hum and not S.HideNametags then pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer end) end
    end

    if S.CustomNametag then
        local offsetStuds = (S.NametagOffsetY or 25) / 10
        local textSize = S.NametagTextSize or 22
        local nameText = (S.CustomNametagText and S.CustomNametagText ~= "") and S.CustomNametagText or "WeAreSkidding"
        local subText = S.CustomNametagSubText or ""
        local showBadge = S.NametagShowBadge ~= false
        local showHealth = S.NametagShowHealth
        local colorStyle = S.NametagColorStyle or "NexOs Theme"

        local baseColor = Utils.nametagColor(colorStyle)

        if not bill then
            bill = Instance.new("BillboardGui")
            bill.Name = "VoidCustomNametag"
            bill.Size = UDim2.new(0, 260, 0, 70)
            bill.StudsOffset = Vector3.new(0, offsetStuds, 0)
            bill.AlwaysOnTop = true
            bill.ClipsDescendants = false
            bill.Parent = head

            local container = Instance.new("Frame")
            container.Name = "Container"
            container.Size = UDim2.new(1, 0, 1, 0)
            container.BackgroundTransparency = 1
            container.BorderSizePixel = 0
            container.Parent = bill

            local listLayout = Instance.new("UIListLayout")
            listLayout.SortOrder = Enum.SortOrder.LayoutOrder
            listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
            listLayout.Padding = UDim.new(0, 2)
            listLayout.Parent = container

            local topRow = Instance.new("Frame")
            topRow.Name = "TopRow"
            topRow.LayoutOrder = 1
            topRow.Size = UDim2.new(1, 0, 0, textSize + 4)
            topRow.BackgroundTransparency = 1
            topRow.BorderSizePixel = 0
            topRow.Parent = container

            local rowLayout = Instance.new("UIListLayout")
            rowLayout.FillDirection = Enum.FillDirection.Horizontal
            rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
            rowLayout.Padding = UDim.new(0, 4)
            rowLayout.Parent = topRow

            local badge = Instance.new("ImageLabel")
            badge.Name = "VerifiedBadge"
            badge.Size = UDim2.new(0, textSize - 4, 0, textSize - 4)
            badge.BackgroundTransparency = 1
            badge.Image = "rbxassetid://10888373651"
            badge.Visible = showBadge == true
            badge.Parent = topRow

            local lbl = Instance.new("TextLabel")
            lbl.Name = "NameLabel"
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.GothamBold
            lbl.TextColor3 = baseColor
            lbl.TextSize = textSize
            lbl.TextStrokeTransparency = 0.4
            lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            lbl.Text = nameText
            lbl.AutomaticSize = Enum.AutomaticSize.X
            lbl.Size = UDim2.new(0, 0, 1, 0)
            lbl.Parent = topRow

            local subLbl = Instance.new("TextLabel")
            subLbl.Name = "SubLabel"
            subLbl.LayoutOrder = 2
            subLbl.BackgroundTransparency = 1
            subLbl.Font = Enum.Font.GothamMedium
            subLbl.TextColor3 = Color3.fromRGB(220, 220, 230)
            subLbl.TextSize = math.max(10, textSize - 10)
            subLbl.TextStrokeTransparency = 0.5
            subLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            subLbl.Text = subText
            subLbl.Size = UDim2.new(1, 0, 0, 14)
            subLbl.Visible = (subText ~= "")
            subLbl.Parent = container

            local hpLbl = Instance.new("TextLabel")
            hpLbl.Name = "HpLabel"
            hpLbl.LayoutOrder = 3
            hpLbl.BackgroundTransparency = 1
            hpLbl.Font = Enum.Font.GothamBold
            hpLbl.TextColor3 = Color3.fromRGB(76, 217, 100)
            hpLbl.TextSize = 10
            hpLbl.TextStrokeTransparency = 0.5
            hpLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            hpLbl.Size = UDim2.new(1, 0, 0, 12)
            hpLbl.Visible = showHealth == true
            hpLbl.Text = hum and string.format("%.0f / %.0f HP", hum.Health, hum.MaxHealth) or ""
            hpLbl.Parent = container

            bill.AncestryChanged:Connect(function(_, parent)
                if not parent and S.CustomNametag and char and char.Parent then
                    task.wait(0.1)
                    if S.CustomNametag and head and head.Parent then bill.Parent = head end
                end
            end)
        else
            bill.StudsOffset = Vector3.new(0, offsetStuds, 0)
            local container = bill:FindFirstChild("Container")
            if container then
                local topRow = container:FindFirstChild("TopRow")
                if topRow then
                    local badge = topRow:FindFirstChild("VerifiedBadge")
                    if badge then
                        badge.Visible = showBadge
                        badge.Size = UDim2.fromOffset(textSize - 4, textSize - 4)
                    end
                    local lbl = topRow:FindFirstChild("NameLabel")
                    if lbl then
                        lbl.Text = nameText
                        lbl.TextSize = textSize
                        lbl.TextColor3 = baseColor
                    end
                end
                local subLbl = container:FindFirstChild("SubLabel")
                if subLbl then
                    subLbl.Text = subText
                    subLbl.Visible = (subText ~= "")
                    subLbl.TextSize = math.max(10, textSize - 10)
                end
                local hpLbl = container:FindFirstChild("HpLabel")
                if hpLbl then
                    hpLbl.Visible = (showHealth == true)
                    if showHealth and hum then
                        hpLbl.Text = string.format("%.0f / %.0f HP", hum.Health, hum.MaxHealth)
                    end
                end
            end
        end

        if colorStyle == "Rainbow / Chroma" or colorStyle == "Rainbow" or colorStyle == "Chroma" then
            if State.nametagHead ~= head then stopNametagColor() end
            if not State.nametagRainbowConn then
                State.nametagHead = head
                State.nametagRainbowConn = Services.RunService.RenderStepped:Connect(function()
                    if not State.uiRunning or not head.Parent or not S.CustomNametag or (S.NametagColorStyle ~= "Rainbow / Chroma" and S.NametagColorStyle ~= "Rainbow" and S.NametagColorStyle ~= "Chroma") then
                        if State.nametagRainbowConn then
                            State.nametagRainbowConn:Disconnect()
                            State.nametagRainbowConn = nil
                        end
                        return
                    end
                    local col = Color3.fromHSV((tick() * 0.4) % 1, 0.85, 1)
                    local curBill = head and head:FindFirstChild("VoidCustomNametag")
                    local c = curBill and curBill:FindFirstChild("Container")
                    local tr = c and c:FindFirstChild("TopRow")
                    local l = tr and tr:FindFirstChild("NameLabel")
                    if l then l.TextColor3 = col end
                end)
            end
        else
            if State.nametagRainbowConn then
                State.nametagRainbowConn:Disconnect()
                State.nametagRainbowConn = nil
            end
        end
    else
        if State.nametagRainbowConn then
            State.nametagRainbowConn:Disconnect()
            State.nametagRainbowConn = nil
        end
        if bill then bill:Destroy() end
        if hum and not S.HideNametags and not S.HideDefaultNametag then
            pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer end)
        end
    end
end

local function replaceCaseInsensitiveFast(str, lowerStr, lowerTarget, replacement)
    if not lowerTarget or lowerTarget == "" then return str, lowerStr end
    local firstS, firstE = lowerStr:find(lowerTarget, 1, true)
    if not firstS then return str, lowerStr end

    local parts = {}
    local lowerRep = string.lower(replacement)
    local lowerParts = {}
    local lastEnd = 1
    local s, e = firstS, firstE
    while s do
        if s > lastEnd then
            table.insert(parts, str:sub(lastEnd, s - 1))
            table.insert(lowerParts, lowerStr:sub(lastEnd, s - 1))
        end
        table.insert(parts, replacement)
        table.insert(lowerParts, lowerRep)
        lastEnd = e + 1
        s, e = lowerStr:find(lowerTarget, lastEnd, true)
    end
    if lastEnd <= #str then
        table.insert(parts, str:sub(lastEnd))
        table.insert(lowerParts, lowerStr:sub(lastEnd))
    end
    return table.concat(parts), table.concat(lowerParts)
end

local spoofCache = {
    username = nil,
    displayName = nil,
    targets = {}
}

local function getCachedSpoofTargets()
    local lp = Services.LP or Services.Players.LocalPlayer
    local username = (lp and lp.Name) or ""
    local displayName = (lp and lp.DisplayName) or ""
    if spoofCache.username ~= username or spoofCache.displayName ~= displayName then
        spoofCache.username = username
        spoofCache.displayName = displayName
        local targets = {}
        if displayName ~= "" then
            table.insert(targets, { raw = displayName, lower = string.lower(displayName) })
        end
        if username ~= "" and string.lower(username) ~= string.lower(displayName) then
            table.insert(targets, { raw = username, lower = string.lower(username) })
        end
        table.sort(targets, function(a, b) return #a.raw > #b.raw end)
        spoofCache.targets = targets
    end
    return spoofCache.targets
end

local function readObjTextSafe(o) return o.Text end
local function writeObjTextSafe(o, v) o.Text = v end

Utils.processUISpoofText = function(obj)
    if not obj then return end
    local S = State.S
    local data = S.UISpoofObjects and S.UISpoofObjects[obj]
    local okTxt, txt = pcall(readObjTextSafe, obj)
    if not okTxt or type(txt) ~= "string" or txt == "" then return end

    if data and data.OriginalText == nil then
        data.OriginalText = txt
    end
    local sourceText = (data and data.OriginalText) or txt
    if sourceText == "" then return end

    local targets = getCachedSpoofTargets()
    if #targets == 0 then return end

    local lowerSource = string.lower(sourceText)
    local hasMatch = false
    for i = 1, #targets do
        if lowerSource:find(targets[i].lower, 1, true) then
            hasMatch = true
            break
        end
    end

    local result = sourceText
    if hasMatch then
        local newName = (S.CustomUIText and S.CustomUIText ~= "") and S.CustomUIText or S.SessionSpoofName or State.SessionSpoofName or "Guest_1337"
        local curLower = lowerSource
        for i = 1, #targets do
            result, curLower = replaceCaseInsensitiveFast(result, curLower, targets[i].lower, newName)
        end
    end

    if result ~= txt then
        if data then
            data.Updating = true
            data.LastSpoofedText = result
        end
        pcall(writeObjTextSafe, obj, result)
        if data then data.Updating = false end
    end
end

do
    local previous
    function Utils.revertTallAnimations()
        local S = State.S
        if S.TallRunningConn then S.TallRunningConn:Disconnect(); S.TallRunningConn = nil end
        for _, key in ipairs({"TallWalkTrack", "TallIdleTrack"}) do
            local track = S[key]
            S[key] = nil
            if track then pcall(function() track:Stop(0.1); track:Destroy() end) end
        end
        local saved = previous
        previous = nil
        if not saved or not saved.hum.Parent then return end
        local hum = saved.hum
        if hum.WalkSpeed == 34 then hum.WalkSpeed = S.ForceWalkSpeed and S.WalkSpeed or saved.speed end
        if hum.JumpPower == 75 then hum.JumpPower = S.ForceJumpPower and S.JumpPower or saved.jump end
        if math.abs(hum.JumpHeight - 7.2) < 0.001 then hum.JumpHeight = saved.height end
        if hum.UseJumpPower then hum.UseJumpPower = S.ForceJumpPower or saved.power end
    end
    Utils.registerCleanup("TallAnimations", Utils.revertTallAnimations)

    function Utils.applyTallAnimations(char)
        local S = State.S
        if not State.uiRunning or not S.TallAnim or char ~= Services.LP.Character then return end
        Utils.revertTallAnimations()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local function cancel(message)
            Utils.revertTallAnimations()
            local item = VH.UI.moduleButtons["Tall Animations R15"]
            S.TallAnim = false
            if item then item.SetActive(false) end
            Utils.notify(message, Color3.fromRGB(241, 196, 15))
        end
        if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then
            return cancel("Tall Animations requires an R15 character")
        end
        local function loadTrack(id)
            local anim = Instance.new("Animation")
            anim.AnimationId = "rbxassetid://" .. id
            local ok, track = pcall(hum.LoadAnimation, hum, anim)
            anim:Destroy()
            assert(ok and track)
            track.Looped = true
            return track
        end
        local ok = pcall(function()
            S.TallWalkTrack = loadTrack("128769966446762")
            S.TallIdleTrack = loadTrack("87574253549013")
            previous = {hum=hum, speed=hum.WalkSpeed, jump=hum.JumpPower, height=hum.JumpHeight, power=hum.UseJumpPower}
            hum.WalkSpeed, hum.UseJumpPower, hum.JumpPower, hum.JumpHeight = 34, true, 75, 7.2
            local function update(speed)
                if not previous or previous.hum ~= hum then return end
                local play = speed > 0 and S.TallWalkTrack or S.TallIdleTrack
                local stop = speed > 0 and S.TallIdleTrack or S.TallWalkTrack
                if stop.IsPlaying then stop:Stop(0.12) end
                if not play.IsPlaying then play:Play(0.12) end
            end
            S.TallRunningConn = hum.Running:Connect(update)
            update(hum.MoveDirection.Magnitude)
        end)
        if not ok then cancel("Could not load Tall Animations") end
    end
end

local customIdleGen = 0
function Utils.stopCustomIdle()
    customIdleGen = customIdleGen + 1
    local S = State.S
    local track, conn = S.CustomIdleTrack, S.CustomIdleConn
    S.CustomIdleTrack, S.CustomIdleConn = nil, nil
    if conn then pcall(function() conn:Disconnect() end) end
    if track then
        pcall(function() track:Stop(0.12); track:Destroy() end)
    end
end
Utils.registerCleanup("IdleAnimation", Utils.stopCustomIdle)

-- Carga un track de verdad (espera a que tenga Length) y prueba el ID real si es un envoltorio.
local function loadIdleTrack(animator, animId, gen)
    local function try(id)
        local anim = Instance.new("Animation"); anim.AnimationId = id
        local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
        if not ok or not track then anim:Destroy(); return nil end
        pcall(function() game:GetService("ContentProvider"):PreloadAsync({anim}) end)
        local t0 = os.clock()
        while track.Length <= 0 and os.clock() - t0 < 3 do
            if gen ~= customIdleGen then break end
            task.wait(0.05)
        end
        anim:Destroy()
        if track.Length <= 0 then pcall(function() track:Destroy() end); return nil end
        return track
    end
    local track = try(animId)
    if track or gen ~= customIdleGen then return track end
    local real
    pcall(function()
        for _, obj in ipairs(game:GetObjects(animId)) do
            if obj:IsA("Animation") and obj.AnimationId ~= "" then real = real or obj.AnimationId end
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("Animation") and d.AnimationId ~= "" then real = real or d.AnimationId end
            end
            pcall(function() obj:Destroy() end)
        end
    end)
    if real and real ~= animId then return try(real) end
    return nil
end

-- La animacion Idle personalizada se reproduce SOLO cuando estas quieto en el suelo (prioridad
-- Action, por encima del Animate de Roblox) y se detiene al moverte, saltar, caer, nadar, trepar,
-- sentarte o volar, para que el resto de animaciones normales sigan funcionando.
Utils.applyCustomIdle = function(char)
    Utils.stopCustomIdle()
    local S = State.S
    if not char or not S.CustomIdleAnim then return end
    local hum = char:FindFirstChildOfClass("Humanoid"); if not hum then return end

    local animId = tostring(S.CustomIdleID or "")
    if animId:match("^%d+$") then animId = "rbxassetid://" .. animId end
    if animId == "" then animId = State.animPresets[math.random(1, #State.animPresets)]; S.CustomIdleID = animId end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then animator = Instance.new("Animator"); animator.Parent = hum end

    local gen = customIdleGen
    task.spawn(function()
        local track = loadIdleTrack(animator, animId, gen)
        if not track and gen == customIdleGen and animId ~= "rbxassetid://507766666" then
            Utils.notify("Esa animacion no cargo en este juego. Usando una de respaldo.", Color3.fromRGB(235, 169, 75))
            S.CustomIdleID = "rbxassetid://507766666"
            track = loadIdleTrack(animator, S.CustomIdleID, gen)
        end
        if gen ~= customIdleGen or not char.Parent then
            if track then pcall(function() track:Destroy() end) end
            return
        end
        if not track then
            Utils.notify("No se pudo cargar la animacion idle.", Color3.fromRGB(218, 38, 38))
            return
        end
        track.Looped = true
        track.Priority = Enum.AnimationPriority.Action
        S.CustomIdleTrack = track

        local badStates = {
            [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Freefall] = true,
            [Enum.HumanoidStateType.Flying] = true, [Enum.HumanoidStateType.Swimming] = true,
            [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Seated] = true,
            [Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Ragdoll] = true,
            [Enum.HumanoidStateType.FallingDown] = true, [Enum.HumanoidStateType.PlatformStanding] = true,
        }
        S.CustomIdleConn = Services.RunService.Heartbeat:Connect(function()
            if gen ~= customIdleGen or not S.CustomIdleAnim or hum.Health <= 0 then return end
            local idle = hum.MoveDirection.Magnitude < 0.1 and not hum.Sit and not badStates[hum:GetState()]
                and not S.Fly and not S.FlyBypass and not S.TallAnim
            if idle and not track.IsPlaying then
                pcall(function() track:Play(0.2, 1, 1) end)
            elseif not idle and track.IsPlaying then
                pcall(function() track:Stop(0.2) end)
            end
        end)
    end)
end

-- GOD MODE (lado cliente).
-- Importante: ningun script de cliente puede bloquear el dano que aplica el SERVIDOR; este modo
-- funciona en juegos donde la vida/dano se calcula en el cliente (caida, LocalScripts, kill-parts
-- locales, etc.). Capas: bloqueo de vida (HealthChanged + Stepped + Heartbeat), estado Dead y
-- ragdoll desactivados, ForceField local invisible y BreakJointsOnDeath apagado.
local godConns = {}
local godForceField
local godOrigMaxHealth

local function clearGodConns()
    for _, c in ipairs(godConns) do pcall(function() c:Disconnect() end) end
    table.clear(godConns)
    local S = State.S
    if S.GodModeConn then pcall(function() S.GodModeConn:Disconnect() end); S.GodModeConn = nil end
end

Utils.applyGodMode = function(character)
    local S = State.S
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
    if not humanoid then return end
    clearGodConns()
    if godForceField then pcall(function() godForceField:Destroy() end); godForceField = nil end

    if not godOrigMaxHealth and humanoid.MaxHealth > 0 and humanoid.MaxHealth < 1e6 then
        godOrigMaxHealth = humanoid.MaxHealth
    end
    local blockRagdoll = S.GodBlockRagdoll ~= false
    local function setup()
        pcall(function()
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
            if blockRagdoll then
                humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end
            humanoid.BreakJointsOnDeath = false
            humanoid.MaxHealth = 1e9
        end)
    end
    setup()

    local function lock()
        if not humanoid.Parent then return end
        if humanoid.MaxHealth < 1e9 then pcall(function() humanoid.MaxHealth = 1e9 end) end
        if humanoid.Health < humanoid.MaxHealth then pcall(function() humanoid.Health = humanoid.MaxHealth end) end
    end
    lock()

    table.insert(godConns, humanoid.HealthChanged:Connect(lock))
    table.insert(godConns, Services.RunService.Stepped:Connect(lock))
    local hb = Services.RunService.Heartbeat:Connect(lock)
    S.GodModeConn = hb
    table.insert(godConns, humanoid.StateChanged:Connect(function(_, new)
        if new == Enum.HumanoidStateType.Dead
            or (blockRagdoll and (new == Enum.HumanoidStateType.FallingDown or new == Enum.HumanoidStateType.Ragdoll)) then
            setup()
            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            lock()
        end
    end))

    if S.GodForceField ~= false then
        local ok, ff = pcall(function()
            local f = Instance.new("ForceField")
            f.Name = "NexOsGodFF"
            f.Visible = false
            f.Parent = character
            return f
        end)
        if ok then
            godForceField = ff
            table.insert(godConns, character.ChildRemoved:Connect(function(child)
                if child == godForceField and State.S.GodMode then
                    task.defer(function()
                        if character.Parent and State.S.GodMode then
                            pcall(function() godForceField.Parent = character end)
                        end
                    end)
                end
            end))
        end
    end
end

Utils.disableGodMode = function()
    clearGodConns()
    if godForceField then pcall(function() godForceField:Destroy() end); godForceField = nil end
    local char = Services.LP.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        pcall(function()
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
            humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            humanoid.BreakJointsOnDeath = true
            local restore = godOrigMaxHealth or 100
            humanoid.MaxHealth = restore
            humanoid.Health = math.min(humanoid.Health, restore)
        end)
    end
    godOrigMaxHealth = nil
end

-- Float: BodyVelocity vertical + animacion de flotar (reutiliza el controlador de animaciones de vuelo).
-- Usa el set "Flight Pack" (cuyas animaciones si cargan), sin salto/caida.
local function floatAnimSetName()
    local name = State.S.FlightAnimSet
    if name == "Flight Pack" or name == "Flight Pack Classic" then return name end
    return "Flight Pack"
end

Utils.toggleFloat = function(v)
    local S = State.S
    S.Float = v; local char = Services.LP.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if v and hrp then
        if not S.FloatBody then
            S.FloatBody = Instance.new("BodyVelocity"); S.FloatBody.Name = "VoidFloatBody"
            S.FloatBody.Velocity = Vector3.new(0, 0, 0); S.FloatBody.MaxForce = Vector3.new(0, math.huge, 0); S.FloatBody.Parent = hrp
        end
        if not S.FloatAnimConn then
            S.FloatAnimConn = Services.RunService.Heartbeat:Connect(function()
                if not S.Float then return end
                if S.Fly or S.FlyBypass then return end   -- el vuelo maneja su propia animacion
                if S.FloatAnimation == false then return end
                local c = Services.LP.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                if not c or not h then return end
                pcall(Utils.setFlightAnimationState, c, h, h.MoveDirection.Magnitude > 0.1, false, floatAnimSetName(), true)
            end)
        end
    else
        if S.FloatBody then S.FloatBody:Destroy(); S.FloatBody = nil end
        if S.FloatAnimConn then pcall(function() S.FloatAnimConn:Disconnect() end); S.FloatAnimConn = nil end
        if not (S.Fly or S.FlyBypass) and Utils.stopFlightAnimation then pcall(Utils.stopFlightAnimation) end
    end
end

Utils.toggleWaterWalk = function(v)
    local S = State.S
    S.WaterWalk = v
    if not v and S.WaterPlat then pcall(function() S.WaterPlat:Destroy() end); S.WaterPlat = nil end
end

-- Share a cancellable scan between scene overlays. No full descendant snapshot.
function Utils.visitScene(root, active, visit, done)
    task.defer(function()
        local stack = {root}
        local count, start = 0, os.clock()
        while #stack > 0 and active() do
            local node = table.remove(stack)
            if node == root or node:IsDescendantOf(root) then
                if visit(node) ~= false then
                    for _, child in ipairs(node:GetChildren()) do
                        stack[#stack + 1] = child
                    end
                end
            end
            count += 1
            if count >= 300 or os.clock() - start >= 0.002 then
                task.wait()
                count, start = 0, os.clock()
            end
        end
        if active() and done then done() end
    end)
end

-- Map fade uses only a local modifier. Keep authored and camera transparency intact.
do
    local world = Services.Workspace
    local session
    local function eligible(part)
        if not part:IsA("BasePart") or part:IsA("Terrain") or part.Name == "HumanoidRootPart"
            or part.Transparency >= 0.9 or part.Material == Enum.Material.ForceField then return false end
        local parent = part.Parent
        while parent and parent ~= world do
            if parent:IsA("Camera") or parent:IsA("Tool") or parent:IsA("Accessory")
                or (parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid")) then return false end
            parent = parent.Parent
        end
        return parent == world
    end

    local function release(owner, part)
        local record = owner.parts[part]
        if not record then return end
        owner.parts[part] = nil
        if part.LocalTransparencyModifier == record.applied then
            part.LocalTransparencyModifier = record.before
        end
    end

    local function apply(owner, part)
        local record = owner.parts[part]
        if not eligible(part) then release(owner, part); return end
        local original = part.LocalTransparencyModifier
        if record then
            if original ~= record.applied then return end
            original = record.before
        end
        local opacity = 1 - part.Transparency
        local modifier = math.max(original, 1 - (1 - owner.target) / opacity)
        if part.LocalTransparencyModifier ~= modifier then part.LocalTransparencyModifier = modifier end
        owner.parts[part] = {before = original, applied = part.LocalTransparencyModifier}
    end

    local function scan(owner)
        Utils.visitScene(world, function()
            return session == owner and State.uiRunning
        end, function(node)
            if node:IsA("Camera") or node:IsA("Tool") or node:IsA("Accessory") then return false end
            if node:IsA("BasePart") then apply(owner, node) end
        end)
    end

    function Utils.updateMapXrayTransparency(percent)
        local owner = session
        if not owner then return end
        owner.target = math.clamp(percent / 100, 0.01, 1)
        owner.version += 1
        local version = owner.version
        if version == 1 then scan(owner); return end
        task.defer(function()
            local count = 0
            for part in pairs(table.clone(owner.parts)) do
                if owner ~= session or version ~= owner.version then return end
                if owner.parts[part] then apply(owner, part) end
                count += 1
                if count % 300 == 0 then task.wait() end
            end
        end)
    end

    function Utils.toggleMapXray(enabled)
        local S = State.S
        S.MapXray = enabled
        if session then
            local old = session
            session = nil
            old.added:Disconnect()
            old.removing:Disconnect()
            for part in pairs(old.parts) do release(old, part) end
            State.mapXrayAddedConn = nil
        end
        if not enabled then return end
        local owner = {parts = {}, version = 0}
        session = owner
        owner.added = world.DescendantAdded:Connect(function(node)
            if session ~= owner then return end
            if node:IsA("BasePart") then
                apply(owner, node)
            elseif node:IsA("Humanoid") and node.Parent then
                for _, part in ipairs(node.Parent:GetDescendants()) do release(owner, part) end
            end
        end)
        State.mapXrayAddedConn = owner.added
        owner.removing = world.DescendantRemoving:Connect(function(node) release(owner, node) end)
        Utils.updateMapXrayTransparency(S.MapXrayTransparency or 50)
    end
end

-- Only Lighting and the active camera can display post-processing effects.
do
    local fog, atmospheres, fogAdded
    function Utils.toggleNoFog(enabled)
        State.S.NoFog, State.S.ClearVision = enabled, enabled
        local light = Services.Lighting
        if not enabled then
            if not fog then return end
            if fogAdded then fogAdded:Disconnect(); fogAdded = nil end
            light.FogStart, light.FogEnd = fog.start, fog.finish
            for obj, previous in pairs(atmospheres) do
                if obj.Parent then
                    if obj.Density == 0 then obj.Density = previous.density end
                    if obj.Haze == 0 then obj.Haze = previous.haze end
                end
            end
            fog, atmospheres = nil, nil
            return
        end
        if fog then return end
        fog = {start = light.FogStart, finish = light.FogEnd}
        atmospheres = setmetatable({}, {__mode = "k"})
        local function apply(obj)
            if not atmospheres or not obj:IsA("Atmosphere") or atmospheres[obj] then return end
            atmospheres[obj] = {density = obj.Density, haze = obj.Haze}
            obj.Density, obj.Haze = 0, 0
        end
        fogAdded = light.ChildAdded:Connect(apply)
        for _, obj in ipairs(light:GetChildren()) do apply(obj) end
        light.FogStart, light.FogEnd = 9e9, 9e9
    end
    Utils.toggleClearVision = Utils.toggleNoFog

    local lightWatch, cameraWatch, replacement
    local function watchContainer(parent)
        if not parent then return end
        local saved = setmetatable({}, {__mode = "k"})
        local function restore(obj)
            if saved[obj] ~= nil then
                local lag = State.lagReducerOriginals
                if lag and State.S.GraphicsReducer and State.S.LagReduceEffects and obj.Parent == Services.Lighting then
                    if saved[obj] then lag.effects[obj] = true end
                elseif not obj.Enabled then obj.Enabled = saved[obj] end
                saved[obj] = nil
            end
        end
        local function apply(obj)
            if not State.S.NoBlur or obj.Name == "WeAreSkiddingBlur" then return end
            if not obj:IsA("BlurEffect") and not obj:IsA("DepthOfFieldEffect") then return end
            local lag = State.lagReducerOriginals
            if saved[obj] == nil then saved[obj] = obj.Enabled or (lag and lag.effects[obj] == true) or false end
            obj.Enabled = false
        end
        local added = parent.ChildAdded:Connect(apply)
        local removed = parent.ChildRemoved:Connect(restore)
        for _, obj in ipairs(parent:GetChildren()) do apply(obj) end
        return function()
            added:Disconnect()
            removed:Disconnect()
            for obj in pairs(saved) do restore(obj) end
        end
    end
    function Utils.toggleNoBlur(enabled)
        State.S.NoBlur = enabled
        if not enabled then
            if replacement then replacement:Disconnect(); replacement = nil end
            if cameraWatch then cameraWatch(); cameraWatch = nil end
            if lightWatch then lightWatch(); lightWatch = nil end
            return
        end
        if replacement then return end
        local world = Services.Workspace
        local function bindCamera()
            if cameraWatch then cameraWatch(); cameraWatch = nil end
            if State.S.NoBlur then cameraWatch = watchContainer(world.CurrentCamera) end
        end
        lightWatch = watchContainer(Services.Lighting)
        replacement = world:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
        bindCamera()
    end
end

Utils.isMouseOverHubUI = function()
    local UI = VH.UI
    local State = VH.State
    local Services = VH.Services
    if not State or not State.uiVisible then
        return false
    end
    if not UI or not UI.GetScreenGui then
        return false
    end
    local gui = UI.GetScreenGui()
    if not gui then
        return false
    end
    local UserInputService = Services.UserInputService
    if not UserInputService then
        return false
    end
    local mousePos = UserInputService:GetMouseLocation()
    local objects = {}
    pcall(function()
        objects = UserInputService:GetGuiObjectsAtPosition(mousePos.X, mousePos.Y)
    end)
    for _, obj in ipairs(objects) do
        if obj:IsDescendantOf(gui) then
            return true
        end
    end
    return false
end

-- Shared graphics properties. Reducer overrides the shader until it releases its layer.
do
    local layers = setmetatable({}, {__mode = "k"})
    local waterKeys = {WaterWaveSize="WaveSize", WaterWaveSpeed="WaveSpeed", WaterReflectance="Reflectance"}
    function Utils.renderLayer(obj, key, layer, value)
        local values = layers[obj]
        local entry = values and values[key]
        if value == nil and (not entry or entry[layer] == nil) then return end
        local cover, field
        if key == "GlobalShadows" and State.previousGlobalShadows ~= nil then
            cover, field = State, "previousGlobalShadows"
        elseif waterKeys[key] and State.previousTerrainWater then
            cover, field = State.previousTerrainWater, waterKeys[key]
        end
        if not entry then
            values = values or {}
            layers[obj] = values
            local original = obj[key]
            if cover then original = cover[field] end
            entry = {original = original}
            values[key] = entry
        end
        entry[layer] = value
        local target = entry.reducer
        if target == nil then target = entry.shader end
        if target == nil then
            target = entry.original
            values[key] = nil
            if not next(values) then layers[obj] = nil end
        end
        if key == "Enabled" then
            if State.disabledLightingFX and State.disabledLightingFX[obj] ~= nil then
                State.disabledLightingFX[obj] = target
                target = false
            elseif State.S.NoBlur and (obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect")) then
                target = false
            end
        end
        if cover then cover[field] = target else obj[key] = target end
    end
end

local function getLagReducerStore()
    if not State.lagReducerOriginals then
        State.lagReducerOriginals = {
            instances = {},
            effects = {},
            lighting = nil
        }
    end
    return State.lagReducerOriginals
end

local function isLagReducerParticle(inst)
    return inst:IsA("ParticleEmitter") or inst:IsA("Fire") or inst:IsA("Smoke")
        or inst:IsA("Sparkles") or inst:IsA("Trail") or inst:IsA("Beam")
end

local function isLagReducerLightingFX(inst)
    return inst.Name ~= "WeAreSkiddingBlur" and inst:IsA("PostEffect")
end

local function suppressLagEffect(effect, store)
    if not isLagReducerLightingFX(effect) then return end
    -- A disabled map effect may already be held by Ultra Shaders.
    if not effect.Enabled and not State.S.UltraShadersActive then return end
    store.effects[effect] = true
    Utils.renderLayer(effect, "Enabled", "reducer", false)
end

local function releaseLagEffects(store)
    for effect in pairs(store.effects) do
        pcall(Utils.renderLayer, effect, "Enabled", "reducer", nil)
        store.effects[effect] = nil
    end
end

local function restoreSingleLagInstance(obj, saved)
    if not obj or type(saved) ~= "table" then return end
    pcall(function()
        if saved.Material ~= nil and obj:IsA("BasePart") then
            if obj.Material == Enum.Material.SmoothPlastic then obj.Material = saved.Material end
            saved.Material = nil
        end
        if saved.CastShadow ~= nil and obj:IsA("BasePart") then
            Utils.renderLayer(obj, "CastShadow", "reducer", nil)
            saved.CastShadow = nil
        end
        if saved.Transparency ~= nil and (obj:IsA("Decal") or obj:IsA("Texture")) then
            if obj.Transparency == 1 then obj.Transparency = saved.Transparency end
            saved.Transparency = nil
        end
        if saved.Enabled ~= nil and isLagReducerParticle(obj) then
            obj.Enabled = saved.Enabled
            saved.Enabled = nil
        end
    end)
end

local function optimizeSingleInstance(descendant, S, store)
    if not descendant or not descendant.Parent then return end
    pcall(function()
        local instances = store.instances
        if descendant:IsA("BasePart") then
            if descendant.Transparency >= 0.95 or descendant.LocalTransparencyModifier >= 0.95 then
                return
            end
            if descendant.Material == Enum.Material.ForceField then
                return
            end
            if descendant.Name == "HumanoidRootPart" or (descendant.Parent and descendant.Parent:FindFirstChildOfClass("Humanoid")) then
                return
            end
            local entry = instances[descendant]
            if S.LagReducePotatoMode and descendant.Material ~= Enum.Material.SmoothPlastic then
                if not entry then entry = {}; instances[descendant] = entry end
                if entry.Material == nil then entry.Material = descendant.Material end
                descendant.Material = Enum.Material.SmoothPlastic
            end
            if S.LagReduceShadows and descendant.CastShadow then
                if not entry then entry = {}; instances[descendant] = entry end
                if entry.CastShadow == nil then entry.CastShadow = true end
                Utils.renderLayer(descendant, "CastShadow", "reducer", false)
            end
        elseif (descendant:IsA("Decal") or descendant:IsA("Texture")) and S.LagReduceDecals then
            if descendant.Transparency >= 0.95 then
                return
            end
            if descendant.Parent and descendant.Parent:IsA("BasePart") and descendant.Parent.Transparency >= 0.95 then
                return
            end
            local entry = instances[descendant]
            if not entry then entry = {}; instances[descendant] = entry end
            if entry.Transparency == nil then entry.Transparency = descendant.Transparency end
            descendant.Transparency = 1
        end
    end)
end

-- Both controls share ownership, so one cannot undo the other.
do
    local suppressed = setmetatable({}, {__mode = "k"})
    local connection, generation = nil, 0
    local disposed = false
    local function silence(obj)
        if isLagReducerParticle(obj) and obj.Enabled then
            suppressed[obj] = true
            obj.Enabled = false
        end
    end
    local function sync(enabled)
        if enabled == (connection ~= nil) then return end
        generation = generation + 1
        local current = generation
        if not enabled then
            connection:Disconnect()
            connection = nil
            for obj in pairs(suppressed) do
                pcall(function() obj.Enabled = true end)
                suppressed[obj] = nil
            end
            return
        end
        connection = Services.Workspace.DescendantAdded:Connect(function(obj)
            if generation == current then silence(obj) end
        end)
        Utils.visitScene(Services.Workspace, function()
            return current == generation and not disposed
        end, function(obj)
            if obj ~= Services.Workspace and obj.Parent then silence(obj) end
        end)
    end
    function Utils.syncParticles()
        if disposed then return end
        local settings = State.S
        sync(settings.NoParticles == true or (settings.GraphicsReducer == true and settings.LagReduceParticles == true))
    end
    Utils.registerCleanup("Particles", function()
        disposed = true
        sync(false)
    end)
end

function Utils.syncLagCap(enabled)
    local store = State.lagReducerOriginals
    if not store or not setfpscap then return end
    if enabled and store.cap == nil then
        if State.previousFPSCap ~= nil then
            store.cap = State.previousFPSCap
        elseif getfpscap then
            local ok, original = pcall(getfpscap)
            if ok and type(original) == "number" then store.cap = original end
        end
    end
    if store.cap == nil then return end
    local target = enabled and State.S.FPSCap or store.cap
    if State.previousFPSCap ~= nil then
        State.previousFPSCap = target
    else
        pcall(setfpscap, target)
    end
    if not enabled then store.cap = nil end
end

function Utils.syncLagWater(enabled)
    local store = State.lagReducerOriginals
    local terrain = store and store.lighting and store.lighting.Terrain
    if not terrain then return end
    local value = enabled and State.S.LagReduceWater ~= false and 0 or nil
    for _, key in ipairs({"WaterWaveSize", "WaterWaveSpeed", "WaterReflectance"}) do
        Utils.renderLayer(terrain, key, "reducer", value)
    end
end

Utils.toggleGraphicsReducer = function(v)
    local S = State.S
    S.GraphicsReducer = v
    if State.uiRunning then Utils.syncParticles() end
    State.lagReducerToken = (State.lagReducerToken or 0) + 1
    local myToken = State.lagReducerToken

    if State.lagReducerAddedConn then
        pcall(function() State.lagReducerAddedConn:Disconnect() end)
        State.lagReducerAddedConn = nil
    end
    if State.lagReducerLightingConn then
        pcall(function() State.lagReducerLightingConn:Disconnect() end)
        State.lagReducerLightingConn = nil
    end

    local store = getLagReducerStore()
    Utils.syncLagCap(v)

    if v then
        pcall(function()
            -- No 3D Rendering already owns these settings until its cover closes.
            if State.previousGlobalShadows ~= nil then return end
            if not store.lighting then
                local terrain = Services.Workspace:FindFirstChildOfClass("Terrain") or Services.Workspace.Terrain
                local savedQuality = State.previousQualityLevel
                if savedQuality == nil then pcall(function() savedQuality = settings().Rendering.QualityLevel end) end
                store.lighting = {
                    QualityLevel = savedQuality,
                    Terrain = terrain
                }
            end

            if S.LagReduceShadows then
                Utils.renderLayer(Services.Lighting, "GlobalShadows", "reducer", false)
            else
                Utils.renderLayer(Services.Lighting, "GlobalShadows", "reducer", nil)
            end

            if S.LagReduceEffects then
                for _, effect in ipairs(Services.Lighting:GetChildren()) do
                    suppressLagEffect(effect, store)
                end
            else
                releaseLagEffects(store)
            end

            Utils.syncLagWater(true)
            if store.lighting.QualityLevel ~= nil then
                if State.previousQualityLevel ~= nil then
                    State.previousQualityLevel = Enum.QualityLevel.Level01
                else
                    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
                end
            end
        end)

        -- Restore any specific property categories that were unchecked while Lag Reducer stays active.
        for obj, saved in pairs(store.instances) do
            if not obj or not obj.Parent then
                store.instances[obj] = nil
            else
                pcall(function()
                    if not S.LagReducePotatoMode and saved.Material ~= nil and obj:IsA("BasePart") then
                        if obj.Material == Enum.Material.SmoothPlastic then obj.Material = saved.Material end
                        saved.Material = nil
                    end
                    if not S.LagReduceShadows and saved.CastShadow ~= nil and obj:IsA("BasePart") then
                        Utils.renderLayer(obj, "CastShadow", "reducer", nil)
                        saved.CastShadow = nil
                    end
                    if not S.LagReduceDecals and saved.Transparency ~= nil and (obj:IsA("Decal") or obj:IsA("Texture")) then
                        if obj.Transparency == 1 then obj.Transparency = saved.Transparency end
                        saved.Transparency = nil
                    end
                    if not S.LagReduceParticles and saved.Enabled ~= nil and isLagReducerParticle(obj) then
                        obj.Enabled = saved.Enabled
                        saved.Enabled = nil
                    end
                end)
                if next(saved) == nil then
                    store.instances[obj] = nil
                end
            end
        end

        if S.LagReducePotatoMode or S.LagReduceShadows or S.LagReduceDecals then
            Utils.visitScene(Services.Workspace, function()
                return S.GraphicsReducer and State.lagReducerToken == myToken and State.uiRunning
            end, function(obj)
                if obj ~= Services.Workspace then optimizeSingleInstance(obj, S, store) end
            end)
        end

        State.lagReducerAddedConn = Services.Workspace.DescendantAdded:Connect(function(desc)
            if S.GraphicsReducer and State.lagReducerToken == myToken then
                optimizeSingleInstance(desc, S, store)
            end
        end)
        if Services.Lighting then
            State.lagReducerLightingConn = Services.Lighting.ChildAdded:Connect(function(child)
                if S.GraphicsReducer and S.LagReduceEffects and State.lagReducerToken == myToken then
                    pcall(suppressLagEffect, child, store)
                end
            end)
        end
    else
        local original = store.lighting
        Utils.syncLagWater(false)
        store.lighting = nil
        if original then
            Utils.renderLayer(Services.Lighting, "GlobalShadows", "reducer", nil)
            if original.QualityLevel ~= nil then
                if State.previousQualityLevel ~= nil then
                    State.previousQualityLevel = original.QualityLevel
                else
                    pcall(function() settings().Rendering.QualityLevel = original.QualityLevel end)
                end
            end
        end
        releaseLagEffects(store)

        local function restoreInstances()
            local processed = 0
            local toRestore = {}
            for obj, _ in pairs(store.instances) do
                table.insert(toRestore, obj)
            end
            for _, obj in ipairs(toRestore) do
                if S.GraphicsReducer or State.lagReducerToken ~= myToken then
                    return
                end
                local saved = store.instances[obj]
                if saved then
                    restoreSingleLagInstance(obj, saved)
                    store.instances[obj] = nil
                end
                processed = processed + 1
                if State.uiRunning and processed % 400 == 0 then
                    task.wait()
                end
            end
            if not S.GraphicsReducer and State.lagReducerToken == myToken and next(store.instances) == nil and next(store.effects) == nil and store.lighting == nil then
                State.lagReducerOriginals = nil
            end
        end

        if State.uiRunning then
            task.spawn(restoreInstances)
        else
            restoreInstances()
        end
    end
end

Utils.registerCleanup("LagReducer", function()
    if State.S.GraphicsReducer or State.lagReducerOriginals then
        Utils.toggleGraphicsReducer(false)
    end
end)

local function lookupPathInEnv(root, path)
    if type(root) ~= "table" then return nil end
    if type(root[path]) == "function" then
        return root[path]
    end
    local cur = root
    for seg in string.gmatch(path, "[^%.]+") do
        if type(cur) ~= "table" then return nil end
        cur = cur[seg]
        if cur == nil then return nil end
    end
    return (type(cur) == "function") and cur or nil
end

local function resolveExecutorFunc(...)
    local genv = (type(getgenv) == "function") and getgenv() or nil
    local fenv = (type(getfenv) == "function") and getfenv(0) or nil
    local count = select("#", ...)
    for i = 1, count do
        local path = select(i, ...)
        if type(path) == "function" then
            return path
        elseif type(path) == "string" then
            local fn = (genv and lookupPathInEnv(genv, path))
                or lookupPathInEnv(_G, path)
                or (fenv and lookupPathInEnv(fenv, path))
                or (type(shared) == "table" and lookupPathInEnv(shared, path))
            if type(fn) == "function" then
                return fn
            end
        end
    end
    return nil
end

local directQueueOnTeleport = queue_on_teleport or queueteleport or queueonteleport or (syn and syn.queue_on_teleport) or queue_to_teleport or (fluxus and fluxus.queue_on_teleport)

local function resolveQueueOnTeleport()
    if type(directQueueOnTeleport) == "function" then
        return directQueueOnTeleport
    end
    return resolveExecutorFunc(
        queue_on_teleport, queueteleport, queueonteleport, queue_to_teleport, queue_for_teleport, syn_queue_on_teleport,
        "queue_on_teleport", "queueteleport", "queueonteleport", "queue_to_teleport", "queue_for_teleport", "syn_queue_on_teleport",
        syn and syn.queue_on_teleport,
        fluxus and fluxus.queue_on_teleport,
        KRNL and KRNL.queue_on_teleport,
        "syn.queue_on_teleport",
        "fluxus.queue_on_teleport",
        "KRNL.queue_on_teleport",
        "Krnl.queue_on_teleport",
        "krnl.queue_on_teleport",
        "Delta.queue_on_teleport",
        "delta.queue_on_teleport",
        "electron.queue_on_teleport",
        "arceus.queue_on_teleport",
        "codex.queue_on_teleport",
        "Codex.queue_on_teleport",
        "vegax.queue_on_teleport",
        "VegaX.queue_on_teleport",
        "seliware.queue_on_teleport",
        "awp.queue_on_teleport",
        "zenith.queue_on_teleport",
        "Sentinel.queue_on_teleport",
        "Sirhurt.queue_on_teleport",
        "http.queue_on_teleport",
        "solara.queue_on_teleport",
        "wave.queue_on_teleport",
        "shared.queue_on_teleport"
    )
end

local function resolveClearTeleportQueue()
    return resolveExecutorFunc(
        clear_teleport_queue, clearteleportqueue, clear_teleport_queues,
        "clear_teleport_queue", "clearteleportqueue", "clear_teleport_queues",
        syn and syn.clear_teleport_queue,
        fluxus and fluxus.clear_teleport_queue,
        "syn.clear_teleport_queue",
        "fluxus.clear_teleport_queue"
    )
end

Utils.clearTeleportQueue = function()
    pcall(function()
        if delfile and isfile then
            if isfile("autoexec/NexOs.lua") then delfile("autoexec/NexOs.lua") end
            if isfile("nexos_reinject.lua") then delfile("nexos_reinject.lua") end
        end
    end)
    local clearFn = resolveClearTeleportQueue()
    if clearFn then
        pcall(clearFn)
    end
end

Utils.loadDeltaKeyboard = function()
    if _G.NexOs_DeltaKeyboardLoaded then
        return true
    end
    local ok, err = pcall(function()
        loadstring(game:HttpGet(("https://raw.githubusercontent.com/VenezzaX/MobileKeyboard/refs/heads/main/Keyboard.lua"), true))()
    end)
    if ok then
        _G.NexOs_DeltaKeyboardLoaded = true
        return true
    else
        warn("[NexOs Mobile] Failed to load Delta Keyboard: " .. tostring(err))
        return false
    end
end

Utils.registerTeleportRestore = function(key, fn)
    State.teleportRestoreCallbacks = State.teleportRestoreCallbacks or {}
    State.teleportRestoreCallbacks[key] = fn
end

Utils.restoreTeleportControls = function(reason)
    State.isTeleporting = false
    State.teleportQueued = false
    State.teleportToken = (State.teleportToken or 0) + 1
    State.lastTeleportError = reason

    local cfg = VH.Config
    if cfg and cfg.clearPendingTeleportFlag then
        pcall(cfg.clearPendingTeleportFlag)
    end

    pcall(function()
        if delfile and isfile and isfile("autoexec/NexOs.lua") then
            delfile("autoexec/NexOs.lua")
        end
    end)

    if State.teleportPendingRestores then
        local pending = State.teleportPendingRestores
        State.teleportPendingRestores = {}
        for _, fn in ipairs(pending) do
            pcall(fn, reason)
        end
    end

    if State.teleportRestoreCallbacks then
        for _, fn in pairs(State.teleportRestoreCallbacks) do
            pcall(fn, reason)
        end
    end

    if VH.UI and VH.UI.restoreAfterTeleportFailure then
        pcall(VH.UI.restoreAfterTeleportFailure)
    end

    local S = State.S
    if S and S.AutoReinject and State.uiRunning ~= false then
        task.delay(0.25, function()
            if State.S and State.S.AutoReinject and State.uiRunning ~= false and not State.isTeleporting then
                Utils.setupAutoReinject(true)
            end
        end)
    end
end

local function classifyGuiError(errMsg, errCodeVal, errCodeName, errTypeName)
    local lowMsg = tostring(errMsg or ""):lower()
    local lowCode = tostring(errCodeName or ""):lower()
    local lowType = tostring(errTypeName or ""):lower()

    if lowCode == "ok" or (lowMsg == "" and (errCodeVal or 0) == 0) then
        return "none"
    end

    local looksLikeDisconnect = lowCode:find("disconnect", 1, true) ~= nil
        or lowType:find("disconnect", 1, true) ~= nil
        or lowMsg:find("disconnected", 1, true) ~= nil
        or lowMsg:find("kicked", 1, true) ~= nil
        or lowMsg:find("connection lost", 1, true) ~= nil
        or lowMsg:find("lost connection", 1, true) ~= nil
        or lowMsg:find("same account", 1, true) ~= nil
        or lowMsg:find("shut down", 1, true) ~= nil

    if looksLikeDisconnect then
        return "disconnect"
    end

    local recentTp = State.isTeleporting == true
        or (State.lastTeleportAttemptTime and (os.clock() - State.lastTeleportAttemptTime) < 15)

    local looksLikeTeleport = lowType:find("teleport", 1, true) ~= nil
        or lowCode:find("teleport", 1, true) ~= nil
        or (type(errCodeVal) == "number" and errCodeVal >= 768 and errCodeVal < 800)
        or lowMsg:find("teleport", 1, true) ~= nil
        or recentTp

    if looksLikeTeleport then
        return "teleport"
    end

    return "disconnect"
end

local rejoinRequest
function Utils.cancelRejoin()
    rejoinRequest = nil
end
Utils.registerCleanup("AutoRejoin", Utils.cancelRejoin)

local function scheduleRejoin(S)
    if rejoinRequest or not S.AutoRejoin or not State.uiRunning then return end
    local token = {}
    rejoinRequest = token
    task.delay(5, function()
        if rejoinRequest ~= token then return end
        rejoinRequest = nil
        if not State.uiRunning or not S.AutoRejoin then return end
        if S.AutoReinject and not State.teleportQueued then
            pcall(Utils.setupAutoReinject)
        end
        if State.uiRunning and S.AutoRejoin then
            pcall(function() Services.TeleportService:Teleport(game.PlaceId, Services.LP) end)
        end
    end)
end

Utils.setupAutoRejoin = function()
    local S = State.S
    if State.rejoinHooked then return end; State.rejoinHooked = true
    pcall(function()
        local conn = Services.GuiService.ErrorMessageChanged:Connect(function()
            local errMsg = ""
            local errCodeVal = 0
            local errCodeName = ""
            local errTypeName = ""
            pcall(function() errMsg = Services.GuiService:GetErrorMessage() or "" end)
            pcall(function()
                local c = Services.GuiService:GetErrorCode()
                if c then
                    errCodeVal = c.Value or 0
                    errCodeName = c.Name or tostring(c)
                end
            end)
            pcall(function()
                local t = Services.GuiService:GetErrorType()
                if t then
                    errTypeName = t.Name or tostring(t)
                end
            end)

            local kind = classifyGuiError(errMsg, errCodeVal, errCodeName, errTypeName)
            if kind == "none" then
                return
            end
            if kind == "teleport" then
                Utils.restoreTeleportControls(errMsg ~= "" and errMsg or errCodeName)
                local displayMsg = (errMsg ~= "" and errMsg) or (errCodeName ~= "" and errCodeName) or "Teleport error"
                Utils.notify("[NexOs 1.0] Teleport message: " .. displayMsg .. " (UI preserved)", Color3.fromRGB(218, 170, 42))
                return
            end

            Utils.restoreTeleportControls(errMsg)
            local cfg = VH.Config
            if cfg and cfg.saveTeleportSession then
                pcall(cfg.saveTeleportSession, "auto_rejoin", S.AutoRejoin == true)
            end
            if S.AutoRejoin and S.AutoReinject then
                State.teleportQueued = false
                pcall(Utils.setupAutoReinject)
            end
            pcall(function()
                if VH.Cleanup and VH.Cleanup.cleanupAll then
                    VH.Cleanup.cleanupAll()
                end
            end)
            scheduleRejoin(S)
        end)
        table.insert(S.Connections, conn)
    end)
    pcall(function()
        local tpFailConn = Services.TeleportService.TeleportInitFailed:Connect(function(player, result, err)
            if Services.LP and player and player ~= Services.LP then return end
            local detail = tostring((err and err ~= "" and err) or result or "Unknown error")
            Utils.restoreTeleportControls(detail)
            Utils.notify("[NexOs 1.0] Teleport Failed: " .. detail .. " (UI preserved)", Color3.fromRGB(218, 38, 38))
        end)
        table.insert(S.Connections, tpFailConn)
    end)
    pcall(function()
        if Services.LP and Services.LP.OnTeleport then
            local onTpConn = Services.LP.OnTeleport:Connect(function(tpState)
                if tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.InProgress or tpState == Enum.TeleportState.WaitingForServer then
                    State.isTeleporting = true
                    State.lastTeleportAttemptTime = os.clock()
                    local cfg = VH.Config
                    if cfg and cfg.saveTeleportSession then
                        pcall(cfg.saveTeleportSession, "teleport_event", true)
                    end
                    if S.AutoReinject and not State.teleportQueued then
                        Utils.setupAutoReinject()
                    end
                elseif tpState == Enum.TeleportState.Failed then
                    Utils.restoreTeleportControls("Teleport failed")
                    Utils.notify("[NexOs 1.0] Teleport Failed (UI preserved)", Color3.fromRGB(218, 38, 38))
                end
            end)
            table.insert(S.Connections, onTpConn)
        end
    end)
end

local function buildAutoReinjectPayload(loaderUrl, preferLocalDev)
    local urlStr = tostring(loaderUrl or "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/github_loader.lua")
    if preferLocalDev == true then
        return string.format([[
            repeat task.wait() until game:IsLoaded()
            local _g = _G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent
            if (_G.NexOs_Loaded and _g) or _G.NexOs_Loading then return end
            _G.NexOs_FromAutoReinject = true
            pcall(function()
                if isfile and readfile and isfile("NexOs/init.lua") then
                    loadstring(readfile("NexOs/init.lua"), "NexOs/init.lua")()
                else
                    loadstring(game:HttpGet(%q))()
                end
            end)
        ]], urlStr)
    end
    return string.format([[
        repeat task.wait() until game:IsLoaded()
        local _g = _G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent
        if (_G.NexOs_Loaded and _g) or _G.NexOs_Loading then return end
        _G.NexOs_FromAutoReinject = true
        pcall(function()
            loadstring(game:HttpGet(%q))()
        end)
    ]], urlStr)
end

Utils.setupAutoReinject = function(force)
    local S = State.S
    if not S then return false end

    pcall(function()
        if delfile and isfile then
            if isfile("autoexec/NexOs.lua") then delfile("autoexec/NexOs.lua") end
            if isfile("nexos_reinject.lua") then delfile("nexos_reinject.lua") end
        end
    end)

    if not S.AutoReinject then
        State.teleportQueued = false
        Utils.clearTeleportQueue()
        return false
    end

    if State.teleportQueued and not force then
        return true
    end

    if State.isTeleporting then
        local cfg = VH.Config
        if cfg and cfg.saveTeleportSession then
            pcall(cfg.saveTeleportSession, "auto_reinject", true)
        end
    end

    local qot = resolveQueueOnTeleport()
    local isLocalDev = (_G.NexOs_LocalDevBuild == true)
    local loaderUrl = _G.NexOs_QueueLoaderUrl or "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/github_loader.lua"
    local code = buildAutoReinjectPayload(loaderUrl, isLocalDev)

    if qot then
        State.teleportQueued = true
        local okQueue = pcall(qot, code)
        if not okQueue then
            State.teleportQueued = false
        else
            State.lastAutoReinjectTime = os.clock()
            return true
        end
    end

    if writefile then
        local okWrite = pcall(function()
            if makefolder and isfolder and not isfolder("autoexec") then
                makefolder("autoexec")
            end
            writefile("autoexec/NexOs.lua", code)
        end)
        State.teleportQueued = okWrite == true
        if okWrite then
            State.lastAutoReinjectTime = os.clock()
        end
        return okWrite == true
    else
        State.teleportQueued = false
        return false
    end
end

Utils.executeTeleport = function(opts)
    opts = opts or {}
    local placeId = tonumber(opts.placeId)
    local jobId = opts.jobId
    local btn = opts.button

    if not placeId or placeId <= 0 then
        Utils.notify("Invalid Place ID for teleport!", Color3.fromRGB(218, 38, 38))
        if opts.onRestore then pcall(opts.onRestore, "Invalid Place ID") end
        return false
    end

    if State.isTeleporting and State.lastTeleportAttemptTime and (os.clock() - State.lastTeleportAttemptTime) < 15 then
        Utils.notify("A teleport attempt is already in progress...", Color3.fromRGB(218, 170, 42))
        if opts.onRestore then pcall(opts.onRestore, "Teleport already in progress") end
        return false
    end

    State.teleportPendingRestores = State.teleportPendingRestores or {}
    if btn or opts.onRestore then
        local origText, origActive, origAuto, origColor
        if btn then
            pcall(function()
                origText = btn.Text
                origActive = btn.Active
                origAuto = btn.AutoButtonColor
                origColor = btn.BackgroundColor3
                btn.Active = false
                btn.AutoButtonColor = false
                if opts.pendingText then
                    btn.Text = opts.pendingText
                end
            end)
        end
        table.insert(State.teleportPendingRestores, function(reason)
            if btn and btn.Parent then
                pcall(function()
                    btn.Text = opts.restoreText or origText or btn.Text
                    btn.Active = (origActive ~= nil) and origActive or true
                    btn.AutoButtonColor = (origAuto ~= nil) and origAuto or true
                    if origColor then
                        btn.BackgroundColor3 = origColor
                    end
                end)
            end
            if opts.onRestore then
                pcall(opts.onRestore, reason)
            end
        end)
    end

    State.isTeleporting = true
    State.lastTeleportAttemptTime = os.clock()
    State.teleportToken = (State.teleportToken or 0) + 1
    local myToken = State.teleportToken

    if opts.notifyText then
        Utils.notify(opts.notifyText, opts.notifyColor or Color3.fromRGB(218, 170, 42))
    end
    local cfg = VH.Config
    if cfg and cfg.saveTeleportSession then
        pcall(cfg.saveTeleportSession, "execute_teleport", true)
    end
    Utils.setupAutoReinject()

    local function dispatchTeleport()
        local lp = Services.LP or Services.Players.LocalPlayer
        local ok, err = pcall(function()
            if jobId and jobId ~= "" then
                Services.TeleportService:TeleportToPlaceInstance(placeId, jobId, lp)
            else
                Services.TeleportService:Teleport(placeId, lp)
            end
        end)
        if not ok then
            Utils.restoreTeleportControls(tostring(err))
            Utils.notify("[NexOs 1.0] Teleport Failed: " .. tostring(err) .. " (UI preserved)", Color3.fromRGB(218, 38, 38))
            return false
        end
        task.delay(15, function()
            if State.isTeleporting and State.teleportToken == myToken then
                Utils.restoreTeleportControls("Teleport timed out")
                Utils.notify("[NexOs 1.0] Teleport timed out — controls restored (UI preserved)", Color3.fromRGB(218, 170, 42))
            end
        end)
        return true
    end

    if opts.delaySeconds and opts.delaySeconds > 0 then
        task.delay(opts.delaySeconds, function()
            if State.isTeleporting and State.teleportToken == myToken then
                dispatchTeleport()
            end
        end)
        return true
    end

    return dispatchTeleport()
end

Utils.teleportToPlace = function(placeId, opts)
    local cfg = {}
    if type(opts) == "table" then
        for k, v in pairs(opts) do cfg[k] = v end
    end
    cfg.placeId = placeId
    if not cfg.notifyText then
        cfg.notifyText = "Teleporting to Place " .. tostring(placeId) .. "..."
    end
    return Utils.executeTeleport(cfg)
end

Utils.teleportToPlaceInstance = function(placeId, jobId, opts)
    local cfg = {}
    if type(opts) == "table" then
        for k, v in pairs(opts) do cfg[k] = v end
    end
    cfg.placeId = placeId
    cfg.jobId = jobId
    return Utils.executeTeleport(cfg)
end

Utils.robloxGet = function(url)
    local proxies = { "roproxy.com", "roproxy.link", "setup.roproxy.com" }
    if url:find("roblox%.com") then
        for _, proxy in ipairs(proxies) do
            local cleanUrl = url:gsub("roblox%.com", proxy)
            local ok, res = pcall(function() return game:HttpGet(cleanUrl) end)
            if ok and res and type(res) == "string" and res ~= "" then
                local low = res:lower()
                if not low:find("access denied") and not low:find("too many requests") then return res end
            end
        end
    end
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and res then return res end
    return nil
end

local friendshipCache = {}
Utils.checkFriendship = function(userId)
    if friendshipCache[userId] ~= nil then return friendshipCache[userId] end
    local isFr = false; pcall(function() isFr = Services.LP:IsFriendsWith(userId) end)
    friendshipCache[userId] = isFr; return isFr
end

Utils.cancelTeleportTween = function()
    local cleanup, tween = State.activeTeleportCleanup, State.activeTeleportTween
    if cleanup then
        cleanup(false)
    elseif tween then
        State.activeTeleportTween = nil
        pcall(function() tween:Cancel() end)
    end
end

Utils.tweenTeleport = function(targetCFrame, speed, callback)
    local myChar = Services.LP.Character
    local myHRP = Utils.getHRP()
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHRP or not targetCFrame then return false end
    if myHum then myHum.Sit = false end

    local TweenService = Services.TweenService or game:GetService("TweenService")
    local distance = (targetCFrame.Position - myHRP.Position).Magnitude
    local tpSpeed = math.max(tonumber(speed) or 100, 10)
    local duration = math.clamp(distance / tpSpeed, 0.1, 15)

    Utils.cancelTeleportTween()
    local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
    local ok, tween = pcall(function()
        return TweenService:Create(myHRP, tweenInfo, { CFrame = targetCFrame })
    end)
    if not ok or not tween then return false end
    local anchored = myHRP.Anchored
    local bv = Instance.new("BodyVelocity")
    bv.Name = "NexOs_TweenTP_BV"
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = Vector3.zero
    bv.Parent = myHRP

    myHRP.Anchored = false
    myHRP.AssemblyLinearVelocity = Vector3.zero
    myHRP.AssemblyAngularVelocity = Vector3.zero

    State.activeTeleportTween = tween

    local completedConn = nil
    local cleaned = false

    local function cleanup(success)
        if cleaned then return end
        cleaned = true
        if State.activeTeleportCleanup == cleanup then
            State.activeTeleportCleanup = nil
        end
        if State.activeTeleportTween == tween then
            State.activeTeleportTween = nil
        end
        if completedConn then
            pcall(function() completedConn:Disconnect() end)
            completedConn = nil
        end
        if not success then pcall(function() tween:Cancel() end) end
        if bv then
            pcall(function() bv:Destroy() end)
            bv = nil
        end
        pcall(function()
            if myHRP and myHRP.Parent then
                myHRP.Anchored = anchored
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
            end
        end)
        if callback then pcall(callback, success == true) end
    end

    State.activeTeleportCleanup = cleanup

    -- Runtime owns the collision snapshot and restores it after the last movement ends.
    completedConn = tween.Completed:Connect(function(playbackState)
        cleanup(playbackState == Enum.PlaybackState.Completed)
    end)

    if not pcall(function() tween:Play() end) then
        cleanup(false)
        return false
    end
    return true
end

Utils.teleportToCFrame = function(targetCFrame, method, speed, callback)
    if method == "Tween TP" then
        return Utils.tweenTeleport(targetCFrame, speed, callback)
    end
    local myChar = Services.LP.Character; local myHRP = Utils.getHRP(); local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if myHRP and targetCFrame then
        Utils.cancelTeleportTween()
        if myHum then myHum.Sit = false end
        myHRP.CFrame = targetCFrame
        myHRP.AssemblyLinearVelocity = Vector3.zero
        if callback then pcall(callback, true) end
        return true
    end
    return false
end

Utils.teleportToHRP = function(targetHRP, method, speed, callback)
    if not targetHRP then return false end
    local targetCF = targetHRP.CFrame + Vector3.new(0, 3, 0)
    return Utils.teleportToCFrame(targetCF, method, speed, callback)
end

Utils.spectatePlayer = function(target)
    if target and State.isFreecam and Utils.disableFreecam then
        Utils.disableFreecam()
    end
    State.currentSpectateTarget = target
    State.S.FollowTarget = State.S.FollowActive and target or nil
    local CoreGui = (type(gethui) == "function" and gethui()) or Services.CoreGui or (Services.LP and Services.LP:FindFirstChild("PlayerGui"))
    local oldHud = CoreGui and CoreGui:FindFirstChild("NexOsSpectateHud")
    if oldHud then oldHud:Destroy() end
    State.spectateHudSubLabel = nil

    if target and target.Character then
        local hum = target.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            local cam = Services.Camera or (Services.Workspace and Services.Workspace.CurrentCamera)
            if cam then
                cam.CameraType = Enum.CameraType.Custom
                cam.CameraSubject = hum
            end

            local hud = Instance.new("ScreenGui")
            hud.Name = "NexOsSpectateHud"
            hud.ResetOnSpawn = false
            hud.DisplayOrder = 998
            hud.Parent = CoreGui

            local frame = Instance.new("Frame")
            frame.Size = UDim2.new(0, 340, 0, 48)
            frame.Position = UDim2.new(0.5, -170, 1, -80)
            frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
            frame.BorderSizePixel = 0
            frame.Parent = hud
            Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
            local s = Instance.new("UIStroke")
            s.Color = State.currentThemeColor or Color3.fromRGB(141, 47, 196)
            s.Thickness = 1.5
            s.Parent = frame

            local av = Instance.new("ImageLabel")
            av.Size = UDim2.new(0, 36, 0, 36)
            av.Position = UDim2.new(0, 6, 0.5, -18)
            av.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
            av.BorderSizePixel = 0
            av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(target.UserId) .. "&w=150&h=150"
            av.Parent = frame
            Instance.new("UICorner", av).CornerRadius = UDim.new(0, 6)

            local info = Instance.new("Frame")
            info.Size = UDim2.new(1, -162, 1, 0)
            info.Position = UDim2.new(0, 48, 0, 0)
            info.BackgroundTransparency = 1
            info.Parent = frame

            local titleL = Instance.new("TextLabel")
            titleL.Size = UDim2.new(1, 0, 0, 16)
            titleL.Position = UDim2.new(0, 0, 0, 6)
            titleL.BackgroundTransparency = 1
            titleL.Font = Enum.Font.GothamBold
            titleL.Text = "SPECTATING: " .. target.DisplayName
            titleL.TextSize = 11
            titleL.TextColor3 = Color3.fromRGB(240, 240, 245)
            titleL.TextXAlignment = Enum.TextXAlignment.Left
            titleL.TextTruncate = Enum.TextTruncate.AtEnd
            titleL.Parent = info

            local subL = Instance.new("TextLabel")
            subL.Size = UDim2.new(1, 0, 0, 14)
            subL.Position = UDim2.new(0, 0, 0, 24)
            subL.BackgroundTransparency = 1
            subL.Font = Enum.Font.Gotham
            local tName = target.Team and target.Team.Name or "Neutral"
            subL.Text = string.format("@%s • %d/%d HP • %s", target.Name, math.floor(hum.Health), math.floor(hum.MaxHealth), tName)
            subL.TextSize = 9
            subL.TextColor3 = Color3.fromRGB(46, 204, 113)
            subL.TextXAlignment = Enum.TextXAlignment.Left
            subL.TextTruncate = Enum.TextTruncate.AtEnd
            subL.Parent = info
            State.spectateHudSubLabel = subL

            local btnPrev = Instance.new("TextButton")
            btnPrev.Size = UDim2.new(0, 26, 0, 26)
            btnPrev.Position = UDim2.new(1, -100, 0.5, -13)
            btnPrev.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
            btnPrev.BorderSizePixel = 0
            btnPrev.Font = Enum.Font.GothamBold
            btnPrev.Text = "<"
            btnPrev.TextColor3 = Color3.fromRGB(255, 255, 255)
            btnPrev.TextSize = 12
            btnPrev.Parent = frame
            Instance.new("UICorner", btnPrev).CornerRadius = UDim.new(0, 4)

            local btnNext = Instance.new("TextButton")
            btnNext.Size = UDim2.new(0, 26, 0, 26)
            btnNext.Position = UDim2.new(1, -70, 0.5, -13)
            btnNext.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
            btnNext.BorderSizePixel = 0
            btnNext.Font = Enum.Font.GothamBold
            btnNext.Text = ">"
            btnNext.TextColor3 = Color3.fromRGB(255, 255, 255)
            btnNext.TextSize = 12
            btnNext.Parent = frame
            Instance.new("UICorner", btnNext).CornerRadius = UDim.new(0, 4)

            local btnStop = Instance.new("TextButton")
            btnStop.Size = UDim2.new(0, 32, 0, 26)
            btnStop.Position = UDim2.new(1, -38, 0.5, -13)
            btnStop.BackgroundColor3 = Color3.fromRGB(218, 38, 38)
            btnStop.BorderSizePixel = 0
            btnStop.Font = Enum.Font.GothamBold
            btnStop.Text = "X"
            btnStop.TextColor3 = Color3.fromRGB(255, 255, 255)
            btnStop.TextSize = 11
            btnStop.Parent = frame
            Instance.new("UICorner", btnStop).CornerRadius = UDim.new(0, 4)

            local function cycleSpectate(dir)
                local plrs = Services.Players:GetPlayers()
                local otherPlrs = {}
                local curIdx = 1
                for _, p in ipairs(plrs) do
                    if p ~= Services.LP then
                        table.insert(otherPlrs, p)
                        if p == target then curIdx = #otherPlrs end
                    end
                end
                if #otherPlrs == 0 then return end
                local nextIdx = curIdx + dir
                if nextIdx < 1 then nextIdx = #otherPlrs end
                if nextIdx > #otherPlrs then nextIdx = 1 end
                Utils.spectatePlayer(otherPlrs[nextIdx])
            end

            btnPrev.MouseButton1Click:Connect(function() cycleSpectate(-1) end)
            btnNext.MouseButton1Click:Connect(function() cycleSpectate(1) end)
            btnStop.MouseButton1Click:Connect(function() Utils.spectatePlayer(nil) end)

            if VH.UI and VH.UI.refreshSpectateSelector then
                task.defer(VH.UI.refreshSpectateSelector)
            end
            return
        end
    end

    local cam = Services.Camera or (Services.Workspace and Services.Workspace.CurrentCamera)
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        local myChar = Services.LP.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if myHum then cam.CameraSubject = myHum end
    end
    State.currentSpectateTarget = nil
    State.S.FollowTarget = nil
    if VH.UI and VH.UI.refreshSpectateSelector then
        task.defer(VH.UI.refreshSpectateSelector)
    end
end

Utils.resetCameraToSelf = function()
    if State.isFreecam then Utils.disableFreecam() end
    Utils.spectatePlayer(nil)
end

Utils.enableFreecam = function()
    local S = State.S
    if State.isFreecam then return end
    if Utils.cancelSpectateTeleport then Utils.cancelSpectateTeleport() end
    if State.currentSpectateTarget then
        Utils.spectatePlayer(nil)
    end
    local camera = Services.Workspace.CurrentCamera or Services.Camera
    if not camera then
        if VH.UI and VH.UI.syncFreecamToggle then pcall(VH.UI.syncFreecamToggle, false) end
        return
    end
    local hrp = Utils.getHRP()
    State.freecamBefore = {
        root = hrp, anchored = hrp and hrp.Anchored, camera = camera, mode = camera.CameraType,
        subject = camera.CameraSubject, mouse = Services.UserInputService.MouseBehavior
    }
    State.isFreecam = true
    if VH.UI and VH.UI.syncFreecamToggle then pcall(VH.UI.syncFreecamToggle, true) end

    if hrp then hrp.Anchored = true end
    camera.CameraType = Enum.CameraType.Scriptable

    local rx, ry, _ = camera.CFrame:ToOrientation()
    local pitch = rx
    local yaw = ry
    local camPos = camera.CFrame.Position

    local moveInputs = { W = 0, S = 0, A = 0, D = 0, Space = 0, Ctrl = 0, Shift = 0 }

    local CoreGui = (type(gethui) == "function" and gethui()) or Services.CoreGui or (Services.LP and Services.LP:FindFirstChild("PlayerGui"))
    local oldHud = CoreGui and CoreGui:FindFirstChild("NexOsFreecamHud")
    if oldHud then oldHud:Destroy() end

    local fHud = Instance.new("ScreenGui")
    fHud.Name = "NexOsFreecamHud"
    fHud.ResetOnSpawn = false
    fHud.DisplayOrder = 999
    fHud.Parent = CoreGui

    local touch = Services.UserInputService.TouchEnabled
    local height = touch and 52 or 44
    local banner = Instance.new("Frame")
    banner.Size = UDim2.new(1, -20, 0, height)
    banner.AnchorPoint = Vector2.new(0.5, 0)
    Instance.new("UISizeConstraint", banner).MaxSize = Vector2.new(350, height)
    banner.Position = UDim2.new(0.5, 0, 0, 16)
    banner.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    banner.BorderSizePixel = 0
    banner.Parent = fHud
    Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 4)
    local bStroke = Instance.new("UIStroke")
    bStroke.Color = Color3.fromRGB(43, 44, 53)
    bStroke.Thickness = 1
    bStroke.Parent = banner

    local bannerText = Instance.new("TextLabel")
    bannerText.Size = UDim2.new(1, -150, 1, 0)
    bannerText.Position = UDim2.new(0, 12, 0, 0)
    bannerText.BackgroundTransparency = 1
    bannerText.Font = Enum.Font.GothamBold
    bannerText.TextSize = 12
    bannerText.TextColor3 = Color3.fromRGB(240, 240, 245)
    bannerText.TextXAlignment = Enum.TextXAlignment.Left
    bannerText.Text = "Freecam"
    bannerText.Parent = banner
    bannerText.Size = UDim2.new(1, -154, 0, 21)
    bannerText.Position = UDim2.fromOffset(10, 3)
    local hint = bannerText:Clone()
    hint.Position = UDim2.fromOffset(10, 21)
    hint.Size = UDim2.new(1, -150, 0, 16)
    hint.Text = Services.UserInputService.TouchEnabled and "Drag to look" or "WASD  /  RMB look  /  Shift boost"
    hint.TextSize = 9
    hint.TextTruncate = Enum.TextTruncate.AtEnd
    hint.TextColor3 = Color3.fromRGB(162, 165, 181)
    hint.Parent = banner
    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -12, 0, 2)
    line.Position = UDim2.new(0, 6, 1, -4)
    line.BackgroundColor3 = Color3.fromRGB(41, 42, 52)
    line.BorderSizePixel = 0
    line.Parent = banner
    local accent = line:Clone()
    accent.Position = UDim2.fromOffset(0, 0)
    accent.Size = UDim2.fromOffset(15, 2)
    accent.BackgroundColor3 = State.currentThemeColor or Color3.fromRGB(127, 104, 228)
    accent.Parent = line

    local tpBtn = Instance.new("TextButton")
    tpBtn.Size = UDim2.new(0, 64, 0, 24)
    tpBtn.Position = UDim2.new(1, -132, 0.5, -14)
    tpBtn.BackgroundColor3 = Color3.fromRGB(28, 29, 37)
    tpBtn.BorderSizePixel = 0
    tpBtn.Font = Enum.Font.GothamBold
    tpBtn.Text = "TP here"
    tpBtn.TextSize = 11
    tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    tpBtn.Parent = banner
    Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 4)

    tpBtn.Activated:Connect(function()
        if Utils.teleportToCamera then
            Utils.teleportToCamera()
        elseif Services.Camera then
            Utils.teleportToCFrame(Services.Camera.CFrame, "Normal TP")
        end
    end)

    local exitBtn = Instance.new("TextButton")
    exitBtn.Size = UDim2.new(0, 56, 0, 24)
    exitBtn.Position = UDim2.new(1, -62, 0.5, -14)
    exitBtn.BackgroundColor3 = Color3.fromRGB(35, 36, 44)
    exitBtn.BorderSizePixel = 0
    exitBtn.Font = Enum.Font.GothamBold
    exitBtn.Text = "Exit"
    exitBtn.TextSize = 11
    exitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    exitBtn.Parent = banner
    Instance.new("UICorner", exitBtn).CornerRadius = UDim.new(0, 4)

    for _, button in ipairs({tpBtn, exitBtn}) do
        if touch then
            button.Size = UDim2.fromOffset(button.Size.X.Offset, 36)
            button.Position = UDim2.new(1, button.Position.X.Offset, 0.5, -20)
        end
        if VH.UI.Design then
            button.AutoButtonColor = false
            VH.UI.Design.button(button, button.BackgroundColor3, Color3.fromRGB(46, 48, 59))
        end
    end

    exitBtn.Activated:Connect(function()
        Utils.disableFreecam()
    end)

    local UIS = Services.UserInputService

    local function clearMovement()
        for key in pairs(moveInputs) do moveInputs[key] = 0 end
        if State.freecamBefore then UIS.MouseBehavior = State.freecamBefore.mouse end
    end
    State.freecamBlur = UIS.WindowFocusReleased:Connect(clearMovement)
    State.freecamTyping = UIS.TextBoxFocused:Connect(clearMovement)
    State.freecamInputBeganConn = UIS.InputBegan:Connect(function(input, gpe)
        if gpe or UIS:GetFocusedTextBox() then return end
        local key = input.KeyCode
        if key == Enum.KeyCode.W then moveInputs.W = 1
        elseif key == Enum.KeyCode.S then moveInputs.S = 1
        elseif key == Enum.KeyCode.A then moveInputs.A = 1
        elseif key == Enum.KeyCode.D then moveInputs.D = 1
        elseif key == Enum.KeyCode.Space then moveInputs.Space = 1
        elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.Q then moveInputs.Ctrl = 1
        elseif key == Enum.KeyCode.LeftShift then moveInputs.Shift = 1
        end
    end)

    State.freecamWheelConn = UIS.InputChanged:Connect(function(input, gpe)
        if gpe or not State.isFreecam or input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
        local delta = input.Position.Z
        if type(delta) == "number" and delta ~= 0 then
            local look = CFrame.fromOrientation(pitch, yaw, 0).LookVector
            camPos = camPos + look * delta * 4
        end
    end)

    State.freecamInputEndedConn = UIS.InputEnded:Connect(function(input)
        local key = input.KeyCode
        if key == Enum.KeyCode.W then moveInputs.W = 0
        elseif key == Enum.KeyCode.S then moveInputs.S = 0
        elseif key == Enum.KeyCode.A then moveInputs.A = 0
        elseif key == Enum.KeyCode.D then moveInputs.D = 0
        elseif key == Enum.KeyCode.Space then moveInputs.Space = 0
        elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.Q then moveInputs.Ctrl = 0
        elseif key == Enum.KeyCode.LeftShift then moveInputs.Shift = 0
        end
    end)

    State.freecamTouchConn = UIS.TouchMoved:Connect(function(touch, gpe)
        if gpe or not State.isFreecam then return end
        local curCam = Services.Workspace.CurrentCamera or Services.Camera
        local vpX = curCam and curCam.ViewportSize.X or 1000
        if touch.Position.X > (vpX * 0.35) then
            local sens = 0.0045
            yaw = yaw - touch.Delta.X * sens
            pitch = math.clamp(pitch - touch.Delta.Y * sens, -math.rad(88), math.rad(88))
        end
    end)

    local lastTick = os.clock()
    pcall(function() Services.RunService:UnbindFromRenderStep("VoidFreecamUpdate") end)
    Services.RunService:BindToRenderStep("VoidFreecamUpdate", Enum.RenderPriority.Camera.Value + 1, function()
        if not State.isFreecam or not State.uiRunning then return end
        local nowT = os.clock()
        local dt = math.clamp(nowT - lastTick, 0.001, 0.05)
        lastTick = nowT

        local curCam = Services.Workspace.CurrentCamera or Services.Camera
        if not curCam or curCam ~= camera then Utils.disableFreecam(); return end
        if curCam.CameraType ~= Enum.CameraType.Scriptable then
            curCam.CameraType = Enum.CameraType.Scriptable
        end

        local isRmbDown = not UIS:GetFocusedTextBox() and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        if isRmbDown then
            UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
            local delta = UIS:GetMouseDelta()
            local sens = 0.003
            yaw = yaw - delta.X * sens
            pitch = math.clamp(pitch - delta.Y * sens, -math.rad(88), math.rad(88))
        else
            UIS.MouseBehavior = State.freecamBefore.mouse
        end

        local rotCFrame = CFrame.fromOrientation(pitch, yaw, 0)
        local upIn = (moveInputs.Space == 1 or State.mobileFlyUp) and 1 or 0
        local dnIn = (moveInputs.Ctrl == 1 or State.mobileFlyDown) and 1 or 0
        local rawX = moveInputs.D - moveInputs.A
        local rawZ = moveInputs.S - moveInputs.W
        if rawX == 0 and rawZ == 0 then
            local myHum = Utils.getHum()
            if myHum and myHum.MoveDirection.Magnitude > 0.05 then
                local flatLook = Vector3.new(curCam.CFrame.LookVector.X, 0, curCam.CFrame.LookVector.Z)
                local flatRight = Vector3.new(curCam.CFrame.RightVector.X, 0, curCam.CFrame.RightVector.Z)
                if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
                    rawX = myHum.MoveDirection:Dot(flatRight.Unit)
                    rawZ = -myHum.MoveDirection:Dot(flatLook.Unit)
                end
            end
        end
        local rawMove = Vector3.new(rawX, upIn - dnIn, rawZ)
        if rawMove.Magnitude > 0 then
            rawMove = rawMove.Unit
        end

        local baseSpeed = S.FreecamSpeed or 60
        if moveInputs.Shift == 1 or State.mobileSprintHold then
            baseSpeed = baseSpeed * 2.2
        end

        local worldMove = (rotCFrame.RightVector * rawMove.X) + (Vector3.new(0, 1, 0) * rawMove.Y) + (rotCFrame.LookVector * (-rawMove.Z))
        camPos = camPos + worldMove * (baseSpeed * dt)

        curCam.CFrame = CFrame.new(camPos) * rotCFrame
    end)
end

Utils.disableFreecam = function()
    if not State.isFreecam then return end
    State.isFreecam = false
    if VH.UI and VH.UI.syncFreecamToggle then pcall(VH.UI.syncFreecamToggle, false) end

    pcall(function() Services.RunService:UnbindFromRenderStep("VoidFreecamUpdate") end)
    if State.freecamConnection then State.freecamConnection:Disconnect(); State.freecamConnection = nil end
    if State.freecamInputBeganConn then State.freecamInputBeganConn:Disconnect(); State.freecamInputBeganConn = nil end
    if State.freecamInputEndedConn then State.freecamInputEndedConn:Disconnect(); State.freecamInputEndedConn = nil end
    if State.freecamWheelConn then State.freecamWheelConn:Disconnect(); State.freecamWheelConn = nil end
    if State.freecamTouchConn then State.freecamTouchConn:Disconnect(); State.freecamTouchConn = nil end

    if State.freecamBlur then State.freecamBlur:Disconnect(); State.freecamBlur = nil end
    if State.freecamTyping then State.freecamTyping:Disconnect(); State.freecamTyping = nil end
    local before = State.freecamBefore
    State.freecamBefore = nil
    if before then
        if before.root and before.root.Parent then before.root.Anchored = before.anchored end
        Services.UserInputService.MouseBehavior = before.mouse
        local cam = before.camera
        if cam and cam.Parent and cam.CameraType == Enum.CameraType.Scriptable then
            cam.CameraType = before.mode
            local subject = before.subject
            if not subject or not subject.Parent then subject = Utils.getHum() end
            if subject then cam.CameraSubject = subject end
        end
    end

    local CoreGui = (type(gethui) == "function" and gethui()) or Services.CoreGui or (Services.LP and Services.LP:FindFirstChild("PlayerGui"))
    local oldHud = CoreGui and CoreGui:FindFirstChild("NexOsFreecamHud")
    if oldHud then oldHud:Destroy() end
end

Utils.serverHop = function(sortOrder)
    local S = State.S
    Utils.notify("Fetching servers list...", Color3.fromRGB(218, 170, 42))
    task.spawn(function()
        local placeId = game.PlaceId
        local url = string.format("https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=%s&limit=100", tostring(placeId), sortOrder or "Asc")
        local res = Utils.robloxGet(url)
        if res then
            local data = Services.HttpService:JSONDecode(res)
            if data and data.data then
                local possibleServers = {}
                for _, srv in ipairs(data.data) do
                    if srv.id ~= game.JobId and srv.playing and srv.playing < srv.maxPlayers then table.insert(possibleServers, srv) end
                end
                if #possibleServers > 0 then
                    local chosen = possibleServers[math.random(1, #possibleServers)]
                    Utils.teleportToPlaceInstance(placeId, chosen.id, {
                        notifyText = "Found server! Teleporting...",
                        notifyColor = Color3.fromRGB(50, 195, 75),
                        delaySeconds = 0.5
                    })
                else Utils.notify("No suitable server found!", Color3.fromRGB(218, 38, 38)) end
            else Utils.notify("No server data in list!", Color3.fromRGB(218, 38, 38)) end
        else Utils.notify("Failed to query Roblox servers proxy!", Color3.fromRGB(218, 38, 38)) end
    end)
end

Utils.teleportToRandom = function() Utils.serverHop("Asc") end
Utils.teleportToLowestPop = function() Utils.serverHop("Asc") end
Utils.teleportToHighestPop = function() Utils.serverHop("Desc") end

Utils.runExternalScript = function(name, url, optionalPlaceId)
    if optionalPlaceId and game.PlaceId ~= optionalPlaceId then Utils.notify("This script requires PlaceId " .. tostring(optionalPlaceId), Color3.fromRGB(218, 38, 38)); return end
    Utils.notify("Loading script: " .. name .. "...", Color3.fromRGB(218, 170, 42))
    task.spawn(function()
        local ok, err = pcall(function() loadstring(game:HttpGet(url))() end)
        if ok then Utils.notify("Loaded " .. name .. " successfully!", Color3.fromRGB(50, 195, 75))
        else Utils.notify("Failed to load " .. name .. ": " .. tostring(err), Color3.fromRGB(218, 38, 38)) end
    end)
end

Utils.removeOverhead = function(p)
    local S = State.S
    if S.OverheadPool and S.OverheadPool[p] then
        pcall(function() S.OverheadPool[p]:Destroy() end)
        S.OverheadPool[p] = nil
    end
    pcall(function()
        if p and p.Character then
            local head = p.Character:FindFirstChild("Head")
            if head then
                local tag = head:FindFirstChild("VoidOverheadTag")
                if tag then tag:Destroy() end
            end
        end
    end)
end

State.origDisplayDistTypes = State.origDisplayDistTypes or setmetatable({}, { __mode = "k" })

Utils.syncRobloxNametagVisibility = function()
    local S = State.S
    local hideForNames = (S.ESPNames == true) and (S.ShowNamesHideRoblox ~= false)
    local hideForOverheads = (S.OverheadInfo == true)
    local hideAllOthers = (S.HideNametags == true)

    for _, p in ipairs(Services.Players:GetPlayers()) do
        if p ~= Services.LP and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                local isTeammate = Services.LP and Utils.isAlly(p)
                local teamBlockedOver = hideForOverheads and S.OverheadTeamCheck and isTeammate
                local teamBlockedNames = hideForNames and S.ESPTeamCheck and isTeammate
                local shouldHide = hideAllOthers
                    or (hideForOverheads and not teamBlockedOver and hum.Health > 0)
                    or (hideForNames and not teamBlockedNames)
                pcall(function()
                    if shouldHide then
                        if State.origDisplayDistTypes[hum] == nil and hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
                            State.origDisplayDistTypes[hum] = hum.DisplayDistanceType
                        elseif State.origDisplayDistTypes[hum] == nil then
                            State.origDisplayDistTypes[hum] = Enum.HumanoidDisplayDistanceType.Viewer
                        end
                        if hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
                            hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                        end
                    elseif State.origDisplayDistTypes[hum] ~= nil then
                        hum.DisplayDistanceType = State.origDisplayDistTypes[hum]
                        State.origDisplayDistTypes[hum] = nil
                    end
                end)
            end
        end
    end
end

Utils.createOverhead = function(p)
    local S = State.S
    if not S.OverheadInfo then return end
    if not p or p == Services.LP then return end
    local isTeammate = Services.LP and Utils.isAlly(p)
    if S.OverheadTeamCheck and isTeammate then
        Utils.removeOverhead(p)
        return
    end
    local char = p.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not head or not hum or hum.Health <= 0 then
        Utils.removeOverhead(p)
        return
    end

    local maxDist = S.OverheadMaxDistance or 300
    local myRef = Utils.getHRP() or (Services.LP and Services.LP.Character and Services.LP.Character:FindFirstChild("Head"))
    local cam = Services.Camera or (Services.Workspace and Services.Workspace.CurrentCamera)
    local refPos = myRef and myRef.Position or (cam and cam.CFrame.Position)
    local playerDist = refPos and (head.Position - refPos).Magnitude or 0
    local withinRange = (playerDist <= maxDist)

    local bill = head:FindFirstChild("VoidOverheadTag")
    if not bill then
        bill = Instance.new("BillboardGui")
        bill.Name = "VoidOverheadTag"
        bill.Size = UDim2.new(0, 140, 0, 36)
        bill.StudsOffset = Vector3.new(0, 3, 0)
        bill.AlwaysOnTop = true
        bill.MaxDistance = math.huge
        bill.Enabled = withinRange
        bill.Adornee = head

        local bg = Instance.new("Frame")
        bg.Name = "BG"
        bg.Size = UDim2.new(1, 0, 1, 0)
        bg.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
        bg.BackgroundTransparency = 0.25
        bg.BorderSizePixel = 0
        bg.Parent = bill

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 4)
        corner.Parent = bg

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(45, 45, 52)
        stroke.Thickness = 1
        stroke.Parent = bg

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Name = "NameLbl"
        nameLbl.Size = UDim2.new(1, -8, 0, 16)
        nameLbl.Position = UDim2.new(0, 4, 0, 2)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 10
        nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLbl.TextXAlignment = Enum.TextXAlignment.Center
        nameLbl.Text = p.DisplayName
        nameLbl.Parent = bg

        local barBg = Instance.new("Frame")
        barBg.Name = "BarBG"
        barBg.Size = UDim2.new(1, -8, 0, 4)
        barBg.Position = UDim2.new(0, 4, 0, 18)
        barBg.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
        barBg.BorderSizePixel = 0
        barBg.Parent = bg

        local barCorner = Instance.new("UICorner")
        barCorner.CornerRadius = UDim.new(0, 2)
        barCorner.Parent = barBg

        local barFill = Instance.new("Frame")
        barFill.Name = "BarFill"
        barFill.Size = UDim2.new(math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1), 0, 1, 0)
        barFill.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
        barFill.BorderSizePixel = 0
        barFill.Parent = barBg

        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(0, 2)
        fillCorner.Parent = barFill

        local subLbl = Instance.new("TextLabel")
        subLbl.Name = "SubLbl"
        subLbl.Size = UDim2.new(1, -8, 0, 12)
        subLbl.Position = UDim2.new(0, 4, 0, 22)
        subLbl.BackgroundTransparency = 1
        subLbl.Font = Enum.Font.Gotham
        subLbl.TextSize = 9
        subLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
        subLbl.TextXAlignment = Enum.TextXAlignment.Center
        subLbl.Text = string.format("%d HP | %d studs", math.floor(hum.Health), math.round(playerDist))
        subLbl.Parent = bg

        bill.Parent = head
        S.OverheadPool[p] = bill
    else
        local now = tick()
        local lastUp = bill:GetAttribute("LastUpdate") or 0
        if (now - lastUp) >= 0.1 then
            bill:SetAttribute("LastUpdate", now)
            bill.MaxDistance = math.huge
            bill.Enabled = withinRange
            local bg = bill:FindFirstChild("BG")
            if bg then
                local barBg = bg:FindFirstChild("BarBG")
                local barFill = barBg and barBg:FindFirstChild("BarFill")
                local hpPct = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
                if barFill then
                    barFill.Size = UDim2.new(hpPct, 0, 1, 0)
                    barFill.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - hpPct)), math.floor(255 * hpPct), 0)
                end
                local subLbl = bg:FindFirstChild("SubLbl")
                if subLbl then
                    subLbl.Text = string.format("%d HP | %d studs", math.floor(hum.Health), math.round(playerDist))
                end
            end
        end
    end
end

Utils.refreshOverheads = function()
    local S = State.S
    if not S.OverheadInfo then
        if S.OverheadPool then
            for p, bill in pairs(S.OverheadPool) do
                pcall(function() bill:Destroy() end)
            end
            S.OverheadPool = {}
        end
        for _, p in ipairs(Services.Players:GetPlayers()) do
            pcall(function()
                if p.Character then
                    local head = p.Character:FindFirstChild("Head")
                    if head then
                        local tag = head:FindFirstChild("VoidOverheadTag")
                        if tag then tag:Destroy() end
                    end
                end
            end)
        end
    else
        for _, p in ipairs(Services.Players:GetPlayers()) do
            if p ~= Services.LP then
                Utils.createOverhead(p)
            end
        end
    end
    Utils.syncRobloxNametagVisibility()
end

Utils.updateFlyVelocity = function()
    local S = State.S
    local hrp = Utils.getHRP(); if not hrp then return end
    local hum = Utils.getHum()
    local bv = hrp:FindFirstChild("VoidFlyBV"); local bg = hrp:FindFirstChild("VoidFlyBG")
    if not bv or not bg then return end
    pcall(function() hrp.AssemblyAngularVelocity = Vector3.zero end)
    local dir = Vector3.zero; local cf = Services.Camera.CFrame; local fwd = cf.LookVector; local right = cf.RightVector
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + fwd end
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - fwd end
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - right end
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + right end
    if dir.Magnitude == 0 and hum and hum.MoveDirection.Magnitude > 0.05 then
        local flatLook = Vector3.new(fwd.X, 0, fwd.Z)
        local flatRight = Vector3.new(right.X, 0, right.Z)
        if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
            dir = (fwd * hum.MoveDirection:Dot(flatLook.Unit)) + (right * hum.MoveDirection:Dot(flatRight.Unit))
        end
    end
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.Space) or State.mobileFlyUp then dir = dir + Vector3.new(0, 1, 0) end
    if Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or State.mobileFlyDown then dir = dir - Vector3.new(0, 1, 0) end
    local fast = Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
    if Utils.setFlightAnimationState then
        Utils.setFlightAnimationState(Utils.getChar(), hum, dir.Magnitude > 0.05, fast)
    end
    local lean = (dir.Magnitude > 0.05) and (fast and -14 or -8) or 0
    local lift = Vector3.new(0, Utils.flightIntroLift and Utils.flightIntroLift() or 0, 0)
    bv.Velocity = ((dir.Magnitude > 0) and (dir.Unit * S.FlySpeed) or Vector3.zero) + lift
    bg.CFrame = cf * CFrame.Angles(math.rad(lean), 0, 0)
end


-- Flight animation controller.
-- IMPORTANTE: los IDs van como TEXTO. Luau convierte numeros de 15+ digitos a notacion
-- cientifica con tostring() (100885450736160 -> "1.0088545073616e+14") y el asset fallaba.
-- Slots: Idle = quieto (flotando), Move = moviendose, Fast = Shift / sprint.
local FLIGHT_ANIM_SETS = {
    -- Paquete de animacion de vuelo nuevo (catalogo): inactiva, carrera, salto (subir) y caida (bajar).
    -- No trae caminata: al moverte normal usa la carrera a menor velocidad (Speeds).
    ["Flight Pack"] = { Idle = "105671242944240", Move = "83523027890890", Fast = "83523027890890",
                        Up = "128004435284622", Down = "79320753960497",
                        Speeds = { Move = 0.85, Fast = 1.25 } },
    -- Primer paquete (inactiva, caminata y carrera).
    ["Flight Pack Classic"] = { Idle = "125352493738079", Move = "83549282405082", Fast = "100885450736160" },
    -- Nuevos paquetes del catalogo: inactiva, caminata y carrera.
    ["Poder"] = { Idle = "114896536947600", Move = "137711476245728", Fast = "86646168646038" },
    ["Super Heroes"] = { Idle = "76104734849360", Move = "120035967009813", Fast = "83197813917117" },
    ["Super Heroes 2"] = { Idle = "115004218518067", Move = "122391329257828", Fast = "84161266646230" },
    ["Homelander"] = { Idle = "72710667397714", Move = "110127304611049", Fast = "92576529492298" },
    -- Aura de Dios: inactiva, caminata y carrera (subir/bajar usan la de movimiento).
    ["Dios"] = { Idle = "102841932004344", Move = "113304832943598", Fast = "127427907381247" },
    -- Paquete de heroe arana: inactiva, caminata, carrera, salto (subir) y caida (bajar).
    ["Spider"] = { Idle = "71162254028260", Move = "103488315417396", Fast = "123299523395607",
                   Up = "125615639453882", Down = "129479403155180" },
    -- Goku Negro: inactiva, caminata y carrera (subir/bajar usan la de movimiento).
    ["Goku Negro"] = { Idle = "93208613617489", Move = "97145608136124", Fast = "123027004695563" },
    -- Adam (paquete "gusano flotante"): inactiva, caminata, carrera, salto (subir) y caida (bajar).
    ["Adam"] = { Idle = "83966848096679", Move = "70494563748278", Fast = "85203857615324",
                 Up = "70568504283494", Down = "139910696435075" },
    -- Original (Levitation de Roblox).
    ["Levitation"]  = { Idle = "616006778", Move = "616006778", Fast = "616008087" },
}
local FLIGHT_ANIM_FALLBACK_SET = "Levitation"
Utils.FlightAnimSetNames = { "Flight Pack", "Flight Pack Classic", "Poder", "Super Heroes", "Super Heroes 2", "Homelander", "Dios", "Spider", "Goku Negro", "Adam", "Levitation", "Off" }

local flightTracks = {}            -- assetId(string) -> AnimationTrack ya cargado
local flightResolved = {}          -- assetId(string) -> AnimationId que si funciono (se conserva entre sesiones)
local flightFailed = {}            -- assetId(string) -> true si no se pudo cargar
local flightLoading = {}           -- assetId(string) -> true mientras carga
local flightAnimationAnimator
local activeFlightAnimation        -- assetId activo
local flightAnimateScript
local flightAnimateWasEnabled
local flightAnimationGeneration = 0
local flightWarned = false
local flightVertical            -- nil / "Up" / "Down" (con histeresis para que no parpadee)
local flightActiveSpeed
local flightLastPos, flightLastTime
local flightNotified = {}
local flightIntro               -- mortal de despegue en curso: { track, jumpAt, deadline }

local function setFlightAnimateEnabled(enabled)
    if enabled then
        if flightAnimateScript and flightAnimateScript.Parent then
            pcall(function() flightAnimateScript.Enabled = flightAnimateWasEnabled ~= false end)
        end
        flightAnimateScript = nil
        flightAnimateWasEnabled = nil
        return
    end
    local character = Utils.getChar and Utils.getChar()
    local animate = character and character:FindFirstChild("Animate")
    if animate and animate:IsA("LocalScript") then
        if flightAnimateScript ~= animate then
            flightAnimateScript = animate
            flightAnimateWasEnabled = animate.Enabled
        end
        pcall(function() animate.Enabled = false end)
    end
end

function Utils.stopFlightAnimation()
    flightAnimationGeneration += 1
    if flightIntro and flightIntro.track then
        pcall(function() flightIntro.track:Stop(0.12); flightIntro.track:Destroy() end)
    end
    flightIntro = nil
    for _, track in pairs(flightTracks) do
        pcall(function() track:Stop(0.12); track:Destroy() end)
    end
    table.clear(flightTracks)
    table.clear(flightLoading)
    table.clear(flightFailed)
    flightAnimationAnimator = nil
    activeFlightAnimation = nil
    flightWarned = false
    flightVertical = nil
    flightActiveSpeed = nil
    flightLastPos, flightLastTime = nil, nil
    table.clear(flightNotified)
    setFlightAnimateEnabled(true)
end

-- Algunos assets del catalogo son "envoltorios": el AnimationId real se obtiene con GetObjects.
local function resolveCatalogAnimationId(assetId)
    local found
    local uri = "rbxassetid://" .. assetId

    pcall(function()
        local objs = game:GetObjects(uri)
        for _, obj in ipairs(objs) do
            if obj:IsA("Animation") and obj.AnimationId and obj.AnimationId ~= "" then
                found = found or obj.AnimationId
            end
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("Animation") and d.AnimationId and d.AnimationId ~= "" then
                    found = found or d.AnimationId
                end
            end
            pcall(function() obj:Destroy() end)
        end
    end)
    if found then return found end

    pcall(function()
        local asset = game:GetService("InsertService"):LoadAsset(tonumber(assetId))
        if asset then
            if asset:IsA("Animation") and asset.AnimationId and asset.AnimationId ~= "" then
                found = found or asset.AnimationId
            end
            for _, d in ipairs(asset:GetDescendants()) do
                if d:IsA("Animation") and d.AnimationId and d.AnimationId ~= "" then
                    found = found or d.AnimationId
                end
            end
            pcall(function() asset:Destroy() end)
        end
    end)
    if found then return found end

    pcall(function()
        local character = Utils.getChar and Utils.getChar()
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or not humanoid.PlayEmoteAndGetAnimTrackById then return end
        local desc = humanoid:FindFirstChildOfClass("HumanoidDescription")
        if desc and desc.AddEmote then
            pcall(function() desc:AddEmote("NexOsFlightResolver", tonumber(assetId)) end)
        end
        local ok, track = pcall(function()
            return humanoid:PlayEmoteAndGetAnimTrackById(assetId)
        end)
        if ok and typeof(track) == "Instance" and track:IsA("AnimationTrack") then
            if track.Animation and track.Animation.AnimationId and track.Animation.AnimationId ~= "" then
                found = track.Animation.AnimationId
            end
            pcall(function() track:Stop() end)
        end
    end)
    return found
end

-- Carga un track y comprueba que de verdad exista (Length > 0). Devuelve el track o nil.
local function tryLoadFlightTrack(animator, animId, generation)
    local animation = Instance.new("Animation")
    animation.Name = "NexOsFlightAnim"
    animation.AnimationId = animId
    local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
    if not ok or not track then
        animation:Destroy()
        return nil
    end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync({animation}) end)
    local t0 = os.clock()
    while track.Length <= 0 and os.clock() - t0 < 3 do
        if generation ~= flightAnimationGeneration then break end
        task.wait(0.05)
    end
    animation:Destroy()
    if track.Length <= 0 then
        pcall(function() track:Destroy() end)
        return nil
    end
    return track
end

local function activateFlightTrack(assetId)
    local track = flightTracks[assetId]
    if not track then return false end
    for id, other in pairs(flightTracks) do
        if id ~= assetId then pcall(function() other:Stop(0.15) end) end
    end
    if not track.IsPlaying then
        pcall(function() track:Play(0.15, 1, 1) end)
    end
    activeFlightAnimation = assetId
    setFlightAnimateEnabled(false)
    return true
end

local function loadFlightTrackAsync(animator, character, humanoid, assetId)
    if flightLoading[assetId] or flightFailed[assetId] then return end
    flightLoading[assetId] = true
    local generation = flightAnimationGeneration
    task.spawn(function()
        local candidates = {}
        if flightResolved[assetId] then table.insert(candidates, flightResolved[assetId]) end
        table.insert(candidates, "rbxassetid://" .. assetId)

        local track, usedId
        local tried = {}
        local function attempt(animId)
            if track or tried[animId] then return end
            tried[animId] = true
            track = tryLoadFlightTrack(animator, animId, generation)
            if track then usedId = animId end
        end
        for _, animId in ipairs(candidates) do attempt(animId) end
        if not track and generation == flightAnimationGeneration then
            local real = resolveCatalogAnimationId(assetId)
            if real then attempt(real) end
        end

        flightLoading[assetId] = nil
        if generation ~= flightAnimationGeneration or flightAnimationAnimator ~= animator
            or not character.Parent or humanoid.Health <= 0 then
            if track then pcall(function() track:Destroy() end) end
            return
        end
        if not track then
            flightFailed[assetId] = true
            warn("[NEXOS] No se pudo cargar la animacion de vuelo " .. assetId)
            if Utils.notify and not flightNotified[assetId] then
                flightNotified[assetId] = true
                pcall(Utils.notify, "Animacion de vuelo no cargo: " .. assetId)
            end
            return
        end

        flightResolved[assetId] = usedId
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        flightTracks[assetId] = track
        -- solo se activa si sigue siendo la que se necesita (el siguiente frame la selecciona)
        if activeFlightAnimation == nil and not flightIntro then activateFlightTrack(assetId) end
    end)
end

-- ===== Mortal hacia atras al despegar =====
-- Asset del catalogo: "Paquete de animacion de voltereta hacia atras - carrera".
local BACKFLIP_ID = "106493275043972"
local BACKFLIP_HEIGHT, BACKFLIP_RISE = 12, 0.7   -- studs que sube y en cuantos segundos

local function loadBackflip(animator, generation)
    local track, usedId
    local function attempt(animId)
        if track or not animId then return end
        track = tryLoadFlightTrack(animator, animId, generation)
        if track then usedId = animId end
    end
    attempt(flightResolved[BACKFLIP_ID])
    attempt("rbxassetid://" .. BACKFLIP_ID)
    if not track and generation == flightAnimationGeneration then
        attempt(resolveCatalogAnimationId(BACKFLIP_ID))
    end
    if usedId then flightResolved[BACKFLIP_ID] = usedId end
    return track
end

-- true mientras dura la mortal (las animaciones normales de vuelo esperan)
local function flightIntroActive()
    local intro = flightIntro
    if not intro then return false end
    if os.clock() < intro.deadline then return true end
    flightIntro = nil
    if intro.track then pcall(function() intro.track:Stop(0.25) end) end
    flightLastPos, flightLastTime = nil, nil   -- que la subida no cuente como "subiendo"
    return false
end

-- Velocidad extra hacia arriba (studs/s) para el salto del despegue.
function Utils.flightIntroLift()
    if not flightIntroActive() or not flightIntro.jumpAt then return 0 end
    local t = (os.clock() - flightIntro.jumpAt) / BACKFLIP_RISE
    if t >= 1 then return 0 end
    return (2 * BACKFLIP_HEIGHT / BACKFLIP_RISE) * (1 - t)
end

function Utils.playFlightIntro(character, humanoid)
    local S = State.S
    if S.FlyBackflip == false or S.FlightAnimSet == "Off" then return end
    if not character or not humanoid or humanoid.Health <= 0 or humanoid.RigType ~= Enum.HumanoidRigType.R15 then return end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end
    Utils.stopFlightAnimation()
    flightAnimationAnimator = animator
    local intro = { deadline = os.clock() + 4 }
    flightIntro = intro
    setFlightAnimateEnabled(false)
    local generation = flightAnimationGeneration

    local set = FLIGHT_ANIM_SETS[S.FlightAnimSet or "Flight Pack"] or FLIGHT_ANIM_SETS["Flight Pack"]
    loadFlightTrackAsync(animator, character, humanoid, set.Idle)   -- lista para cuando termine

    task.spawn(function()
        local track = loadBackflip(animator, generation)
        if flightIntro ~= intro then
            if track then pcall(function() track:Destroy() end) end
            return
        end
        intro.jumpAt = os.clock()
        if not track then
            intro.deadline = intro.jumpAt + BACKFLIP_RISE   -- solo el salto
            warn("[NEXOS] No se pudo cargar la mortal " .. BACKFLIP_ID)
            if Utils.notify then pcall(Utils.notify, "La animacion de mortal no cargo: " .. BACKFLIP_ID) end
            return
        end
        intro.track = track
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = false
        track:Play(0.1, 1, 1)
        intro.deadline = intro.jumpAt + math.clamp(track.Length - 0.05, 0.4, 2)
    end)
end

function Utils.setFlightAnimationState(character, humanoid, moving, fast, setOverride, noVertical)
    character = character or (Utils.getChar and Utils.getChar())
    humanoid = humanoid or (character and character:FindFirstChildOfClass("Humanoid"))
    if not character or not humanoid or humanoid.Health <= 0 then
        Utils.stopFlightAnimation()
        return
    end
    local setName = setOverride or (State.S and State.S.FlightAnimSet) or "Flight Pack"
    if setName == "Off" then
        if flightAnimationAnimator then Utils.stopFlightAnimation() end
        return
    end
    if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        Utils.stopFlightAnimation()
        return
    end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end
    if flightAnimationAnimator ~= animator then
        Utils.stopFlightAnimation()
        flightAnimationAnimator = animator
    end

    if flightIntroActive() then return end

    -- Subir / bajar: por teclas (Espacio / Ctrl / C / botones moviles) y, ademas, por el
    -- movimiento real del personaje (velocidad o cambio de posicion), asi funciona con
    -- cualquier tipo de vuelo (BodyVelocity o CFrame).
    local UIS = game:GetService("UserInputService")
    local root = character:FindFirstChild("HumanoidRootPart")
    local vy, hspeed = 0, 0
    if root then
        local v = root.AssemblyLinearVelocity
        vy = v.Y
        hspeed = Vector3.new(v.X, 0, v.Z).Magnitude
        local now = os.clock()
        if flightLastPos and flightLastTime and now > flightLastTime then
            local dt = now - flightLastTime
            local d = (root.Position - flightLastPos) / dt
            if math.abs(d.Y) > math.abs(vy) then vy = d.Y end
            local h2 = Vector3.new(d.X, 0, d.Z).Magnitude
            if h2 > hspeed then hspeed = h2 end
        end
        flightLastPos, flightLastTime = root.Position, now
    end
    local typing = UIS:GetFocusedTextBox() ~= nil
    local upKey = not typing and (UIS:IsKeyDown(Enum.KeyCode.Space) or State.mobileFlyUp == true)
    local downKey = not typing and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) or State.mobileFlyDown == true)
    if upKey and downKey then upKey, downKey = false, false end

    local vertical
    if upKey or vy > 14 then vertical = "Up"
    elseif downKey or vy < -14 then vertical = "Down" end
    -- si vas rapido hacia adelante a la vez que subes, manda la animacion de avance
    if vertical and hspeed > 12 then vertical = nil end
    if noVertical then vertical = nil end   -- Float: no usar salto/caida
    flightVertical = vertical

    local slot = flightVertical or (fast and "Fast" or (moving and "Move" or "Idle"))
    local set = FLIGHT_ANIM_SETS[setName] or FLIGHT_ANIM_SETS["Flight Pack"]
    local fallbackSet = FLIGHT_ANIM_SETS[FLIGHT_ANIM_FALLBACK_SET]

    -- si el set no tiene ese slot (Up/Down), usa la de movimiento
    local wanted = set[slot] or set.Move
    if flightFailed[wanted] then wanted = fallbackSet[slot] or fallbackSet.Move end
    if flightFailed[wanted] then
        -- ni siquiera la de respaldo funciona: se devuelven las animaciones normales
        if not flightWarned then
            flightWarned = true
            warn("[NEXOS] Ninguna animacion de vuelo cargo; revisa que el personaje sea R15.")
        end
        setFlightAnimateEnabled(true)
        return
    end

    local speed = (set.Speeds and set.Speeds[slot]) or 1
    local track = flightTracks[wanted]
    if track then
        if activeFlightAnimation ~= wanted or not track.IsPlaying then
            activateFlightTrack(wanted)
            flightActiveSpeed = nil
        end
        if flightActiveSpeed ~= speed then
            flightActiveSpeed = speed
            pcall(function() track:AdjustSpeed(speed) end)
        end
        return
    end

    -- Aun no esta cargada: se carga en segundo plano. Mientras tanto sigue la anterior
    -- (o la de hover si todavia no hay ninguna) y se precargan las demas del set.
    loadFlightTrackAsync(animator, character, humanoid, wanted)
    if not activeFlightAnimation then
        local idleId = set.Idle
        if flightFailed[idleId] then idleId = fallbackSet.Idle end
        if idleId ~= wanted then loadFlightTrackAsync(animator, character, humanoid, idleId) end
    end
end

function Utils.playFlightAnimation(character, humanoid)
    Utils.setFlightAnimationState(character, humanoid, false, false)
end

-- Lightweight local flight streaks attached to the local character root.
local flightEffectRoot
local flightEffectObjects = {}
function Utils.startFlightEffects(root)
    if not root or not root:IsA("BasePart") then return end
    if flightEffectRoot == root and #flightEffectObjects > 0 then return end
    Utils.stopFlightEffects()
    flightEffectRoot = root
    for index, x in ipairs({-0.42, 0.42}) do
        local a0 = Instance.new("Attachment")
        a0.Name = "NEXOS_FlightTrailA" .. index
        a0.Position = Vector3.new(x, -0.12, 0.55)
        a0.Parent = root
        local a1 = Instance.new("Attachment")
        a1.Name = "NEXOS_FlightTrailB" .. index
        a1.Position = Vector3.new(x, -0.12, 1.15)
        a1.Parent = root
        local trail = Instance.new("Trail")
        trail.Name = "NEXOS_FlightTrail" .. index
        trail.Attachment0 = a0
        trail.Attachment1 = a1
        trail.Lifetime = 0.24
        trail.MinLength = 0.06
        trail.FaceCamera = true
        trail.LightEmission = 0.85
        trail.LightInfluence = 0
        trail.Color = ColorSequence.new(Color3.fromRGB(225, 250, 255), Color3.fromRGB(65, 190, 255))
        trail.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.12),
            NumberSequenceKeypoint.new(1, 1)
        })
        trail.WidthScale = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.18),
            NumberSequenceKeypoint.new(1, 0)
        })
        trail.Enabled = true
        trail.Parent = root
        table.insert(flightEffectObjects, trail)
        table.insert(flightEffectObjects, a0)
        table.insert(flightEffectObjects, a1)
    end
end

function Utils.stopFlightEffects()
    for _, object in ipairs(flightEffectObjects) do pcall(function() object:Destroy() end) end
    table.clear(flightEffectObjects)
    flightEffectRoot = nil
end

-- ===== Fly: llevar un vehiculo contigo =====
-- Engancha el vehiculo libre (sin conductor) mas cercano con un WeldConstraint: desde ese
-- momento el motor de fisica lo arrastra solo, siguiendo tu HRP exactamente igual que cuando
-- cargas un objeto soldado. "G" (mientras vuelas, con la opcion activada) engancha o suelta.
local flyCarry = nil -- { root, weld, wasAnchored, offset }
local flyCarryUserReleased = false

local function claimSimulation()
    -- Pide la simulacion fisica de lo que esta cerca: asi el servidor te deja ser DUENO del
    -- vehiculo y su posicion se replica a todos (lo ven volar contigo).
    pcall(function() if sethiddenproperty then sethiddenproperty(Services.LP, "SimulationRadius", 1e9) end end)
    pcall(function() Services.LP.MaximumSimulationRadius = 1e9 end)
end

local function vehicleRootOf(model, seat)
    local part = (model:IsA("Model") and model.PrimaryPart) or seat
    if not (part and part:IsA("BasePart")) then part = seat end
    return part
end

local function flyCarryFindVehicle(hrp, reach)
    local myChar = Utils.getChar()
    -- Si ya estas sentado en un vehiculo, ese es el que se lleva.
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local mySeat = myHum and myHum.SeatPart
    if mySeat and mySeat:IsA("BasePart") then
        local model = mySeat
        while model.Parent and model.Parent ~= Workspace do model = model.Parent end
        if model ~= myChar then return model, vehicleRootOf(model, mySeat), true end
    end
    local best, bestPart, bestDist
    local ok = pcall(function()
        for _, seat in ipairs(Workspace:GetDescendants()) do
            if (seat:IsA("VehicleSeat") or seat:IsA("Seat")) and seat.Occupant == nil then
                local model = seat
                while model.Parent and model.Parent ~= Workspace do model = model.Parent end
                if model ~= myChar then
                    local part = vehicleRootOf(model, seat)
                    local d = (part.Position - hrp.Position).Magnitude
                    if d <= reach and (not bestDist or d < bestDist) then
                        best, bestPart, bestDist = model, part, d
                    end
                end
            end
        end
    end)
    if not ok then return nil, nil end
    return best, bestPart, false
end

local function flyCarryRelease(silent)
    local carry = flyCarry
    flyCarry = nil
    if not carry then return end
    pcall(function() if carry.weld then carry.weld:Destroy() end end)
    pcall(function()
        if carry.root and carry.root.Parent and carry.wasAnchored ~= nil then
            carry.root.Anchored = carry.wasAnchored
        end
    end)
    if not silent then pcall(Utils.notify, "Soltaste el vehiculo.", Color3.fromRGB(80, 200, 170)) end
end

local function flyCarryGrab(auto)
    local hrp = Utils.getHRP()
    if not hrp then return end
    local reach = tonumber(State.S.FlyCarryReach) or 14
    local model, part, seated = flyCarryFindVehicle(hrp, reach)
    if not model or not part then
        if not auto then pcall(Utils.notify, "No hay ningun vehiculo libre cerca para enganchar.", Color3.fromRGB(235, 169, 75)) end
        return
    end
    claimSimulation()
    local wasAnchored = part.Anchored
    if wasAnchored then pcall(function() part.Anchored = false end) end
    -- Sentado: se conserva la posicion actual. Libre: lo coloca debajo/detras tuyo antes del enganche.
    if not seated then pcall(function() part.CFrame = hrp.CFrame * CFrame.new(0, -5, -3) end) end
    local weld = Instance.new("WeldConstraint")
    weld.Name = "NexOsFlyCarry"
    weld.Part0 = hrp
    weld.Part1 = part
    weld.Parent = hrp
    flyCarry = { root = part, weld = weld, wasAnchored = wasAnchored, offset = hrp.CFrame:ToObjectSpace(part.CFrame) }
    pcall(Utils.notify, seated and "Tu vehiculo vuela contigo (todos lo ven). G para soltarlo." or "Vehiculo enganchado: vuela y te sigue. Pulsa G para soltarlo.", Color3.fromRGB(80, 200, 170))
end

Utils.toggleFlyVehicleCarry = function()
    if flyCarry then flyCarryUserReleased = true; flyCarryRelease() else flyCarryUserReleased = false; flyCarryGrab(false) end
end

Utils.releaseFlyVehicleCarry = function() flyCarryRelease(true); flyCarryUserReleased = false end

-- Cada frame (desde Runtime): mantiene el vehiculo pegado a ti con CFrame (asi se replica a
-- todos si eres su dueno de fisica) y, si vuelas sentado en un vehiculo, lo engancha solo.
local flyCarryAutoCheck = 0
Utils.flyCarryHeartbeat = function()
    local S = State.S
    if flyCarry then
        if not flyCarry.root or not flyCarry.root.Parent or not flyCarry.weld or not flyCarry.weld.Parent then
            flyCarry = nil
        else
            local hrp = Utils.getHRP()
            if hrp then
                pcall(function()
                    flyCarry.root.CFrame = hrp.CFrame * flyCarry.offset
                    flyCarry.root.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity
                    flyCarry.root.AssemblyAngularVelocity = Vector3.zero
                end)
            end
        end
        return
    end
    if not (S.FlyCarryVehicle and (S.Fly or S.FlyBypass)) then flyCarryUserReleased = false; return end
    local now = os.clock()
    if now - flyCarryAutoCheck < 0.5 then return end
    flyCarryAutoCheck = now
    local hum = Utils.getHum and Utils.getHum()
    if hum and hum.SeatPart then
        if not flyCarryUserReleased then flyCarryGrab(true) end
    else
        flyCarryUserReleased = false
    end
end

local flySession
local function releaseFly()
    local session = flySession
    flySession = nil
    Utils.stopFlightAnimation()
    Utils.stopFlightEffects()
    flyCarryRelease(true)
    if session and session.carryKeyConn then pcall(function() session.carryKeyConn:Disconnect() end) end
    if not session then return end
    if session.velocity then session.velocity:Destroy() end
    if session.gyro then session.gyro:Destroy() end
    if session.hum.Parent and session.hum.PlatformStand and not State.S.FlyBypass and not State.S.AirSwim then
        session.hum.PlatformStand = session.previous
    end
end
Utils.registerCleanup("FlyMode", releaseFly)

Utils.flyOn = function()
    local wallHum, wallPrevious = State.wallHum, State.wallPrevious
    if State.releaseWallRun then State.releaseWallRun() end
    releaseFly()
    local char = Utils.getChar(); local hrp = Utils.getHRP(); local hum = Utils.getHum()
    if not char or not hrp or not hum then return end
    flySession = {hum = hum, previous = hum.PlatformStand}
    if wallHum == hum then flySession.previous = wallPrevious end
    Utils.playFlightIntro(char, hum)
    Utils.playFlightAnimation(char, hum)
    Utils.startFlightEffects(hrp)
    hum.PlatformStand = true
    pcall(function() if hrp:FindFirstChild("VoidFlyBV") then hrp.VoidFlyBV:Destroy() end; if hrp:FindFirstChild("VoidFlyBG") then hrp.VoidFlyBG:Destroy() end end)
    local bv = Instance.new("BodyVelocity"); flySession.velocity = bv; bv.Name = "VoidFlyBV"; bv.MaxForce = Vector3.new(9e9, 9e9, 9e9); bv.Velocity = Vector3.zero; bv.Parent = hrp
    local bg = Instance.new("BodyGyro"); flySession.gyro = bg; bg.Name = "VoidFlyBG"; bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9); bg.D = 100; bg.Parent = hrp

    flySession.carryKeyConn = Services.UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.G and State.S.FlyCarryVehicle then
            Utils.toggleFlyVehicleCarry()
        end
    end)
end

Utils.flyOff = releaseFly

local ghostSession

-- Pair siblings by class, name and occurrence. Two hats may both contain a Handle.
function Utils.linkAvatarParts(character, clone, links, skip)
    local function pair(source, target)
        local buckets = {}
        for _, child in ipairs(target:GetChildren()) do
            local key = child.ClassName .. "/" .. child.Name
            local group = buckets[key] or {cursor = 1}
            buckets[key] = group
            group[#group+1] = child
        end
        for _, part in ipairs(source:GetChildren()) do
            local group = buckets[part.ClassName .. "/" .. part.Name]
            if group and part.Archivable ~= false then
                local copy = group[group.cursor]
                group.cursor += 1
                if copy then
                    if part:IsA("BasePart") and part ~= skip then
                        links[part] = copy
                        copy.LocalTransparencyModifier = 0
                    end
                    if part:IsA("Accessory") or part:IsA("Model") or part:IsA("Tool") or part:IsA("Folder") then
                        pair(part, copy)
                    end
                end
            end
        end
    end
    pair(character, clone)
end


function Utils.setGhostOpacity(percent)
    if not ghostSession then return end
    local opacity = math.clamp(tonumber(percent) or 55, 10, 100) / 100
    for part, original in pairs(ghostSession.surfaces) do
        if part.Parent then part.Transparency = 1 - (1 - original) * opacity end
    end
end

local function cancelGhost()
    State.S.GhostMode = false
    Utils.disableGhostMode(true)
    local button = VH.UI and VH.UI.moduleButtons and VH.UI.moduleButtons["Ghost Mode"]
    if button then button.SetActive(false) end
end

Utils.enableGhostMode = function()
    if ghostSession then return end
    local S = State.S
    local myChar = Services.LP.Character
    local myHRP = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar:FindFirstChild("Torso") or myChar.PrimaryPart)
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHRP or not myHum or myHum.Health <= 0 then cancelGhost(); return end
    local camera = Services.Workspace.CurrentCamera or Services.Camera
    if not camera then cancelGhost(); return end
    local session = {root = myHRP, anchored = myHRP.Anchored, surfaces = {}, subject = camera.CameraSubject}
    ghostSession = session

    S.GhostParkedCFrame = myHRP.CFrame

    myHRP.Anchored = true
    myHRP.AssemblyLinearVelocity = Vector3.zero
    myHRP.AssemblyAngularVelocity = Vector3.zero

    local ok = pcall(function()
        local archivable = myChar.Archivable
        myChar.Archivable = true
        local cloned, ghost = pcall(function() return myChar:Clone() end)
        myChar.Archivable = archivable
        assert(cloned and ghost)
        State.activeGhostModel = ghost
        ghost.Name = "NexOs_GhostAvatar"

        for _, desc in ipairs(ghost:GetDescendants()) do
            if desc:IsA("LuaSourceContainer") or desc:IsA("Script") or desc:IsA("LocalScript") then
                desc:Destroy()
            elseif desc:IsA("BodyMover") or desc:IsA("Constraint") then
                pcall(function() desc:Destroy() end)
            elseif desc:IsA("BasePart") then
                desc.Anchored = true
                desc.CanCollide = false
                desc.CanTouch = false
                desc.CanQuery = false
                desc.LocalTransparencyModifier = 0
                desc.CastShadow = false
                session.surfaces[desc] = desc.Transparency
            elseif desc:IsA("Decal") then
                session.surfaces[desc] = desc.Transparency
            elseif desc:IsA("Humanoid") then
                desc.PlatformStand = true
                pcall(function() desc.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
                pcall(function() desc.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end)
            end
        end

        local ghostHRP = ghost:FindFirstChild("HumanoidRootPart") or ghost.PrimaryPart or ghost:FindFirstChild("Torso")
        local ghostHum = ghost:FindFirstChildOfClass("Humanoid")
        assert(ghostHRP)
        -- Cache the avatar links once. Accessories follow the same animated pose as their limbs.
        local links = {}
        Utils.linkAvatarParts(myChar, ghost, links, myHRP)
        session.ghostRoot = ghostHRP
        session.surfaces[ghostHRP] = nil
        ghostHRP.Transparency = 1
        Utils.setGhostOpacity(S.GhostOpacity)
        ghost.Parent = Services.Workspace

        if ghostHum then
            camera.CameraSubject = ghostHum
        elseif ghostHRP then
            camera.CameraSubject = ghostHRP
        end

        local UIS = Services.UserInputService
        State.ghostStepConn = Services.RunService.RenderStepped:Connect(function(dt)
            if ghostSession ~= session then return end
            if not S.GhostMode or not State.uiRunning or Services.Workspace.CurrentCamera ~= camera or not ghost.Parent or not ghostHRP.Parent
                or Services.LP.Character ~= myChar or not myHRP.Parent or myHum.Health <= 0 then
                cancelGhost()
                return
            end
            for part, copy in pairs(links) do
                if part.Parent and copy.Parent then
                    copy.CFrame = ghostHRP.CFrame * myHRP.CFrame:ToObjectSpace(part.CFrame)
                else
                    links[part] = nil
                end
            end
            if UIS:GetFocusedTextBox() or State.isBindingKey then return end
            local camCF = camera.CFrame
            local moveDir = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camCF.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camCF.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camCF.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camCF.RightVector end
            if moveDir.Magnitude == 0 and myHum and myHum.MoveDirection.Magnitude > 0.05 then
                local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
                local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
                if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
                    moveDir = (camCF.LookVector * myHum.MoveDirection:Dot(flatLook.Unit)) + (camCF.RightVector * myHum.MoveDirection:Dot(flatRight.Unit))
                end
            end
            if UIS:IsKeyDown(Enum.KeyCode.Space) or State.mobileFlyUp then moveDir = moveDir + Vector3.new(0, 1, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) or State.mobileFlyDown then moveDir = moveDir - Vector3.new(0, 1, 0) end

            if moveDir.Magnitude > 0.01 then
                local speed = (S.GhostSpeed or 60) * (State.mobileSprintHold and 1.8 or 1)
                ghost:PivotTo(ghost:GetPivot() + moveDir.Unit * (speed * dt))
            end
        end)
    end)

    if not ok then
        cancelGhost()
        Utils.notify("Ghost avatar unavailable", Color3.fromRGB(218, 170, 42))
        return
    end
    Utils.notify("Ghost Mode on", Color3.fromRGB(50, 195, 75))
end

Utils.disableGhostMode = function(cancelled)
    local session = ghostSession
    if not session then return end
    ghostSession = nil
    local S = State.S
    local myHRP = session.root
    if State.ghostStepConn then
        pcall(function() State.ghostStepConn:Disconnect() end)
        State.ghostStepConn = nil
    end

    local ghost = State.activeGhostModel
    State.activeGhostModel = nil
    local ghostEndCF = session.ghostRoot and session.ghostRoot.CFrame
    if myHRP.Parent then myHRP.Anchored = session.anchored end
    local camera = Services.Workspace.CurrentCamera or Services.Camera
    if ghost and camera and camera.CameraSubject and camera.CameraSubject:IsDescendantOf(ghost) then
        local subject = session.subject
        if subject and subject.Parent then camera.CameraSubject = subject end
    end
    if ghost then ghost:Destroy() end
    if not cancelled and myHRP.Parent and myHRP.Parent == Services.LP.Character then
        if (S.GhostTeleportToEnd ~= false) and ghostEndCF then
            myHRP.CFrame = ghostEndCF
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            Utils.notify("Ghost Mode OFF: Teleported to ghost location!", Color3.fromRGB(50, 195, 75))
        elseif S.GhostParkedCFrame then
            myHRP.CFrame = S.GhostParkedCFrame
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            Utils.notify("Ghost Mode OFF: Returned to origin", Color3.fromRGB(218, 170, 42))
        else
            Utils.notify("Ghost Mode OFF", Color3.fromRGB(218, 170, 42))
        end
    end
    S.GhostParkedCFrame = nil
end

Utils.registerCleanup("GhostAvatar", function() Utils.disableGhostMode(true) end)

local visRaycastParams = RaycastParams.new()
visRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
visRaycastParams.IgnoreWater = true

-- Info para el overlay de depuracion del aimbot (que bloqueo el ultimo objetivo oculto).
Utils.visDebug = { by = nil, at = 0 }

-- Wall check. Arreglos respecto a versiones anteriores:
--  * usa SIEMPRE workspace.CurrentCamera (Services.Camera puede ser una camara vieja tras respawn);
--  * el rayo se lanza con el grupo de colision de TU personaje y tambien con "Default": las paredes
--    que estan en otro grupo de colision eran ignoradas por el rayo y el check nunca bloqueaba;
--  * ignora lo que no tapa la vista (partes casi invisibles, accesorios, otros personajes);
--  * prueba varios puntos del objetivo, asi que cuenta como visible si se ve parte de el.
local function isSeeThrough(hit)
    if not hit then return true end
    if hit:IsA("BasePart") and hit.Transparency >= 0.9 then return true end
    local model = hit:FindFirstAncestorOfClass("Model")
    if model and model:FindFirstChildOfClass("Humanoid") then return true end   -- otro jugador / NPC
    if hit:FindFirstAncestorOfClass("Accessory") or hit:FindFirstAncestorOfClass("Tool") then return true end
    return false
end

Utils.isPartVisible = function(part, char)
    if not part or not part.Parent then return false end
    local ws = workspace
    local cam = ws.CurrentCamera or Services.Camera
    if not cam then return false end
    local origin = cam.CFrame.Position

    local baseIgnore = { cam }
    local lpChar = Services.LP and Services.LP.Character
    if lpChar then table.insert(baseIgnore, lpChar) end
    if char then table.insert(baseIgnore, char) end

    local groups = { "Default" }
    local myRoot = lpChar and (lpChar:FindFirstChild("HumanoidRootPart") or lpChar:FindFirstChildWhichIsA("BasePart"))
    if myRoot and myRoot.CollisionGroup ~= "Default" then table.insert(groups, myRoot.CollisionGroup) end

    -- true si NADA opaco se interpone entre la camara y el punto
    local function clearPath(point)
        local dir = point - origin
        if dir.Magnitude < 0.05 then return true end
        for _, group in ipairs(groups) do
            local ignore = table.clone(baseIgnore)
            pcall(function() visRaycastParams.CollisionGroup = group end)
            local passes = 0
            while passes < 10 do
                passes += 1
                visRaycastParams.FilterDescendantsInstances = ignore
                local result = ws:Raycast(origin, dir, visRaycastParams)
                if not result then break end
                if not isSeeThrough(result.Instance) then
                    Utils.visDebug.by = result.Instance:GetFullName()
                    Utils.visDebug.at = os.clock()
                    return false
                end
                table.insert(ignore, result.Instance)
            end
        end
        return true
    end

    local center = part.Position
    local visible = clearPath(center)
    if not visible and part:IsA("BasePart") then
        local up = part.CFrame.UpVector * (part.Size.Y * 0.4)
        visible = clearPath(center + up) or clearPath(center - up)
    end
    pcall(function() visRaycastParams.CollisionGroup = "Default" end)
    return visible
end

-- Random keeps the same part for a short time per target (it used to re-roll every
-- frame, which made the aim jitter between head and torso).
local aimRandomPick = setmetatable({}, {__mode = "k"})

Utils.getAimbotTargetPart = function(char)
    if not char then return nil end
    local S = State.S
    local head = char:FindFirstChild("Head")
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart

    if S.AimbotPart == "Head" then return head or torso or root end
    if S.AimbotPart == "Torso" then return torso or root or head end
    if S.AimbotPart == "Closest" then
        -- Part of the body that is closest to the crosshair right now.
        local cam = Services.Camera or (Services.Workspace and Services.Workspace.CurrentCamera)
        if cam then
            local vp = cam.ViewportSize
            local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
            local best, bestDist
            for _, p in ipairs({head, torso, root}) do
                if p and p:IsA("BasePart") then
                    local sp = cam:WorldToViewportPoint(p.Position)
                    if sp.Z > 0 then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if not bestDist or d < bestDist then best, bestDist = p, d end
                    end
                end
            end
            if best then return best end
        end
        return head or torso or root
    end
    if S.AimbotPart == "Random" then
        local pick = aimRandomPick[char]
        if pick and pick.part and pick.part.Parent and os.clock() - pick.t < 0.6 then
            return pick.part
        end
        local options = {}
        if head and head:IsA("BasePart") then table.insert(options, head) end
        if torso and torso:IsA("BasePart") then table.insert(options, torso) end
        if #options > 0 then
            local chosen = options[math.random(1, #options)]
            aimRandomPick[char] = { part = chosen, t = os.clock() }
            return chosen
        end
    end
    return head or torso or root
end

-- ============================================================
-- Detector de aliados (team check universal)
-- Soporta: Teams de Roblox, TeamColor, atributos (Team, TeamName, Side...),
-- ValueObjects (Team/TeamName en el jugador, character o leaderstats).
-- ============================================================
local ALLY_KEYS = { "Team", "TeamName", "TeamColor", "TeamId", "team", "teamName", "Side", "Faction", "Squad", "Clan" }
local allyCache = setmetatable({}, { __mode = "k" })

local EMPTY_TEAM = { [""] = true, none = true, neutral = true, nil_ = true, ["nil"] = true, ["0"] = true, ["false"] = true, spectators = true, spectator = true, lobby = true }
local function validTeamValue(v)
    return v ~= nil and not EMPTY_TEAM[string.lower(tostring(v))]
end

local function readTeamKeys(inst, out)
    if not inst then return end
    for _, key in ipairs(ALLY_KEYS) do
        local okA, attr = pcall(inst.GetAttribute, inst, key)
        if okA and validTeamValue(attr) then out[#out + 1] = key .. "=" .. tostring(attr) end
        local child = inst:FindFirstChild(key)
        if child and child:IsA("ValueBase") then
            local okV, val = pcall(function() return child.Value end)
            if okV and validTeamValue(val) then out[#out + 1] = key .. "=" .. tostring(val) end
        end
    end
end

local function teamSignature(player, model)
    local sig = {}
    if player then
        local okT, team = pcall(function() return player.Team end)
        if okT and team then sig[#sig + 1] = "T=" .. team:GetFullName() end
        local okN, neutral = pcall(function() return player.Neutral end)
        if okN and neutral == false then
            local okC, col = pcall(function() return player.TeamColor end)
            if okC and col then sig[#sig + 1] = "C=" .. tostring(col) end
        end
        readTeamKeys(player, sig)
        readTeamKeys(player:FindFirstChild("leaderstats"), sig)
    end
    local character = model or (player and player.Character)
    if character then readTeamKeys(character, sig) end
    return sig
end

-- true si `player` (o el modelo NPC `model`) es del mismo equipo que nosotros.
Utils.isAlly = function(player, model)
    local localPlayer = Services.LP
    if not localPlayer then return false end
    if player == localPlayer then return true end
    local key = player or model
    if not key then return false end

    local now = os.clock()
    local cached = allyCache[key]
    if cached and now - cached.t < 0.4 then return cached.v end

    local ally = false
    local ok = pcall(function()
        local mine = teamSignature(localPlayer, nil)
        local theirs = teamSignature(player, model)
        local set = {}
        for _, v in ipairs(mine) do set[v] = true end
        for _, v in ipairs(theirs) do
            if set[v] then ally = true break end
        end
    end)
    if not ok then ally = false end
    allyCache[key] = { t = now, v = ally }
    return ally
end

Utils.isEnemy = function(player, model)
    return not Utils.isAlly(player, model)
end

-- Cache NPC models briefly: scanning every Workspace descendant on every rendered
-- frame is expensive in large games. Player characters are added separately.
local aimbotNpcCache = {}
local aimbotNpcCacheAt = 0
local function refreshAimbotNpcCache(workspace, players, localPlayer)
    if os.clock() - aimbotNpcCacheAt < 0.35 then return end
    aimbotNpcCacheAt = os.clock()
    local playerCharacters = {}
    for _, player in ipairs(players:GetPlayers()) do
        if player.Character then playerCharacters[player.Character] = true end
    end
    if localPlayer and localPlayer.Character then playerCharacters[localPlayer.Character] = true end

    local found = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and not playerCharacters[obj] then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                found[#found + 1] = obj
            end
        end
    end
    aimbotNpcCache = found
end

Utils.getAimbotTarget = function()
    local S = State.S
    local players = Services.Players
    local localPlayer = Services.LP
    local workspace = Services.Workspace
    local cam = (workspace and workspace.CurrentCamera) or Services.Camera
    if not players or not localPlayer or not workspace or not cam then return nil end

    local viewport = cam.ViewportSize
    if not viewport or viewport.X <= 0 or viewport.Y <= 0 then return nil end

    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    local radius = math.max(tonumber(S.AimbotFOV) or 120, 1)
    local bestPart, bestScore, bestModel = nil, math.huge, nil
    local candidates = {}
    local seen = {}

    local function addCandidate(model, player)
        if not model or seen[model] then return end
        seen[model] = true
        candidates[#candidates + 1] = { model = model, player = player }
    end

    for _, player in ipairs(players:GetPlayers()) do
        if player ~= localPlayer then addCandidate(player.Character, player) end
    end

    if S.AimbotNPCs ~= false then
        refreshAimbotNpcCache(workspace, players, localPlayer)
        for _, model in ipairs(aimbotNpcCache) do addCandidate(model, nil) end
    end

    for _, candidate in ipairs(candidates) do
        local character = candidate.model
        local player = candidate.player
        if character and character.Parent then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local sameTeam = S.AimbotTeamCheck and Utils.isAlly(player, character) or false
            local ignoreFriend = false
            if player and S.AimbotIgnoreFriends then
                local ok, result = pcall(function()
                    return Utils.checkFriendship(player.UserId)
                end)
                ignoreFriend = ok and result == true
            end

            -- Algunos juegos usan rigs sin Humanoid: un jugador real sin Humanoid cuenta como vivo.
            local alive = (humanoid and humanoid.Health > 0) or (humanoid == nil and player ~= nil)
            if alive and not sameTeam and not ignoreFriend then
                local part = Utils.getAimbotTargetPart(character)
                if part and part:IsA("BasePart") and part:IsDescendantOf(character) then
                    local screenPoint, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen and screenPoint.Z > 0 then
                        local screenDistance = (Vector2.new(screenPoint.X, screenPoint.Y) - center).Magnitude
                        if screenDistance <= radius then
                            -- Sticky target: keep the current one unless another is clearly closer.
                            local score = screenDistance
                            if S.AimbotSticky ~= false and State.aimbotLastModel == character then
                                score = score * 0.6
                            end
                            if score <= bestScore then
                                local visible = true
                                if S.AimbotVisibility then
                                    local ok, result = pcall(Utils.isPartVisible, part, character)
                                    visible = (not ok) or result == true
                                end
                                if visible then
                                    bestScore = score
                                    bestPart = part
                                    bestModel = character
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    State.aimbotLastModel = bestModel
    return bestPart
end

Utils.getBoundingBox = function(char)
    if not char then return nil end
    local hrp = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")
    if not hrp then return nil end
    local cam = Services.Camera or (Services.Workspace and Services.Workspace.CurrentCamera)
    if not cam then return nil end
    local hrPos = hrp.Position
    local topSp, topOnScreen = cam:WorldToViewportPoint(hrPos + Vector3.new(0, 3, 0))
    if topSp.Z <= 0 then return nil end
    local botSp, botOnScreen = cam:WorldToViewportPoint(hrPos - Vector3.new(0, 3.5, 0))
    local height = math.abs(topSp.Y - botSp.Y)
    local width = height * 0.6
    return { Vector2.new(topSp.X - width/2, topSp.Y), Vector2.new(topSp.X + width/2, botSp.Y) }
end

local function syncIdleQuality(S)
    if setfpscap then
        if S.No3DRenderCapFPS then
            if State.previousFPSCap == nil and getfpscap then
                local ok, cap = pcall(getfpscap)
                if ok and type(cap) == "number" then State.previousFPSCap = cap end
            end
            if State.previousFPSCap ~= nil then
                pcall(setfpscap, S.No3DRenderTargetFPS or 15)
            end
        elseif State.previousFPSCap ~= nil then
            if pcall(setfpscap, State.previousFPSCap) then State.previousFPSCap = nil end
        end
    end
    pcall(function()
        if S.No3DRenderReduceQuality then
            if State.previousQualityLevel == nil then State.previousQualityLevel = settings().Rendering.QualityLevel end
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        elseif State.previousQualityLevel ~= nil then
            settings().Rendering.QualityLevel = State.previousQualityLevel
            State.previousQualityLevel = nil
        end
    end)
end
Utils.syncIdleQuality = syncIdleQuality

Utils.toggleNo3DRenderCover = function(enable)
    local S = State.S
    local CoreGui = Services.CoreGui or Services.LP:WaitForChild("PlayerGui")

    if not enable then
        pcall(function() Services.RunService:Set3dRenderingEnabled(true) end)

        syncIdleQuality({})

        if State.previousGlobalShadows ~= nil then
            pcall(function() Services.Lighting.GlobalShadows = State.previousGlobalShadows end)
            State.previousGlobalShadows = nil
        end

        if State.disabledLightingFX then
            for fx, wasEnabled in pairs(State.disabledLightingFX) do
                pcall(function() if fx and fx.Parent then fx.Enabled = wasEnabled end end)
            end
            State.disabledLightingFX = nil
        end

        if State.previousTerrainWater then
            local terrain = Services.Workspace:FindFirstChildOfClass("Terrain") or Services.Workspace.Terrain
            if terrain then
                pcall(function()
                    terrain.WaterWaveSize = State.previousTerrainWater.WaveSize or 0.15
                    terrain.WaterWaveSpeed = State.previousTerrainWater.WaveSpeed or 10
                    terrain.WaterReflectance = State.previousTerrainWater.Reflectance or 1
                end)
            end
            State.previousTerrainWater = nil
        end

        if State.no3DCoverGui then
            pcall(function() State.no3DCoverGui:Destroy() end)
            State.no3DCoverGui = nil
        end
        State.no3DStatsRunning = false
        if S.GraphicsReducer and State.uiRunning then Utils.toggleGraphicsReducer(true) end
        return
    end

    pcall(function() Services.RunService:Set3dRenderingEnabled(false) end)

    syncIdleQuality(S)

    pcall(function()
        if State.previousGlobalShadows == nil then
            State.previousGlobalShadows = Services.Lighting.GlobalShadows
        end
        Services.Lighting.GlobalShadows = false

        State.disabledLightingFX = State.disabledLightingFX or {}
        for _, fx in ipairs(Services.Lighting:GetChildren()) do
            if fx:IsA("PostEffect") then
                if State.disabledLightingFX[fx] == nil then State.disabledLightingFX[fx] = fx.Enabled end
                fx.Enabled = false
            end
        end

        local terrain = Services.Workspace:FindFirstChildOfClass("Terrain") or Services.Workspace.Terrain
        if terrain and not State.previousTerrainWater then
            State.previousTerrainWater = {
                WaveSize = terrain.WaterWaveSize,
                WaveSpeed = terrain.WaterWaveSpeed,
                Reflectance = terrain.WaterReflectance
            }
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
        end
    end)

    if State.no3DCoverGui then
        pcall(function() State.no3DCoverGui:Destroy() end)
        State.no3DCoverGui = nil
    end

    if S.No3DRenderDisableCover then
        return
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "VoidNo3DCoverGui"
    gui.DisplayOrder = -100
    gui.IgnoreGuiInset = true
    gui.ResetOnSpawn = false

    local bgFrame = Instance.new("Frame")
    bgFrame.Name = "BlackBackground"
    bgFrame.Size = UDim2.new(1, 0, 1, 0)
    bgFrame.Position = UDim2.new(0, 0, 0, 0)
    bgFrame.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
    bgFrame.BackgroundTransparency = 0
    bgFrame.BorderSizePixel = 0
    bgFrame.Parent = gui

    local rawAssetId = (S.No3DRenderCustomCover and S.No3DRenderCustomCover ~= "") and S.No3DRenderCustomCover or "6723684726"
    local assetId = rawAssetId:match("%d+") or "6723684726"
    local imgLabel = Instance.new("ImageLabel")
    imgLabel.Name = "CoverImage"
    imgLabel.Size = UDim2.new(1, 0, 1, 0)
    imgLabel.Position = UDim2.new(0, 0, 0, 0)
    imgLabel.BackgroundTransparency = 1
    imgLabel.Image = "rbxassetid://" .. assetId
    imgLabel.ScaleType = Enum.ScaleType.Fit
    imgLabel.Parent = bgFrame

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusText"
    statusLabel.Size = UDim2.new(1, 0, 0, 30)
    statusLabel.Position = UDim2.new(0, 0, 1, -40)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Font = Enum.Font.GothamBold
    statusLabel.TextSize = 13
    statusLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
    statusLabel.Text = "3D Rendering Paused (No 3D Rendering)"
    statusLabel.Parent = bgFrame

    pcall(function()
        if gethui then
            gui.Parent = gethui()
        elseif syn and syn.protect_gui then
            syn.protect_gui(gui)
            gui.Parent = CoreGui
        else
            gui.Parent = CoreGui
        end
    end)

    State.no3DCoverGui = gui
    State.no3DStatsRunning = true

    task.spawn(function()
        local startTime = os.time()
        while State.no3DStatsRunning and State.no3DCoverGui == gui and S.No3DRender do
            task.wait(1)
            if State.no3DCoverGui ~= gui or not gui.Parent then break end
            pcall(function()
                if not statusLabel or not statusLabel.Parent then return end
                local elapsed = os.time() - startTime
                local mins = math.floor(elapsed / 60)
                local secs = elapsed % 60
                local mem = 0
                if Services.Stats and Services.Stats.GetTotalMemoryUsageMb then
                    mem = math.floor(Services.Stats:GetTotalMemoryUsageMb())
                end
                local cap = S.No3DRenderCapFPS and State.previousFPSCap ~= nil and tostring(S.No3DRenderTargetFPS or 15) or "Off"
                statusLabel.Text = string.format("3D paused   /   %s FPS cap   /   %d MB   /   %02d:%02d", cap, mem, mins, secs)
            end)
        end
    end)
end

VH.Utils = Utils
return Utils
