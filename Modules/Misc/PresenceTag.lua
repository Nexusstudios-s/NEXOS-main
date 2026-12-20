-- NexOs PresenceTag v2: etiqueta sobre la cabeza de quien usa el menu.
-- Activo en TODOS los juegos (ALLOW_ALL_GAMES = true). Dos transportes:
--   A) Juego propio: el servidor (GameSide/NexOsPresence.server.lua) valida y dibuja la etiqueta para TODOS.
--   B) Otros juegos: usa el registro de presencia (VH.getCachedNetworkUsers / Supabase);
--      la etiqueta se ve solo para quienes tambien usan NexOs en el mismo servidor.
local VH = _G.VoidHub
if not VH then return end
local State = VH.State
local S = State and State.S
if not S then return end

-- ====== CONFIGURA AQUI ======
local ALLOW_ALL_GAMES      = true
local ALLOWED_PLACE_IDS    = { [0] = true }   -- solo si ALLOW_ALL_GAMES = false
local ALLOWED_UNIVERSE_IDS = { [0] = true }
local TAG_TEXT       = "NEXOS"
local SHOW_EXECUTOR  = true      -- mostrar el executor detectado en la segunda linea
local SHOW_SELF      = false     -- true = ves tu propia etiqueta (para probar)
local ADMIN_COLOR    = Color3.fromRGB(255, 214, 64)
local SUB_ADMIN_COLOR= Color3.fromRGB(255, 150, 70)
-- ============================

-- Arranque automatico del chat y de las etiquetas (respeta la EULA: no la acepta por ti)
local AUTO_ENABLE_NETWORK = true
if AUTO_ENABLE_NETWORK then
    task.spawn(function()
        local UI = VH.UI
        local waited = 0
        while State.uiRunning ~= false and waited < 300 do
            if S.EulaAccepted == true and UI and UI.moduleButtons
                and UI.moduleButtons["Network Chat Hub"] and UI.moduleButtons["Network User Tags"] then
                break
            end
            task.wait(1); waited += 1
        end
        if waited >= 300 or State.uiRunning == false then return end
        task.wait(2)
        for _, name in ipairs({"Network User Tags", "Network Chat Hub"}) do
            local b = UI.moduleButtons[name]
            if b and b.IsActive and not b.IsActive() then pcall(b.SetActive, true) end
        end
    end)
end

local allowed = ALLOW_ALL_GAMES or (_G.NexOs_TagPlaces and _G.NexOs_TagPlaces[game.PlaceId])
    or ALLOWED_PLACE_IDS[game.PlaceId] or ALLOWED_UNIVERSE_IDS[game.GameId]
if not allowed or S.ShowPresenceTag == false then return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer
local TAG_NAME = "NexOsTag"

local function accent() return State.currentThemeColor or Color3.fromRGB(80, 200, 220) end
local function tween(o, t, p, style)
    pcall(function() TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play() end)
end

-- Transporte A: avisar al servidor (solo existe donde instalaste GameSide)
task.spawn(function()
    local remote = RS:WaitForChild("NexOsPresence", 6)
    if remote and remote:IsA("RemoteEvent") then
        pcall(function() remote:FireServer("1.0.0") end)
    end
end)

-- Transporte B
local pool = {}   -- username -> {gui=, key=}

local function colorFor(u)
    if u.is_admin == true then return ADMIN_COLOR end
    if u.is_sub_admin == true then return SUB_ADMIN_COLOR end
    return accent()
end
local function textFor(u)
    if u.is_admin == true then return TAG_TEXT .. " · ADMIN" end
    if u.is_sub_admin == true then return TAG_TEXT .. " · MOD" end
    return TAG_TEXT
end

local function makeTag(head, u)
    local col = colorFor(u)
    local twoLines = SHOW_EXECUTOR

    local bb = Instance.new("BillboardGui")
    bb.Name = TAG_NAME
    bb.Adornee = head
    bb.Size = UDim2.fromOffset(148, twoLines and 38 or 22)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3.65, 0)
    bb.MaxDistance = 80
    bb.AlwaysOnTop = false
    bb.ResetOnSpawn = false

    local f = Instance.new("Frame")
    f.Name = "Pill"
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.fromScale(0.5, 0.5)
    f.Size = UDim2.fromScale(0.8, 0.8)           -- crece al aparecer
    f.BackgroundColor3 = Color3.fromRGB(8, 13, 22)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.Parent = bb
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, twoLines and 9 or 99)

    local grad = Instance.new("UIGradient", f)     -- cristal: algo mas claro arriba
    grad.Rotation = 90
    grad.Color = ColorSequence.new(Color3.fromRGB(30, 48, 66), Color3.fromRGB(7, 12, 20))

    local st = Instance.new("UIStroke", f)
    st.Color = col
    st.Thickness = 1.35
    st.Transparency = 1

    local dot = Instance.new("Frame")
    dot.Name = "Dot"
    dot.Size = UDim2.fromOffset(7, 7)
    dot.Position = UDim2.new(0, 10, 0, twoLines and 10 or 7)
    dot.BackgroundColor3 = col
    dot.BorderSizePixel = 0
    dot.BackgroundTransparency = 1
    dot.Parent = f
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local lbl = Instance.new("TextLabel")
    lbl.Name = "Label"
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -30, 0, 19)
    lbl.Position = UDim2.fromOffset(24, twoLines and 3 or 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextTransparency = 1
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = "NEXOS"
    lbl.Parent = f

    local sub
    if twoLines then
        sub = Instance.new("TextLabel")
        sub.Name = "Sub"
        sub.BackgroundTransparency = 1
        sub.Size = UDim2.new(1, -30, 0, 12)
        sub.Position = UDim2.fromOffset(24, 20)
        sub.Font = Enum.Font.Gotham
        sub.TextSize = 9
        sub.TextColor3 = Color3.fromRGB(145, 205, 225)
        sub.TextTransparency = 1
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.TextTruncate = Enum.TextTruncate.AtEnd
        sub.Text = "EXECUTOR · " .. ((type(u.executor) == "string" and u.executor ~= "") and u.executor:sub(1, 20) or "NEXOS USER")
        sub.Parent = f
    end

    bb.Parent = head

    -- entrada suave + punto que "respira"
    tween(f, 0.28, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.2}, Enum.EasingStyle.Back)
    tween(st, 0.28, {Transparency = 0.2})
    tween(dot, 0.28, {BackgroundTransparency = 0})
    tween(lbl, 0.28, {TextTransparency = 0})
    if sub then tween(sub, 0.28, {TextTransparency = 0}) end
    task.spawn(function()
        while bb.Parent and dot.Parent do
            tween(dot, 1.1, {BackgroundTransparency = 0.55}, Enum.EasingStyle.Sine)
            task.wait(1.1)
            if not (bb.Parent and dot.Parent) then break end
            tween(dot, 1.1, {BackgroundTransparency = 0}, Enum.EasingStyle.Sine)
            task.wait(1.1)
        end
    end)
    return bb
end

local function signature(u)
    return table.concat({tostring(u.is_admin), tostring(u.is_sub_admin), tostring(u.executor)}, "/")
end

local function sync()
    local reader = VH.getCachedNetworkUsers or _G.ChatHub_GetOnlineUsers
    local users = reader and reader() or {}
    local active = {}
    for _, u in ipairs(users) do
        if type(u) == "table" and u.job_id == game.JobId and type(u.username) == "string"
            and (SHOW_SELF or u.username ~= LP.Name) then
            active[u.username] = u
        end
    end
    for name, e in pairs(pool) do
        if not active[name] or not e.gui.Parent then
            pcall(function() e.gui:Destroy() end); pool[name] = nil
        end
    end
    for name, u in pairs(active) do
        local p = Players:FindFirstChild(name)
        local head = p and p.Character and p.Character:FindFirstChild("Head")
        if head and not head:FindFirstChild("NetworkUserTag") then
            local e = pool[name]
            -- el servidor ya la dibuja (transporte A): no duplicar
            local serverTag = head:FindFirstChild(TAG_NAME)
            if serverTag and (not e or serverTag ~= e.gui) then
                -- nada
            elseif not e or e.gui.Parent ~= head or e.key ~= signature(u) then
                if e then pcall(function() e.gui:Destroy() end) end
                pool[name] = {gui = makeTag(head, u), key = signature(u)}
            end
        end
    end
end

task.spawn(function()
    while State.uiRunning ~= false and S.ShowPresenceTag ~= false do
        pcall(sync)
        task.wait(3)
    end
    for _, e in pairs(pool) do pcall(function() e.gui:Destroy() end) end
end)
