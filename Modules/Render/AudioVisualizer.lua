local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local SoundService = Services.SoundService
local UserInputService = Services.UserInputService
local Workspace = Services.Workspace

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig

local localPlayer = Services.LP or Players.LocalPlayer or Players.PlayerAdded:Wait()

local MODE = S.AudioVisualizerMode or 1
local MAX_MODES = 3
local COLOR_THEME = S.AudioVisualizerThemeIdx or 1
local SENSITIVITY = S.AudioVisualizerSensitivity or 1.0

local GAME_BAR_COUNT = 48
local VOICE_BAR_COUNT = 24

local GAME_RADIUS = 100
local VOICE_RADIUS = 46
local GAME_BAR_WIDTH = 3
local VOICE_BAR_WIDTH = 3
local GAME_BASE_LEN = 6
local VOICE_BASE_LEN = 5
local GAME_MAX_ADD_LEN = 85
local VOICE_MAX_ADD_LEN = 45

local THEMES = {
    {
        Name = "Cyber Neon",
        Low = Color3.fromRGB(0, 240, 255),
        Mid = Color3.fromRGB(180, 50, 255),
        High = Color3.fromRGB(255, 60, 170),
        Peak = Color3.fromRGB(255, 255, 255),
        Voice = Color3.fromRGB(0, 255, 180),
        Core = Color3.fromRGB(120, 150, 255),
        DockBg = Color3.fromRGB(10, 12, 22)
    },
    {
        Name = "Solar Amber",
        Low = Color3.fromRGB(255, 80, 20),
        Mid = Color3.fromRGB(255, 160, 0),
        High = Color3.fromRGB(255, 230, 40),
        Peak = Color3.fromRGB(255, 255, 200),
        Voice = Color3.fromRGB(255, 45, 90),
        Core = Color3.fromRGB(255, 120, 30),
        DockBg = Color3.fromRGB(22, 12, 8)
    },
    {
        Name = "Synthwave Sunset",
        Low = Color3.fromRGB(130, 40, 240),
        Mid = Color3.fromRGB(245, 40, 145),
        High = Color3.fromRGB(255, 170, 85),
        Peak = Color3.fromRGB(255, 255, 255),
        Voice = Color3.fromRGB(255, 90, 180),
        Core = Color3.fromRGB(210, 60, 255),
        DockBg = Color3.fromRGB(16, 8, 24)
    },
    {
        Name = "Emerald Aurora",
        Low = Color3.fromRGB(0, 255, 170),
        Mid = Color3.fromRGB(25, 220, 100),
        High = Color3.fromRGB(180, 255, 20),
        Peak = Color3.fromRGB(230, 255, 230),
        Voice = Color3.fromRGB(0, 230, 255),
        Core = Color3.fromRGB(40, 255, 160),
        DockBg = Color3.fromRGB(8, 20, 14)
    },
    {
        Name = "Monochrome Platinum",
        Low = Color3.fromRGB(110, 120, 135),
        Mid = Color3.fromRGB(190, 200, 215),
        High = Color3.fromRGB(250, 252, 255),
        Peak = Color3.fromRGB(255, 255, 255),
        Voice = Color3.fromRGB(160, 170, 185),
        Core = Color3.fromRGB(220, 225, 235),
        DockBg = Color3.fromRGB(14, 15, 18)
    },
    {
        Name = "NexOs Carbon",
        Low = Color3.fromRGB(84, 94, 119), Mid = Color3.fromRGB(165, 175, 201),
        High = Color3.fromRGB(236, 240, 252), Peak = Color3.fromRGB(165, 136, 255),
        Voice = Color3.fromRGB(98, 228, 159), Core = Color3.fromRGB(225, 226, 240),
        DockBg = Color3.fromRGB(10, 11, 16)
    },
    {
        Name = "Coastline",
        Low = Color3.fromRGB(43, 115, 163), Mid = Color3.fromRGB(75, 204, 183),
        High = Color3.fromRGB(255, 210, 147), Peak = Color3.fromRGB(253, 240, 210),
        Voice = Color3.fromRGB(163, 231, 215), Core = Color3.fromRGB(196, 238, 236),
        DockBg = Color3.fromRGB(9, 17, 23)
    }
}

local screenGui = nil
local rootFrame = nil
local dockBackground = nil
local gameContainer = nil
local voiceContainer = nil
local coreDot = nil
local coreGlow = nil
local dragHandle = nil

local gameBars = {}
local gamePeaks = {}
local gameStates = {}
local gamePeakVals = {}
local gamePeakVels = {}

local voiceBars = {}
local voicePeaks = {}
local voiceStates = {}
local voicePeakVals = {}
local voicePeakVels = {}

local trackedGameSounds = {}
local trackedVoiceSounds = {}

local renderConn = nil
local descendantConns = {}
local inputConns = {}
local isDragging = false
local dragStartMouse = Vector2.zero
local dragStartPos = UDim2.new()

local function getSafeContainer()
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if get_hidden_gui then
        local ok, hg = pcall(get_hidden_gui)
        if ok and hg then return hg end
    end
    local ok, coreGui = pcall(function() return Services.CoreGui end)
    if ok and coreGui then return coreGui end
    return localPlayer:WaitForChild("PlayerGui")
end

local function isVoiceSound(sound)
    local nameLower = string.lower(sound.Name)
    if string.find(nameLower, "voice", 1, true) or string.find(nameLower, "audioemitter", 1, true) or string.find(nameLower, "speech", 1, true) then
        return true
    end
    if sound:GetAttribute("Voice") == true or sound:GetAttribute("IsVoice") == true then
        return true
    end
    local parent = sound.Parent
    if parent and (parent.Name == "Head" or parent:FindFirstChildOfClass("Humanoid")) then
        return true
    end
    return false
end

local FOOTSTEP_KEYWORDS = {
    "footstep", "step", "walk", "running", "jump", "land", "splash",
    "climb", "swim", "freefall", "died", "gettingup", "fall", "whoosh",
    "swing", "slash", "punch", "hit", "hover", "click", "ui_", "button"
}
local MUSIC_KEYWORDS = {
    "music", "bgm", "song", "track", "soundtrack", "theme", "radio",
    "beat", "melody", "ost", "club", "dj", "stereo", "boombox", "ambient"
}

local function isInAnyPlayerCharacter(inst)
    local cur = inst
    while cur and cur ~= Workspace do
        if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then
            return true
        end
        cur = cur.Parent
    end
    return false
end

local function isFootstepOrCharSound(sound)
    local cur = sound
    while cur do
        local n = string.lower(cur.Name)
        if n == "rbxcharactersounds" or n == "nexos" then return true end
        cur = cur.Parent
    end
    if isInAnyPlayerCharacter(sound) and not isVoiceSound(sound) then
        return true
    end
    local nameLower = string.lower(sound.Name)
    for _, kw in ipairs(FOOTSTEP_KEYWORDS) do
        if string.find(nameLower, kw, 1, true) then
            return true
        end
    end
    return false
end

local function isMusicTrack(sound)
    if isVoiceSound(sound) or isFootstepOrCharSound(sound) then
        return false
    end
    if sound.Looped == true then return true end
    local okLen, len = pcall(function() return sound.TimeLength end)
    if okLen and type(len) == "number" and len >= 10 then
        return true
    end
    local cur = sound
    while cur do
        local n = string.lower(cur.Name)
        for _, kw in ipairs(MUSIC_KEYWORDS) do
            if string.find(n, kw, 1, true) then
                return true
            end
        end
        if cur == SoundService then return true end
        cur = cur.Parent
    end
    return false
end

local function shouldSampleGameSound(sound)
    if isFootstepOrCharSound(sound) then
        return (S.AudioVisIncludeFootsteps == true)
    end
    if S.AudioVisMusicOnly == false then
        return true
    end
    if isMusicTrack(sound) then
        return true
    end
    return (S.AudioVisIncludeSFX == true)
end

local function isSoundAudibleNow(snd)
    if not snd.Parent or not snd.IsPlaying or snd.Volume <= 0.01 then
        return false
    end
    local p = snd.Parent
    if p and (p:IsA("BasePart") or p:IsA("Attachment")) then
        local srcPos = p:IsA("Attachment") and p.WorldPosition or p.Position
        local cam = Workspace.CurrentCamera
        local head = localPlayer and localPlayer.Character and localPlayer.Character:FindFirstChild("Head")
        local refPos = (head and head.Position) or (cam and cam.CFrame.Position)
        if refPos then
            local maxRoll = math.max(snd.RollOffMaxDistance or 10000, 60)
            if (srcPos - refPos).Magnitude > maxRoll then
                return false
            end
        end
    end
    return true
end

local function registerSound(sound)
    if not sound:IsA("Sound") then return end
    local targetTable = isVoiceSound(sound) and trackedVoiceSounds or trackedGameSounds
    if not table.find(targetTable, sound) then
        table.insert(targetTable, sound)
        local ancConn
        ancConn = sound.AncestryChanged:Connect(function(_, parent)
            if not parent then
                local idx = table.find(targetTable, sound)
                if idx then table.remove(targetTable, idx) end
                ancConn:Disconnect()
            end
        end)
        table.insert(descendantConns, ancConn)
    end
end

local function getHighestLoudness(soundList, isVoice)
    if isVoice and not (S.AudioVisIncludeVoices == true) then
        return 0
    end
    local maxLoudness = 0
    for i = #soundList, 1, -1 do
        local snd = soundList[i]
        if isSoundAudibleNow(snd) and (isVoice or shouldSampleGameSound(snd)) then
            local loud = snd.PlaybackLoudness
            if loud > maxLoudness then maxLoudness = loud end
        end
    end
    return maxLoudness
end

local function getThemeColor(theme, progress)
    progress = math.clamp(progress, 0, 1)
    if progress < 0.5 then
        return theme.Low:Lerp(theme.Mid, progress * 2)
    else
        return theme.Mid:Lerp(theme.High, (progress - 0.5) * 2)
    end
end

local function buildBars(parent, count, width, baseLen)
    local bars = table.create(count)
    local peaks = table.create(count)
    local states = table.create(count, baseLen)
    local peakVals = table.create(count, baseLen)
    local peakVels = table.create(count, 0)

    for i = 1, count do
        local bar = Instance.new("Frame")
        bar.Name = string.format("Bar_%02d", i)
        bar.BorderSizePixel = 0
        bar.BackgroundColor3 = Color3.new(1, 1, 1)
        bar.BackgroundTransparency = 0.12
        bar.Size = UDim2.fromOffset(width, baseLen)
        bar.ZIndex = 12

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = bar

        local peak = Instance.new("Frame")
        peak.Name = string.format("Peak_%02d", i)
        peak.BorderSizePixel = 0
        peak.BackgroundColor3 = Color3.new(1, 1, 1)
        peak.BackgroundTransparency = 0.05
        peak.Size = UDim2.fromOffset(width + 1, width + 1)
        peak.ZIndex = 14

        local peakCorner = Instance.new("UICorner")
        peakCorner.CornerRadius = UDim.new(1, 0)
        peakCorner.Parent = peak

        bar.Parent = parent
        peak.Parent = parent
        bars[i] = bar
        peaks[i] = peak
    end

    return bars, peaks, states, peakVals, peakVels
end

local function applyLayout()
    if not gameBars or #gameBars == 0 then return end
    local theme = THEMES[COLOR_THEME] or THEMES[1]

    if dockBackground then
        dockBackground.Visible = (MODE == 2)
        dockBackground.BackgroundColor3 = theme.DockBg
    end

    if coreDot then
        coreDot.Visible = MODE == 1 and S.VisualizerCenterPulse == true
    end
    if coreGlow then
        coreGlow.Visible = MODE == 1 and S.VisualizerCenterPulse == true
    end
    if voiceContainer then
        voiceContainer.Visible = (MODE == 1)
    end

    local linearWidth = 380
    local stepLinear = linearWidth / GAME_BAR_COUNT

    for i = 1, GAME_BAR_COUNT do
        local bar = gameBars[i]
        local peak = gamePeaks[i]
        if bar and peak then
            if MODE == 1 then
                local deg = (360 / GAME_BAR_COUNT) * (i - 1)
                local rad = math.rad(deg)
                bar.AnchorPoint = Vector2.new(0.5, 1)
                bar.Position = UDim2.fromOffset(math.sin(rad) * GAME_RADIUS, -math.cos(rad) * GAME_RADIUS)
                bar.Rotation = deg
                peak.AnchorPoint = Vector2.new(0.5, 0.5)
                peak.Position = UDim2.fromOffset(math.sin(rad) * (GAME_RADIUS + gamePeakVals[i] + 4), -math.cos(rad) * (GAME_RADIUS + gamePeakVals[i] + 4))
                peak.Rotation = 0
                peak.Visible = true
            elseif MODE == 2 then
                local x = -linearWidth / 2 + (i - 0.5) * stepLinear
                bar.AnchorPoint = Vector2.new(0.5, 1)
                bar.Position = UDim2.fromOffset(x, 18)
                bar.Rotation = 0
                peak.AnchorPoint = Vector2.new(0.5, 1)
                peak.Position = UDim2.fromOffset(x, 18 - gamePeakVals[i] - 3)
                peak.Rotation = 0
                peak.Visible = true
            elseif MODE == 3 then
                local x = -linearWidth / 2 + (i - 0.5) * stepLinear
                bar.AnchorPoint = Vector2.new(0.5, 0.5)
                bar.Position = UDim2.fromOffset(x, 0)
                bar.Rotation = 0
                peak.AnchorPoint = Vector2.new(0.5, 0.5)
                peak.Position = UDim2.fromOffset(x, -(gamePeakVals[i] / 2) - 4)
                peak.Rotation = 0
                peak.Visible = true
            end
        end
    end

    if voiceBars and #voiceBars > 0 then
        for i = 1, VOICE_BAR_COUNT do
            local bar = voiceBars[i]
            local peak = voicePeaks[i]
            if bar and peak then
                if MODE == 1 then
                    local deg = (360 / VOICE_BAR_COUNT) * (i - 1)
                    local rad = math.rad(deg)
                    bar.AnchorPoint = Vector2.new(0.5, 1)
                    bar.Position = UDim2.fromOffset(math.sin(rad) * VOICE_RADIUS, -math.cos(rad) * VOICE_RADIUS)
                    bar.Rotation = deg
                    peak.AnchorPoint = Vector2.new(0.5, 0.5)
                    peak.Position = UDim2.fromOffset(math.sin(rad) * (VOICE_RADIUS + voicePeakVals[i] + 3), -math.cos(rad) * (VOICE_RADIUS + voicePeakVals[i] + 3))
                    peak.Rotation = 0
                    peak.Visible = true
                else
                    bar.Visible = false
                    peak.Visible = false
                end
            end
        end
    end
end

local visualGeneration = 0
local function stopVisualizer()
    visualGeneration = visualGeneration + 1
    if renderConn then
        renderConn:Disconnect()
        renderConn = nil
    end

    for _, c in ipairs(descendantConns) do
        pcall(function() c:Disconnect() end)
    end
    descendantConns = {}

    for _, c in ipairs(inputConns) do
        pcall(function() c:Disconnect() end)
    end
    inputConns = {}

    trackedGameSounds = {}
    trackedVoiceSounds = {}
    gameBars = {}
    gamePeaks = {}
    gameStates = {}
    gamePeakVals = {}
    gamePeakVels = {}
    voiceBars = {}
    voicePeaks = {}
    voiceStates = {}
    voicePeakVals = {}
    voicePeakVels = {}

    if rootFrame and rootFrame.Parent then
        pcall(function() rootFrame:Destroy() end)
    end
    rootFrame = nil

    if screenGui and screenGui.Parent then
        pcall(function() screenGui:Destroy() end)
    end
    screenGui = nil
end

local function startVisualizer()
    stopVisualizer()

    local safeContainer = getSafeContainer()

    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MinimalVisualizerGui"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.DisplayOrder = 10
    screenGui.Parent = safeContainer

    local theme = THEMES[COLOR_THEME] or THEMES[1]

    rootFrame = Instance.new("Frame")
    rootFrame.Name = "VisualizerRoot"
    rootFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    rootFrame.Position = (MODE == 2) and UDim2.new(0.5, 0, 1, -95) or UDim2.fromScale(0.5, 0.5)
    rootFrame.Size = UDim2.fromOffset(410, 80)
    rootFrame.BackgroundTransparency = 1
    rootFrame.BorderSizePixel = 0
    rootFrame.Parent = screenGui

    dockBackground = Instance.new("Frame")
    dockBackground.Name = "DockBackground"
    dockBackground.AnchorPoint = Vector2.new(0.5, 0.5)
    dockBackground.Position = UDim2.fromScale(0.5, 0.5)
    dockBackground.Size = UDim2.new(1, 0, 1, 0)
    dockBackground.BackgroundColor3 = theme.DockBg
    dockBackground.BackgroundTransparency = 0.35
    dockBackground.BorderSizePixel = 0
    dockBackground.ZIndex = 8
    dockBackground.Visible = (MODE == 2)
    dockBackground.Parent = rootFrame

    local dockCorner = Instance.new("UICorner")
    dockCorner.CornerRadius = UDim.new(0, 16)
    dockCorner.Parent = dockBackground

    local dockStroke = Instance.new("UIStroke")
    dockStroke.Thickness = 1.2
    dockStroke.Color = Color3.fromRGB(255, 255, 255)
    dockStroke.Transparency = 0.85
    dockStroke.Parent = dockBackground

    gameContainer = Instance.new("Frame")
    gameContainer.Name = "GameVisualizerCenter"
    gameContainer.AnchorPoint = Vector2.new(0.5, 0.5)
    gameContainer.Position = UDim2.fromScale(0.5, 0.5)
    gameContainer.Size = UDim2.fromOffset(0, 0)
    gameContainer.BackgroundTransparency = 1
    gameContainer.BorderSizePixel = 0
    gameContainer.Parent = rootFrame

    voiceContainer = Instance.new("Frame")
    voiceContainer.Name = "VoiceVisualizerCenter"
    voiceContainer.AnchorPoint = Vector2.new(0.5, 0.5)
    voiceContainer.Position = UDim2.fromScale(0.5, 0.5)
    voiceContainer.Size = UDim2.fromOffset(0, 0)
    voiceContainer.BackgroundTransparency = 1
    voiceContainer.BorderSizePixel = 0
    voiceContainer.Parent = rootFrame

    coreGlow = Instance.new("Frame")
    coreGlow.Name = "CoreGlow"
    coreGlow.AnchorPoint = Vector2.new(0.5, 0.5)
    coreGlow.Position = UDim2.fromScale(0.5, 0.5)
    coreGlow.Size = UDim2.fromOffset(36, 36)
    coreGlow.BackgroundColor3 = theme.Core
    coreGlow.BackgroundTransparency = 1
    coreGlow.BorderSizePixel = 0
    coreGlow.ZIndex = 4
    coreGlow.Parent = rootFrame

    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(1, 0)
    glowCorner.Parent = coreGlow

    coreDot = Instance.new("Frame")
    coreDot.Name = "CoreDot"
    coreDot.AnchorPoint = Vector2.new(0.5, 0.5)
    coreDot.Position = UDim2.fromScale(0.5, 0.5)
    coreDot.Size = UDim2.fromOffset(14, 14)
    coreDot.BackgroundColor3 = theme.Core
    coreDot.BackgroundTransparency = 1
    coreDot.BorderSizePixel = 0
    coreDot.ZIndex = 6
    coreDot.Parent = rootFrame

    local coreCorner = Instance.new("UICorner")
    coreCorner.CornerRadius = UDim.new(1, 0)
    coreCorner.Parent = coreDot
    local inner, outer = Instance.new("UIStroke"), Instance.new("UIStroke")
    inner.Thickness, outer.Thickness = 1.5, 1
    inner.Color, outer.Color = theme.Core, theme.Core
    inner.Parent, outer.Parent = coreDot, coreGlow

    dragHandle = Instance.new("TextButton")
    dragHandle.Name = "DragHandle"
    dragHandle.AnchorPoint = Vector2.new(0.5, 0.5)
    dragHandle.Position = UDim2.fromScale(0.5, 0.5)
    dragHandle.Size = UDim2.new(1, 0, 1, 0)
    dragHandle.BackgroundTransparency = 1
    dragHandle.BorderSizePixel = 0
    dragHandle.Text = ""
    dragHandle.AutoButtonColor = false
    dragHandle.ZIndex = 25
    dragHandle.Parent = rootFrame

    if UI and UI.registerClampTarget then UI.registerClampTarget(rootFrame) end
    if UI and UI.clampFrameToViewport then UI.clampFrameToViewport(rootFrame, false, 1, 0) end

    local frame = rootFrame
    UI.bindPointer(dragHandle, UserInputService, function()
        dragStartPos = frame.Position
    end, function(_, delta)
        frame.Position = dragStartPos + UDim2.fromOffset(delta.X, delta.Y)
        if UI.clampFrameToViewport then UI.clampFrameToViewport(frame, false, 1, 12) end
    end, function(cancelled)
        if not cancelled and frame.Parent and UI.clampFrameToViewport then UI.clampFrameToViewport(frame, true, 1, 0) end
    end)

    gameBars, gamePeaks, gameStates, gamePeakVals, gamePeakVels = buildBars(gameContainer, GAME_BAR_COUNT, GAME_BAR_WIDTH, GAME_BASE_LEN)
    voiceBars, voicePeaks, voiceStates, voicePeakVals, voicePeakVels = buildBars(voiceContainer, VOICE_BAR_COUNT, VOICE_BAR_WIDTH, VOICE_BASE_LEN)

    applyLayout()

    local version = visualGeneration
    for _, root in ipairs({Workspace, SoundService, localPlayer:FindFirstChild("PlayerGui") or localPlayer}) do
        table.insert(descendantConns, root.DescendantAdded:Connect(function(obj)
            if version == visualGeneration then registerSound(obj) end
        end))
        task.defer(function()
            if version ~= visualGeneration then return end
            for i, obj in ipairs(root:GetDescendants()) do
                if version ~= visualGeneration then return end
                if obj.Parent and obj:IsA("Sound") then registerSound(obj) end
                if i % 700 == 0 then task.wait() end
            end
        end)
    end

    local currentRotGame = 0
    local currentRotVoice = 0

    local elapsed, envelopeGame, envelopeVoice = 0, 0, 0
    local function envelope(value, target, dt)
        local rate = (target > value and 28 or 7) * (1.6 - (S.VisualSmooth or 60)/100)
        return value + (target - value) * (1 - math.exp(-rate * dt))
    end
    renderConn = RunService.RenderStepped:Connect(function(dt)
        elapsed = elapsed + dt
        if elapsed < 1 / 60 - 0.0001 then return end
        dt, elapsed = math.min(elapsed, 0.1), 0
        if not S.AudioVisualizer or not State.uiRunning then
            stopVisualizer()
            return
        end

        dt = math.clamp(dt, 0.001, 0.05)

        local rawGame = getHighestLoudness(trackedGameSounds, false)
        local rawVoice = getHighestLoudness(trackedVoiceSounds, true)

        local normGame = math.clamp((rawGame / 650) * SENSITIVITY, 0, 1.4)
        local normVoice = math.clamp((rawVoice / 500) * SENSITIVITY, 0, 1.4)

        envelopeGame = envelope(envelopeGame, normGame, dt)
        envelopeVoice = envelope(envelopeVoice, normVoice, dt)
        normGame, normVoice = envelopeGame, envelopeVoice
        local curTheme = THEMES[COLOR_THEME] or THEMES[1]

        if MODE == 1 and S.UIAnimations ~= false then
            currentRotGame = (currentRotGame + 16 * dt) % 360
            currentRotVoice = (currentRotVoice - 24 * dt) % 360
            gameContainer.Rotation = currentRotGame
            voiceContainer.Rotation = currentRotVoice
        else
            gameContainer.Rotation = 0
            voiceContainer.Rotation = 0
        end

        local combinedEnergy = math.clamp((normGame * 0.7) + (normVoice * 0.7), 0, 1.5)

        if coreDot and coreDot.Visible then
            local energy = S.UIAnimations == false and 0 or math.min(combinedEnergy, 1)
            local diameter = 15 + energy * 7
            local echo = diameter + 6 + energy * 10
            coreDot.Size = UDim2.fromOffset(diameter, diameter)
            coreGlow.Size = UDim2.fromOffset(echo, echo)
            inner.Color, outer.Color = curTheme.Core, curTheme.Core
            inner.Transparency = 0.52 - 0.32 * energy
            outer.Transparency = 0.90 - 0.23 * energy
        end

        local clock = os.clock() * 6.0
        local hasGameSound = rawGame > 4

        for i = 1, GAME_BAR_COUNT do
            local prog = (i - 1) / (GAME_BAR_COUNT - 1)
            local bassCurve = math.exp(-prog * 2.4)
            local midCurve = math.sin(prog * math.pi) * 0.75
            local trebleCurve = prog * 0.45

            local freqWeight = (bassCurve * 1.1) + (midCurve * 0.8) + (trebleCurve * 0.6)
            local waveA = math.sin(prog * math.pi * 3.5 + clock) * 0.12
            local waveB = math.cos(prog * math.pi * 5.0 - clock * 1.3) * 0.08
            local dynamicWobble = hasGameSound and (waveA + waveB) or 0

            local mult = math.clamp((normGame * freqWeight) + dynamicWobble, 0, 1.5)
            if S.VisualShape == "Pulse" then mult = math.sqrt(mult) * (0.65 + 0.35 * math.abs(math.sin(prog * math.pi * 4)))
            elseif S.VisualShape == "Steps" then mult = math.floor(mult * 9 + 0.5) / 9 end
            local targetLen = GAME_BASE_LEN + (mult * GAME_MAX_ADD_LEN)

            local currentLen = gameStates[i]
            local lerpAlpha = 1 - math.exp(-(targetLen > currentLen and 34 or 12) * dt)
            currentLen = currentLen + (targetLen - currentLen) * lerpAlpha
            gameStates[i] = currentLen

            if currentLen >= gamePeakVals[i] then
                gamePeakVals[i] = currentLen
                gamePeakVels[i] = 0
            else
                gamePeakVels[i] = gamePeakVels[i] + 360 * dt
                gamePeakVals[i] = math.max(currentLen, gamePeakVals[i] - gamePeakVels[i] * dt)
            end

            local barColor = getThemeColor(curTheme, prog)
            local bar = gameBars[i]
            local peak = gamePeaks[i]

            if bar then
                bar.BackgroundColor3 = barColor
                if MODE == 1 then
                    bar.Size = UDim2.fromOffset(GAME_BAR_WIDTH, currentLen)
                    if peak then
                        local deg = (360 / GAME_BAR_COUNT) * (i - 1)
                        local rad = math.rad(deg)
                        local peakDist = GAME_RADIUS + gamePeakVals[i] + 4
                        peak.Position = UDim2.fromOffset(math.sin(rad) * peakDist, -math.cos(rad) * peakDist)
                        peak.BackgroundColor3 = curTheme.Peak
                    end
                elseif MODE == 2 then
                    bar.Size = UDim2.fromOffset(GAME_BAR_WIDTH, currentLen)
                    if peak then
                        peak.Position = UDim2.fromOffset(bar.Position.X.Offset, 18 - gamePeakVals[i] - 3)
                        peak.BackgroundColor3 = curTheme.Peak
                    end
                elseif MODE == 3 then
                    bar.Size = UDim2.fromOffset(GAME_BAR_WIDTH, currentLen)
                    if peak then
                        peak.Position = UDim2.fromOffset(bar.Position.X.Offset, -(gamePeakVals[i] / 2) - 4)
                        peak.BackgroundColor3 = curTheme.Peak
                    end
                end
            end
        end

        local hasVoiceSound = rawVoice > 4
        if MODE == 1 and voiceBars and #voiceBars > 0 then
            for i = 1, VOICE_BAR_COUNT do
                local prog = (i - 1) / (VOICE_BAR_COUNT - 1)
                local vCurve = math.sin(prog * math.pi) * 0.9 + 0.3
                local vWave = math.sin(prog * math.pi * 3.0 - clock * 1.2) * 0.1
                local mult = math.clamp((normVoice * vCurve) + (hasVoiceSound and vWave or 0), 0, 1.4)
                local targetLen = VOICE_BASE_LEN + (mult * VOICE_MAX_ADD_LEN)

                local currentLen = voiceStates[i]
                local lerpAlpha = 1 - math.exp(-(targetLen > currentLen and 38 or 14) * dt)
                currentLen = currentLen + (targetLen - currentLen) * lerpAlpha
                voiceStates[i] = currentLen

                if currentLen >= voicePeakVals[i] then
                    voicePeakVals[i] = currentLen
                    voicePeakVels[i] = 0
                else
                    voicePeakVels[i] = voicePeakVels[i] + 320 * dt
                    voicePeakVals[i] = math.max(currentLen, voicePeakVals[i] - voicePeakVels[i] * dt)
                end

                local bar = voiceBars[i]
                local peak = voicePeaks[i]
                if bar then
                    bar.Visible = true
                    bar.Size = UDim2.fromOffset(VOICE_BAR_WIDTH, currentLen)
                    bar.BackgroundColor3 = curTheme.Voice
                    if peak then
                        peak.Visible = true
                        local deg = (360 / VOICE_BAR_COUNT) * (i - 1)
                        local rad = math.rad(deg)
                        local peakDist = VOICE_RADIUS + voicePeakVals[i] + 3
                        peak.Position = UDim2.fromOffset(math.sin(rad) * peakDist, -math.cos(rad) * peakDist)
                        peak.BackgroundColor3 = curTheme.Peak
                    end
                end
            end
        end
    end)

    notify("Audio Visualizer enabled (Drag to reposition)", Color3.fromRGB(50, 195, 75))
end

registerModule("Render", "Audio Visualizer", 440, 50, true, S.AudioVisualizer, function(v)
    S.AudioVisualizer = v
    if v then
        startVisualizer()
    else
        stopVisualizer()
        notify("Audio Visualizer disabled", Color3.fromRGB(218, 170, 42))
    end
    saveConfig()
end, function(drawer)
    if addDropdownOption then
        UI.addSectionHeader(drawer, "Appearance")
        local shapes = {"Classic","Pulse","Steps"}
        addDropdownOption(drawer, "Bar response", shapes, table.find(shapes,S.VisualShape) or 1, function(_,opt)
            S.VisualShape=opt
            VH.Config.saveConfig()
        end)
        local modeNames = {"Halo", "Spectrum dock", "Stereo horizon"}
        addDropdownOption(drawer, "Visualizer Layout", modeNames, MODE, function(idx, opt)
            MODE = idx
            S.AudioVisualizerMode = idx
            saveConfig()
            if rootFrame then
                if MODE == 2 then
                    rootFrame.Position = UDim2.new(0.5, 0, 1, -95)
                else
                    rootFrame.Position = UDim2.fromScale(0.5, 0.5)
                end
            end
            applyLayout()
        end)

        addToggleOption(drawer, "Center pulse", S.VisualizerCenterPulse == true, function(v)
            S.VisualizerCenterPulse = v
            if rootFrame then applyLayout() end
            saveConfig()
        end)
        local themeNames = {}
        for i, theme in ipairs(THEMES) do themeNames[i] = theme.Name end
        addDropdownOption(drawer, "Color Palette", themeNames, COLOR_THEME, function(idx, opt)
            COLOR_THEME = idx
            S.AudioVisualizerThemeIdx = idx
            saveConfig()
            applyLayout()
        end)
    end

    if addSliderOption then
        UI.addSectionHeader(drawer, "Audio response")
        addSliderOption(drawer,"Smoothing",0,100,S.VisualSmooth or 60,function(value)
            S.VisualSmooth=value
            VH.Config.saveConfig()
        end)
        addSliderOption(drawer, "Sensitivity", 2, 30, math.floor(SENSITIVITY * 10), function(val)
            SENSITIVITY = val / 10
            S.AudioVisualizerSensitivity = SENSITIVITY
            saveConfig()
        end)
    end

    if addToggleOption then
        addToggleOption(drawer, "Focus: Game Music Only", S.AudioVisMusicOnly ~= false, function(v)
            S.AudioVisMusicOnly = v
            saveConfig()
        end)
        addToggleOption(drawer, "Add: General Game SFX", S.AudioVisIncludeSFX == true, function(v)
            S.AudioVisIncludeSFX = v
            saveConfig()
        end)
        addToggleOption(drawer, "Add: Footsteps & Char SFX", S.AudioVisIncludeFootsteps == true, function(v)
            S.AudioVisIncludeFootsteps = v
            saveConfig()
        end)
        addToggleOption(drawer, "Add: Player Voice Audio", S.AudioVisIncludeVoices == true, function(v)
            S.AudioVisIncludeVoices = v
            saveConfig()
        end)
    end

    if addButtonOption then
        addButtonOption(drawer, "Reset Center Position", function()
            if rootFrame then
                if MODE == 2 then
                    rootFrame.Position = UDim2.new(0.5, 0, 1, -95)
                else
                    rootFrame.Position = UDim2.fromScale(0.5, 0.5)
                end
                notify("Visualizer position reset", Color3.fromRGB(50, 195, 75))
            end
        end)
    end
end, false)

Utils.registerCleanup("AudioVisualizer", stopVisualizer)
