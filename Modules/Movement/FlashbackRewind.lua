local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local UserInputService = Services.UserInputService
local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addKeybindOption = UI.addKeybindOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local BIND_NAME = "NexOs_FlashbackStep"
local GUI_NAME = "NexOs_RewindGui"

-- Bounded history. Times belong to the recorded timeline, not the render FPS.
local capacity = 120 * 60 + 1
local frames = {}
local head, count, elapsed = 1, 0, 0
local function index(offset)
    return (head + offset - 1) % capacity + 1
end
local function clearHistory()
    table.clear(frames)
    head, count, elapsed = 1, 0, 0
end
local function trimHistory(seconds)
    while count > 0 and elapsed - frames[head].time > seconds do
        frames[head] = nil
        head = index(1)
        count -= 1
    end
end
local function record(frame)
    if count == capacity then
        frames[head] = nil
        head = index(1)
        count -= 1
    end
    frame.time = elapsed
    frames[index(count)] = frame
    count += 1
end
local function seekBack(seconds)
    if count == 0 then return nil end
    elapsed = math.max(frames[head].time, elapsed - seconds)
    while count > 1 and frames[index(count - 1)].time > elapsed do
        frames[index(count - 1)] = nil
        count -= 1
    end
    return frames[index(count - 1)]
end
local function duration()
    return count > 0 and math.max(0, elapsed - frames[head].time) or 0
end
local function limit()
    return math.clamp(tonumber(S.RewindLength) or 60, 10, 120)
end
local function historyLabel()
    return string.format("%.1f / %d s", duration(), limit())
end

local flashback = {rewinding = false}
local recordedRoot, progress, removeTheme
local keyConn = nil
local rewindGui = nil
local rewindBtnRef = nil
local statusRowRef = nil
local rewindStateToggle = nil

local function getHrp(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("RootPart")
        or char.PrimaryPart
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChildWhichIsA("BasePart")
end

local function getVelocity(part)
    local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
    if ok and typeof(vel) == "Vector3" then return vel end
    return part.Velocity
end

local function setVelocity(part, vel)
    local ok = pcall(function() part.AssemblyLinearVelocity = vel end)
    if not ok then part.Velocity = vel end
end

local function isToolAvailable(tool, char)
    if not tool or not tool:IsA("Tool") or not tool.Parent then return false end
    local bp = LP and LP:FindFirstChild("Backpack")
    return tool.Parent == char or (bp ~= nil and tool.Parent == bp)
end

local function advanceFrame(char, hrp, hum, dt)
    elapsed += dt
    trimHistory(limit())
    if count > 0 and elapsed - frames[index(count - 1)].time < 1/60 - 0.000001 then return end
    record({hrp.CFrame, getVelocity(hrp), hum:GetState(), char:FindFirstChildOfClass("Tool")})
end

local selectedSeconds, remaining, marker, clockLabel, intervalFill
local function selectDuration(ratio, available)
    if ratio <= 0.015 or available <= 0 then return nil end
    return math.min(available, math.max(0.1, math.round((1 - ratio) * available * 10) / 10))
end

local function revertFrame(char, hrp, hum, dt)
    local speed = math.clamp(tonumber(S.RewindSpeed) or 1, 0, 6) + 1
    local step = math.min(dt * speed, remaining or math.huge)
    if remaining then remaining = math.max(0, remaining - step) end
    local lastFrame = seekBack(step)
    if not lastFrame then return end
    hrp.CFrame = lastFrame[1]
    setVelocity(hrp, -lastFrame[2])
    pcall(function() hum:ChangeState(lastFrame[3]) end)
    -- PlatformStand is owned by the current character controller.

    local targetTool = lastFrame[4]
    local currentTool = char:FindFirstChildOfClass("Tool")
    if isToolAvailable(targetTool, char) then
        if currentTool ~= targetTool then
            pcall(function() hum:EquipTool(targetTool) end)
        end
    elseif currentTool then
        pcall(function() hum:UnequipTools() end)
    end
end

local function updateButtonVisual()
    if rewindBtnRef then
        local amount = flashback.rewinding and remaining or selectedSeconds
        local title = flashback.rewinding and "Stop" or "Rewind"
        rewindBtnRef.Text = amount and string.format("%s  %.1fs", title, math.min(amount, duration())) or title
        rewindBtnRef.BackgroundColor3 = flashback.rewinding and (State.currentThemeColor or Color3.fromRGB(130, 80, 255)) or Color3.fromRGB(28, 28, 36)
    end
    if progress then
        progress.Size = UDim2.fromScale(math.clamp(duration()/limit(), 0, 1), 1)
        local amount = remaining or selectedSeconds
        clockLabel.Text = historyLabel()
        intervalFill.Visible = amount ~= nil
        if amount then
            local width = math.min(amount, duration()) / limit()
            intervalFill.Size = UDim2.fromScale(width, 1)
            intervalFill.Position = UDim2.fromScale(math.max(0, duration() - amount) / limit(), 0)
        end
        marker.Visible = amount ~= nil
        if amount then marker.Position = UDim2.fromScale(math.max(0, duration()-amount)/limit(), 0.5) end
    end
    if statusRowRef then
        statusRowRef:SetValue(historyLabel())
    end
end

local function setRewinding(on)
    flashback.rewinding = on == true and S.RewindActive and count > 1
    remaining = flashback.rewinding and selectedSeconds or nil
    if rewindStateToggle then rewindStateToggle.Set(flashback.rewinding) end
    updateButtonVisual()
end

State.triggerRewindHold = function(on)
    if not S.RewindActive and on then
        local mod = UI.moduleButtons and UI.moduleButtons["Rewind (Flashback)"]
        if mod and mod.SetActive then mod.SetActive(true) end
    end
    if S.RewindActive then setRewinding(on == true) end
end

State.triggerRewindReset = function()
    selectedSeconds, remaining = nil, nil
    clearHistory()
    setRewinding(false)
end

local function destroyFloatingGui()
    if removeTheme then removeTheme(); removeTheme = nil end
    progress, marker, clockLabel, intervalFill = nil, nil, nil, nil
    selectedSeconds = nil
    if rewindGui and rewindGui.Parent then
        pcall(function() rewindGui:Destroy() end)
    end
    rewindGui = nil
    rewindBtnRef = nil
end

local function ensureFloatingGui()
    destroyFloatingGui()
    if not S.RewindActive or S.RewindShowButtons == false then return end

    local parentGui = nil
    pcall(function()
        parentGui = (gethui and gethui()) or (get_hidden_gui and get_hidden_gui()) or Services.CoreGui
    end)
    if not parentGui and LP then
        parentGui = LP:FindFirstChild("PlayerGui")
    end
    if not parentGui then return end

    local old = parentGui:FindFirstChild(GUI_NAME)
    if old then pcall(function() old:Destroy() end) end

    local gui = Instance.new("ScreenGui")
    gui.Name = GUI_NAME
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 500
    gui.Parent = parentGui

    local isGlass = (S.UITransparencyMode == "See-Through")
    local bar = Instance.new("Frame")
    local touch = UserInputService.TouchEnabled
    bar.Size = UDim2.new(0, 214, 0, touch and 80 or 70)
    bar.AnchorPoint = Vector2.new(0.5, 1)
    bar.Position = UDim2.new(0.5, 0, 0.94, 0)
    bar.BackgroundColor3 = Color3.fromRGB(11, 12, 18)
    bar.BackgroundTransparency = isGlass and 0.28 or 0.04
    bar.BorderSizePixel = 0
    bar.ClipsDescendants = true
    bar.ZIndex = 2
    bar.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = bar

    if UI._attachCarbonBg then
        UI._attachCarbonBg(bar, 2, 0.14, 0.34, 0)
    end

    local stroke = Instance.new("UIStroke")
    stroke.Color = UI.PALETTE.Border
    stroke.Thickness = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = bar

    local rewindBtn = Instance.new("TextButton")
    rewindBtn.Size = UDim2.new(0, 118, 0, 26)
    rewindBtn.Position = UDim2.new(0, 6, 0, 6)
    rewindBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
    rewindBtn.BorderSizePixel = 0
    rewindBtn.Font = Enum.Font.GothamBold
    rewindBtn.TextSize = 11
    rewindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    rewindBtn.Text = flashback.rewinding and "Stop Rewind" or "Rewind"
    rewindBtn.ZIndex = 4
    rewindBtn.Parent = bar

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 3)
    rc.Parent = rewindBtn

    local resetBtn = Instance.new("TextButton")
    resetBtn.Size = UDim2.new(0, 78, 0, 26)
    resetBtn.Position = UDim2.new(1, -84, 0, 6)
    resetBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
    resetBtn.BorderSizePixel = 0
    resetBtn.Font = Enum.Font.GothamBold
    resetBtn.TextSize = 11
    resetBtn.TextColor3 = Color3.fromRGB(235, 235, 240)
    resetBtn.Text = "Reset"
    resetBtn.ZIndex = 4
    resetBtn.Parent = bar

    for _, btn in ipairs({rewindBtn, resetBtn}) do
        if touch then btn.Size = UDim2.fromOffset(btn.Size.X.Offset, 36) end
    end
    clockLabel = Instance.new("TextLabel")
    clockLabel.Position = UDim2.new(0, 6, 1, -33)
    clockLabel.Size = UDim2.new(1, -12, 0, 14)
    clockLabel.BackgroundTransparency = 1
    clockLabel.TextColor3 = UI.PALETTE.TextMuted
    clockLabel.TextSize = 10
    clockLabel.Font = Enum.Font.Code
    clockLabel.ZIndex = 5
    clockLabel.Parent = bar
    local track = Instance.new("Frame")
    track.Position = UDim2.new(0, 6, 1, -14)
    track.Size = UDim2.new(1, -12, 0, 2)
    track.BackgroundColor3 = UI.PALETTE.Border
    track.BorderSizePixel = 0
    track.ZIndex = 5
    track.Parent = bar
    progress = Instance.new("Frame")
    progress.BorderSizePixel = 0
    progress.ZIndex = 6
    progress.Parent = track
    intervalFill = Instance.new("Frame")
    intervalFill.BorderSizePixel = 0
    intervalFill.BackgroundColor3 = UI.PALETTE.TextPrimary
    intervalFill.BackgroundTransparency = 0.22
    intervalFill.ZIndex = 7
    intervalFill.Parent = track
    marker = Instance.new("Frame")
    marker.BackgroundColor3 = UI.PALETTE.TextPrimary
    marker.AnchorPoint = Vector2.new(0.5, 0.5)
    marker.Size = UDim2.fromOffset(3, 10)
    marker.BorderSizePixel = 0
    marker.ZIndex = 7
    marker.Parent = track
    local scrub = Instance.new("TextButton")
    scrub.BackgroundTransparency = 1
    scrub.Text = ""
    scrub.Size = UDim2.new(1, -12, 0, 24)
    scrub.Position = UDim2.new(0, 6, 1, -25)
    scrub.ZIndex = 8
    scrub.Parent = bar
    local function choose(input)
        if flashback.rewinding or count < 2 or not progress then return end
        local ratio = (input.Position.X - track.AbsolutePosition.X) / math.max(1, progress.AbsoluteSize.X)
        if ratio >= 1 then selectedSeconds = nil else selectedSeconds = selectDuration(ratio, duration()) end
        updateButtonVisual()
    end
    UI.bindPointer(scrub, UserInputService, choose, choose)
    local function syncRewindTheme()
        if not gui or not gui.Parent then return end
        local col = (State and State.currentThemeColor) or Color3.fromRGB(130, 80, 255)
        progress.BackgroundColor3 = col
        bar.BackgroundTransparency = (S.UITransparencyMode == "See-Through") and 0.28 or 0.04
        if flashback.rewinding then
            rewindBtn.BackgroundColor3 = col
        end
    end
    if type(UI.themeToggles) == "table" then
        table.insert(UI.themeToggles, syncRewindTheme)
        removeTheme = function()
            local i = table.find(UI.themeToggles, syncRewindTheme)
            if i then table.remove(UI.themeToggles, i) end
        end
    end
    syncRewindTheme()

    local rsc = Instance.new("UICorner")
    rsc.CornerRadius = UDim.new(0, 3)
    rsc.Parent = resetBtn

    rewindBtn.Activated:Connect(function()
        if UI.playSound then UI.playSound("click") end
        setRewinding(not flashback.rewinding)
    end)

    resetBtn.Activated:Connect(function()
        if UI.playSound then UI.playSound("click") end
        State.triggerRewindReset()
    end)

    rewindGui = gui
    rewindBtnRef = rewindBtn
    updateButtonVisual()
end

local lastStatusUpdate = 0
local function stepRewind(dt)
    if not S.RewindActive or not State.uiRunning then return end
    local char = LP and LP.Character
    local hrp = char and char.Parent and getHrp(char)
    local hum = hrp and char:FindFirstChildWhichIsA("Humanoid")
    if not hum or hum.Health <= 0 then hrp = nil end
    if recordedRoot ~= hrp then
        recordedRoot = hrp
        State.triggerRewindReset()
    end
    if not hrp then return end
    if flashback.rewinding then
        revertFrame(char, hrp, hum, dt)
        if count <= 1 or remaining == 0 then setRewinding(false) end
    else
        advanceFrame(char, hrp, hum, dt)
    end

    local now = tick()
    if now - lastStatusUpdate >= (flashback.rewinding and 0.05 or 0.1) then
        lastStatusUpdate = now
        updateButtonVisual()
    end
end

local function stopRewind()
    recordedRoot = nil
    State.triggerRewindReset()
    lastStatusUpdate = 0
    pcall(function() RunService:UnbindFromRenderStep(BIND_NAME) end)
    if keyConn then
        pcall(function() keyConn:Disconnect() end)
        keyConn = nil
    end
    destroyFloatingGui()
    if rewindStateToggle then rewindStateToggle.Set(false) end
end

local function startRewind()
    stopRewind()
    RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Character.Value + 1, stepRewind)
    ensureFloatingGui()
    keyConn = UserInputService.InputBegan:Connect(function(inp, gpe)
        if State.isBindingKey or gpe or not S.RewindActive or not State.uiRunning then return end
        if UserInputService:GetFocusedTextBox() then return end
        if S.RewindKey and S.RewindKey ~= Enum.KeyCode.Unknown and inp.KeyCode == S.RewindKey then
            setRewinding(not flashback.rewinding)
        end
    end)
end

Utils.registerCleanup("FlashbackRewind", stopRewind)

registerModule("Movement", "Rewind (Flashback)", 300, 50, true, S.RewindActive, function(v)
    S.RewindActive = v
    if v then
        startRewind()
        notify("Rewind (Flashback) recording started!", Color3.fromRGB(50, 195, 75))
    else
        stopRewind()
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Timeline")
    statusRowRef = UI.addInfoRowOption(drawer, "Buffered History", historyLabel())
    rewindStateToggle = addToggleOption(drawer, "Rewinding", flashback.rewinding, function(v)
        if not S.RewindActive and v then
            local mod = UI.moduleButtons["Rewind (Flashback)"]
            if mod then mod.SetActive(true) end
        end
        setRewinding(v)
    end)
    addKeybindOption(drawer, "Rewind Toggle Key", S.RewindKey or Enum.KeyCode.Unknown, function(k)
        S.RewindKey = k
        saveConfig()
    end)
    addSliderOption(drawer, "Playback speed (x)", 1, 7, (S.RewindSpeed or 1) + 1, function(v)
        S.RewindSpeed = v - 1
        saveConfig()
    end)
    addSliderOption(drawer, "Buffer Length (sec)", 10, 120, S.RewindLength or 60, function(v)
        S.RewindLength = v
        trimHistory(limit())
        updateButtonVisual()
        saveConfig()
    end)
    addToggleOption(drawer, "Show Floating Controls", S.RewindShowButtons ~= false, function(v)
        S.RewindShowButtons = v
        if S.RewindActive then ensureFloatingGui() end
        saveConfig()
    end)
    addButtonOption(drawer, "Use full history", function()
        selectedSeconds, remaining = nil, nil
        updateButtonVisual()
    end)
    addButtonOption(drawer, "Clear History Buffer", function()
        State.triggerRewindReset()
        notify("Flashback buffer cleared!", Color3.fromRGB(241, 196, 15))
    end)
end, false)
