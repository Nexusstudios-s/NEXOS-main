local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local MAX_TRACKED_NPCS = 300
local tracked = 0
local npcTags = {}
local npcConns = {}
local npcFolder = nil

local function getGuiParent()
    local ok, p = pcall(function()
        return (gethui and gethui()) or (get_hidden_gui and get_hidden_gui()) or Services.CoreGui
    end)
    if ok and p then return p end
    return Services.LP and Services.LP:FindFirstChild("PlayerGui")
end

local function isValidNpcHumanoid(hum)
    if not hum or not hum:IsA("Humanoid") then return false end
    local model = hum.Parent
    if not model or not model:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(model) then return false end
    return hum.Health > 0
end

local function getSpotPart(hum)
    local model = hum and hum.Parent
    if not model then return nil end
    return hum.RootPart or model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
end

local function removeNpcEntry(hum)
    local entry = npcTags[hum]
    if not entry then return end
    if entry.bill then pcall(function() entry.bill:Destroy() end) end
    if entry.glow then pcall(function() entry.glow:Destroy() end) end
    npcTags[hum] = nil
    tracked -= 1
end

local function label(parent, size, bold)
    local text = Instance.new("TextLabel")
    text.BackgroundTransparency = 1
    text.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
    text.TextSize = size
    text.TextColor3 = bold and Color3.fromRGB(241, 242, 248) or Color3.fromRGB(184, 190, 202)
    text.TextTruncate = Enum.TextTruncate.AtEnd
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Text = ""
    text.Parent = parent
    return text
end

local function styleTag(entry, health, maximum, distance, accent)
    local minimal = S.NPCESPStyle == "Minimal"
    local vitals = S.NPCESPStyle == "Vitals" and S.NPCESPShowHealth ~= false
    local showHP = S.NPCESPShowHealth ~= false and not minimal
    local showDistance = S.NPCESPDistance ~= false and not minimal
    local fraction = math.clamp(health / math.max(1, maximum), 0, 1)
    local tint = fraction < 0.25 and Color3.fromRGB(248, 103, 97)
        or fraction < 0.55 and Color3.fromRGB(241, 184, 91) or Color3.fromRGB(97, 211, 156)
    local width = minimal and 122 or (showDistance and 182 or 148)
    local height = vitals and 38 or 23
    local detail = showDistance and string.format("%d st", math.floor(distance + 0.5)) or ""
    local hp = string.format("%d HP", math.ceil(health))
    if showHP and not vitals then
        detail = hp .. (showDistance and "  /  " .. detail or "")
    end
    local reserve = detail ~= "" and math.max(40, #detail * 6) or 0
    entry.bill.Size = UDim2.fromOffset(width, height)
    entry.dot.BackgroundColor3 = accent
    entry.lbl.Text = entry.model.Name
    entry.lbl.Size = UDim2.new(1, -18 - reserve, 0, 21)
    entry.detail.Size = UDim2.fromOffset(reserve, 21)
    entry.detail.Position = UDim2.new(1, -reserve - 7, 0, 0)
    entry.detail.Text = detail
    entry.value.Visible = vitals
    entry.track.Visible = showHP
    entry.track.Position = UDim2.new(0, 9, 1, vitals and -10 or -3)
    entry.track.Size = UDim2.new(1, vitals and -78 or -16, 0, vitals and 3 or 2)
    if showHP then
        entry.fill.BackgroundColor3 = tint
        entry.fill.Size = UDim2.fromScale(fraction, 1)
        if vitals then entry.value.Text, entry.value.TextColor3 = hp, tint end
    end
end

local function createNpcEntry(hum)
    if npcTags[hum] or not isValidNpcHumanoid(hum) or tracked >= MAX_TRACKED_NPCS then return end
    local spot = getSpotPart(hum)
    local model = hum.Parent
    if not spot or not model or not npcFolder then return end
    local bill = Instance.new("BillboardGui")
    bill.Name = "NexOs_NPCTag"
    bill.Adornee = spot
    bill.Enabled = false
    bill.AlwaysOnTop = true
    bill.LightInfluence = 0
    bill.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
    bill.Parent = npcFolder

    local function block(parent)
        local frame = Instance.new("Frame")
        frame.BorderSizePixel = 0
        frame.Parent = parent
        return frame
    end
    local pill = block(bill)
    pill.AnchorPoint = Vector2.new(0.5, 0.5)
    pill.Position = UDim2.fromScale(0.5, 0.5)
    pill.Size = UDim2.fromScale(1, 1)
    pill.BackgroundColor3 = Color3.fromRGB(11, 12, 17)
    pill.BackgroundTransparency = 0.09
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 3)
    local dot = block(pill)
    dot.Size = UDim2.new(0, 2, 1, -8)
    dot.Position = UDim2.fromOffset(2, 4)
    local name = label(pill, 10, true)
    name.Position = UDim2.fromOffset(9, 0)
    local detail = label(pill, 9, false)
    detail.TextXAlignment = Enum.TextXAlignment.Right
    local value = label(pill, 9, true)
    value.Size = UDim2.fromOffset(60, 14)
    value.Position = UDim2.new(1, -67, 1, -16)
    value.TextXAlignment = Enum.TextXAlignment.Right
    local track = block(pill)
    track.BackgroundColor3 = Color3.fromRGB(50, 53, 63)
    npcTags[hum] = {
        model = model, spot = spot, bill = bill, dot = dot, lbl = name,
        detail = detail, value = value, track = track, fill = block(track),
        scale = Instance.new("UIScale", pill)
    }
    tracked += 1
end

local function stopNPCESP()
    for _, c in ipairs(npcConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(npcConns)

    for hum, _ in pairs(npcTags) do
        removeNpcEntry(hum)
    end
    table.clear(npcTags)

    if npcFolder and npcFolder.Parent then
        pcall(function() npcFolder:Destroy() end)
    end
    npcFolder = nil
end

local function startNPCESP()
    stopNPCESP()
    local parentGui = getGuiParent()
    if not parentGui then return end

    local existing = parentGui:FindFirstChild("NexOs_NPCESP")
    if existing then pcall(function() existing:Destroy() end) end

    npcFolder = Instance.new("Folder")
    npcFolder.Name = "NexOs_NPCESP"
    npcFolder.Parent = parentGui

    local session = npcFolder
    Utils.visitScene(Workspace, function()
        return State.uiRunning and S.NPCESPActive and npcFolder == session and tracked < MAX_TRACKED_NPCS
    end, function(node)
        if node:IsA("Humanoid") then createNpcEntry(node) end
    end)

    table.insert(npcConns, Workspace.DescendantAdded:Connect(function(d)
        if npcFolder ~= session or not S.NPCESPActive or not State.uiRunning then return end
        if d:IsA("Humanoid") then
            local owner = npcFolder
            task.defer(function()
                if State.uiRunning and S.NPCESPActive and owner and owner.Parent and npcFolder == owner and d.Parent then
                    createNpcEntry(d)
                end
            end)
        end
    end))

    table.insert(npcConns, Workspace.DescendantRemoving:Connect(function(d)
        if npcFolder == session and npcTags[d] then
            removeNpcEntry(d)
        end
    end))

    local accum = 0.25
    table.insert(npcConns, RunService.Heartbeat:Connect(function(dt)
        if npcFolder ~= session then return end
        if not S.NPCESPActive or not State.uiRunning then
            stopNPCESP()
            return
        end
        accum = accum + dt
        if accum < 0.25 then return end
        accum = 0

        local cam = Workspace.CurrentCamera or Services.Camera
        if not cam then return end
        local camPos = cam.CFrame.Position
        local maxDist = S.NPCESPMaxDistance or 450
        local maxGlow = S.NPCESPGlowCount or 12
        local col = State.currentThemeColor or Color3.fromRGB(130, 80, 255)

        local ranked = {}
        local toRemove = {}
        for hum, entry in pairs(npcTags) do
            if not isValidNpcHumanoid(hum) or not entry.model.Parent or entry.model ~= hum.Parent then
                toRemove[#toRemove + 1] = hum
            else
                local spot = entry.spot
                if not spot or not spot.Parent then
                    spot = getSpotPart(hum)
                    entry.spot = spot
                    if entry.bill then entry.bill.Adornee = spot end
                end
                if spot and spot.Parent then
                    local dist = (spot.Position - camPos).Magnitude
                    if dist <= maxDist then
                        entry.bill.Enabled = true
                        entry.scale.Scale = math.clamp(1 - (dist - 40) / 500, 0.6, 1)
                        styleTag(entry, hum.Health, hum.MaxHealth, dist, col)
                        ranked[#ranked + 1] = { entry = entry, dist = dist }
                    else
                        entry.bill.Enabled = false
                        if entry.glow then
                            pcall(function() entry.glow:Destroy() end)
                            entry.glow = nil
                        end
                    end
                else
                    entry.bill.Enabled = false
                    if entry.glow then entry.glow:Destroy(); entry.glow = nil end
                end
            end
        end

        for _, hum in ipairs(toRemove) do
            removeNpcEntry(hum)
        end

        table.sort(ranked, function(a, b) return a.dist < b.dist end)
        for idx, item in ipairs(ranked) do
            local entry = item.entry
            if idx <= maxGlow then
                if not entry.glow or entry.glow.Parent ~= entry.model then
                    if entry.glow then pcall(function() entry.glow:Destroy() end) end
                    local hl = Instance.new("Highlight")
                    hl.Name = "NexOs_NPCGlow"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.84
                    hl.OutlineTransparency = 0.24
                    hl.Parent = entry.model
                    entry.glow = hl
                end
                entry.glow.FillColor = col
                entry.glow.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.55)
            else
                if entry.glow then
                    pcall(function() entry.glow:Destroy() end)
                    entry.glow = nil
                end
            end
        end
    end))
end

Utils.registerCleanup("NPCESP", stopNPCESP)

registerModule("Render", "NPC ESP", 440, 50, true, S.NPCESPActive, function(v)
    S.NPCESPActive = v
    if v then
        startNPCESP()
        notify("NPC ESP enabled!", Color3.fromRGB(50, 195, 75))
    else
        stopNPCESP()
    end
    saveConfig()
end, function(drawer)
    local styles = {"Compact", "Vitals", "Minimal"}
    UI.addDropdownOption(drawer, "Nameplate", styles, table.find(styles, S.NPCESPStyle) or 1, function(_, value)
        S.NPCESPStyle = value
        saveConfig()
    end)
    addToggleOption(drawer, "Show distance", S.NPCESPDistance ~= false, function(v)
        S.NPCESPDistance = v
        saveConfig()
    end)
    addToggleOption(drawer, "Show NPC Health", S.NPCESPShowHealth ~= false, function(v)
        S.NPCESPShowHealth = v
        saveConfig()
    end)
    addSliderOption(drawer, "Max Distance (studs)", 50, 1500, S.NPCESPMaxDistance or 450, function(v)
        S.NPCESPMaxDistance = v
        saveConfig()
    end)
    addSliderOption(drawer, "Closest Glow Highlights", 0, 25, S.NPCESPGlowCount or 12, function(v)
        S.NPCESPGlowCount = v
        saveConfig()
    end)
end, false)
