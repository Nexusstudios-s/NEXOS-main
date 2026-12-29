local VH = _G.VoidHub
local Services, State, S, UI = VH.Services, VH.State, VH.State.S, VH.UI
local Workspace, RunService = Services.Workspace, Services.RunService
local registerModule, saveConfig = UI.registerModule, VH.Config.saveConfig
local tags, conns, folder = {}, {}, nil
-- Keep the original name-based detection keywords and matching logic intact.
local keywords = {"chest","coin","gem","money","cash","crate","treasure","reward","token","gold","diamond","orb","loot","chest","key","caja","moneda"}

local CATEGORY = {
    Chest = {color = Color3.fromRGB(235, 166, 74), icon = "▣", keys = {"chest", "crate", "treasure", "caja"}},
    Coin = {color = Color3.fromRGB(255, 211, 71), icon = "●", keys = {"coin", "money", "cash", "gold", "token", "moneda"}},
    Gem = {color = Color3.fromRGB(90, 205, 255), icon = "◆", keys = {"gem", "diamond", "orb"}},
    Object = {color = Color3.fromRGB(184, 150, 255), icon = "✦", keys = {}}
}

local function root()
    return Services.LP and Services.LP.Character and Services.LP.Character:FindFirstChild("HumanoidRootPart")
end
local function targetPart(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true) end
end
local function matches(name)
    name = string.lower(name or "")
    for _, key in ipairs(keywords) do if name:find(key, 1, true) then return true end end
    return false
end
local function getCategory(name)
    local lower = string.lower(name or "")
    for category, info in pairs(CATEGORY) do
        for _, key in ipairs(info.keys) do
            if lower:find(key, 1, true) then return category, info end
        end
    end
    return "Object", CATEGORY.Object
end
local function isAllowed(category, distance, name)
    local maxDistance = tonumber(S.ItemsESPMaxDistance) or 1000
    if distance > maxDistance then return false end
    if category == "Chest" and S.ItemsESPChests == false then return false end
    if category == "Coin" and S.ItemsESPCoins == false then return false end
    if category == "Gem" and S.ItemsESPGems == false then return false end
    if category == "Object" and S.ItemsESPOthers == false then return false end
    local filter = string.lower(tostring(S.ItemsESPNameFilter or ""))
    return filter == "" or string.lower(name):find(filter, 1, true) ~= nil
end
local function clear()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if folder then pcall(function() folder:Destroy() end) end
    folder, tags = nil, {}
end
local function add(obj)
    if not folder or tags[obj] or not obj.Parent or not matches(obj.Name) then return end
    local part = targetPart(obj)
    if not part then return end

    local category, info = getCategory(obj.Name)
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.Adornee, gui.Size = "NexOS_ItemTag", part, UDim2.fromOffset(184, 48)
    gui.StudsOffsetWorldSpace, gui.AlwaysOnTop = Vector3.new(0, 2.5, 0), true
    gui.MaxDistance = 100000
    gui.Parent = folder

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundColor3 = Color3.fromRGB(13, 16, 25)
    card.BackgroundTransparency = 0.20
    card.BorderSizePixel = 0
    card.Parent = gui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 9); corner.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color, stroke.Transparency, stroke.Thickness = info.color, 0.22, 1.2
    stroke.Parent = card
    local accent = Instance.new("Frame")
    accent.Size, accent.Position = UDim2.new(0, 3, 1, -12), UDim2.fromOffset(7, 6)
    accent.BackgroundColor3, accent.BorderSizePixel = info.color, 0
    accent.Parent = card
    local ac = Instance.new("UICorner"); ac.CornerRadius = UDim.new(1, 0); ac.Parent = accent

    local title = Instance.new("TextLabel")
    title.Name = "ItemName"
    title.BackgroundTransparency = 1
    title.Position, title.Size = UDim2.fromOffset(17, 5), UDim2.new(1, -23, 0, 19)
    title.Font, title.TextSize = Enum.Font.GothamBold, 12
    title.TextColor3, title.TextXAlignment = Color3.fromRGB(248, 249, 255), Enum.TextXAlignment.Left
    title.TextTruncate, title.Text = Enum.TextTruncate.AtEnd, info.icon .. "  " .. obj.Name
    title.Parent = card

    local detail = Instance.new("TextLabel")
    detail.Name = "Distance"
    detail.BackgroundTransparency = 1
    detail.Position, detail.Size = UDim2.fromOffset(18, 26), UDim2.new(1, -24, 0, 15)
    detail.Font, detail.TextSize = Enum.Font.GothamMedium, 10
    detail.TextColor3, detail.TextXAlignment = info.color, Enum.TextXAlignment.Left
    detail.Text = category .. "  •  calculando..."
    detail.Parent = card

    tags[obj] = {gui = gui, label = detail, part = part, category = category, name = obj.Name}
end
local function start()
    clear()
    local parent = Services.CoreGui
    pcall(function() if gethui then parent = gethui() end end)
    folder = Instance.new("Folder"); folder.Name = "NexOS_ItemESP"; folder.Parent = parent
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then add(obj) end
    end
    table.insert(conns, Workspace.DescendantAdded:Connect(function(obj)
        if obj:IsA("Model") or obj:IsA("BasePart") then task.defer(add, obj) end
    end))
    table.insert(conns, RunService.Heartbeat:Connect(function()
        local hrp = root()
        for obj, data in pairs(tags) do
            if not obj.Parent or not data.part.Parent then
                pcall(function() data.gui:Destroy() end); tags[obj] = nil
            elseif hrp then
                local dist = (hrp.Position - data.part.Position).Magnitude
                local visible = isAllowed(data.category, dist, data.name)
                data.gui.Enabled = visible
                if visible then data.label.Text = string.format("%s  •  %.0f studs", data.category, dist) end
            end
        end
    end))
end

local function populateOptions(drawer)
    UI.addSectionHeader(drawer, "ITEM ESP • DISPLAY FILTERS")
    UI.addToggleOption(drawer, "Chests", S.ItemsESPChests ~= false, function(v) S.ItemsESPChests = v; saveConfig() end)
    UI.addToggleOption(drawer, "Coins", S.ItemsESPCoins ~= false, function(v) S.ItemsESPCoins = v; saveConfig() end)
    UI.addToggleOption(drawer, "Gems", S.ItemsESPGems ~= false, function(v) S.ItemsESPGems = v; saveConfig() end)
    UI.addToggleOption(drawer, "Other detected objects", S.ItemsESPOthers ~= false, function(v) S.ItemsESPOthers = v; saveConfig() end)
    UI.addSliderOption(drawer, "Maximum distance (studs)", 50, 5000, math.clamp(tonumber(S.ItemsESPMaxDistance) or 1000, 50, 5000), function(v)
        S.ItemsESPMaxDistance = v; saveConfig()
    end)
    UI.addTextboxOption(drawer, "Name contains (optional)", "Leave empty to show all", function(v)
        S.ItemsESPNameFilter = v; saveConfig()
    end, S.ItemsESPNameFilter or "")
end

registerModule("Render", "Items ESP", 470, 50, true, S.ItemsESP == true, function(v)
    S.ItemsESP = v
    if v then start() else clear() end
    saveConfig()
end, populateOptions)
