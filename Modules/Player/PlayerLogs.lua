local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local LP = Services.LP or Players.LocalPlayer
local HttpService = Services.HttpService or game:GetService("HttpService")
local MarketplaceService = Services.MarketplaceService or game:GetService("MarketplaceService")
local UserInputService = Services.UserInputService
local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config and VH.Config.saveConfig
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

local LOG_FOLDER = "NexOs_PlayerLogs"
local LOG_FILE = LOG_FOLDER .. "/playerlogs.json"
local MAX_SESSIONS = 25
local MAX_PLAYERS_PER_SESSION = 200
local FLUSH_DEBOUNCE_SEC = 4.0

local function tr(key, ...)
    local i18n = VH and VH.I18n
    if i18n and i18n.t then return i18n.t(key, ...) end
    return key
end

local function regTrans(obj, cT, gT)
    if UI.registerTransparencyTarget then
        UI.registerTransparencyTarget(obj, cT, gT)
    elseif obj then
        obj.BackgroundTransparency = cT
    end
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

local CURRENT_JOB_ID = (type(game.JobId) == "string" and game.JobId ~= "") and game.JobId or "STUDIO_SESSION"
local CURRENT_GAME_ID = tonumber(game.GameId) or 0
local CURRENT_PLACE_ID = tonumber(game.PlaceId) or 0
local CURRENT_SESSION_ID = tostring(CURRENT_PLACE_ID) .. "_" .. CURRENT_JOB_ID

local storeData = nil
local isDirty = false
local flushScheduled = false
local logConns = {}
local guiConns = {}
local activeSessionPlaceName = "Place " .. tostring(CURRENT_PLACE_ID)

local function ensureFolder()
    pcall(function()
        if makefolder and isfolder and not isfolder(LOG_FOLDER) then makefolder(LOG_FOLDER) end
    end)
end

local function loadStore()
    if storeData then return storeData end
    local decoded = nil
    pcall(function()
        if readfile and isfile and isfile(LOG_FILE) then
            local raw = readfile(LOG_FILE)
            if type(raw) == "string" and #raw > 2 then
                local parsed = HttpService:JSONDecode(raw)
                if type(parsed) == "table" then decoded = parsed end
            end
        end
    end)
    if type(decoded) ~= "table" then decoded = { version = 1, sessions = {} } end
    if type(decoded.sessions) ~= "table" then decoded.sessions = {} end
    storeData = decoded
    return storeData
end

local refreshViewerUI = nil

local function flushJsonToDisk(force)
    if not isDirty and not force then return end
    local data = loadStore()
    ensureFolder()
    local okEnc, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if okEnc and encoded and writefile then
        local okWrite = pcall(writefile, LOG_FILE, encoded)
        if okWrite then isDirty = false end
    end
    if refreshViewerUI then pcall(refreshViewerUI) end
end

local function scheduleDebouncedFlush()
    isDirty = true
    if flushScheduled then return end
    flushScheduled = true
    task.delay(FLUSH_DEBOUNCE_SEC, function()
        flushScheduled = false
        if isDirty then flushJsonToDisk(false) end
    end)
end

local function getOrCreateSession()
    local data = loadStore()
    for i, sess in ipairs(data.sessions) do
        if sess.sessionId == CURRENT_SESSION_ID then
            if i ~= 1 then table.remove(data.sessions, i); table.insert(data.sessions, 1, sess) end
            sess.players = type(sess.players) == "table" and sess.players or {}
            return sess
        end
    end
    local nowStr = os.date("%Y-%m-%d %H:%M:%S")
    local newSess = {
        sessionId = CURRENT_SESSION_ID, jobId = CURRENT_JOB_ID, gameId = CURRENT_GAME_ID,
        placeId = CURRENT_PLACE_ID, placeName = activeSessionPlaceName,
        startedAt = nowStr, updatedAt = nowStr, players = {}
    }
    table.insert(data.sessions, 1, newSess)
    while #data.sessions > MAX_SESSIONS do table.remove(data.sessions) end
    isDirty = true
    return newSess
end

local function buildAvatarUrls(uid)
    uid = tonumber(uid) or 0
    return "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(uid) .. "&width=150&height=150&format=png",
        "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150"
end

local function recordPlayerJoin(player)
    if not S.PlayerLogsEnabled or not player then return end
    local uid = tonumber(player.UserId) or 0
    if uid <= 0 then return end
    local sess = getOrCreateSession()
    local nowStr = os.date("%Y-%m-%d %H:%M:%S")
    local avatarHttp, avatarThumb = buildAvatarUrls(uid)

    local found = nil
    for _, entry in ipairs(sess.players) do
        if tonumber(entry.userId) == uid then found = entry; break end
    end

    if found then
        local changed = false
        if found.username ~= player.Name then found.username = player.Name; changed = true end
        if found.displayName ~= player.DisplayName then found.displayName = player.DisplayName; changed = true end
        if found.status ~= "Online" then found.status = "Online"; changed = true end
        if found.leftAt ~= nil then found.leftAt = nil; changed = true end
        if changed then
            found.lastSeenAt = nowStr; sess.updatedAt = nowStr
            scheduleDebouncedFlush()
        end
        return
    end

    table.insert(sess.players, 1, {
        userId = uid, username = player.Name, displayName = player.DisplayName,
        accountAge = tonumber(player.AccountAge) or 0,
        avatarUrl = avatarHttp, rbxthumb = avatarThumb,
        profileUrl = "https://www.roblox.com/users/" .. tostring(uid) .. "/profile",
        jobId = CURRENT_JOB_ID, gameId = CURRENT_GAME_ID, placeId = CURRENT_PLACE_ID,
        firstSeenAt = nowStr, lastSeenAt = nowStr, leftAt = nil, status = "Online"
    })
    while #sess.players > MAX_PLAYERS_PER_SESSION do table.remove(sess.players) end
    sess.updatedAt = nowStr
    scheduleDebouncedFlush()
end

local function recordPlayerLeave(player)
    if not S.PlayerLogsEnabled or not player then return end
    local uid = tonumber(player.UserId) or 0
    if uid <= 0 then return end
    local sess = getOrCreateSession()
    local nowStr = os.date("%Y-%m-%d %H:%M:%S")
    for _, entry in ipairs(sess.players) do
        if tonumber(entry.userId) == uid then
            if entry.status ~= "Left" then
                entry.status = "Left"; entry.leftAt = nowStr; entry.lastSeenAt = nowStr; sess.updatedAt = nowStr
                scheduleDebouncedFlush()
            end
            break
        end
    end
end

local function stopLogging()
    for _, c in ipairs(logConns) do pcall(function() c:Disconnect() end) end
    logConns = {}
    if isDirty then flushJsonToDisk(true) end
end

local function startLogging()
    stopLogging()
    if not S.PlayerLogsEnabled then return end
    loadStore()
    task.spawn(function()
        pcall(function()
            local info = MarketplaceService:GetProductInfo(CURRENT_PLACE_ID)
            if info and type(info.Name) == "string" and info.Name ~= "" then
                activeSessionPlaceName = info.Name
                local sess = getOrCreateSession()
                if sess.placeName ~= activeSessionPlaceName then sess.placeName = activeSessionPlaceName; isDirty = true end
            end
        end)
    end)
    for _, plr in ipairs(Players:GetPlayers()) do recordPlayerJoin(plr) end
    scheduleDebouncedFlush()
    table.insert(logConns, Players.PlayerAdded:Connect(function(plr)
        if not S.PlayerLogsEnabled or not State.uiRunning then return end
        recordPlayerJoin(plr)
        if refreshViewerUI then pcall(refreshViewerUI) end
    end))
    table.insert(logConns, Players.PlayerRemoving:Connect(function(plr)
        if not S.PlayerLogsEnabled or not State.uiRunning then return end
        recordPlayerLeave(plr)
        if refreshViewerUI then pcall(refreshViewerUI) end
    end))
end

-- ============================================================================
-- NATIVE NexOs-MATCHED PLAYER LOGS VIEWER UI
-- ============================================================================
local viewerGui, viewerWin = nil, nil
local activeViewTab = "Current" -- "Current" | "All" | "JSON"
local searchBoxRef, listHostRef, metaBannerRef = nil, nil, nil
local tabCurrentBtn, tabAllBtn, tabJsonBtn, headerTitleRef = nil, nil, nil, nil

local function makeWinDraggable(win, handle)
    UI.bindOverlayDrag(win, handle)
    if UI and UI.registerClampTarget then UI.registerClampTarget(win) end
end

local function copyString(str, toastMsg)
    local fn = setclipboard or writeclipboard or toclipboard
    if type(fn) == "function" then
        pcall(fn, tostring(str or ""))
        if notify then notify(toastMsg or "Copied to clipboard!", Color3.fromRGB(46, 204, 113)) end
    else
        if notify then notify("Clipboard API unavailable in executor.", Color3.fromRGB(241, 196, 15)) end
    end
end

local function makeIcon(parent, iconKey, sizePx, pos, col, z)
    local img = Instance.new("ImageLabel")
    img.Size = UDim2.fromOffset(sizePx, sizePx); img.Position = pos
    img.BackgroundTransparency = 1; img.Image = LUCIDE[iconKey] or LUCIDE.users or ""
    img.ImageColor3 = col or Color3.fromRGB(255, 255, 255); img.ScaleType = Enum.ScaleType.Fit
    img.ZIndex = z or 6; img.Parent = parent
    return img
end

local function buildViewerGui()
    if viewerGui and viewerGui.Parent then return viewerGui end

    viewerGui = Instance.new("ScreenGui")
    viewerGui.Name = "NexOs_PlayerLogsGui"
    viewerGui.ResetOnSpawn = false
    viewerGui.IgnoreGuiInset = true
    viewerGui.DisplayOrder = 999993
    viewerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() viewerGui.ScreenInsets = Enum.ScreenInsets.None end)
    viewerGui.Parent = getGuiParent()

    viewerWin = Instance.new("Frame")
    viewerWin.Size = UDim2.fromOffset(650, 475)
    viewerWin.AnchorPoint = Vector2.new(0.5, 0.5)
    viewerWin.Position = UDim2.fromScale(0.5, 0.5)
    viewerWin.BackgroundColor3 = PALETTE.BgPanel
    regTrans(viewerWin, 0.01, 0.22)
    viewerWin.BorderSizePixel = 0; viewerWin.ClipsDescendants = true
    viewerWin.Visible = false; viewerWin.Active = true; viewerWin.Parent = viewerGui
    viewerWin:SetAttribute("MinResizeW", 288); viewerWin:SetAttribute("MinResizeH", 235)
    Instance.new("UICorner", viewerWin).CornerRadius = UDim.new(0, 7)
    local winStroke = Instance.new("UIStroke", viewerWin); winStroke.Color = Color3.fromRGB(38, 38, 46); winStroke.Thickness = 1

    if UI._attachCarbonBg then UI._attachCarbonBg(viewerWin, 2, 0.02, 0.24, 26) end
    if UI.attachGalaxyTarget then UI.attachGalaxyTarget(viewerWin, 18, 0.25) end

    local isGal = (S.ThemeColor == "Galaxy")
    local galBg = (UI.getGalaxyBgColor and UI.getGalaxyBgColor()) or Color3.fromRGB(10, 11, 16)
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 26)
    header.BackgroundColor3 = isGal and galBg or Color3.fromRGB(255, 255, 255)
    header.BorderSizePixel = 0; header.ClipsDescendants = true; header.ZIndex = 4; header.Parent = viewerWin
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 7)

    local fillL = Instance.new("Frame"); fillL.Size = UDim2.new(0, 7, 0, 7); fillL.Position = UDim2.new(0, 0, 1, -7)
    fillL.BackgroundColor3 = isGal and galBg or getAccent(); fillL.BorderSizePixel = 0; fillL.ZIndex = 3; fillL.Parent = header
    local fillR = Instance.new("Frame"); fillR.Size = UDim2.new(0, 7, 0, 7); fillR.Position = UDim2.new(1, -7, 1, -7)
    fillR.BackgroundColor3 = isGal and galBg or (State.currentThemeGradientColor or getAccent()); fillR.BorderSizePixel = 0; fillR.ZIndex = 3; fillR.Parent = header
    if UI.registerThemeHeader then UI.registerThemeHeader(header, fillL, fillR) end

    local hdrSep = Instance.new("Frame"); hdrSep.Size = UDim2.new(1, 0, 0, 1); hdrSep.Position = UDim2.new(0, 0, 1, 0)
    hdrSep.BackgroundColor3 = Color3.fromRGB(38, 38, 46); hdrSep.BorderSizePixel = 0; hdrSep.ZIndex = 5; hdrSep.Parent = header

    makeIcon(header, "users", 13, UDim2.new(0, 10, 0.5, -6.5), Color3.fromRGB(255, 255, 255), 6)

    headerTitleRef = Instance.new("TextLabel")
    headerTitleRef.Size = UDim2.new(1, -66, 1, 0); headerTitleRef.Position = UDim2.new(0, 28, 0, 0)
    headerTitleRef.BackgroundTransparency = 1; headerTitleRef.Font = Enum.Font.GothamBold; headerTitleRef.TextSize = 11
    headerTitleRef.TextColor3 = Color3.fromRGB(255, 255, 255); headerTitleRef.TextXAlignment = Enum.TextXAlignment.Left
    headerTitleRef.ZIndex = 6; headerTitleRef.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 26, 0, 26); closeBtn.Position = UDim2.new(1, -26, 0, 0)
    closeBtn.BackgroundTransparency = 1; closeBtn.AutoButtonColor = false
    closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 11; closeBtn.TextColor3 = Color3.fromRGB(220, 224, 240)
    closeBtn.Text = "X"; closeBtn.ZIndex = 6; closeBtn.Parent = header
    closeBtn.Activated:Connect(function() viewerWin.Visible = false end)

    makeWinDraggable(viewerWin, header)
    if UI.createCornerResizeGrip then UI.createCornerResizeGrip(viewerWin, 14) end

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 1, -26); body.Position = UDim2.new(0, 0, 0, 26)
    body.BackgroundTransparency = 1; body.ZIndex = 4; body.Parent = viewerWin

    local metaRow = Instance.new("Frame")
    metaRow.Size = UDim2.new(1, -16, 0, 22); metaRow.Position = UDim2.new(0, 8, 0, 6)
    metaRow.BackgroundColor3 = PALETTE.BgSidebar; regTrans(metaRow, 0.36, 0.52)
    metaRow.BorderSizePixel = 0; metaRow.ZIndex = 5; metaRow.Parent = body
    Instance.new("UICorner", metaRow).CornerRadius = UDim.new(0, 5)
    local mrStroke = Instance.new("UIStroke", metaRow); mrStroke.Color = PALETTE.BorderSoft

    metaBannerRef = Instance.new("TextLabel")
    metaBannerRef.Size = UDim2.new(1, -14, 1, 0); metaBannerRef.Position = UDim2.new(0, 7, 0, 0)
    metaBannerRef.BackgroundTransparency = 1; metaBannerRef.Font = Enum.Font.Code; metaBannerRef.TextSize = 9.5
    metaBannerRef.TextColor3 = Color3.fromRGB(165, 215, 255); metaBannerRef.TextXAlignment = Enum.TextXAlignment.Left
    metaBannerRef.TextTruncate = Enum.TextTruncate.AtEnd; metaBannerRef.ZIndex = 6; metaBannerRef.Parent = metaRow

    local toolbar = Instance.new("Frame")
    toolbar.Size = UDim2.new(1, -16, 0, 34); toolbar.Position = UDim2.new(0, 8, 0, 32)
    toolbar.BackgroundColor3 = PALETTE.BgSidebar; regTrans(toolbar, 0.36, 0.52)
    toolbar.BorderSizePixel = 0; toolbar.ZIndex = 5; toolbar.Parent = body
    Instance.new("UICorner", toolbar).CornerRadius = UDim.new(0, 6)
    local tbStroke = Instance.new("UIStroke", toolbar); tbStroke.Color = PALETTE.BorderSoft

    tabCurrentBtn = Instance.new("TextButton")
    tabCurrentBtn.Size = UDim2.new(0, 96, 0, 24); tabCurrentBtn.Position = UDim2.new(0, 5, 0.5, -12)
    tabCurrentBtn.BorderSizePixel = 0; tabCurrentBtn.AutoButtonColor = false; tabCurrentBtn.Font = Enum.Font.GothamBold; tabCurrentBtn.TextSize = 9.5
    tabCurrentBtn.TextColor3 = Color3.fromRGB(255, 255, 255); tabCurrentBtn.ZIndex = 6; tabCurrentBtn.Parent = toolbar
    Instance.new("UICorner", tabCurrentBtn).CornerRadius = UDim.new(0, 5)

    tabAllBtn = Instance.new("TextButton")
    tabAllBtn.Size = UDim2.new(0, 96, 0, 24); tabAllBtn.Position = UDim2.new(0, 106, 0.5, -12)
    tabAllBtn.BorderSizePixel = 0; tabAllBtn.AutoButtonColor = false; tabAllBtn.Font = Enum.Font.GothamBold; tabAllBtn.TextSize = 9.5
    tabAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255); tabAllBtn.ZIndex = 6; tabAllBtn.Parent = toolbar
    Instance.new("UICorner", tabAllBtn).CornerRadius = UDim.new(0, 5)

    tabJsonBtn = Instance.new("TextButton")
    tabJsonBtn.Size = UDim2.new(0, 76, 0, 24); tabJsonBtn.Position = UDim2.new(0, 207, 0.5, -12)
    tabJsonBtn.BorderSizePixel = 0; tabJsonBtn.AutoButtonColor = false; tabJsonBtn.Font = Enum.Font.GothamBold; tabJsonBtn.TextSize = 9.5
    tabJsonBtn.TextColor3 = Color3.fromRGB(255, 255, 255); tabJsonBtn.Text = "JSON"; tabJsonBtn.ZIndex = 6; tabJsonBtn.Parent = toolbar
    Instance.new("UICorner", tabJsonBtn).CornerRadius = UDim.new(0, 5)

    searchBoxRef = Instance.new("TextBox")
    searchBoxRef.Size = UDim2.new(1, -456, 0, 24); searchBoxRef.Position = UDim2.new(0, 288, 0.5, -12)
    searchBoxRef.BackgroundColor3 = Color3.fromRGB(16, 17, 24); regTrans(searchBoxRef, 0.14, 0.32)
    searchBoxRef.BorderSizePixel = 0; searchBoxRef.Font = Enum.Font.Gotham; searchBoxRef.TextSize = 10
    searchBoxRef.TextColor3 = Color3.fromRGB(255, 255, 255); searchBoxRef.PlaceholderColor3 = PALETTE.TextDim
    searchBoxRef.PlaceholderText = "Filter user / JobId / date..."
    searchBoxRef.Text = ""; searchBoxRef.ClearTextOnFocus = false; searchBoxRef.ZIndex = 6; searchBoxRef.Parent = toolbar
    Instance.new("UICorner", searchBoxRef).CornerRadius = UDim.new(0, 4)
    Instance.new("UIPadding", searchBoxRef).PaddingLeft = UDim.new(0, 7)

    local flushBtn = Instance.new("TextButton")
    flushBtn.Size = UDim2.new(0, 76, 0, 24); flushBtn.Position = UDim2.new(1, -158, 0.5, -12)
    flushBtn.BackgroundColor3 = Color3.fromRGB(42, 145, 86); flushBtn.BorderSizePixel = 0; flushBtn.AutoButtonColor = false
    flushBtn.Font = Enum.Font.GothamBold; flushBtn.TextSize = 9.5; flushBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    flushBtn.Text = "Save JSON"; flushBtn.ZIndex = 6; flushBtn.Parent = toolbar
    Instance.new("UICorner", flushBtn).CornerRadius = UDim.new(0, 5)

    local copyJsonBtn = Instance.new("TextButton")
    copyJsonBtn.Size = UDim2.new(0, 74, 0, 24); copyJsonBtn.Position = UDim2.new(1, -78, 0.5, -12)
    copyJsonBtn.BackgroundColor3 = Color3.fromRGB(48, 86, 152); copyJsonBtn.BorderSizePixel = 0; copyJsonBtn.AutoButtonColor = false
    copyJsonBtn.Font = Enum.Font.GothamBold; copyJsonBtn.TextSize = 9.5; copyJsonBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copyJsonBtn.Text = "Copy JSON"; copyJsonBtn.ZIndex = 6; copyJsonBtn.Parent = toolbar
    Instance.new("UICorner", copyJsonBtn).CornerRadius = UDim.new(0, 5)

    local scrollPanel = Instance.new("Frame")
    scrollPanel.Size = UDim2.new(1, -16, 1, -80); scrollPanel.Position = UDim2.new(0, 8, 0, 72)
    scrollPanel.BackgroundColor3 = PALETTE.BgPanel; regTrans(scrollPanel, 0.28, 0.48)
    scrollPanel.BorderSizePixel = 0; scrollPanel.ZIndex = 4; scrollPanel.Parent = body
    Instance.new("UICorner", scrollPanel).CornerRadius = UDim.new(0, 6)
    local spStroke = Instance.new("UIStroke", scrollPanel); spStroke.Color = PALETTE.BorderSoft

    listHostRef = Instance.new("ScrollingFrame")
    listHostRef.Size = UDim2.new(1, -6, 1, -6); listHostRef.Position = UDim2.new(0, 3, 0, 3)
    listHostRef.BackgroundTransparency = 1; listHostRef.BorderSizePixel = 0
    listHostRef.AutomaticCanvasSize = Enum.AutomaticSize.Y; listHostRef.CanvasSize = UDim2.new(0, 0, 0, 0)
    listHostRef.ZIndex = 5; listHostRef.Parent = scrollPanel
    if UI.styleScrollBar then UI.styleScrollBar(listHostRef, 4) else listHostRef.ScrollBarThickness = 4 end
    local ll = Instance.new("UIListLayout", listHostRef); ll.Padding = UDim.new(0, 5)
    local lpad = Instance.new("UIPadding", listHostRef)
    lpad.PaddingTop = UDim.new(0, 5); lpad.PaddingBottom = UDim.new(0, 5); lpad.PaddingLeft = UDim.new(0, 5); lpad.PaddingRight = UDim.new(0, 8)

    local function fitViewer()
        if not viewerWin or not viewerWin.Parent then return end
        local bounds = viewerGui.AbsoluteSize
        if bounds.X < 1 or bounds.Y < 1 then return end
        local width = math.min(650, math.max(250, bounds.X - 16))
        local height = math.min(475, math.max(185, bounds.Y - 18))
        viewerWin.Size = UDim2.fromOffset(width, height)
        if UI.clampFrameToViewport then UI.clampFrameToViewport(viewerWin, false, 1, 0) end
    end
    local function layoutToolbar()
        local width = viewerWin.Size.X.Offset
        local compact = width < 584
        local h = compact and 31 or 24
        toolbar.Size = UDim2.new(1, -16, 0, compact and 75 or 34)
        local top = compact and 113 or 72
        scrollPanel.Position = UDim2.fromOffset(8, top)
        scrollPanel.Size = UDim2.new(1, -16, 1, -top-8)
        local step = compact and 1/3 or 0
        for i, tab in ipairs({tabCurrentBtn, tabAllBtn, tabJsonBtn}) do
            tab.Size = UDim2.new(step, compact and -6 or 89, 0, h)
            tab.Position = UDim2.new((i-1)*step, compact and 3 or 4+(i-1)*94, 0, 5)
            tab.TextTruncate = Enum.TextTruncate.AtEnd
        end
        local y = compact and 40 or 5
        local left = compact and 4 or 288
        searchBoxRef.Size = UDim2.new(1, -left-163, 0, h)
        searchBoxRef.Position = UDim2.fromOffset(left, y)
        searchBoxRef.PlaceholderText = compact and "Search..." or "Name / ID / YYYY-MM-DD..YYYY-MM-DD"
        for _, btn in ipairs({flushBtn,copyJsonBtn}) do
            btn.Size = UDim2.fromOffset(btn.Size.X.Offset, h)
            btn.Position = UDim2.new(1, btn.Position.X.Offset, 0, y)
        end
    end
    viewerGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitViewer)
    viewerWin:GetPropertyChangedSignal("Size"):Connect(layoutToolbar)
    fitViewer()
    layoutToolbar()

    local function syncTabVisuals()
        local accent = PALETTE.BgElevated:Lerp(getAccent(), 0.2)
        headerTitleRef.Text = tr("Player Logs") .. "  •  JSON Server Logger"
        tabCurrentBtn.Text = tr("This Server")
        tabAllBtn.Text = tr("All Sessions")
        tabCurrentBtn.BackgroundColor3 = (activeViewTab == "Current") and accent or PALETTE.BgElevated
        tabAllBtn.BackgroundColor3 = (activeViewTab == "All") and accent or PALETTE.BgElevated
        tabJsonBtn.BackgroundColor3 = (activeViewTab == "JSON") and accent or PALETTE.BgElevated
    end

    if UI.themeToggles then table.insert(UI.themeToggles, function()
        if tabCurrentBtn.Parent and viewerWin and viewerWin.Visible then syncTabVisuals() end
    end) end
    refreshViewerUI = function()
        if not viewerWin or not viewerWin.Parent or not listHostRef then return end
        syncTabVisuals()
        local statusTxt = S.PlayerLogsEnabled and "REC: ON" or "REC: OFF"
        local syncTxt = isDirty and "Pending Write" or "Synced JSON"
        metaBannerRef.Text = string.format("[%s]  %s  |  Job: %s  |  Game: %s  |  %s",
            statusTxt, LOG_FILE, CURRENT_JOB_ID, tostring(CURRENT_GAME_ID), syncTxt)

        for _, ch in ipairs(listHostRef:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end

        local data = loadStore()
        if activeViewTab == "JSON" then
            local jsonStr = "{}"
            pcall(function() jsonStr = HttpService:JSONEncode(data) end)
            local jsonBox = Instance.new("TextBox")
            jsonBox.Size = UDim2.new(1, 0, 0, 340)
            jsonBox.BackgroundColor3 = PALETTE.BgElevated; regTrans(jsonBox, 0.24, 0.44)
            jsonBox.BorderSizePixel = 0; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
            jsonBox.TextColor3 = Color3.fromRGB(195, 225, 205); jsonBox.TextXAlignment = Enum.TextXAlignment.Left
            jsonBox.TextYAlignment = Enum.TextYAlignment.Top; jsonBox.TextWrapped = true
            jsonBox.MultiLine = true; jsonBox.TextEditable = false; jsonBox.ClearTextOnFocus = false
            jsonBox.Text = (#jsonStr > 14000) and (jsonStr:sub(1, 14000) .. "\n... (truncated preview, use Copy JSON)") or jsonStr
            jsonBox.ZIndex = 6; jsonBox.Parent = listHostRef
            Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6)
            Instance.new("UIPadding", jsonBox).PaddingLeft = UDim.new(0, 8)
            return
        end

        local q = (searchBoxRef and searchBoxRef.Text or ""):lower():match("^%s*(.-)%s*$")
        local first, last = q:match("^(%d%d%d%d%-%d%d%-%d%d)%.%.(%d%d%d%d%-%d%d%-%d%d)$")
        if first and first > last then first, last = last, first end
        local itemsToShow = {}
        for _, sess in ipairs(data.sessions or {}) do
            if activeViewTab == "All" or sess.sessionId == CURRENT_SESSION_ID then
                for _, plr in ipairs(sess.players or {}) do
                    local matchStr = (
                        tostring(plr.username or "") .. " " .. tostring(plr.displayName or "") .. " "
                        .. tostring(plr.userId or "") .. " " .. tostring(plr.jobId or sess.jobId or "") .. " "
                        .. tostring(plr.gameId or sess.gameId or "") .. " " .. tostring(plr.firstSeenAt or "")
                    ):lower()
                    local online = plr.status == "Online" and sess.sessionId == CURRENT_SESSION_ID
                    local day = tostring(plr.firstSeenAt or ""):sub(1,10)
                    if (first and day >= first and day <= last) or q == "" or (q == "online" and online) or (q == "left" and not online)
                        or (q ~= "online" and q ~= "left" and matchStr:find(q, 1, true)) then
                        table.insert(itemsToShow, { plr = plr, sess = sess })
                    end
                end
            end
        end

        headerTitleRef.Text = tr("Player Logs") .. "   /   " .. tostring(#itemsToShow)
        if #itemsToShow == 0 then
            local empty = Instance.new("TextLabel")
            empty.Size = UDim2.new(1, 0, 0, 44); empty.BackgroundTransparency = 1
            empty.Font = Enum.Font.Gotham; empty.TextSize = 11; empty.TextColor3 = PALETTE.TextDim
            empty.Text = S.PlayerLogsEnabled
                and "No matching logged players found."
                or "Player Logs is currently OFF. Enable 'Player Logs' in Player category to record."
            empty.TextWrapped = true; empty.ZIndex = 6; empty.Parent = listHostRef
            return
        end

        for _, row in ipairs(itemsToShow) do
            local plr = row.plr; local sess = row.sess
            local isOnline = (plr.status == "Online") and (sess.sessionId == CURRENT_SESSION_ID)

            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, 0, 0, 60)
            card.BackgroundColor3 = PALETTE.BgElevated; regTrans(card, 0.28, 0.46)
            card.BorderSizePixel = 0; card.ZIndex = 6; card.Parent = listHostRef
            Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
            local cst = Instance.new("UIStroke", card); cst.Color = PALETTE.BorderSoft

            local avatarImg = Instance.new("ImageLabel")
            avatarImg.Size = UDim2.fromOffset(44, 44); avatarImg.Position = UDim2.new(0, 8, 0.5, -22)
            avatarImg.BackgroundColor3 = PALETTE.BgPanel
            avatarImg.Image = tostring(plr.rbxthumb or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.userId or 0) .. "&w=150&h=150"))
            avatarImg.ScaleType = Enum.ScaleType.Crop; avatarImg.ZIndex = 7; avatarImg.Parent = card
            Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
            local avSt = Instance.new("UIStroke", avatarImg)
            avSt.Color = isOnline and Color3.fromRGB(46, 204, 113) or getAccent()
            avSt.Thickness = 1.2

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size = UDim2.new(1, -214, 0, 20); nameLbl.Position = UDim2.new(0, 60, 0, 7)
            nameLbl.BackgroundTransparency = 1; nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 11.5
            nameLbl.TextColor3 = PALETTE.TextMain; nameLbl.TextXAlignment = Enum.TextXAlignment.Left; nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.Text = string.format("%s (@%s)  •  ID: %s", tostring(plr.displayName or ""), tostring(plr.username or ""), tostring(plr.userId or 0))
            nameLbl.ZIndex = 7; nameLbl.Parent = card

            local metaLbl = Instance.new("TextLabel")
            metaLbl.Size = UDim2.new(1, -214, 0, 26); metaLbl.Position = UDim2.new(0, 60, 0, 28)
            metaLbl.BackgroundTransparency = 1; metaLbl.Font = Enum.Font.Code; metaLbl.TextSize = 9.5
            metaLbl.TextColor3 = PALETTE.TextMuted; metaLbl.TextXAlignment = Enum.TextXAlignment.Left; metaLbl.TextYAlignment = Enum.TextYAlignment.Top
            metaLbl.TextWrapped = true
            metaLbl.Text = string.format("%s | %s | GameId: %s | Job: %s",
                isOnline and "ONLINE" or "LEFT",
                tostring(plr.firstSeenAt or "-"),
                tostring(plr.gameId or sess.gameId or 0),
                tostring((plr.jobId or sess.jobId or ""):sub(1, 14)))
            metaLbl.ZIndex = 7; metaLbl.Parent = card

            local copyIdBtn = Instance.new("TextButton")
            copyIdBtn.Size = UDim2.new(0, 66, 0, 24); copyIdBtn.Position = UDim2.new(1, -142, 0.5, -12)
            copyIdBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 60); copyIdBtn.BorderSizePixel = 0
            copyIdBtn.Font = Enum.Font.GothamBold; copyIdBtn.TextSize = 9.5; copyIdBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            copyIdBtn.Text = "Copy ID"; copyIdBtn.ZIndex = 7; copyIdBtn.Parent = card
            Instance.new("UICorner", copyIdBtn).CornerRadius = UDim.new(0, 4)
            copyIdBtn.Activated:Connect(function() copyString(plr.userId, "Copied UserId: " .. tostring(plr.userId)) end)

            local copyEntryBtn = Instance.new("TextButton")
            copyEntryBtn.Size = UDim2.new(0, 68, 0, 24); copyEntryBtn.Position = UDim2.new(1, -72, 0.5, -12)
            copyEntryBtn.BackgroundColor3 = Color3.fromRGB(48, 86, 152); copyEntryBtn.BorderSizePixel = 0
            copyEntryBtn.Font = Enum.Font.GothamBold; copyEntryBtn.TextSize = 9.5; copyEntryBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            copyEntryBtn.Text = "Copy JSON"; copyEntryBtn.ZIndex = 7; copyEntryBtn.Parent = card
            Instance.new("UICorner", copyEntryBtn).CornerRadius = UDim.new(0, 4)
            local function fitCard()
                local tight = viewerWin.Size.X.Offset < 485
                card.Size = UDim2.new(1, 0, 0, tight and 94 or 60)
                avatarImg.Position = UDim2.fromOffset(8, 8)
                nameLbl.Size = UDim2.new(1, tight and -68 or -214, 0, 20)
                metaLbl.Size = UDim2.new(1, tight and -68 or -214, 0, 28)
                metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
                for i, btn in ipairs({copyIdBtn,copyEntryBtn}) do
                    btn.Size = tight and UDim2.new(0.5, -10, 0, 30) or UDim2.fromOffset(68, 24)
                    btn.Position = tight and UDim2.new((i-1)*0.5, i == 1 and 7 or 3, 1, -36)
                        or UDim2.new(1, i == 1 and -144 or -72, 0.5, -12)
                end
            end
            card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCard)
            fitCard()
            copyEntryBtn.Activated:Connect(function()
                local ok, txt = pcall(function() return HttpService:JSONEncode(plr) end)
                if ok then copyString(txt, "Copied player JSON!") end
            end)
        end
    end

    tabCurrentBtn.Activated:Connect(function() activeViewTab = "Current"; refreshViewerUI() end)
    tabAllBtn.Activated:Connect(function() activeViewTab = "All"; refreshViewerUI() end)
    tabJsonBtn.Activated:Connect(function() activeViewTab = "JSON"; refreshViewerUI() end)
    local searchVersion, search = 0, searchBoxRef
    search:GetPropertyChangedSignal("Text"):Connect(function()
        searchVersion = searchVersion + 1
        local version = searchVersion
        task.delay(0.1, function()
            if version == searchVersion and search.Parent and search == searchBoxRef and activeViewTab ~= "JSON" then refreshViewerUI() end
        end)
    end)
    flushBtn.Activated:Connect(function()
        isDirty = true; flushJsonToDisk(true)
        if notify then notify("Saved JSON to " .. LOG_FILE, Color3.fromRGB(46, 204, 113)) end
    end)
    copyJsonBtn.Activated:Connect(function()
        local data = loadStore()
        local ok, txt = pcall(function() return HttpService:JSONEncode(data) end)
        if ok then copyString(txt, "Copied full PlayerLogs JSON!") end
    end)

    refreshViewerUI()
    return viewerGui
end

local function openViewer()
    local g = buildViewerGui()
    if not g or not viewerWin then return end
    viewerWin.Visible = true
    if UI and UI.clampFrameToViewport then UI.clampFrameToViewport(viewerWin, false, 1, 0) end
    if refreshViewerUI then refreshViewerUI() end
end

local function clearLogs()
    storeData = { version = 1, sessions = {} }
    isDirty = true; flushJsonToDisk(true)
    if S.PlayerLogsEnabled then
        for _, plr in ipairs(Players:GetPlayers()) do recordPlayerJoin(plr) end
        flushJsonToDisk(true)
    end
    if refreshViewerUI and viewerWin and viewerWin.Visible then refreshViewerUI() end
    if notify then notify("Cleared player logs JSON!", Color3.fromRGB(241, 196, 15)) end
end

local function cleanupPlayerLogs()
    stopLogging()
    for _, c in ipairs(guiConns) do pcall(function() c:Disconnect() end) end
    guiConns = {}
    if viewerGui and viewerGui.Parent then pcall(function() viewerGui:Destroy() end) end
    viewerGui = nil; viewerWin = nil
end

Utils.registerCleanup("PlayerLogs", cleanupPlayerLogs)
if VH.I18n and VH.I18n.onLanguageChanged then
    VH.I18n.onLanguageChanged(function()
        if viewerWin and viewerWin.Visible and refreshViewerUI then pcall(refreshViewerUI) end
    end)
end

UI.openPlayerLogsViewer = openViewer
UI.flushPlayerLogsJson = function() flushJsonToDisk(true) end

registerModule("Player", "Player Logs", 160, 50, true, S.PlayerLogsEnabled == true, function(v)
    S.PlayerLogsEnabled = v
    if v then
        startLogging()
        notify("Player Logs JSON recording enabled!", Color3.fromRGB(50, 195, 75))
    else
        stopLogging()
        notify("Player Logs stopped & flushed to JSON.", Color3.fromRGB(218, 170, 42))
    end
    if saveConfig then pcall(saveConfig) end
    if refreshViewerUI and viewerWin and viewerWin.Visible then refreshViewerUI() end
end, function(drawer)
    addButtonOption(drawer, "Open Player Logs Viewer", function() openViewer() end)
    addButtonOption(drawer, "Flush / Save JSON Now", function()
        isDirty = true; flushJsonToDisk(true)
        notify("Saved JSON to " .. LOG_FILE, Color3.fromRGB(46, 204, 113))
    end)
    addButtonOption(drawer, "Clear Saved Logs", function() clearLogs() end)
end, false)

if S.PlayerLogsEnabled then startLogging() end
