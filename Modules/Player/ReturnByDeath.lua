local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Workspace = Services.Workspace
local Players = Services.Players
local RunService = Services.RunService
local SoundService = Services.SoundService
local ContentProvider = Services.ContentProvider or game:GetService("ContentProvider")
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local SOUND_PRESETS = {
    "rbxassetid://73292002268424",
    "rbxassetid://134815520229822",
    "rbxassetid://129182852280519",
    "rbxassetid://91846437771243",
    "rbxassetid://5681537373",
    "rbxassetid://139606044239187"
}

local PRESET_NAMES = {
    "Subaru Respawn (Default)",
    "Re:Zero Sound Effect 1",
    "Re:Zero Sound Effect 2",
    "Re:Zero Respawn SFX",
    "Re:Zero Classic SFX",
    "Re:Zero Dark Breath"
}

local RAY_CAST_DISTANCE = 100
local SPAWN_HEIGHT_OFFSET = 3.5

local returnSound = nil
local lastValidCFrame = nil
local charConn = nil
local heartbeatConn = nil
local diedConn = nil
local chatConns = {}
local triggeredCharacters = setmetatable({}, { __mode = "k" })
local processedMessageIds = {}
local processedMessageOrder = {}
local lastTriggerAt = 0
local lastRejectedAt = 0

local function resolveSoundId()
    if S.ReturnByDeathCustomId and S.ReturnByDeathCustomId ~= "" then
        local raw = tostring(S.ReturnByDeathCustomId):gsub("%s+", "")
        if raw:match("^rbxassetid://") or raw:match("^http") then
            return raw
        elseif tonumber(raw) then
            return "rbxassetid://" .. raw
        elseif isfile and getcustomasset and isfile(raw) then
            return getcustomasset(raw)
        end
    end
    local idx = S.ReturnByDeathPresetIdx or 1
    return SOUND_PRESETS[idx] or SOUND_PRESETS[1]
end

local function getTargetAudioContainer()
    return Workspace.CurrentCamera or SoundService
end

local function getReturnSound()
    local container = getTargetAudioContainer()
    if returnSound and returnSound.Parent then
        if container and returnSound.Parent ~= container then
            pcall(function() returnSound.Parent = container end)
        end
        return returnSound
    end

    local sound = Instance.new("Sound")
    sound.Name = "ReturnByDeathSound"
    sound.SoundId = resolveSoundId()
    sound.Volume = S.ReturnByDeathVolume or 2
    sound.RollOffMode = Enum.RollOffMode.Linear
    sound.RollOffMaxDistance = 100000
    sound.Looped = false
    sound.Parent = container

    returnSound = sound
    task.spawn(function()
        pcall(function()
            ContentProvider:PreloadAsync({ sound }, function(contentId, fetchStatus)
                if returnSound ~= sound or not sound.Parent or not State.uiRunning then return end
                if fetchStatus == Enum.AssetFetchStatus.Failure then
                    for _, altId in ipairs(SOUND_PRESETS) do
                        if altId ~= sound.SoundId then
                            sound.SoundId = altId
                            break
                        end
                    end
                end
            end)
        end)
    end)

    task.spawn(function()
        task.wait(2.5)
        if State.uiRunning and sound == returnSound and sound.Parent and not sound.IsLoaded then
            for _, altId in ipairs(SOUND_PRESETS) do
                if altId ~= sound.SoundId then
                    sound.SoundId = altId
                    pcall(function() ContentProvider:PreloadAsync({ sound }) end)
                    break
                end
            end
        end
    end)

    return sound
end

local function playReturnSound()
    if S.ReturnByDeathSound == false then return end

    local expectedId = resolveSoundId()
    local s = getReturnSound()
    if not s then return end

    pcall(function()
        if s.SoundId ~= expectedId then
            s.SoundId = expectedId
        end
    end)

    pcall(function()
        s.Volume = S.ReturnByDeathVolume or 2
    end)

    pcall(function()
        if s.IsLoaded and s.TimeLength > 0 then
            s.TimePosition = 0
        end
    end)

    -- Play once. Roblox starts playback after loading if the sound is still active.
    pcall(function() s:Play() end)
end

local function getGroundCFrame(character, rootPart)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = { character }
    raycastParams.IgnoreWater = true

    local rayResult = Workspace:Raycast(
        rootPart.Position,
        Vector3.new(0, -RAY_CAST_DISTANCE, 0),
        raycastParams
    )

    if rayResult then
        local groundPosition = rayResult.Position + Vector3.new(0, SPAWN_HEIGHT_OFFSET, 0)
        local rotation = rootPart.CFrame - rootPart.Position
        return CFrame.new(groundPosition) * rotation
    end

    return nil
end

local bindVersion = 0
local function bindCharacter(character)
    if not S.ReturnByDeath or not State.uiRunning or character ~= LP.Character then return end
    bindVersion = bindVersion + 1
    local version = bindVersion
    if heartbeatConn then
        heartbeatConn:Disconnect()
        heartbeatConn = nil
    end
    if diedConn then
        diedConn:Disconnect()
        diedConn = nil
    end

    local rootPart = character:WaitForChild("HumanoidRootPart", 10)
    local humanoid = character:WaitForChild("Humanoid", 10)

    if version ~= bindVersion or not S.ReturnByDeath or not rootPart or not humanoid then return end

    if S.ReturnByDeath and lastValidCFrame then
        task.wait(0.1)
        if version ~= bindVersion or not S.ReturnByDeath or character ~= LP.Character or humanoid.Health <= 0 then return end
        if character.Parent and rootPart.Parent and lastValidCFrame then
            local destination = lastValidCFrame
            lastValidCFrame = nil
            character:PivotTo(destination)
            playReturnSound()
        end
    end

    local lastGroundedCFrame = nil

    heartbeatConn = RunService.Heartbeat:Connect(function()
        if not S.ReturnByDeath then return end
        if humanoid.Health > 0 and rootPart.Parent then
            if humanoid.FloorMaterial ~= Enum.Material.Air and humanoid.FloorMaterial ~= Enum.Material.Water then
                lastGroundedCFrame = rootPart.CFrame
            end
        end
    end)

    diedConn = humanoid.Died:Connect(function()
        if heartbeatConn then
            heartbeatConn:Disconnect()
            heartbeatConn = nil
        end

        if not S.ReturnByDeath or not rootPart.Parent then return end

        local directGround = getGroundCFrame(character, rootPart)

        if directGround then
            lastValidCFrame = directGround
        elseif lastGroundedCFrame then
            lastValidCFrame = lastGroundedCFrame
        else
            lastValidCFrame = nil
        end
    end)
end

local function startAbility()
    if S.ReturnByDeathSound ~= false then getReturnSound() end
    if not charConn then
        charConn = LP.CharacterAdded:Connect(function(char)
            bindCharacter(char)
        end)
    end
    if LP.Character then
        task.spawn(bindCharacter, LP.Character)
    end
end

local function stopAbility()
    bindVersion = bindVersion + 1
    if returnSound then pcall(function() returnSound:Stop(); returnSound:Destroy() end); returnSound = nil end
    if charConn then
        charConn:Disconnect()
        charConn = nil
    end
    if heartbeatConn then
        heartbeatConn:Disconnect()
        heartbeatConn = nil
    end
    if diedConn then
        diedConn:Disconnect()
        diedConn = nil
    end
    lastValidCFrame = nil
end

local function isReturnByDeathPhrase(rawText)
    if type(rawText) ~= "string" or rawText == "" then
        return false
    end
    local cleaned = rawText:gsub("<[^>]+>", "")
    cleaned = cleaned:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    cleaned = cleaned:gsub("[.!?]+$", ""):gsub("%s+$", "")
    return string.lower(cleaned) == "return by death"
end

local function isRejectedChatStatus(status)
    if status == nil then
        return false
    end
    local ok, rejected = pcall(function()
        local tcsEnum = Enum.TextChatMessageStatus
        if not tcsEnum then return false end
        return status == tcsEnum.Floodchecked
            or status == tcsEnum.MessageTooLong
            or status == tcsEnum.InvalidPrivacySettings
            or status == tcsEnum.TextFilterFailed
            or status == tcsEnum.Unknown
    end)
    return ok and rejected == true
end

local function markMessageProcessed(messageId)
    if type(messageId) ~= "string" or messageId == "" then
        return false
    end
    if processedMessageIds[messageId] then
        return true
    end
    processedMessageIds[messageId] = true
    table.insert(processedMessageOrder, messageId)
    if #processedMessageOrder > 64 then
        local oldest = table.remove(processedMessageOrder, 1)
        if oldest then
            processedMessageIds[oldest] = nil
        end
    end
    return false
end

local function resetLocalCharacterForEasterEgg()
    if not State.uiRunning then return end
    local localPlayer = LP or (Players and Players.LocalPlayer)
    if not localPlayer then return end
    local char = localPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not char.Parent or not hum or hum.Health <= 0 then
        return
    end

    local now = os.clock()
    if triggeredCharacters[char] or (now - lastTriggerAt) < 1.5 then
        return
    end
    triggeredCharacters[char] = true
    lastTriggerAt = now

    if game.PlaceId == 286090429 then
        if notify then
            notify("Use the normal reset feature because of Arsenal CR we can't reset using our methods", Color3.fromRGB(218, 38, 38))
        end
        return
    end

    local hasGodMode = S.GodMode or S.GodModeConn or hum.MaxHealth > 99999
    if hasGodMode and Utils.disableGodMode then
        pcall(Utils.disableGodMode)
    end

    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
        if hum.MaxHealth > 99999 then
            hum.MaxHealth = 100
        end
        hum.Health = 0
    end)

    -- Fallback in case a game intercepts local Humanoid.Health = 0.
    local triggerVersion = bindVersion
    task.delay(0.08, function()
        if not State.uiRunning or not S.ReturnByDeath or triggerVersion ~= bindVersion or char ~= LP.Character then return end
        if not char or not char.Parent or not hum or not hum.Parent or hum.Health <= 0 then
            return
        end
        pcall(function()
            local head = char:FindFirstChild("Head")
            if head then pcall(function() head:Destroy() end) end
            local neck = char:FindFirstChild("Neck", true)
            if neck then pcall(function() neck:Destroy() end) end
            local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("LowerTorso")
            if torso then pcall(function() torso:Destroy() end) end
            char:BreakJoints()
        end)
    end)

    if notify then
        notify("Return by Death triggered!", Color3.fromRGB(141, 47, 196))
    end
end

local function handleLocalChatTrigger(text, messageId, status)
    if not State.uiRunning then return end
    if isRejectedChatStatus(status) then
        if isReturnByDeathPhrase(text) then
            lastRejectedAt = os.clock()
        end
        return
    end
    if not isReturnByDeathPhrase(text) then
        return
    end
    if markMessageProcessed(messageId) then
        return
    end
    resetLocalCharacterForEasterEgg()
end

local function stopEasterEggListener()
    for _, conn in ipairs(chatConns) do
        pcall(function() conn:Disconnect() end)
    end
    chatConns = {}
end

local function startEasterEggListener()
    stopEasterEggListener()
    local localPlayer = LP or (Players and Players.LocalPlayer)
    if not localPlayer then return end

    local tcs = nil
    local useModern = false
    pcall(function()
        tcs = Services.TextChatService or game:GetService("TextChatService")
        if tcs and tcs.ChatVersion == Enum.ChatVersion.TextChatService then
            useModern = true
        end
    end)

    if useModern and tcs then
        pcall(function()
            local modernConn = tcs.MessageReceived:Connect(function(msgObj)
                if not msgObj then return end
                local src = msgObj.TextSource
                if not src or src.UserId ~= localPlayer.UserId then return end
                handleLocalChatTrigger(msgObj.Text, msgObj.MessageId, msgObj.Status)
            end)
            table.insert(chatConns, modernConn)
        end)
    end

    pcall(function()
        local legacyConn = localPlayer.Chatted:Connect(function(msg)
            if (os.clock() - lastRejectedAt) < 0.5 then return end
            handleLocalChatTrigger(msg, nil, nil)
        end)
        table.insert(chatConns, legacyConn)
    end)
end

Utils.registerCleanup("ReturnByDeath", function()
    stopAbility()
    stopEasterEggListener()
    if returnSound then
        pcall(function() returnSound:Destroy() end)
        returnSound = nil
    end
end)

registerModule("Player", "Return by Death", 160, 50, true, S.ReturnByDeath, function(v)
    S.ReturnByDeath = v
    if v then
        startAbility()
        startEasterEggListener()
    else
        stopAbility()
        stopEasterEggListener()
    end
    saveConfig()
end, function(drawer)
    if addToggleOption then
        addToggleOption(drawer, "Play Ability Sound Cue", S.ReturnByDeathSound ~= false, function(v)
            S.ReturnByDeathSound = v
            if not v and returnSound then returnSound:Stop() end
            saveConfig()
        end)
    end

    if addButtonOption then
        addButtonOption(drawer, "Test Play Sound Now", function()
            playReturnSound()
            if notify then
                notify("Playing Return by Death audio cue...", Color3.fromRGB(141, 47, 196))
            end
        end)
    end

    if addSliderOption then
        addSliderOption(drawer, "Audio Volume", 1, 5, S.ReturnByDeathVolume or 2, function(v)
            S.ReturnByDeathVolume = v
            if returnSound then
                returnSound.Volume = v
            end
            saveConfig()
        end)
    end

    if addDropdownOption then
        addDropdownOption(drawer, "Audio Preset", PRESET_NAMES, S.ReturnByDeathPresetIdx or 1, function(idx)
            S.ReturnByDeathPresetIdx = idx
            if returnSound then
                returnSound.SoundId = SOUND_PRESETS[idx] or SOUND_PRESETS[1]
                pcall(function() ContentProvider:PreloadAsync({ returnSound }) end)
            end
            saveConfig()
        end)
    end

    if addTextboxOption then
        addTextboxOption(drawer, "Custom Sound ID", S.ReturnByDeathCustomId or "", function(txt)
            S.ReturnByDeathCustomId = txt
            if returnSound then
                returnSound.SoundId = resolveSoundId()
                pcall(function() ContentProvider:PreloadAsync({ returnSound }) end)
            end
            saveConfig()
        end)
    end
end, false)

if S.ReturnByDeath then
    startEasterEggListener()
    startAbility()
end
