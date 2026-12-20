-- NexOs Server Browser
-- Lista los servidores públicos del juego actual (jugadores, ping, FPS) y te deja saltar a uno.
-- Usa la API pública games.roblox.com, la misma que usa la página del juego.
--   Command Bar:  servers  (abre este panel)   |   hop  (salta a un servidor poco poblado)
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local LP = Services.LP or Players.LocalPlayer

local notify = Utils.notify
local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption
local addToggleOption = UI.addToggleOption
local addInfoRowOption = UI.addInfoRowOption
local addCustomFrameOption = UI.addCustomFrameOption

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)
local GRAY = Color3.fromRGB(160, 160, 165)

local PAGES = 3            -- 3 páginas x 100 servidores
local hideFull = true
local servers = {}
local busy = false
local statusRow, listScroll
local lastMode = "Asc"

local function accent() return State.currentThemeColor or Color3.fromRGB(141, 47, 196) end

local function setStatus(text, color)
    if statusRow then
        pcall(function()
            statusRow:SetValue(text)
            if color and statusRow.SetColor then statusRow:SetColor(color) end
        end)
    end
end

-- ============================================================================
-- HTTP
-- ============================================================================
local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 0 then return body end
    local err = tostring(body)

    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and type(res) == "table" then
            local code = res.StatusCode or res.status_code
            local b = res.Body or res.body
            if code == 429 then return nil, "Rate limited (429). Wait ~10s and try again." end
            if type(b) == "string" and #b > 0 and (code == nil or code == 200) then return b end
            if code then return nil, "HTTP " .. tostring(code) end
        end
    end
    if err:find("429", 1, true) then return nil, "Rate limited (429). Wait ~10s and try again." end
    return nil, err
end

local function fetchPage(sortOrder, cursor)
    local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100%s%s",
        game.PlaceId, sortOrder, hideFull and "&excludeFullGames=true" or "",
        cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or "")
    local body, err = httpGet(url)
    if not body then return nil, err end
    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return nil, "Invalid response" end
    return data
end

-- Devuelve lista de servidores (sin duplicados) o nil, error
local function fetchServers(sortOrder, pages)
    local out, seen, cursor = {}, {}, nil
    for i = 1, pages or PAGES do
        local data, err = fetchPage(sortOrder, cursor)
        if not data then
            if #out > 0 then break end
            return nil, err
        end
        for _, sv in ipairs(data.data or {}) do
            if type(sv) == "table" and sv.id and not seen[sv.id] then
                seen[sv.id] = true
                table.insert(out, sv)
            end
        end
        cursor = data.nextPageCursor
        if not cursor then break end
        task.wait(0.35)
    end
    return out
end

local function sortServers(list, mode)
    if mode == "Ping" then
        table.sort(list, function(a, b)
            local pa, pb = tonumber(a.ping) or 1e9, tonumber(b.ping) or 1e9
            if pa ~= pb then return pa < pb end
            return (a.playing or 0) > (b.playing or 0)
        end)
    elseif mode == "Desc" then
        table.sort(list, function(a, b) return (a.playing or 0) > (b.playing or 0) end)
    else
        table.sort(list, function(a, b) return (a.playing or 0) < (b.playing or 0) end)
    end
end

-- ============================================================================
-- Teleport
-- ============================================================================
local function joinServer(id)
    if id == game.JobId then notify("You are already in this server", GRAY); return end
    notify("Joining server...", GRAY)
    local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, id, LP) end)
    if not ok then notify("Teleport failed: " .. tostring(err), RED) end
end

pcall(function()
    TeleportService.TeleportInitFailed:Connect(function(_, result, message)
        notify("Teleport failed: " .. tostring(message or result), RED)
    end)
end)

-- ============================================================================
-- Lista visual
-- ============================================================================
local function rebuildList()
    if not listScroll or not listScroll.Parent then return end
    for _, c in ipairs(listScroll:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    for i, sv in ipairs(servers) do
        local here = (sv.id == game.JobId)
        local row = Instance.new("Frame")
        row.LayoutOrder = i
        row.Size = UDim2.new(1, -4, 0, 34)
        row.BackgroundColor3 = here and Color3.fromRGB(34, 28, 52) or Color3.fromRGB(22, 23, 30)
        row.BorderSizePixel = 0
        row.Parent = listScroll
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)
        if here then
            local st = Instance.new("UIStroke"); st.Color = accent(); st.Thickness = 1; st.Transparency = 0.3
            st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = row
        end

        local max = tonumber(sv.maxPlayers) or 0
        local playing = tonumber(sv.playing) or 0
        local ratio = max > 0 and playing / max or 0

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 1, -10); bar.Position = UDim2.new(0, 5, 0, 5); bar.BorderSizePixel = 0
        bar.BackgroundColor3 = Color3.fromRGB(50, 195, 75):Lerp(Color3.fromRGB(235, 75, 75), math.clamp(ratio, 0, 1))
        bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local top = Instance.new("TextLabel")
        top.BackgroundTransparency = 1; top.Size = UDim2.new(1, -80, 0, 16); top.Position = UDim2.new(0, 14, 0, 3)
        top.Font = Enum.Font.GothamBold; top.TextSize = 11; top.TextXAlignment = Enum.TextXAlignment.Left
        top.TextColor3 = Color3.fromRGB(240, 240, 248)
        top.Text = string.format("%d / %d players%s", playing, max, here and "  (this server)" or "")
        top.Parent = row

        local sub = Instance.new("TextLabel")
        sub.BackgroundTransparency = 1; sub.Size = UDim2.new(1, -80, 0, 13); sub.Position = UDim2.new(0, 14, 0, 18)
        sub.Font = Enum.Font.Gotham; sub.TextSize = 10; sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.TextColor3 = Color3.fromRGB(140, 142, 160)
        sub.Text = string.format("ping %s  ·  %s fps  ·  %s", sv.ping and (math.floor(sv.ping) .. "ms") or "?",
            sv.fps and string.format("%d", math.floor(sv.fps + 0.5)) or "?", tostring(sv.id):sub(1, 8))
        sub.Parent = row

        local join = Instance.new("TextButton")
        join.Size = UDim2.new(0, 54, 0, 22); join.Position = UDim2.new(1, -60, 0.5, -11)
        join.AutoButtonColor = false; join.BorderSizePixel = 0
        join.Font = Enum.Font.GothamBold; join.TextSize = 10
        join.Text = here and "HERE" or "JOIN"
        join.TextColor3 = Color3.fromRGB(245, 245, 252)
        join.BackgroundColor3 = here and Color3.fromRGB(50, 52, 68) or accent()
        join.Parent = row
        Instance.new("UICorner", join).CornerRadius = UDim.new(0, 5)
        if not here then
            join.Activated:Connect(function() joinServer(sv.id) end)
        end
    end
end

local function refresh(mode)
    if busy then notify("Server list is already loading...", GRAY); return end
    busy = true
    lastMode = mode
    setStatus("Loading...", GRAY)
    task.spawn(function()
        local list, err = fetchServers(mode == "Ping" and "Desc" or mode)
        busy = false
        if not list then
            setStatus("Error", RED)
            notify("Server Browser: " .. tostring(err), RED)
            return
        end
        sortServers(list, mode)
        servers = list
        setStatus(string.format("%d servers", #list), GREEN)
        rebuildList()
    end)
end

-- Elige un servidor ≠ actual y con espacio, entre los menos poblados
local function pickSmallest(randomPick)
    local list, err = fetchServers("Asc", 1)
    if not list then return nil, err end
    local pool = {}
    for _, sv in ipairs(list) do
        if sv.id ~= game.JobId and (tonumber(sv.playing) or 0) < (tonumber(sv.maxPlayers) or 0) then
            table.insert(pool, sv)
        end
    end
    if #pool == 0 then return nil, "No other servers found" end
    if randomPick then return pool[math.random(1, math.min(#pool, 20))] end
    return pool[1]
end

local function hop(randomPick)
    if busy then notify("Server Browser is busy, try again in a moment", GRAY); return end
    busy = true
    notify("Looking for a server...", GRAY)
    task.spawn(function()
        local sv, err = pickSmallest(randomPick ~= false)
        busy = false
        if not sv then notify("Server Browser: " .. tostring(err), RED); return end
        joinServer(sv.id)
    end)
end

VH.ServerBrowser = {
    hop = hop,
    open = function()
        local item = UI.moduleButtons and UI.moduleButtons["Server Browser"]
        if item and item.OpenOptions then pcall(item.OpenOptions, false) end
    end,
}

Utils.registerCleanup("ServerBrowser", function()
    busy = false
    table.clear(servers)
    VH.ServerBrowser = nil
end)

registerModule("Misc", "Server Browser", 660, 60, false, false, nil, function(drawer)
    statusRow = addInfoRowOption(drawer, "Servers", "Press Refresh")
    addToggleOption(drawer, "Hide full servers", hideFull, function(v) hideFull = v end)
    addButtonOption(drawer, "Refresh  (fewest players)", function() refresh("Asc") end)
    addButtonOption(drawer, "Refresh  (most players)", function() refresh("Desc") end)
    addButtonOption(drawer, "Refresh  (best ping)", function() refresh("Ping") end)
    addButtonOption(drawer, "Hop to a random small server", function() hop(true) end)

    local host = addCustomFrameOption(drawer, 210)
    local sc = Instance.new("ScrollingFrame")
    sc.Size = UDim2.new(1, -8, 1, -4)
    sc.Position = UDim2.new(0, 4, 0, 2)
    sc.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
    sc.BorderSizePixel = 0
    sc.ScrollBarThickness = 2
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.Parent = host
    Instance.new("UICorner", sc).CornerRadius = UDim.new(0, 5)
    local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 3)
    layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Parent = sc
    local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 3); pad.PaddingLeft = UDim.new(0, 3); pad.Parent = sc
    listScroll = sc
    if #servers > 0 then rebuildList() end
end, true, 310, 430)
