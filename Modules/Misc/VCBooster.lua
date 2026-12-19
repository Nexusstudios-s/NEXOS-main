local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace
local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local addCustomFrameOption = UI.addCustomFrameOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local boostedPlayers = {}
local selectedUserIds = {}
local filterQuery = ""
local listScroll = nil
local statusRow = nil
local syncConn = nil
local playerConns = {}

local function cleanupPlayerBoost(uid)
    local entry = boostedPlayers[uid]
    if not entry then return end
    if entry.mode == "audio" then
        pcall(function()
            if entry.input and entry.input.Parent then
                entry.input.Volume = entry.origVol or 1
            end
        end)
        pcall(function()
            if entry.folder and entry.folder.Parent then
                entry.folder:Destroy()
            end
        end)
    elseif entry.mode == "playback" then
        pcall(function()
            if entry.plr and entry.plr.Parent then
                entry.plr.VoiceChatVolume = entry.origVol or 1
            end
        end)
    end
    boostedPlayers[uid] = nil
end

local function findAudioInput(plr)
    if not plr then return nil end
    local found = plr:FindFirstChildWhichIsA("AudioDeviceInput", true)
    if found then return found end
    if plr.Character then
        found = plr.Character:FindFirstChildWhichIsA("AudioDeviceInput", true)
    end
    return found
end

local function applyBoostToPlayer(plr)
    if not plr or plr == LP then return false end
    local uid = plr.UserId
    local gain = math.clamp(S.VCBoosterGain or 3.0, 0.1, 3.0)

    local input = findAudioInput(plr)
    if input then
        local existing = boostedPlayers[uid]
        if existing and existing.mode == "audio" and existing.input == input and existing.folder and existing.folder.Parent then
            pcall(function()
                input.Volume = gain
                if existing.fader then existing.fader.Volume = gain end
            end)
            return true
        end
        cleanupPlayerBoost(uid)

        local origVol = input.Volume
        pcall(function()
            input.Volume = gain
        end)

        local pg = (LP and LP:FindFirstChild("PlayerGui")) or Workspace
        local folder = Instance.new("Folder")
        folder.Name = "NexOs_VCBoost_" .. tostring(uid)

        local fader = Instance.new("AudioFader")
        fader.Volume = gain
        fader.Parent = folder

        local out = Instance.new("AudioDeviceOutput")
        out.Player = LP
        out.Parent = folder

        local w1 = Instance.new("Wire")
        w1.SourceInstance = input
        w1.TargetInstance = fader
        w1.Parent = folder

        local w2 = Instance.new("Wire")
        w2.SourceInstance = fader
        w2.TargetInstance = out
        w2.Parent = folder

        folder.Parent = pg
        boostedPlayers[uid] = { mode = "audio", plr = plr, input = input, fader = fader, folder = folder, origVol = origVol }
        return true
    end

    local okRead, origPlay = pcall(function() return plr.VoiceChatVolume end)
    if okRead and type(origPlay) == "number" then
        local targetVol = math.clamp(math.round(gain * 10), 1, 30)
        local okSet = pcall(function() plr.VoiceChatVolume = targetVol end)
        if okSet then
            local existing = boostedPlayers[uid]
            if not existing or existing.mode ~= "playback" then
                cleanupPlayerBoost(uid)
                boostedPlayers[uid] = { mode = "playback", plr = plr, origVol = origPlay }
            end
            return true
        end
    end

    return false
end

local function syncAllBoosts()
    if not S.VCBoosterActive then
        for uid, _ in pairs(boostedPlayers) do
            cleanupPlayerBoost(uid)
        end
        return
    end
    local gain = math.clamp(S.VCBoosterGain or 3.0, 0.1, 3.0)
    local targetVol = math.clamp(math.round(gain * 10), 1, 30)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local uid = p.UserId
            if selectedUserIds[uid] then
                local ok = applyBoostToPlayer(p)
                if ok and boostedPlayers[uid] and boostedPlayers[uid].mode == "playback" then
                    pcall(function() p.VoiceChatVolume = targetVol end)
                end
            elseif boostedPlayers[uid] then
                cleanupPlayerBoost(uid)
            end
        end
    end
end

local function rebuildPlayerList()
    if not listScroll or not listScroll.Parent then return end
    for _, ch in ipairs(listScroll:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end

    local q = (filterQuery or ""):lower()
    local activeCount = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local matches = (q == "") or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)
            if matches then
                local uid = p.UserId
                local isSel = (selectedUserIds[uid] == true)
                if isSel then activeCount = activeCount + 1 end

                local rowBtn = Instance.new("TextButton")
                rowBtn.Size = UDim2.new(1, -4, 0, 22)
                rowBtn.BackgroundColor3 = isSel and Color3.fromRGB(36, 48, 42) or Color3.fromRGB(26, 27, 34)
                rowBtn.BorderSizePixel = 0
                rowBtn.Font = Enum.Font.GothamMedium
                rowBtn.TextSize = 10
                rowBtn.TextColor3 = isSel and Color3.fromRGB(110, 245, 145) or Color3.fromRGB(220, 220, 230)
                rowBtn.TextXAlignment = Enum.TextXAlignment.Left
                rowBtn.Text = (isSel and "  [BOOST] " or "  [  ] ") .. p.DisplayName .. " (@" .. p.Name .. ")"
                rowBtn.Parent = listScroll

                local rc = Instance.new("UICorner")
                rc.CornerRadius = UDim.new(0, 4)
                rc.Parent = rowBtn

                rowBtn.Activated:Connect(function()
                    selectedUserIds[uid] = not selectedUserIds[uid]
                    if not selectedUserIds[uid] then
                        cleanupPlayerBoost(uid)
                    end
                    syncAllBoosts()
                    rebuildPlayerList()
                end)
            end
        end
    end

    if statusRow then
        statusRow:SetValue(string.format("%d selected", activeCount))
    end
end

local function stopVCBooster()
    S.VCBoosterActive = false
    if syncConn then pcall(function() syncConn:Disconnect() end); syncConn = nil end
    for _, c in ipairs(playerConns) do pcall(function() c:Disconnect() end) end
    table.clear(playerConns)
    for uid, _ in pairs(boostedPlayers) do
        cleanupPlayerBoost(uid)
    end
    table.clear(boostedPlayers)
end

local function startVCBooster()
    stopVCBooster()
    S.VCBoosterActive = true

    table.insert(playerConns, Players.PlayerAdded:Connect(function()
        task.defer(rebuildPlayerList)
    end))
    table.insert(playerConns, Players.PlayerRemoving:Connect(function(p)
        cleanupPlayerBoost(p.UserId)
        selectedUserIds[p.UserId] = nil
        task.defer(rebuildPlayerList)
    end))

    syncConn = RunService.Heartbeat:Connect(function()
        if not S.VCBoosterActive or not State.uiRunning then
            stopVCBooster()
            return
        end
        local gain = math.clamp(S.VCBoosterGain or 3.0, 0.1, 3.0)
        local targetVol = math.clamp(math.round(gain * 10), 1, 30)
        for uid, entry in pairs(boostedPlayers) do
            if entry.mode == "playback" and entry.plr and entry.plr.Parent then
                pcall(function() entry.plr.VoiceChatVolume = targetVol end)
            elseif entry.mode == "audio" then
                if entry.input and entry.input.Parent then
                    pcall(function() entry.input.Volume = gain end)
                end
                if entry.fader and entry.fader.Parent then
                    pcall(function() entry.fader.Volume = gain end)
                end
            end
        end
    end)

    syncAllBoosts()
    rebuildPlayerList()
    notify("VC Booster active! Select players in options.", Color3.fromRGB(50, 195, 75))
end

Utils.registerCleanup("VCBooster", stopVCBooster)

registerModule("Misc", "VC Booster", 720, 50, true, S.VCBoosterActive, function(v)
    S.VCBoosterActive = v
    if v then
        startVCBooster()
    else
        stopVCBooster()
    end
    saveConfig()
end, function(drawer)
    statusRow = addInfoRowOption(drawer, "Boosted Targets", "0 selected")
    addSliderOption(drawer, "Boost Gain (x10)", 1, 30, math.round((S.VCBoosterGain or 3.0) * 10), function(v)
        S.VCBoosterGain = v / 10
        syncAllBoosts()
        saveConfig()
    end)
    addTextboxOption(drawer, "Filter Players", "Username...", function(txt)
        filterQuery = txt or ""
        rebuildPlayerList()
    end)
    addButtonOption(drawer, "Boost All Players", function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then selectedUserIds[p.UserId] = true end
        end
        syncAllBoosts()
        rebuildPlayerList()
    end)
    addButtonOption(drawer, "Clear All Selections", function()
        table.clear(selectedUserIds)
        syncAllBoosts()
        rebuildPlayerList()
    end)

    local host = addCustomFrameOption(drawer, 130)
    local sc = Instance.new("ScrollingFrame")
    sc.Size = UDim2.new(1, -8, 1, -4)
    sc.Position = UDim2.new(0, 4, 0, 2)
    sc.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
    sc.BorderSizePixel = 0
    sc.ScrollBarThickness = 2
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.Parent = host
    local sCorner = Instance.new("UICorner"); sCorner.CornerRadius = UDim.new(0, 5); sCorner.Parent = sc
    local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 2); layout.Parent = sc
    listScroll = sc
    rebuildPlayerList()
end, true, 296, 376)
