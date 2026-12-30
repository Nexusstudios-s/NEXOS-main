-- NexOs Items ESP: marca cofres, monedas, gemas y objetos del mapa con una tarjeta glass:
-- nombre, categoria, distancia en studs, colores por categoria, filtros, distancia maxima
-- y actualizacion automatica (objetos nuevos aparecen solos).
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local Workspace = Services.Workspace
local RunService = Services.RunService
local Players = game:GetService("Players")
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("ItemsESPChests", true); default("ItemsESPCoins", true); default("ItemsESPGems", true)
default("ItemsESPOthers", true); default("ItemsESPMaxDistance", 800); default("ItemsESPNameFilter", "")
default("ItemsESPCustom", ""); default("ItemsESPMaxTags", 120); default("ItemsESPCompact", false)
default("ItemsESPHighlight", false); default("ItemsESPAuto", true)

local CATEGORY = {
    Chest  = { label = "Cofre",   color = Color3.fromRGB(255, 160, 64),  icon = "▣", keys = { "chest", "crate", "treasure", "loot", "caja", "cofre", "strongbox", "safe" } },
    Coin   = { label = "Moneda",  color = Color3.fromRGB(255, 215, 64),  icon = "●", keys = { "coin", "money", "cash", "gold", "token", "moneda", "dollar", "buck" } },
    Gem    = { label = "Gema",    color = Color3.fromRGB(80, 210, 255),  icon = "◆", keys = { "gem", "diamond", "crystal", "ruby", "emerald", "gema", "shard", "orb" } },
    Item   = { label = "Objeto",  color = Color3.fromRGB(186, 140, 255), icon = "✦", keys = { "key", "llave", "reward", "present", "gift", "egg", "fruit", "ore", "pickup", "drop", "ticket", "star", "candy", "heart", "powerup", "potion" } },
    Custom = { label = "Custom",  color = Color3.fromRGB(110, 235, 150), icon = "★", keys = {} },
}
local ORDER = { "Chest", "Coin", "Gem", "Item", "Custom" }

local tags = {}          -- [instance] = { gui, name, dist, part, category, hl }
local pendingAdd = {}
local folder, conns, scanning = nil, {}, false
local countRow = nil
local lastScan = 0

-- ---------------------------------------------------------------- utilidades
local function parentGui()
    local p = Services.CoreGui
    pcall(function() if gethui then p = gethui() end end)
    return p
end

local function customKeys()
    local out = {}
    for w in tostring(S.ItemsESPCustom or ""):gmatch("[^,]+") do
        w = w:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then out[#out + 1] = w end
    end
    return out
end

local function categoryOf(name)
    local lower = name:lower()
    for _, w in ipairs(customKeys()) do
        if lower:find(w, 1, true) then return "Custom" end
    end
    for _, cat in ipairs({ "Chest", "Coin", "Gem", "Item" }) do
        for _, key in ipairs(CATEGORY[cat].keys) do
            if lower:find(key, 1, true) then return cat end
        end
    end
    return nil
end

local function pretty(raw)
    local n = tostring(raw)
    n = n:gsub("[_%-%.]+", " ")
    n = n:gsub("(%l)(%u)", "%1 %2")
    n = n:gsub("%s*%d+$", "")
    n = n:gsub("^%s+", ""):gsub("%s+$", "")
    if n == "" then n = tostring(raw) end
    return n:sub(1, 1):upper() .. n:sub(2)
end

local function targetPart(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true) end
end

local function insideCharacter(obj)
    local m = obj:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return true end
        m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function hasTaggedAncestor(obj)
    local p = obj.Parent
    while p and p ~= Workspace do
        if tags[p] then return true end
        p = p.Parent
    end
    return false
end

local function categoryEnabled(cat)
    if cat == "Chest" then return S.ItemsESPChests ~= false end
    if cat == "Coin" then return S.ItemsESPCoins ~= false end
    if cat == "Gem" then return S.ItemsESPGems ~= false end
    if cat == "Item" then return S.ItemsESPOthers ~= false end
    return true
end

-- ---------------------------------------------------------------- tarjeta
local function buildCard(part, cat, displayName)
    local info = CATEGORY[cat]
    local compact = S.ItemsESPCompact == true
    local gui = Instance.new("BillboardGui")
    gui.Name = "NexOsItemTag"
    gui.Adornee = part
    gui.AlwaysOnTop = true
    gui.LightInfluence = 0
    gui.ResetOnSpawn = false
    gui.MaxDistance = 1e5
    gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
    gui.Size = compact and UDim2.fromOffset(150, 24) or UDim2.fromOffset(190, 50)
    gui.Parent = folder

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
    card.BackgroundTransparency = 0.46
    card.BorderSizePixel = 0
    card.Parent = gui
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, compact and 8 or 13)
    local stroke = Instance.new("UIStroke", card)
    stroke.Color = info.color; stroke.Transparency = 0.42; stroke.Thickness = 1.2
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local sheen = Instance.new("UIGradient", card)
    sheen.Rotation = 100
    sheen.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.0), NumberSequenceKeypoint.new(0.55, 0.35), NumberSequenceKeypoint.new(1, 0.6),
    })
    sheen.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 160, 190))

    local refs = { gui = gui, card = card, stroke = stroke }

    if compact then
        local line = Instance.new("TextLabel", card)
        line.BackgroundTransparency = 1; line.Size = UDim2.new(1, -12, 1, 0); line.Position = UDim2.fromOffset(6, 0)
        line.Font = Enum.Font.GothamBold; line.TextSize = 12; line.TextColor3 = Color3.new(1, 1, 1)
        line.TextXAlignment = Enum.TextXAlignment.Center; line.TextTruncate = Enum.TextTruncate.AtEnd
        line.Text = displayName
        refs.dist = line; refs.compactName = displayName
        return refs
    end

    -- icono en circulo de color translucido
    local badge = Instance.new("Frame", card)
    badge.Size = UDim2.fromOffset(32, 32); badge.Position = UDim2.fromOffset(9, 9)
    badge.BackgroundColor3 = info.color; badge.BackgroundTransparency = 0.7; badge.BorderSizePixel = 0
    Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)
    local bs = Instance.new("UIStroke", badge); bs.Color = info.color; bs.Transparency = 0.35; bs.Thickness = 1
    local ic = Instance.new("TextLabel", badge)
    ic.BackgroundTransparency = 1; ic.Size = UDim2.fromScale(1, 1); ic.Font = Enum.Font.GothamBold
    ic.TextSize = 16; ic.TextColor3 = info.color; ic.Text = info.icon

    local nameL = Instance.new("TextLabel", card)
    nameL.BackgroundTransparency = 1; nameL.Position = UDim2.fromOffset(50, 6); nameL.Size = UDim2.new(1, -92, 0, 20)
    nameL.Font = Enum.Font.GothamBold; nameL.TextSize = 13; nameL.TextColor3 = Color3.fromRGB(250, 251, 255)
    nameL.TextXAlignment = Enum.TextXAlignment.Left; nameL.TextTruncate = Enum.TextTruncate.AtEnd
    nameL.Text = displayName

    local catL = Instance.new("TextLabel", card)
    catL.BackgroundTransparency = 1; catL.Position = UDim2.fromOffset(50, 26); catL.Size = UDim2.new(1, -92, 0, 16)
    catL.Font = Enum.Font.GothamMedium; catL.TextSize = 11; catL.TextColor3 = info.color
    catL.TextXAlignment = Enum.TextXAlignment.Left; catL.Text = info.label

    local pill = Instance.new("Frame", card)
    pill.AnchorPoint = Vector2.new(1, 0.5); pill.Position = UDim2.new(1, -8, 0.5, 0)
    pill.Size = UDim2.fromOffset(66, 24); pill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    pill.BackgroundTransparency = 0.88; pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    local dist = Instance.new("TextLabel", pill)
    dist.BackgroundTransparency = 1; dist.Size = UDim2.fromScale(1, 1); dist.Font = Enum.Font.GothamBold
    dist.TextSize = 12; dist.TextColor3 = Color3.fromRGB(240, 244, 255); dist.Text = "…"
    refs.dist = dist
    return refs
end

local function addTag(obj, cat, part, displayName)
    local refs = buildCard(part, cat, displayName)
    refs.part, refs.category, refs.name = part, cat, displayName
    if S.ItemsESPHighlight then
        local hl = Instance.new("Highlight")
        hl.Name = "NexOsItemHL"; hl.Adornee = obj:IsA("Model") and obj or part
        hl.FillTransparency = 1; hl.OutlineTransparency = 0.15; hl.OutlineColor = CATEGORY[cat].color
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = folder
        refs.hl = hl
    end
    tags[obj] = refs
end

local function removeTag(obj)
    local t = tags[obj]; tags[obj] = nil
    if not t then return end
    pcall(function() t.gui:Destroy() end)
    pcall(function() if t.hl then t.hl:Destroy() end end)
end

local function considerObject(obj)
    if not folder or tags[obj] or not obj.Parent then return end
    local rawName
    local cat
    local part
    if obj:IsA("ProximityPrompt") then
        local text = (obj.ObjectText ~= "" and obj.ObjectText) or obj.ActionText or ""
        cat = categoryOf(text) or categoryOf(obj.Parent and obj.Parent.Name or "")
        if not cat then return end
        local holder = obj.Parent
        if holder and holder:IsA("Attachment") then holder = holder.Parent end
        if not holder or tags[holder] then return end
        part = targetPart(holder) or (holder:IsA("BasePart") and holder)
        rawName = (text ~= "" and text) or holder.Name
        obj = holder
        if tags[obj] then return end
    elseif obj:IsA("Model") or obj:IsA("BasePart") then
        cat = categoryOf(obj.Name)
        if not cat then return end
        if hasTaggedAncestor(obj) then return end
        part = targetPart(obj)
        rawName = obj.Name
    else
        return
    end
    if not part or insideCharacter(obj) then return end
    -- si es un modelo, limpia las etiquetas de sus partes
    if obj:IsA("Model") then
        for inst in pairs(tags) do
            if inst ~= obj and typeof(inst) == "Instance" and inst:IsDescendantOf(obj) then removeTag(inst) end
        end
    end
    addTag(obj, cat, part, pretty(rawName))
end

-- ---------------------------------------------------------------- escaneo
local function fullScan()
    if scanning or not folder then return end
    scanning = true
    lastScan = os.clock()
    task.spawn(function()
        local n = 0
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if not folder then break end
            considerObject(obj)
            n = n + 1
            if n % 2500 == 0 then task.wait() end
        end
        scanning = false
    end)
end

local function rebuildAll()
    for obj in pairs(table.clone(tags)) do removeTag(obj) end
    fullScan()
end

local function clearAll()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    for obj in pairs(table.clone(tags)) do removeTag(obj) end
    table.clear(pendingAdd)
    if folder then pcall(function() folder:Destroy() end) end
    folder = nil
end

local function start()
    clearAll()
    folder = Instance.new("Folder"); folder.Name = "NexOsItemESP"; folder.Parent = parentGui()
    fullScan()
    table.insert(conns, Workspace.DescendantAdded:Connect(function(obj)
        if S.ItemsESPAuto == false then return end
        if obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("ProximityPrompt") then pendingAdd[#pendingAdd + 1] = obj end
    end))
    local acc, acc2 = 0, 0
    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        -- procesa los objetos nuevos por lotes
        if #pendingAdd > 0 then
            for _ = 1, math.min(#pendingAdd, 60) do
                local o = table.remove(pendingAdd, 1)
                if o and o.Parent then pcall(considerObject, o) end
            end
        end
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        acc2 = acc2 + 0.1
        if acc2 >= 20 and S.ItemsESPAuto ~= false then acc2 = 0; fullScan() end   -- red de seguridad
        local hrp = Utils.getHRP()
        if not hrp then return end
        local maxD = tonumber(S.ItemsESPMaxDistance) or 800
        local hidden = State.PhotoModeActive == true
        local filter = tostring(S.ItemsESPNameFilter or ""):lower()
        local visible = {}
        for obj, t in pairs(tags) do
            if not obj.Parent or not t.part.Parent then
                removeTag(obj)
            else
                local d = (hrp.Position - t.part.Position).Magnitude
                if not hidden and d <= maxD and categoryEnabled(t.category)
                    and (filter == "" or t.name:lower():find(filter, 1, true)) then
                    visible[#visible + 1] = { t, d }
                else
                    t.gui.Enabled = false
                    if t.hl then t.hl.Enabled = false end
                end
            end
        end
        table.sort(visible, function(a, b) return a[2] < b[2] end)
        local limit = tonumber(S.ItemsESPMaxTags) or 120
        for i, v in ipairs(visible) do
            local t, d = v[1], v[2]
            local show = i <= limit
            t.gui.Enabled = show
            if t.hl then t.hl.Enabled = show and i <= 28 end
            if show then
                local txt = string.format("%d studs", d)
                if t.compactName then txt = string.format("%s · %dm", t.compactName, d) end
                if t.dist.Text ~= txt then t.dist.Text = txt end
                -- se desvanece suavemente al acercarse al limite de distancia
                local fade = math.clamp((d / maxD - 0.6) / 0.4, 0, 1)
                t.card.BackgroundTransparency = 0.46 + fade * 0.4
                t.stroke.Transparency = 0.42 + fade * 0.5
            end
        end
        if countRow then countRow:SetValue(tostring(#visible) .. " visibles / " .. tostring((function() local c = 0 for _ in pairs(tags) do c = c + 1 end return c end)()) .. " detectados") end
    end))
end

-- ---------------------------------------------------------------- UI
UI.registerModule("Render", "Items ESP", 470, 50, true, S.ItemsESP == true, function(v)
    S.ItemsESP = v
    if v then start() else clearAll() end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "CATEGORIAS")
    UI.addToggleOption(drawer, "Cofres", S.ItemsESPChests ~= false, function(v) S.ItemsESPChests = v; saveConfig() end)
    UI.addToggleOption(drawer, "Monedas", S.ItemsESPCoins ~= false, function(v) S.ItemsESPCoins = v; saveConfig() end)
    UI.addToggleOption(drawer, "Gemas", S.ItemsESPGems ~= false, function(v) S.ItemsESPGems = v; saveConfig() end)
    UI.addToggleOption(drawer, "Objetos (llaves, huevos, regalos...)", S.ItemsESPOthers ~= false, function(v) S.ItemsESPOthers = v; saveConfig() end)
    UI.addSectionHeader(drawer, "FILTROS")
    UI.addSliderOption(drawer, "Distancia maxima (studs)", 50, 5000, math.clamp(tonumber(S.ItemsESPMaxDistance) or 800, 50, 5000), function(v)
        S.ItemsESPMaxDistance = v; saveConfig()
    end)
    UI.addSliderOption(drawer, "Max. tarjetas a la vez", 20, 300, math.clamp(tonumber(S.ItemsESPMaxTags) or 120, 20, 300), function(v)
        S.ItemsESPMaxTags = v; saveConfig()
    end)
    UI.addTextboxOption(drawer, "Nombre contiene (opcional)", "vacio = todos", function(v) S.ItemsESPNameFilter = tostring(v or ""); saveConfig() end, S.ItemsESPNameFilter or "")
    UI.addTextboxOption(drawer, "Palabras extra (coma)", "ej: boss, orbe, caja", function(v)
        S.ItemsESPCustom = tostring(v or ""); saveConfig()
        if S.ItemsESP then rebuildAll() end
    end, S.ItemsESPCustom or "")
    UI.addSectionHeader(drawer, "ESTILO")
    UI.addToggleOption(drawer, "Tarjeta compacta (solo texto)", S.ItemsESPCompact == true, function(v)
        S.ItemsESPCompact = v; saveConfig(); if S.ItemsESP then rebuildAll() end
    end)
    UI.addToggleOption(drawer, "Contorno (Highlight) en los mas cercanos", S.ItemsESPHighlight == true, function(v)
        S.ItemsESPHighlight = v; saveConfig(); if S.ItemsESP then rebuildAll() end
    end)
    UI.addToggleOption(drawer, "Actualizar automaticamente", S.ItemsESPAuto ~= false, function(v) S.ItemsESPAuto = v; saveConfig() end)
    UI.addButtonOption(drawer, "Escanear de nuevo ahora", function() if S.ItemsESP then rebuildAll() end end)
    countRow = UI.addInfoRowOption(drawer, "Estado", "apagado")
end)

Utils.registerCleanup("ItemESP", clearAll)
if S.ItemsESP == true then task.defer(start) end
