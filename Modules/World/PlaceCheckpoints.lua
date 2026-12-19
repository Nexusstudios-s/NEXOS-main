local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local LP = Services.LP or Players.LocalPlayer
local MarketplaceService = Services.MarketplaceService or game:GetService("MarketplaceService")
local Workspace = Services.Workspace
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config and VH.Config.saveConfig
local saveCheckpoints = VH.Config and VH.Config.saveCheckpoints
local notify = Utils.notify

local LUCIDE = UI.LUCIDE_ICONS or {}
local PALETTE = UI.PALETTE or {
    BgPanel = Color3.fromRGB(7, 7, 10),
    BgSidebar = Color3.fromRGB(5, 5, 8),
    BgSurface = Color3.fromRGB(11, 11, 16),
    BgElevated = Color3.fromRGB(16, 17, 23),
    Border = Color3.fromRGB(26, 27, 36),
    BorderSoft = Color3.fromRGB(19, 20, 28),
    TextMain = Color3.fromRGB(242, 244, 250),
    TextMuted = Color3.fromRGB(165, 170, 188),
    TextDim = Color3.fromRGB(118, 124, 142)
}

local TAG_COLORS = {
    { name = "Purple", hex = "#8D2FC4", col = Color3.fromRGB(141, 47, 196) },
    { name = "Emerald", hex = "#2ECC71", col = Color3.fromRGB(46, 204, 113) },
    { name = "Cyan", hex = "#1ABC9C", col = Color3.fromRGB(26, 188, 156) },
    { name = "Gold", hex = "#F1C40F", col = Color3.fromRGB(241, 196, 15) },
    { name = "Red", hex = "#DA2626", col = Color3.fromRGB(218, 38, 38) },
    { name = "White", hex = "#E6E9F5", col = Color3.fromRGB(230, 233, 245) }
}

local function tr(key, ...)
    local i18n = VH and VH.I18n
    if i18n and i18n.t then return i18n.t(key, ...) end
    return key
end

local function hexToColor3(hex, fallback)
    if UI.parseHexColor and type(hex) == "string" then
        local c = UI.parseHexColor(hex)
        if c then return c end
    end
    return fallback or State.currentThemeColor or Color3.fromRGB(141, 47, 196)
end

local function getGuiParent()
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if get_hidden_gui then
        local ok, hg = pcall(get_hidden_gui)
        if ok and hg then return hg end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local function getAccent()
    return (State and State.currentThemeColor) or Color3.fromRGB(141, 47, 196)
end

local function regTrans(obj, cT, gT)
    if UI.registerTransparencyTarget then
        UI.registerTransparencyTarget(obj, cT, gT)
    elseif obj then
        obj.BackgroundTransparency = cT
    end
end

local function ensureDataSchema()
    if type(S.CheckpointsData) ~= "table" then
        S.CheckpointsData = { places = {}, spawnPlaces = {} }
    end
    if type(S.CheckpointsData.places) ~= "table" then S.CheckpointsData.places = {} end
    if type(S.CheckpointsData.spawnPlaces) ~= "table" then S.CheckpointsData.spawnPlaces = {} end
    return S.CheckpointsData
end

local currentPlaceId = tonumber(game.PlaceId) or 0
local currentPlaceKey = tostring(currentPlaceId)
local cachedPlaceNames = {}

local function parseCoordinates(text)
    local raw = (text or ""):match("^%s*(.-)%s*$")
    if raw:sub(1, 1) == "(" and raw:sub(-1) == ")" then raw = raw:sub(2, -2) end
    if raw:match("^%s*[,;]") or raw:match("[,;]%s*$") or raw:match("[,;]%s*[,;]") then return nil end
    local values = {}
    for token in raw:gmatch("[^,;%s]+") do
        local number = tonumber(token)
        if not number or number ~= number or math.abs(number) == math.huge then return nil end
        table.insert(values, number)
    end
    if #values == 3 then return values[1], values[2], values[3] end
end

local function getPlaceBucket(createIfMissing)
    local root = ensureDataSchema()
    local bucket = root.places[currentPlaceKey]
    if not bucket and createIfMissing then
        bucket = {
            placeId = currentPlaceId,
            placeName = cachedPlaceNames[currentPlaceId] or ("Place " .. currentPlaceKey),
            autoSpawnId = nil,
            autoSpawnEnabled = false,
            checkpoints = {}
        }
        root.places[currentPlaceKey] = bucket
    end
    return bucket
end

local function resolvePlaceNameAsync(pid, onDone)
    pid = tonumber(pid)
    if not pid or pid <= 0 then
        if onDone then onDone("Studio / Local Place") end
        return
    end
    if cachedPlaceNames[pid] then
        if onDone then onDone(cachedPlaceNames[pid]) end
        return
    end
    task.spawn(function()
        local name = "Place " .. tostring(pid)
        pcall(function()
            local info = MarketplaceService:GetProductInfo(pid)
            if info and type(info.Name) == "string" and info.Name ~= "" then
                name = info.Name
            end
        end)
        cachedPlaceNames[pid] = name
        local root = ensureDataSchema()
        if root.places[tostring(pid)] then
            root.places[tostring(pid)].placeName = name
            if saveCheckpoints then pcall(saveCheckpoints) end
        end
        if onDone then pcall(onDone, name) end
    end)
end

local markerFolder = nil
local function clearMarkers()
    if markerFolder and markerFolder.Parent then
        pcall(function() markerFolder:Destroy() end)
    end
    markerFolder = nil
end

local function rebuildWorldMarkers()
    clearMarkers()
    if S.CheckpointShowMarkers == false then return end
    local bucket = getPlaceBucket(false)
    if not bucket or type(bucket.checkpoints) ~= "table" or #bucket.checkpoints == 0 then return end

    markerFolder = Instance.new("Folder")
    markerFolder.Name = "NexOs_CheckpointMarkers"
    markerFolder.Parent = Workspace

    for _, cp in ipairs(bucket.checkpoints) do
        local isAuto = (bucket.autoSpawnId == cp.id)
        local beaconColor = hexToColor3(cp.colorHex, isAuto and Color3.fromRGB(46, 224, 125) or getAccent())

        local beacon = Instance.new("Part")
        beacon.Name = "CP_" .. tostring(cp.id)
        beacon.Shape = Enum.PartType.Cylinder
        beacon.Size = Vector3.new(0.25, 4.2, 4.2)
        beacon.CFrame = CFrame.new(cp.x or 0, (cp.y or 0) - 2.6, cp.z or 0) * CFrame.Angles(0, 0, math.rad(90))
        beacon.Anchored = true; beacon.CanCollide = false; beacon.CanQuery = false; beacon.CanTouch = false
        beacon.Material = Enum.Material.Neon
        beacon.Color = beaconColor
        beacon.Transparency = 0.42
        beacon.Parent = markerFolder

        local bill = Instance.new("BillboardGui")
        bill.Size = UDim2.fromOffset(150, 32)
        bill.StudsOffset = Vector3.new(0, 3.2, 0)
        bill.AlwaysOnTop = true
        bill.Parent = beacon

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.BackgroundTransparency = 0.25
        lbl.BackgroundColor3 = Color3.fromRGB(10, 11, 16)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = beaconColor:Lerp(Color3.fromRGB(255, 255, 255), 0.35)
        lbl.Text = (isAuto and "★ " or "") .. tostring(cp.name or "Checkpoint")
        lbl.Parent = bill
        Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)
        local bst = Instance.new("UIStroke", lbl); bst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; bst.Color = beaconColor; bst.Thickness = 1
    end
end

local function teleportToCheckpoint(cp, silent)
    if not cp then return false end
    local hrp = Utils.getHRP and Utils.getHRP()
    if not hrp then
        if not silent and notify then
            notify("Character HumanoidRootPart not found!", Color3.fromRGB(218, 38, 38))
        end
        return false
    end
    local pos = Vector3.new(tonumber(cp.x) or 0, tonumber(cp.y) or 5, tonumber(cp.z) or 0)
    local yawRad = math.rad(tonumber(cp.yaw) or 0)
    local cf = CFrame.new(pos) * CFrame.Angles(0, yawRad, 0)
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = cf
    end)
    State.S.SavedWaypointCF = cf
    State.waypointPlace = game.PlaceId
    if not silent and notify then
        notify("Teleported to checkpoint: " .. tostring(cp.name or "Point"), Color3.fromRGB(46, 204, 113))
    end
    return true
end

local function captureCurrentCheckpoint(customName)
    local hrp = Utils.getHRP and Utils.getHRP()
    if not hrp then
        if notify then notify("Character not ready to save position!", Color3.fromRGB(218, 38, 38)) end
        return nil
    end
    local bucket = getPlaceBucket(true)
    local idx = #bucket.checkpoints + 1
    local pos = hrp.Position
    local _, yaw = hrp.CFrame:ToOrientation()
    local cp = {
        id = "cp_" .. tostring(os.time()) .. "_" .. tostring(math.random(100, 999)),
        name = (customName and customName ~= "" and customName) or ("Checkpoint #" .. tostring(idx)),
        x = math.round(pos.X * 100) / 100,
        y = math.round(pos.Y * 100) / 100,
        z = math.round(pos.Z * 100) / 100,
        yaw = math.round(math.deg(yaw) * 10) / 10,
        colorHex = "#8D2FC4",
        createdAt = os.date("%Y-%m-%d %H:%M:%S")
    }
    table.insert(bucket.checkpoints, cp)
    if not bucket.autoSpawnId then bucket.autoSpawnId = cp.id end
    if saveCheckpoints then pcall(saveCheckpoints) end
    rebuildWorldMarkers()
    if notify then
        notify(string.format("Saved '%s' (%.1f, %.1f, %.1f) for Place %s", cp.name, cp.x, cp.y, cp.z, currentPlaceKey), Color3.fromRGB(46, 204, 113))
    end
    return cp
end

local function findCheckpointById(bucket, id)
    if not bucket or not id then return nil, nil end
    for i, cp in ipairs(bucket.checkpoints or {}) do
        if cp.id == id then return cp, i end
    end
    return nil, nil
end

local function tryAutoSpawn()
    local bucket = getPlaceBucket(false)
    local enabled = S.CheckpointAutoSpawn or (bucket and bucket.autoSpawnEnabled)
    if not enabled or not bucket or not bucket.autoSpawnId then return false end
    local cp = findCheckpointById(bucket, bucket.autoSpawnId)
    if cp then return teleportToCheckpoint(cp, true) end
    return false
end

local conns = {}
if LP then
    table.insert(conns, LP.CharacterAdded:Connect(function(char)
        if not State.uiRunning then return end
        local bucket = getPlaceBucket(false)
        if S.CheckpointAutoSpawn or (bucket and bucket.autoSpawnEnabled) then
            local hrp = char:WaitForChild("HumanoidRootPart", 5)
            if hrp and State.uiRunning then
                task.wait(0.18)
                if State.uiRunning and LP.Character == char and hrp.Parent then tryAutoSpawn() end
            end
        end
    end))
end

-- ============================================================================
-- NATIVE NexOs-MATCHED PLACE CHECKPOINTS WINDOW + INLINE EDITOR
-- ============================================================================
local gui, mainWin = nil, nil
local activeTab = "Checkpoints" -- "Checkpoints" | "Places"
local editingCheckpointId = nil
local refreshUI = nil

local function makeWindowDraggable(win, handle)
    UI.bindOverlayDrag(win, handle)
    if UI and UI.registerClampTarget then UI.registerClampTarget(win) end
end

local function makeIconImg(parent, iconKey, sizePx, pos, col, z)
    local img = Instance.new("ImageLabel")
    img.Size = UDim2.fromOffset(sizePx, sizePx)
    img.Position = pos
    img.BackgroundTransparency = 1
    img.Image = LUCIDE[iconKey] or LUCIDE.mapPin or ""
    img.ImageColor3 = col or Color3.fromRGB(255, 255, 255)
    img.ScaleType = Enum.ScaleType.Fit
    img.ZIndex = z or 6
    img.Parent = parent
    return img
end

local function buildWindow()
    if gui and gui.Parent then return gui end
    gui = Instance.new("ScreenGui")
    gui.Name = "NexOs_PlaceCheckpointsGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999992
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
    gui.Parent = getGuiParent()

    mainWin = Instance.new("Frame")
    mainWin.Name = "MainFrame"
    mainWin.Size = UDim2.fromOffset(580, 465)
    mainWin.AnchorPoint = Vector2.new(0.5, 0.5)
    mainWin.Position = UDim2.fromScale(0.5, 0.5)
    mainWin.BackgroundColor3 = PALETTE.BgPanel
    regTrans(mainWin, 0.01, 0.22)
    mainWin.BorderSizePixel = 0
    mainWin.ClipsDescendants = true
    mainWin.Visible = false
    mainWin.Active = true
    mainWin.Parent = gui
    mainWin:SetAttribute("MinResizeW", 415); mainWin:SetAttribute("MinResizeH", 235)
    local fit = Instance.new("UIScale", mainWin)
    local function layoutWindow()
        local vp = gui.AbsoluteSize
        if vp.X <= 0 or vp.Y <= 0 then return end
        fit.Scale = math.clamp((vp.X-16)/440, 0.55, 1)
        mainWin.Size = UDim2.fromOffset(math.min(580, (vp.X-16)/fit.Scale), math.min(465, (vp.Y-16)/fit.Scale))
        if mainWin.Visible then UI.clampFrameToViewport(mainWin, false, 1, 0) end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutWindow)
    layoutWindow()
    Instance.new("UICorner", mainWin).CornerRadius = UDim.new(0, 7)
    local winStroke = Instance.new("UIStroke", mainWin)
    winStroke.Color = Color3.fromRGB(38, 38, 46); winStroke.Thickness = 1

    if UI._attachCarbonBg then UI._attachCarbonBg(mainWin, 2, 0.02, 0.24, 26) end
    if UI.attachGalaxyTarget then UI.attachGalaxyTarget(mainWin, 18, 0.25) end

    -- NexOs Native Signature Header
    local isGal = (S.ThemeColor == "Galaxy")
    local galBg = (UI.getGalaxyBgColor and UI.getGalaxyBgColor()) or Color3.fromRGB(10, 11, 16)
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 26)
    header.BackgroundColor3 = isGal and galBg or Color3.fromRGB(255, 255, 255)
    header.BorderSizePixel = 0; header.ClipsDescendants = true; header.ZIndex = 4; header.Parent = mainWin
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 7)

    local fillL = Instance.new("Frame"); fillL.Size = UDim2.new(0, 7, 0, 7); fillL.Position = UDim2.new(0, 0, 1, -7)
    fillL.BackgroundColor3 = isGal and galBg or getAccent(); fillL.BorderSizePixel = 0; fillL.ZIndex = 3; fillL.Parent = header
    local fillR = Instance.new("Frame"); fillR.Size = UDim2.new(0, 7, 0, 7); fillR.Position = UDim2.new(1, -7, 1, -7)
    fillR.BackgroundColor3 = isGal and galBg or (State.currentThemeGradientColor or getAccent()); fillR.BorderSizePixel = 0; fillR.ZIndex = 3; fillR.Parent = header
    if UI.registerThemeHeader then UI.registerThemeHeader(header, fillL, fillR) end

    local hdrSep = Instance.new("Frame"); hdrSep.Size = UDim2.new(1, 0, 0, 1); hdrSep.Position = UDim2.new(0, 0, 1, 0)
    hdrSep.BackgroundColor3 = Color3.fromRGB(38, 38, 46); hdrSep.BorderSizePixel = 0; hdrSep.ZIndex = 5; hdrSep.Parent = header

    makeIconImg(header, "mapPin", 13, UDim2.new(0, 10, 0.5, -6.5), Color3.fromRGB(255, 255, 255), 6)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -66, 1, 0); titleLbl.Position = UDim2.new(0, 28, 0, 0)
    titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 11
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255); titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 6; titleLbl.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 26, 0, 26); closeBtn.Position = UDim2.new(1, -26, 0, 0)
    closeBtn.BackgroundTransparency = 1; closeBtn.AutoButtonColor = false
    closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 11; closeBtn.TextColor3 = Color3.fromRGB(220, 224, 240)
    closeBtn.Text = "X"; closeBtn.ZIndex = 6; closeBtn.Parent = header
    closeBtn.Activated:Connect(function() mainWin.Visible = false end)

    makeWindowDraggable(mainWin, header)
    if UI.createCornerResizeGrip then UI.createCornerResizeGrip(mainWin, 14) end

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 1, -26); body.Position = UDim2.new(0, 0, 0, 26)
    body.BackgroundTransparency = 1; body.ZIndex = 4; body.Parent = mainWin

    -- Top Toolbar (Tabs + AutoSpawn Pill)
    local subHeader = Instance.new("Frame")
    subHeader.Size = UDim2.new(1, -16, 0, 32); subHeader.Position = UDim2.new(0, 8, 0, 8)
    subHeader.BackgroundColor3 = PALETTE.BgSidebar; regTrans(subHeader, 0.36, 0.52)
    subHeader.BorderSizePixel = 0; subHeader.ZIndex = 5; subHeader.Parent = body
    Instance.new("UICorner", subHeader).CornerRadius = UDim.new(0, 6)
    local shStroke = Instance.new("UIStroke", subHeader); shStroke.Color = PALETTE.BorderSoft

    local tabCpBtn = Instance.new("TextButton")
    tabCpBtn.Size = UDim2.new(0.32, -4, 0, 24); tabCpBtn.Position = UDim2.new(0, 4, 0.5, -12)
    tabCpBtn.BorderSizePixel = 0; tabCpBtn.AutoButtonColor = false; tabCpBtn.Font = Enum.Font.GothamBold; tabCpBtn.TextSize = 10
    tabCpBtn.TextColor3 = Color3.fromRGB(255, 255, 255); tabCpBtn.ZIndex = 6; tabCpBtn.Parent = subHeader
    Instance.new("UICorner", tabCpBtn).CornerRadius = UDim.new(0, 5)

    local tabPlacesBtn = Instance.new("TextButton")
    tabPlacesBtn.Size = UDim2.new(0.32, -4, 0, 24); tabPlacesBtn.Position = UDim2.new(0.32, 4, 0.5, -12)
    tabPlacesBtn.BorderSizePixel = 0; tabPlacesBtn.AutoButtonColor = false; tabPlacesBtn.Font = Enum.Font.GothamBold; tabPlacesBtn.TextSize = 10
    tabPlacesBtn.TextColor3 = Color3.fromRGB(255, 255, 255); tabPlacesBtn.ZIndex = 6; tabPlacesBtn.Parent = subHeader
    Instance.new("UICorner", tabPlacesBtn).CornerRadius = UDim.new(0, 5)

    local autoSpawnBtn = Instance.new("TextButton")
    autoSpawnBtn.Size = UDim2.new(0.35, -6, 0, 24); autoSpawnBtn.Position = UDim2.new(0.65, 2, 0.5, -12)
    autoSpawnBtn.BorderSizePixel = 0; autoSpawnBtn.AutoButtonColor = false; autoSpawnBtn.Font = Enum.Font.GothamBold; autoSpawnBtn.TextSize = 10
    autoSpawnBtn.TextColor3 = Color3.fromRGB(255, 255, 255); autoSpawnBtn.ZIndex = 6; autoSpawnBtn.Parent = subHeader
    Instance.new("UICorner", autoSpawnBtn).CornerRadius = UDim.new(0, 5)

    -- Create Bar
    local inputBar = Instance.new("Frame")
    inputBar.Size = UDim2.new(1, -16, 0, 34); inputBar.Position = UDim2.new(0, 8, 0, 46)
    inputBar.BackgroundColor3 = PALETTE.BgSidebar; regTrans(inputBar, 0.36, 0.52)
    inputBar.BorderSizePixel = 0; inputBar.ZIndex = 5; inputBar.Parent = body
    Instance.new("UICorner", inputBar).CornerRadius = UDim.new(0, 6)
    local ibStroke = Instance.new("UIStroke", inputBar); ibStroke.Color = PALETTE.BorderSoft

    local nameInput = Instance.new("TextBox")
    nameInput.Size = UDim2.new(0.42, -6, 0, 24); nameInput.Position = UDim2.new(0, 5, 0.5, -12)
    nameInput.BackgroundColor3 = Color3.fromRGB(16, 17, 24); regTrans(nameInput, 0.14, 0.32)
    nameInput.BorderSizePixel = 0; nameInput.Font = Enum.Font.Gotham; nameInput.TextSize = 10.5
    nameInput.TextColor3 = Color3.fromRGB(255, 255, 255); nameInput.PlaceholderColor3 = PALETTE.TextDim
    nameInput.Text = ""; nameInput.ClearTextOnFocus = false; nameInput.ZIndex = 6; nameInput.Parent = inputBar
    Instance.new("UICorner", nameInput).CornerRadius = UDim.new(0, 4)
    Instance.new("UIPadding", nameInput).PaddingLeft = UDim.new(0, 7)

    local coordsOrIdInput = Instance.new("TextBox")
    coordsOrIdInput.Size = UDim2.new(0.31, -4, 0, 24); coordsOrIdInput.Position = UDim2.new(0.42, 4, 0.5, -12)
    coordsOrIdInput.BackgroundColor3 = Color3.fromRGB(16, 17, 24); regTrans(coordsOrIdInput, 0.14, 0.32)
    coordsOrIdInput.BorderSizePixel = 0; coordsOrIdInput.Font = Enum.Font.Code; coordsOrIdInput.TextSize = 10
    coordsOrIdInput.TextColor3 = Color3.fromRGB(255, 255, 255); coordsOrIdInput.PlaceholderColor3 = PALETTE.TextDim
    coordsOrIdInput.Text = ""; coordsOrIdInput.ClearTextOnFocus = false; coordsOrIdInput.ZIndex = 6; coordsOrIdInput.Parent = inputBar
    Instance.new("UICorner", coordsOrIdInput).CornerRadius = UDim.new(0, 4)
    Instance.new("UIPadding", coordsOrIdInput).PaddingLeft = UDim.new(0, 7)

    local primaryActionBtn = Instance.new("TextButton")
    primaryActionBtn.Size = UDim2.new(0.27, -6, 0, 24); primaryActionBtn.Position = UDim2.new(0.73, 2, 0.5, -12)
    primaryActionBtn.BackgroundColor3 = Color3.fromRGB(42, 145, 86); primaryActionBtn.BorderSizePixel = 0
    primaryActionBtn.AutoButtonColor = false; primaryActionBtn.Font = Enum.Font.GothamBold; primaryActionBtn.TextSize = 10
    primaryActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255); primaryActionBtn.ZIndex = 6; primaryActionBtn.Parent = inputBar
    Instance.new("UICorner", primaryActionBtn).CornerRadius = UDim.new(0, 5)

    local scrollHost = Instance.new("Frame")
    scrollHost.Size = UDim2.new(1, -16, 1, -94); scrollHost.Position = UDim2.new(0, 8, 0, 86)
    scrollHost.BackgroundColor3 = PALETTE.BgPanel; regTrans(scrollHost, 0.28, 0.48)
    scrollHost.BorderSizePixel = 0; scrollHost.ZIndex = 4; scrollHost.Parent = body
    Instance.new("UICorner", scrollHost).CornerRadius = UDim.new(0, 6)
    local scStroke = Instance.new("UIStroke", scrollHost); scStroke.Color = PALETTE.BorderSoft

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -6, 1, -6); scroll.Position = UDim2.new(0, 3, 0, 3)
    scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ZIndex = 5; scroll.Parent = scrollHost
    if UI.styleScrollBar then UI.styleScrollBar(scroll, 4) else scroll.ScrollBarThickness = 4 end
    local ll = Instance.new("UIListLayout", scroll); ll.Padding = UDim.new(0, 5)
    local spad = Instance.new("UIPadding", scroll)
    spad.PaddingTop = UDim.new(0, 5); spad.PaddingBottom = UDim.new(0, 5); spad.PaddingLeft = UDim.new(0, 5); spad.PaddingRight = UDim.new(0, 8)

    local function tintTabs()
        local color = PALETTE.BgElevated:Lerp(getAccent(), 0.2)
        tabCpBtn.BackgroundColor3 = activeTab == "Checkpoints" and color or PALETTE.BgElevated
        tabPlacesBtn.BackgroundColor3 = activeTab == "Places" and color or PALETTE.BgElevated
    end
    if UI.themeToggles then table.insert(UI.themeToggles, function()
        if tabCpBtn.Parent and mainWin and mainWin.Visible then tintTabs() end
    end) end
    local function syncTabsAndBar()
        local accent = getAccent()
        titleLbl.Text = string.format("%s  •  PlaceId: %s", tr("Place Checkpoints"), currentPlaceKey)
        tabCpBtn.Text = tr("Current Place Coords")
        tabPlacesBtn.Text = tr("Spawn Places") .. " (" .. tostring(#ensureDataSchema().spawnPlaces) .. ")"
        tintTabs()

        local bucket = getPlaceBucket(false)
        local isAuto = S.CheckpointAutoSpawn or (bucket and bucket.autoSpawnEnabled)
        autoSpawnBtn.BackgroundColor3 = isAuto and Color3.fromRGB(46, 165, 95) or PALETTE.BgElevated
        autoSpawnBtn.Text = isAuto and "Auto-Spawn: ON" or "Auto-Spawn: OFF"

        if activeTab == "Checkpoints" then
            nameInput.PlaceholderText = "Checkpoint name (optional)..."
            coordsOrIdInput.PlaceholderText = "X, Y, Z (blank = here)"
            primaryActionBtn.Text = "+ " .. tr("Save Checkpoint")
        else
            nameInput.PlaceholderText = "Place label / note..."
            coordsOrIdInput.PlaceholderText = "PlaceId (blank = current)"
            primaryActionBtn.Text = "+ Add Place"
        end
    end

    refreshUI = function()
        syncTabsAndBar()
        for _, ch in ipairs(scroll:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
        end

        if activeTab == "Checkpoints" then
            local bucket = getPlaceBucket(false)
            local list = (bucket and bucket.checkpoints) or {}
            if #list == 0 then
                local empty = Instance.new("TextLabel")
                empty.Size = UDim2.new(1, 0, 0, 44); empty.BackgroundTransparency = 1
                empty.Font = Enum.Font.Gotham; empty.TextSize = 11; empty.TextColor3 = PALETTE.TextDim
                empty.Text = "No checkpoints saved for PlaceId " .. currentPlaceKey .. " yet. Click '+ " .. tr("Save Checkpoint") .. "'!"
                empty.TextWrapped = true; empty.ZIndex = 6; empty.Parent = scroll
                return
            end

            for i, cp in ipairs(list) do
                local isAuto = (bucket.autoSpawnId == cp.id)
                local isEditing = (editingCheckpointId == cp.id)
                local tagCol = hexToColor3(cp.colorHex, isAuto and Color3.fromRGB(46, 204, 113) or getAccent())

                local card = Instance.new("Frame")
                card.Size = UDim2.new(1, 0, 0, isEditing and 146 or 54)
                card.BackgroundColor3 = PALETTE.BgElevated
                regTrans(card, isAuto and 0.16 or 0.28, isAuto and 0.34 or 0.46)
                card.BorderSizePixel = 0; card.ClipsDescendants = true; card.ZIndex = 6; card.Parent = scroll
                Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
                local cStroke = Instance.new("UIStroke", card)
                cStroke.Color = isEditing and PALETTE.Border or PALETTE.BorderSoft
                cStroke.Thickness = (isEditing or isAuto) and 1.3 or 1

                local strip = Instance.new("Frame")
                strip.Size = UDim2.new(0, 3, 0, 36); strip.Position = UDim2.new(0, 5, 0, 9)
                strip.BackgroundColor3 = tagCol; strip.BorderSizePixel = 0; strip.ZIndex = 7; strip.Parent = card
                Instance.new("UICorner", strip).CornerRadius = UDim.new(1, 0)

                local topTxt = Instance.new("TextLabel")
                topTxt.Size = UDim2.new(1, -214, 0, 20); topTxt.Position = UDim2.new(0, 14, 0, 7)
                topTxt.BackgroundTransparency = 1; topTxt.Font = Enum.Font.GothamBold; topTxt.TextSize = 11.5
                topTxt.TextColor3 = PALETTE.TextMain; topTxt.TextXAlignment = Enum.TextXAlignment.Left
                topTxt.TextTruncate = Enum.TextTruncate.AtEnd
                topTxt.Text = (isAuto and "★ " or "") .. tostring(cp.name)
                topTxt.ZIndex = 7; topTxt.Parent = card

                local subTxt = Instance.new("TextLabel")
                subTxt.Size = UDim2.new(1, -214, 0, 18); subTxt.Position = UDim2.new(0, 14, 0, 27)
                subTxt.BackgroundTransparency = 1; subTxt.Font = Enum.Font.Code; subTxt.TextSize = 9.5
                subTxt.TextColor3 = PALETTE.TextMuted; subTxt.TextXAlignment = Enum.TextXAlignment.Left
                subTxt.TextTruncate = Enum.TextTruncate.AtEnd
                subTxt.Text = string.format("XYZ: %.2f, %.2f, %.2f  •  %s", cp.x or 0, cp.y or 0, cp.z or 0, tostring(cp.createdAt or ""))
                subTxt.ZIndex = 7; subTxt.Parent = card

                local function makeRowBtn(txt, iconKey, xOff, w, bg, fn)
                    local b = Instance.new("TextButton")
                    b.Size = UDim2.new(0, w, 0, 26); b.Position = UDim2.new(1, xOff, 0, 14)
                    b.BackgroundColor3 = bg; b.BorderSizePixel = 0; b.AutoButtonColor = false
                    b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.TextColor3 = Color3.fromRGB(255, 255, 255)
                    b.Text = iconKey and "" or txt
                    b.ZIndex = 7; b.Parent = card
                    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
                    if iconKey and LUCIDE[iconKey] then
                        makeIconImg(b, iconKey, 13, UDim2.new(0.5, -6.5, 0.5, -6.5), Color3.fromRGB(255, 255, 255), 8)
                    end
                    b.MouseButton1Click:Connect(fn)
                    return b
                end

                makeRowBtn("TP", nil, -196, 44, Color3.fromRGB(46, 145, 92), function()
                    teleportToCheckpoint(cp, false)
                end)
                makeRowBtn(nil, "edit", -148, 30, isEditing and getAccent() or Color3.fromRGB(48, 86, 152), function()
                    editingCheckpointId = if isEditing then nil else cp.id
                    refreshUI()
                end)
                makeRowBtn(isAuto and "★" or "☆", nil, -114, 30, isAuto and Color3.fromRGB(205, 148, 36) or Color3.fromRGB(40, 44, 60), function()
                    bucket.autoSpawnId = if isAuto then nil else cp.id
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    rebuildWorldMarkers()
                    refreshUI()
                end)
                makeRowBtn("Pos", nil, -80, 40, Color3.fromRGB(36, 110, 145), function()
                    local hrp = Utils.getHRP and Utils.getHRP()
                    if hrp then
                        local pos = hrp.Position; local _, yaw = hrp.CFrame:ToOrientation()
                        cp.x = math.round(pos.X * 100) / 100; cp.y = math.round(pos.Y * 100) / 100; cp.z = math.round(pos.Z * 100) / 100
                        cp.yaw = math.round(math.deg(yaw) * 10) / 10
                        if saveCheckpoints then pcall(saveCheckpoints) end
                        rebuildWorldMarkers(); refreshUI()
                        if notify then notify("Updated checkpoint position!", Color3.fromRGB(80, 180, 255)) end
                    end
                end)
                makeRowBtn(nil, "trash2", -36, 28, Color3.fromRGB(165, 45, 52), function()
                    table.remove(bucket.checkpoints, i)
                    if bucket.autoSpawnId == cp.id then bucket.autoSpawnId = nil end
                    if editingCheckpointId == cp.id then editingCheckpointId = nil end
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    rebuildWorldMarkers(); refreshUI()
                end)

                -- INLINE CUSTOMIZATION & RENAME EDITOR PANEL
                if isEditing then
                    local edPanel = Instance.new("Frame")
                    edPanel.Size = UDim2.new(1, -18, 0, 84); edPanel.Position = UDim2.new(0, 9, 0, 54)
                    edPanel.BackgroundColor3 = PALETTE.BgPanel; regTrans(edPanel, 0.14, 0.34)
                    edPanel.BorderSizePixel = 0; edPanel.ZIndex = 7; edPanel.Parent = card
                    Instance.new("UICorner", edPanel).CornerRadius = UDim.new(0, 5)
                    local est = Instance.new("UIStroke", edPanel); est.Color = PALETTE.Border

                    local edNameBox = Instance.new("TextBox")
                    edNameBox.Size = UDim2.new(0.46, -6, 0, 24); edNameBox.Position = UDim2.new(0, 6, 0, 6)
                    edNameBox.BackgroundColor3 = PALETTE.BgElevated; edNameBox.BorderSizePixel = 0
                    edNameBox.Font = Enum.Font.GothamBold; edNameBox.TextSize = 10.5; edNameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
                    edNameBox.PlaceholderText = "Custom checkpoint name..."
                    edNameBox.Text = tostring(cp.name or "")
                    edNameBox.ClearTextOnFocus = false; edNameBox.ZIndex = 8; edNameBox.Parent = edPanel
                    Instance.new("UICorner", edNameBox).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIPadding", edNameBox).PaddingLeft = UDim.new(0, 6)

                    local edCoordsBox = Instance.new("TextBox")
                    edCoordsBox.Size = UDim2.new(0.54, -6, 0, 24); edCoordsBox.Position = UDim2.new(0.46, 2, 0, 6)
                    edCoordsBox.BackgroundColor3 = PALETTE.BgElevated; edCoordsBox.BorderSizePixel = 0
                    edCoordsBox.Font = Enum.Font.Code; edCoordsBox.TextSize = 10; edCoordsBox.TextColor3 = Color3.fromRGB(220, 235, 255)
                    edCoordsBox.PlaceholderText = "X, Y, Z"
                    edCoordsBox.Text = string.format("%.2f, %.2f, %.2f", cp.x or 0, cp.y or 0, cp.z or 0)
                    edCoordsBox.ClearTextOnFocus = false; edCoordsBox.ZIndex = 8; edCoordsBox.Parent = edPanel
                    Instance.new("UICorner", edCoordsBox).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIPadding", edCoordsBox).PaddingLeft = UDim.new(0, 6)

                    -- Color tag selector row
                    local selectedHex = cp.colorHex or "#8D2FC4"
                    local swatchBtns = {}
                    for cIdx, tInfo in ipairs(TAG_COLORS) do
                        local sw = Instance.new("TextButton")
                        sw.Size = UDim2.fromOffset(18, 18); sw.Position = UDim2.new(0, 8 + (cIdx - 1) * 24, 0, 36)
                        sw.BackgroundColor3 = tInfo.col; sw.BorderSizePixel = 0; sw.Text = ""
                        sw.ZIndex = 8; sw.Parent = edPanel
                        Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
                        local swSt = Instance.new("UIStroke", sw)
                        swSt.Color = Color3.fromRGB(255, 255, 255)
                        swSt.Thickness = (selectedHex == tInfo.hex) and 2 or 0
                        swatchBtns[tInfo.hex] = swSt
                        sw.Activated:Connect(function()
                            selectedHex = tInfo.hex
                            for hx, st in pairs(swatchBtns) do
                                st.Thickness = (hx == selectedHex) and 2 or 0
                            end
                        end)
                    end

                    local useHereBtn = Instance.new("TextButton")
                    useHereBtn.Size = UDim2.new(0, 114, 0, 22); useHereBtn.Position = UDim2.new(0, 162, 0, 34)
                    useHereBtn.BackgroundColor3 = Color3.fromRGB(36, 110, 145); useHereBtn.BorderSizePixel = 0
                    useHereBtn.Font = Enum.Font.GothamBold; useHereBtn.TextSize = 9.5; useHereBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    useHereBtn.Text = tr("Use My Position"); useHereBtn.ZIndex = 8; useHereBtn.Parent = edPanel
                    Instance.new("UICorner", useHereBtn).CornerRadius = UDim.new(0, 4)
                    useHereBtn.Activated:Connect(function()
                        local hrp = Utils.getHRP and Utils.getHRP()
                        if hrp then
                            local p = hrp.Position
                            edCoordsBox.Text = string.format("%.2f, %.2f, %.2f", p.X, p.Y, p.Z)
                        end
                    end)

                    local cancelEdBtn = Instance.new("TextButton")
                    cancelEdBtn.Size = UDim2.new(0, 74, 0, 22); cancelEdBtn.Position = UDim2.new(1, -172, 0, 56)
                    cancelEdBtn.BackgroundColor3 = PALETTE.BgElevated; cancelEdBtn.BorderSizePixel = 0
                    cancelEdBtn.Font = Enum.Font.GothamBold; cancelEdBtn.TextSize = 9.5; cancelEdBtn.TextColor3 = PALETTE.TextMuted
                    cancelEdBtn.Text = tr("Cancel"); cancelEdBtn.ZIndex = 8; cancelEdBtn.Parent = edPanel
                    Instance.new("UICorner", cancelEdBtn).CornerRadius = UDim.new(0, 4)
                    cancelEdBtn.Activated:Connect(function()
                        editingCheckpointId = nil
                        refreshUI()
                    end)

                    local saveEdBtn = Instance.new("TextButton")
                    saveEdBtn.Size = UDim2.new(0, 90, 0, 22); saveEdBtn.Position = UDim2.new(1, -94, 0, 56)
                    saveEdBtn.BackgroundColor3 = Color3.fromRGB(46, 165, 95); saveEdBtn.BorderSizePixel = 0
                    saveEdBtn.Font = Enum.Font.GothamBold; saveEdBtn.TextSize = 9.5; saveEdBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    saveEdBtn.Text = tr("Save Changes"); saveEdBtn.ZIndex = 8; saveEdBtn.Parent = edPanel
                    Instance.new("UICorner", saveEdBtn).CornerRadius = UDim.new(0, 4)
                    saveEdBtn.Activated:Connect(function()
                        local newName = (edNameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                        local x, y, z = parseCoordinates(edCoordsBox.Text)
                        if not x then
                            if notify then notify("Invalid coordinates! Use: X, Y, Z", Color3.fromRGB(218, 98, 84)) end
                            return
                        end
                        if newName ~= "" then cp.name = newName end
                        cp.x, cp.y, cp.z = x, y, z
                        cp.colorHex = selectedHex
                        editingCheckpointId = nil
                        if saveCheckpoints then pcall(saveCheckpoints) end
                        rebuildWorldMarkers()
                        refreshUI()
                        if notify then notify("Checkpoint customized: " .. tostring(cp.name), Color3.fromRGB(46, 204, 113)) end
                    end)
                end
            end
        else
            local root = ensureDataSchema()
            if #root.spawnPlaces == 0 then
                local empty = Instance.new("TextLabel")
                empty.Size = UDim2.new(1, 0, 0, 44); empty.BackgroundTransparency = 1
                empty.Font = Enum.Font.Gotham; empty.TextSize = 11; empty.TextColor3 = PALETTE.TextDim
                empty.Text = "No saved destination places yet. Leave PlaceId blank to save current game, or type a PlaceId above!"
                empty.TextWrapped = true; empty.ZIndex = 6; empty.Parent = scroll
                return
            end

            for i, pEntry in ipairs(root.spawnPlaces) do
                local card = Instance.new("Frame")
                card.Size = UDim2.new(1, 0, 0, 56); card.BackgroundColor3 = PALETTE.BgElevated
                regTrans(card, 0.28, 0.46)
                card.BorderSizePixel = 0; card.ZIndex = 6; card.Parent = scroll
                Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
                local cst = Instance.new("UIStroke", card); cst.Color = PALETTE.BorderSoft

                local icon = Instance.new("ImageLabel")
                icon.Size = UDim2.fromOffset(42, 42); icon.Position = UDim2.new(0, 7, 0.5, -21)
                icon.BackgroundColor3 = PALETTE.BgPanel
                icon.Image = "rbxthumb://type=Asset&id=" .. tostring(pEntry.placeId) .. "&w=150&h=150"
                icon.ScaleType = Enum.ScaleType.Crop; icon.ZIndex = 7; icon.Parent = card
                Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 5)

                local pBucket = root.places[tostring(pEntry.placeId)]
                local cpCount = (pBucket and pBucket.checkpoints and #pBucket.checkpoints) or 0

                local topTxt = Instance.new("TextLabel")
                topTxt.Size = UDim2.new(1, -172, 0, 20); topTxt.Position = UDim2.new(0, 56, 0, 8)
                topTxt.BackgroundTransparency = 1; topTxt.Font = Enum.Font.GothamBold; topTxt.TextSize = 11.5
                topTxt.TextColor3 = PALETTE.TextMain; topTxt.TextXAlignment = Enum.TextXAlignment.Left; topTxt.TextTruncate = Enum.TextTruncate.AtEnd
                topTxt.Text = tostring(pEntry.name or ("Place " .. tostring(pEntry.placeId)))
                topTxt.ZIndex = 7; topTxt.Parent = card

                local subTxt = Instance.new("TextLabel")
                subTxt.Size = UDim2.new(1, -172, 0, 18); subTxt.Position = UDim2.new(0, 56, 0, 28)
                subTxt.BackgroundTransparency = 1; subTxt.Font = Enum.Font.Code; subTxt.TextSize = 9.5
                subTxt.TextColor3 = PALETTE.TextMuted; subTxt.TextXAlignment = Enum.TextXAlignment.Left; subTxt.TextTruncate = Enum.TextTruncate.AtEnd
                subTxt.Text = string.format("PlaceId: %s  •  %d saved coords", tostring(pEntry.placeId), cpCount)
                subTxt.ZIndex = 7; subTxt.Parent = card

                local joinBtn = Instance.new("TextButton")
                joinBtn.Size = UDim2.new(0, 68, 0, 26); joinBtn.Position = UDim2.new(1, -108, 0.5, -13)
                joinBtn.BackgroundColor3 = Color3.fromRGB(46, 145, 92); joinBtn.BorderSizePixel = 0
                joinBtn.Font = Enum.Font.GothamBold; joinBtn.TextSize = 10; joinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                joinBtn.Text = (tonumber(pEntry.placeId) == currentPlaceId) and "Warp" or "Spawn Here"
                joinBtn.ZIndex = 7; joinBtn.Parent = card
                Instance.new("UICorner", joinBtn).CornerRadius = UDim.new(0, 5)
                joinBtn.Activated:Connect(function()
                    local pid = tonumber(pEntry.placeId)
                    if pid == currentPlaceId then
                        if not tryAutoSpawn() and pBucket and pBucket.checkpoints and #pBucket.checkpoints > 0 then
                            teleportToCheckpoint(pBucket.checkpoints[1], false)
                        else
                            notify("Already in this PlaceId!", Color3.fromRGB(80, 180, 255))
                        end
                    elseif pid and pid > 0 then
                        if Utils.teleportToPlace then Utils.teleportToPlace(pid)
                        else
                            if VH and VH.Config and VH.Config.saveTeleportSession then pcall(VH.Config.saveTeleportSession, "checkpoint_fallback", true) end
                            if Utils and Utils.setupAutoReinject then pcall(Utils.setupAutoReinject, true) end
                            pcall(function() Services.TeleportService:Teleport(pid, LP) end)
                        end
                    end
                end)

                local delBtn = Instance.new("TextButton")
                delBtn.Size = UDim2.new(0, 28, 0, 26); delBtn.Position = UDim2.new(1, -36, 0.5, -13)
                delBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 52); delBtn.BorderSizePixel = 0
                delBtn.Text = ""; delBtn.ZIndex = 7; delBtn.Parent = card
                Instance.new("UICorner", delBtn).CornerRadius = UDim.new(0, 5)
                makeIconImg(delBtn, "trash2", 13, UDim2.new(0.5, -6.5, 0.5, -6.5), Color3.fromRGB(255, 255, 255), 8)
                delBtn.Activated:Connect(function()
                    table.remove(root.spawnPlaces, i)
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    refreshUI()
                end)
            end
        end
    end

    tabCpBtn.Activated:Connect(function() activeTab = "Checkpoints"; refreshUI() end)
    tabPlacesBtn.Activated:Connect(function() activeTab = "Places"; refreshUI() end)
    autoSpawnBtn.Activated:Connect(function()
        local bucket = getPlaceBucket(true)
        local nextVal = not (S.CheckpointAutoSpawn or bucket.autoSpawnEnabled)
        S.CheckpointAutoSpawn = nextVal; bucket.autoSpawnEnabled = nextVal
        if saveCheckpoints then pcall(saveCheckpoints) end
        if saveConfig then pcall(saveConfig) end
        syncTabsAndBar()
    end)

    primaryActionBtn.Activated:Connect(function()
        local labelTxt = (nameInput.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        local rawVal = (coordsOrIdInput.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if activeTab == "Checkpoints" then
            if rawVal == "" then
                captureCurrentCheckpoint(labelTxt)
            else
                local x, y, z = parseCoordinates(rawVal)
                if x and y and z then
                    local bucket = getPlaceBucket(true)
                    local cp = {
                        id = "cp_" .. tostring(os.time()) .. "_" .. tostring(math.random(100, 999)),
                        name = (labelTxt ~= "" and labelTxt) or ("Point #" .. tostring(#bucket.checkpoints + 1)),
                        x = tonumber(x), y = tonumber(y), z = tonumber(z), yaw = 0, colorHex = "#8D2FC4",
                        createdAt = os.date("%Y-%m-%d %H:%M:%S")
                    }
                    table.insert(bucket.checkpoints, cp)
                    if not bucket.autoSpawnId then bucket.autoSpawnId = cp.id end
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    rebuildWorldMarkers()
                else
                    if notify then notify("Invalid coordinates! Use: X, Y, Z", Color3.fromRGB(218, 38, 38)) end
                    return
                end
            end
            nameInput.Text = ""; coordsOrIdInput.Text = ""; refreshUI()
        else
            local pid = tonumber(rawVal) or currentPlaceId
            if not pid or pid <= 0 then
                if notify then notify("Enter a valid numeric PlaceId!", Color3.fromRGB(218, 38, 38)) end
                return
            end
            local root = ensureDataSchema()
            for _, p in ipairs(root.spawnPlaces) do
                if tonumber(p.placeId) == pid then
                    if labelTxt ~= "" then p.name = labelTxt end
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    refreshUI(); return
                end
            end
            local entry = {
                placeId = pid,
                name = (labelTxt ~= "" and labelTxt) or (cachedPlaceNames[pid] or ("Place " .. tostring(pid))),
                addedAt = os.date("%Y-%m-%d %H:%M:%S")
            }
            table.insert(root.spawnPlaces, 1, entry)
            if saveCheckpoints then pcall(saveCheckpoints) end
            resolvePlaceNameAsync(pid, function(realName)
                if labelTxt == "" then
                    entry.name = realName
                    if saveCheckpoints then pcall(saveCheckpoints) end
                    if mainWin and mainWin.Visible and refreshUI then refreshUI() end
                end
            end)
            nameInput.Text = ""; coordsOrIdInput.Text = ""; refreshUI()
        end
    end)

    refreshUI()
    return gui
end

local function openCheckpointsWindow()
    local g = buildWindow()
    if not g or not mainWin then return end
    mainWin.Visible = true
    if UI and UI.clampFrameToViewport then UI.clampFrameToViewport(mainWin, false, 1, 0) end
    if refreshUI then refreshUI() end
end

local function cleanupModule()
    clearMarkers()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    if gui and gui.Parent then pcall(function() gui:Destroy() end) end
    gui = nil; mainWin = nil
end

Utils.registerCleanup("PlaceCheckpoints", cleanupModule)
if VH.I18n and VH.I18n.onLanguageChanged then
    VH.I18n.onLanguageChanged(function()
        if mainWin and mainWin.Visible and refreshUI then pcall(refreshUI) end
    end)
end

resolvePlaceNameAsync(currentPlaceId)
rebuildWorldMarkers()
if S.CheckpointAutoSpawn then task.defer(tryAutoSpawn) end

UI.openPlaceCheckpointsWindow = openCheckpointsWindow
UI.saveQuickPlaceCheckpoint = captureCurrentCheckpoint

registerModule("World", "Place Checkpoints", 580, 50, true, S.CheckpointAutoSpawn == true, function(v)
    S.CheckpointAutoSpawn = v
    local bucket = getPlaceBucket(false)
    if bucket then bucket.autoSpawnEnabled = v end
    if saveCheckpoints then pcall(saveCheckpoints) end
    if saveConfig then pcall(saveConfig) end
    if v then
        if tryAutoSpawn() then notify("Auto-Spawned to Place checkpoint!", Color3.fromRGB(50, 195, 75))
        else openCheckpointsWindow() end
    end
    if refreshUI and mainWin and mainWin.Visible then refreshUI() end
end, function(drawer)
    addButtonOption(drawer, "Open Checkpoints Manager", function() openCheckpointsWindow() end)
    addButtonOption(drawer, "Quick Save Here (Current Place)", function()
        captureCurrentCheckpoint("")
        if refreshUI and mainWin and mainWin.Visible then refreshUI() end
    end)
    addButtonOption(drawer, "Teleport to Auto-Spawn Point", function()
        if not tryAutoSpawn() then
            local bucket = getPlaceBucket(false)
            if bucket and bucket.checkpoints and #bucket.checkpoints > 0 then teleportToCheckpoint(bucket.checkpoints[1], false)
            else notify("No checkpoint saved for this Place ID yet!", Color3.fromRGB(241, 196, 15)) end
        end
    end)
    addToggleOption(drawer, "Auto-Spawn on Saved Point", S.CheckpointAutoSpawn == true, function(v)
        S.CheckpointAutoSpawn = v
        local bucket = getPlaceBucket(false); if bucket then bucket.autoSpawnEnabled = v end
        if saveCheckpoints then pcall(saveCheckpoints) end
        if saveConfig then pcall(saveConfig) end
    end)
    addToggleOption(drawer, "Show World Beacon Markers", S.CheckpointShowMarkers ~= false, function(v)
        S.CheckpointShowMarkers = v
        rebuildWorldMarkers()
        if saveConfig then pcall(saveConfig) end
    end)
end, false)
