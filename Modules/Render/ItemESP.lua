local VH = _G.VoidHub
local Services, State, S, UI = VH.Services, VH.State, VH.State.S, VH.UI
local Workspace, RunService = Services.Workspace, Services.RunService
local registerModule, saveConfig = UI.registerModule, VH.Config.saveConfig
local tags, conns, folder = {}, {}, nil
local keywords = {"chest","coin","gem","money","cash","crate","treasure","reward","token","gold","diamond","orb","loot","chest","key","caja","moneda"}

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
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.Adornee, gui.Size = "NexOS_ItemTag", part, UDim2.fromOffset(150, 34)
    gui.StudsOffsetWorldSpace, gui.AlwaysOnTop = Vector3.new(0, 2.2, 0), true
    gui.Parent = folder
    local label = Instance.new("TextLabel")
    label.BackgroundColor3, label.BackgroundTransparency = Color3.fromRGB(12, 14, 19), 0.12
    label.BorderSizePixel, label.Size = 0, UDim2.fromScale(1, 1)
    label.Font, label.TextSize, label.TextColor3 = Enum.Font.GothamBold, 11, Color3.fromRGB(245, 225, 150)
    label.Text = "◆ " .. obj.Name
    label.Parent = gui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 5); corner.Parent = label
    tags[obj] = { gui = gui, label = label, part = part }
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
                data.label.Text = string.format("◆ %s  [%dm]", obj.Name, math.floor(dist + 0.5))
            end
        end
    end))
end
registerModule("Render", "Items ESP", 470, 50, true, S.ItemsESP == true, function(v)
    S.ItemsESP = v
    if v then start() else clear() end
    saveConfig()
end)
