local VH = _G.VoidHub
local Services, State, S, UI = VH.Services, VH.State, VH.State.S, VH.UI
local Workspace, RunService = Services.Workspace, Services.RunService
local Players = Services.Players or game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local registerModule, saveConfig = UI.registerModule, VH.Config.saveConfig

-- This ESP intentionally tracks only objects explicitly tagged by the experience
-- developer with "NexOS_Trackable". It does not scan arbitrary hidden loot.
local TAG = "NexOS_Trackable"
local tags, conns, folder = {}, {}, nil
local maxDistance = tonumber(S.ItemsESPMaxDistance) or 1500
local categoryFilter = S.ItemsESPFilter or "All"
local updateClock = 0

local categories = {
    Chest = { color = Color3.fromRGB(244, 181, 72), icon = "▣" },
    Coin = { color = Color3.fromRGB(255, 220, 70), icon = "●" },
    Gem = { color = Color3.fromRGB(100, 210, 255), icon = "◆" },
    Item = { color = Color3.fromRGB(175, 145, 255), icon = "✦" },
}
local function root()
    local player = Players.LocalPlayer
    local character = player and player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end
local function targetPart(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    end
end
local function categoryOf(obj)
    local value = tostring(obj:GetAttribute("NexOSItemCategory") or obj:GetAttribute("ItemCategory") or "Item")
    value = value:sub(1, 1):upper() .. value:sub(2):lower()
    if value == "Chests" then value = "Chest" end
    if value == "Coins" then value = "Coin" end
    if value == "Gems" then value = "Gem" end
    if not categories[value] then value = "Item" end
    return value
end
local function clear()
    for _, connection in ipairs(conns) do pcall(function() connection:Disconnect() end) end
    table.clear(conns)
    for obj, data in pairs(tags) do
        pcall(function() data.gui:Destroy() end)
        tags[obj] = nil
    end
    if folder then pcall(function() folder:Destroy() end) end
    folder = nil
end
local function add(obj)
    if not folder or tags[obj] or not obj or not obj.Parent then return end
    if not CollectionService:HasTag(obj, TAG) then return end
    local part = targetPart(obj)
    if not part then return end

    local category = categoryOf(obj)
    local style = categories[category]
    local gui = Instance.new("BillboardGui")
    gui.Name = "NexOS_ItemCard"
    gui.Adornee = part
    gui.Size = UDim2.fromOffset(174, 48)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = maxDistance
    gui.Parent = folder

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundColor3 = Color3.fromRGB(15, 18, 27)
    card.BackgroundTransparency = 0.24
    card.BorderSizePixel = 0
    card.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color = style.color
    stroke.Transparency = 0.2
    stroke.Thickness = 1.15
    stroke.Parent = card

    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 3, 1, -12)
    accent.Position = UDim2.fromOffset(6, 6)
    accent.BackgroundColor3 = style.color
    accent.BorderSizePixel = 0
    accent.Parent = card
    Instance.new("UICorner", accent).CornerRadius = UDim.new(1, 0)

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(15, 5)
    title.Size = UDim2.new(1, -21, 0, 21)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.TextColor3 = Color3.fromRGB(245, 247, 255)
    title.Text = style.icon .. "  " .. obj.Name
    title.Parent = card

    local distance = Instance.new("TextLabel")
    distance.Name = "Distance"
    distance.BackgroundTransparency = 1
    distance.Position = UDim2.fromOffset(15, 25)
    distance.Size = UDim2.new(1, -21, 0, 16)
    distance.Font = Enum.Font.GothamMedium
    distance.TextSize = 10
    distance.TextXAlignment = Enum.TextXAlignment.Left
    distance.TextColor3 = style.color
    distance.Text = category .. "  ·  -- studs"
    distance.Parent = card

    tags[obj] = { gui = gui, distance = distance, part = part, category = category, style = style }
end
local function refreshVisibility()
    for _, data in pairs(tags) do
        data.gui.Enabled = categoryFilter == "All" or data.category == categoryFilter
        data.gui.MaxDistance = maxDistance
    end
end
local function start()
    clear()
    local player = Players.LocalPlayer
    local parent = player and player:FindFirstChildOfClass("PlayerGui")
    if not parent then return end
    folder = Instance.new("Folder")
    folder.Name = "NexOS_ItemESP"
    folder.Parent = parent

    for _, obj in ipairs(CollectionService:GetTagged(TAG)) do add(obj) end
    table.insert(conns, CollectionService:GetInstanceAddedSignal(TAG):Connect(function(obj)
        task.defer(add, obj)
    end))
    table.insert(conns, CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(obj)
        local data = tags[obj]
        if data then pcall(function() data.gui:Destroy() end); tags[obj] = nil end
    end))
    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        updateClock += dt
        if updateClock < 0.2 then return end
        updateClock = 0
        local hrp = root()
        if not hrp then return end
        for obj, data in pairs(tags) do
            if not obj.Parent or not data.part.Parent then
                pcall(function() data.gui:Destroy() end)
                tags[obj] = nil
            else
                local dist = (hrp.Position - data.part.Position).Magnitude
                data.gui.Enabled = dist <= maxDistance and (categoryFilter == "All" or data.category == categoryFilter)
                data.distance.Text = string.format("%s  ·  %.0f studs", data.category, dist)
            end
        end
    end))
    refreshVisibility()
end

registerModule("Render", "Items ESP", 470, 50, true, S.ItemsESP == true, function(v)
    S.ItemsESP = v
    if v then start() else clear() end
    saveConfig()
end, function(drawer)
    UI.addInfoRowOption(drawer, 'Solo muestra objetos marcados por el juego con la etiqueta "NexOS_Trackable".')
    UI.addTextboxOption(drawer, "Maximum distance (studs)", "1500", function(value)
        local parsed = tonumber(value)
        if parsed and parsed > 0 then
            maxDistance = math.clamp(parsed, 25, 10000)
            S.ItemsESPMaxDistance = maxDistance
            refreshVisibility()
            saveConfig()
        end
    end, tostring(maxDistance))
    UI.addDropdownOption(drawer, "Item category", {"All", "Chest", "Coin", "Gem", "Item"}, 1, function(_, value)
        categoryFilter = value
        S.ItemsESPFilter = value
        refreshVisibility()
        saveConfig()
    end)
end)
