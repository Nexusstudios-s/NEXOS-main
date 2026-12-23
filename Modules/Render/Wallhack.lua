-- NexOs Wallhack (X-Ray)
-- Ver jugadores a traves de paredes. No depende de la Drawing API:
--   * Highlight (AlwaysOnTop) por modelo, hijo de un contenedor protegido (gethui/CoreGui),
--     asi los juegos que limpian el personaje no lo borran.
--   * Si hay mas de 28 objetivos, los mas lejanos usan BoxHandleAdornment (sin limite de 31).
--   * BillboardGui con nombre, vida y distancia (tambien a traves de paredes).
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local saveConfig = VH.Config.saveConfig

-- Defaults (se guardan en S, el config los restaura)
if S.WallhackEnemies == nil then S.WallhackEnemies = true end
if S.WallhackAllies == nil then S.WallhackAllies = false end
if S.WallhackNPCs == nil then S.WallhackNPCs = false end
if S.WallhackNames == nil then S.WallhackNames = true end
if S.WallhackHealth == nil then S.WallhackHealth = true end
if S.WallhackDistance == nil then S.WallhackDistance = true end
if S.WallhackFill == nil then S.WallhackFill = 60 end
if S.WallhackMaxDist == nil then S.WallhackMaxDist = 1500 end
if S.WallhackColorMode == nil then S.WallhackColorMode = "Enemy / Ally" end

local MAX_HIGHLIGHTS = 28
local COLOR_ENEMY = Color3.fromRGB(255, 70, 70)
local COLOR_ALLY = Color3.fromRGB(80, 255, 130)
local COLOR_NPC = Color3.fromRGB(255, 190, 60)
local COLOR_MODES = { "Enemy / Ally", "Team Color", "Health", "Rainbow" }

local container = nil
local entries = {}        -- [model] = { hl, box, gui, ... }
local heartbeat = nil
local acc = 0
local npcCache, npcCacheAt = {}, 0

local function getContainer()
    if container and container.Parent then return container end
    local folder = Instance.new("Folder")
    folder.Name = "NexOsWallhack"
    local ok = pcall(function()
        if gethui then
            folder.Parent = gethui()
        else
            folder.Parent = Services.CoreGui
        end
    end)
    if not ok or not folder.Parent then
        pcall(function() folder.Parent = Services.LP:WaitForChild("PlayerGui") end)
    end
    container = folder
    return folder
end

local function destroyEntry(model)
    local e = entries[model]
    if not e then return end
    entries[model] = nil
    for _, key in ipairs({ "hl", "box", "gui" }) do
        local inst = e[key]
        if inst then pcall(function() inst:Destroy() end) end
    end
end

local function clearAll()
    if heartbeat then pcall(function() heartbeat:Disconnect() end); heartbeat = nil end
    for model in pairs(entries) do destroyEntry(model) end
    if container then pcall(function() container:Destroy() end); container = nil end
end
Utils.registerCleanup("Wallhack", clearAll)

local function makeLabelGui(model, adornee)
    local gui = Instance.new("BillboardGui")
    gui.Name = "WH_Info"
    gui.AlwaysOnTop = true
    gui.Size = UDim2.new(0, 150, 0, 38)
    gui.StudsOffset = Vector3.new(0, 3.2, 0)
    gui.LightInfluence = 0
    gui.ResetOnSpawn = false
    gui.MaxDistance = math.huge
    gui.Adornee = adornee
    gui.Parent = getContainer()

    local name = Instance.new("TextLabel")
    name.Name = "Name"
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 16)
    name.Font = Enum.Font.GothamBold
    name.TextSize = 13
    name.TextColor3 = Color3.new(1, 1, 1)
    name.TextStrokeTransparency = 0.35
    name.Text = model.Name
    name.Parent = gui

    local barBack = Instance.new("Frame")
    barBack.Name = "BarBack"
    barBack.AnchorPoint = Vector2.new(0.5, 0)
    barBack.Position = UDim2.new(0.5, 0, 0, 18)
    barBack.Size = UDim2.new(0, 84, 0, 5)
    barBack.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    barBack.BackgroundTransparency = 0.25
    barBack.BorderSizePixel = 0
    barBack.Parent = gui
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = barBack

    local barFill = Instance.new("Frame")
    barFill.Name = "Fill"
    barFill.Size = UDim2.new(1, 0, 1, 0)
    barFill.BackgroundColor3 = COLOR_ALLY
    barFill.BorderSizePixel = 0
    barFill.Parent = barBack
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = barFill

    local dist = Instance.new("TextLabel")
    dist.Name = "Dist"
    dist.BackgroundTransparency = 1
    dist.Position = UDim2.new(0, 0, 0, 24)
    dist.Size = UDim2.new(1, 0, 0, 13)
    dist.Font = Enum.Font.Gotham
    dist.TextSize = 11
    dist.TextColor3 = Color3.fromRGB(220, 220, 230)
    dist.TextStrokeTransparency = 0.5
    dist.Text = ""
    dist.Parent = gui
    return gui
end

local function modelRoot(model)
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model:FindFirstChildWhichIsA("BasePart")
end

local function pickColor(kind, player, hum)
    local mode = S.WallhackColorMode
    if mode == "Team Color" and player then
        local ok, c = pcall(function() return player.TeamColor.Color end)
        if ok and c and player.Neutral == false then return c end
    elseif mode == "Health" and hum then
        local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        return Color3.fromHSV(pct * 0.33, 0.9, 1)
    elseif mode == "Rainbow" then
        return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
    end
    if kind == "ally" then return COLOR_ALLY end
    if kind == "npc" then return COLOR_NPC end
    return COLOR_ENEMY
end

local function refreshNpcs(localChar)
    if os.clock() - npcCacheAt < 1 then return npcCache end
    npcCacheAt = os.clock()
    local playerChars = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then playerChars[p.Character] = true end
    end
    local list = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Humanoid") then
            local model = obj.Parent
            if model and model:IsA("Model") and not playerChars[model] and model ~= localChar then
                list[#list + 1] = model
            end
        end
    end
    npcCache = list
    return list
end

local function step()
    local lp = Services.LP
    local cam = Workspace.CurrentCamera
    if not lp or not cam then return end
    local camPos = cam.CFrame.Position
    local maxDist = tonumber(S.WallhackMaxDist) or 1500
    local fillT = 1 - math.clamp((tonumber(S.WallhackFill) or 60) / 100, 0, 1)

    -- 1) juntar objetivos validos
    local targets = {}
    local function consider(model, player, kind)
        if not model or not model.Parent then return end
        local hum = model:FindFirstChildOfClass("Humanoid")
        local root = modelRoot(model)
        if not root then return end
        if hum and hum.Health <= 0 then return end
        local d = (root.Position - camPos).Magnitude
        if d > maxDist then return end
        targets[#targets + 1] = { model = model, player = player, kind = kind, hum = hum, root = root, dist = d }
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local ally = Utils.isAlly(p)
            if ally and S.WallhackAllies then
                consider(p.Character, p, "ally")
            elseif (not ally) and S.WallhackEnemies then
                consider(p.Character, p, "enemy")
            end
        end
    end
    if S.WallhackNPCs then
        for _, model in ipairs(refreshNpcs(lp.Character)) do
            if not (S.WallhackTeamNPC ~= false and Utils.isAlly(nil, model)) then
                consider(model, nil, "npc")
            end
        end
    end

    table.sort(targets, function(a, b) return a.dist < b.dist end)

    -- 2) borrar entradas que ya no aplican
    local keep = {}
    for _, t in ipairs(targets) do keep[t.model] = true end
    for model in pairs(entries) do
        if not keep[model] or not model.Parent then destroyEntry(model) end
    end

    -- 3) crear / actualizar
    local parent = getContainer()
    for i, t in ipairs(targets) do
        local e = entries[t.model]
        if not e then
            e = {}
            entries[t.model] = e
        end
        local color = pickColor(t.kind, t.player, t.hum)

        -- Highlight (cercanos) o caja (lejanos)
        if i <= MAX_HIGHLIGHTS then
            if e.box then pcall(function() e.box:Destroy() end); e.box = nil end
            if not e.hl or not e.hl.Parent then
                local hl = Instance.new("Highlight")
                hl.Name = "WH_Highlight"
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Adornee = t.model
                hl.Parent = parent
                e.hl = hl
            end
            e.hl.Adornee = t.model
            e.hl.FillColor = color
            e.hl.FillTransparency = fillT
            e.hl.OutlineColor = color
            e.hl.OutlineTransparency = 0
        else
            if e.hl then pcall(function() e.hl:Destroy() end); e.hl = nil end
            if not e.box or not e.box.Parent then
                local box = Instance.new("BoxHandleAdornment")
                box.Name = "WH_Box"
                box.AlwaysOnTop = true
                box.ZIndex = 5
                box.Size = Vector3.new(4, 5.5, 2)
                box.Adornee = t.root
                box.Parent = parent
                e.box = box
            end
            e.box.Adornee = t.root
            e.box.Color3 = color
            e.box.Transparency = math.clamp(fillT, 0.35, 0.9)
        end

        -- Etiqueta
        local wantGui = S.WallhackNames or S.WallhackHealth or S.WallhackDistance
        if wantGui then
            local head = t.model:FindFirstChild("Head") or t.root
            if not e.gui or not e.gui.Parent then e.gui = makeLabelGui(t.model, head) end
            e.gui.Adornee = head
            local nameL = e.gui:FindFirstChild("Name")
            local bar = e.gui:FindFirstChild("BarBack")
            local distL = e.gui:FindFirstChild("Dist")
            if nameL then
                nameL.Visible = S.WallhackNames == true
                nameL.Text = t.player and (t.player.DisplayName ~= "" and t.player.DisplayName or t.player.Name) or t.model.Name
                nameL.TextColor3 = color
            end
            if bar then
                bar.Visible = S.WallhackHealth == true and t.hum ~= nil
                local fill = bar:FindFirstChild("Fill")
                if fill and t.hum then
                    local pct = math.clamp(t.hum.Health / math.max(t.hum.MaxHealth, 1), 0, 1)
                    fill.Size = UDim2.new(pct, 0, 1, 0)
                    fill.BackgroundColor3 = Color3.fromHSV(pct * 0.33, 0.85, 1)
                end
            end
            if distL then
                distL.Visible = S.WallhackDistance == true
                distL.Text = string.format("%d studs", math.floor(t.dist))
            end
        elseif e.gui then
            pcall(function() e.gui:Destroy() end)
            e.gui = nil
        end
    end
end

local function start()
    if heartbeat then return end
    acc = 1
    heartbeat = RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.08 then return end
        acc = 0
        if not S.Wallhack then return end
        local ok, err = pcall(step)
        if not ok and not State.wallhackWarned then
            State.wallhackWarned = true
            warn("[NexOs Wallhack] " .. tostring(err))
        end
    end)
end

local function stop()
    S.Wallhack = false
    clearAll()
end

registerModule("Render", "Wallhack", 440, 50, true, S.Wallhack, function(v)
    S.Wallhack = v
    if v then
        start()
        Utils.notify("Wallhack ON", Color3.fromRGB(50, 195, 75))
    else
        clearAll()
    end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Show Enemies", S.WallhackEnemies, function(v) S.WallhackEnemies = v; saveConfig() end)
    addToggleOption(drawer, "Show Allies (teammates)", S.WallhackAllies, function(v) S.WallhackAllies = v; saveConfig() end)
    addToggleOption(drawer, "Show NPCs / Bots", S.WallhackNPCs, function(v) S.WallhackNPCs = v; saveConfig() end)
    addToggleOption(drawer, "Names", S.WallhackNames, function(v) S.WallhackNames = v; saveConfig() end)
    addToggleOption(drawer, "Health bar", S.WallhackHealth, function(v) S.WallhackHealth = v; saveConfig() end)
    addToggleOption(drawer, "Distance", S.WallhackDistance, function(v) S.WallhackDistance = v; saveConfig() end)
    addSliderOption(drawer, "Fill opacity (%)", 0, 100, S.WallhackFill, function(v) S.WallhackFill = v; saveConfig() end)
    addSliderOption(drawer, "Max distance (studs)", 50, 5000, S.WallhackMaxDist, function(v) S.WallhackMaxDist = v; saveConfig() end)
    addDropdownOption(drawer, "Color mode", COLOR_MODES, table.find(COLOR_MODES, S.WallhackColorMode) or 1, function(_, opt) S.WallhackColorMode = opt; saveConfig() end)
end, false)

if S.Wallhack then start() end
