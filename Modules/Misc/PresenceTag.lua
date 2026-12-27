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

-- Guarda contra la causa real del "tag duplicado" / "a veces toca recargar": si re-ejecutas el menu
-- sin salir del todo del juego (recargar script, re-inyectar), el bucle de la ejecucion ANTERIOR
-- sigue vivo de fondo (nadie lo apaga) y dibuja SU PROPIA etiqueta encima de la nueva. Con un numero
-- de generacion global, la ejecucion anterior se da cuenta de que ya no es la mas reciente y se para
-- sola (destruyendo sus propias etiquetas) en su siguiente vuelta del bucle.
_G.NexOsPresenceGen = (_G.NexOsPresenceGen or 0) + 1
local myPresenceGen = _G.NexOsPresenceGen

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
        while State.uiRunning ~= false and waited < 300 and _G.NexOsPresenceGen == myPresenceGen do
            if S.EulaAccepted == true and UI and UI.moduleButtons
                and UI.moduleButtons["Network Chat Hub"] and UI.moduleButtons["Network User Tags"] then
                break
            end
            task.wait(1); waited += 1
        end
        if waited >= 300 or State.uiRunning == false or _G.NexOsPresenceGen ~= myPresenceGen then return end
        task.wait(0.5)
        for _, name in ipairs({"Network User Tags", "Network Chat Hub"}) do
            local b = UI.moduleButtons[name]
            -- Antes solo se encendia si estaba apagado (not b.IsActive()). El problema real del
            -- "toca recargar el chat": si quedo guardado como encendido de una sesion anterior,
            -- el boton ya APARECE encendido pero su logica de arranque real nunca se ejecuto esta
            -- vez (eso solo pasa cuando alguien le da click, o cuando se fuerza con forceCallback).
            -- forceCallback=true obliga a correr el arranque real aunque ya figure como activo,
            -- para que el tag aparezca solo, sin tener que apagar y prender el chat a mano.
            if b and b.SetActive then pcall(b.SetActive, true, true) end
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
    if u.is_admin == true then return "👑 " .. TAG_TEXT .. " · ADMIN" end
    if u.is_sub_admin == true then return "🛡️ " .. TAG_TEXT .. " · MOD" end
    return TAG_TEXT
end
-- Degradado del fondo de la pastilla: cristal normal para todos, dorado/morado "premium" para rango.
local function bgGradientFor(u)
    if u.is_admin == true then
        return ColorSequence.new(Color3.fromRGB(80, 60, 10), Color3.fromRGB(28, 20, 4))
    end
    if u.is_sub_admin == true then
        return ColorSequence.new(Color3.fromRGB(58, 32, 90), Color3.fromRGB(18, 10, 28))
    end
    return ColorSequence.new(Color3.fromRGB(30, 48, 66), Color3.fromRGB(7, 12, 20))
end

-- ===== Cargador de logo NEXOS (compartido, con descarga y respaldo) =====
-- Roblox NO soporta .webp en getcustomasset: hay que usar PNG.
-- 1) Busca el PNG en la carpeta del executor  2) si no esta, lo descarga y lo guarda
-- 3) si todo falla, muestra una "N" dibujada para que nunca quede un hueco vacio.
if not VH.applyNexOsLogo then
    local LOGO_URL = "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/NexOs_Assets/logo_web.png"
    local LOGO_SAVE = "NexOs_Assets/logo_web.png"
    local LOGO_PATHS = {
        "NexOs_Assets/logo_web.png", "NEXOS-main/NexOs_Assets/logo_web.png",
        "NEXOS/NexOs_Assets/logo_web.png", "logo_web.png",
        "NexOs_Assets/NEXOS-logo.png", "NEXOS-logo.png",
    }
    local function findLocal()
        local loader = getcustomasset or getsynasset
        if type(loader) ~= "function" then return nil end
        for _, path in ipairs(LOGO_PATHS) do
            local exists = true
            if type(isfile) == "function" then
                local okF, ex = pcall(isfile, path)
                exists = okF and ex == true
            end
            if exists then
                local ok, uri = pcall(loader, path)
                if ok and type(uri) == "string" and uri ~= "" then return uri end
            end
        end
        return nil
    end
    local function download()
        if type(writefile) ~= "function" then return nil end
        local ok, data = pcall(function() return game:HttpGet(LOGO_URL, true) end)
        -- un PNG valido empieza con \137PNG
        if not ok or type(data) ~= "string" or data:sub(2, 4) ~= "PNG" then return nil end
        if type(makefolder) == "function" and type(isfolder) == "function" then
            pcall(function() if not isfolder("NexOs_Assets") then makefolder("NexOs_Assets") end end)
        end
        if not pcall(writefile, LOGO_SAVE, data) then return nil end
        return findLocal()
    end
    local lastTry = 0
    local pending = {}      -- imagenes (de cualquier tag) esperando el logo
    local downloading = false
    VH.applyNexOsLogo = function(img, fallbackLabel)
        local function show(uri, target, fb)
            pcall(function()
                target.Image = uri
                target.Visible = true
                if fb then fb.Visible = false end
            end)
        end
        if VH.NexOsLogoUri then return show(VH.NexOsLogoUri, img, fallbackLabel) end
        local uri = findLocal()
        if uri then VH.NexOsLogoUri = uri; return show(uri, img, fallbackLabel) end
        if fallbackLabel then fallbackLabel.Visible = true end
        -- TODAS las imagenes que lleguen mientras se descarga quedan en cola y reciben el logo al terminar
        -- (antes solo la primera lo recibia: un tag reconstruido como admin dentro de los 30 s se quedaba con la "N")
        table.insert(pending, {img, fallbackLabel})
        if downloading or os.clock() - lastTry < 30 then return end
        lastTry = os.clock()
        downloading = true
        task.spawn(function()
            local u = download()
            downloading = false
            if u then
                VH.NexOsLogoUri = u
                for _, p in ipairs(pending) do
                    if p[1] and p[1].Parent then show(u, p[1], p[2]) end
                end
                table.clear(pending)
            else
                warn("[NEXOS] No se pudo cargar el logo. Pon logo_web.png (PNG, no webp) en la carpeta workspace/NexOs_Assets/.")
                -- reintenta pronto para las que sigan esperando
                task.delay(31, function()
                    if VH.NexOsLogoUri then return end
                    for i = #pending, 1, -1 do
                        local p = pending[i]
                        if p[1] and p[1].Parent then VH.applyNexOsLogo(p[1], p[2]) end
                        table.remove(pending, i)
                    end
                end)
            end
        end)
    end
end
-- ========================================================================

-- Distancia maxima (studs) del tag; se configura en Network User Tags (5000 = sin limite).
local function tagDistance()
    local d = tonumber(S.NetworkTagDistance) or 2000
    if d >= 5000 then return math.huge end
    return math.max(d, 10)
end

local function makeTag(head, u)
    -- diseno unico: el mismo tag premium del Runtime (usuario / admin / sub-admin)
    if VH.createNexOsNetworkTag then
        local ok, bb = pcall(VH.createNexOsNetworkTag, head, u, TAG_NAME)
        if ok and bb then return bb end
    end
    local col = colorFor(u)
    local twoLines = SHOW_EXECUTOR

    local bb = Instance.new("BillboardGui")
    bb.Name = TAG_NAME
    bb.Adornee = head
    local rank = (u.is_admin == true) or (u.is_sub_admin == true)
    bb.Size = UDim2.fromOffset(rank and 216 or 196, twoLines and 54 or 34)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3.65, 0)
    bb.MaxDistance = tagDistance()
    bb.AlwaysOnTop = false
    bb.ResetOnSpawn = false

    local f = Instance.new("Frame")
    f.Name = "Pill"
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.fromScale(0.5, 0.5)
    f.Size = UDim2.fromScale(0.82, 0.82)         -- entrada animada
    f.BackgroundColor3 = Color3.fromRGB(8, 13, 22)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.Parent = bb
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 13)

    local grad = Instance.new("UIGradient", f)     -- cristal normal; dorado / morado "premium" con rango
    grad.Rotation = 90
    grad.Color = bgGradientFor(u)

    local st = Instance.new("UIStroke", f)
    st.Color = col
    st.Thickness = rank and 1.8 or 1.35
    st.Transparency = 1

    -- Logo (PNG) cargado con VH.applyNexOsLogo; si falla se muestra una "N".
    local logo = Instance.new("ImageLabel")
    logo.Name = "NEXOSLogo"
    logo.BackgroundTransparency = 1
    logo.Size = UDim2.fromOffset(39, 39)
    logo.Position = UDim2.fromOffset(7, 7)
    logo.ImageTransparency = 1
    logo.ScaleType = Enum.ScaleType.Fit
    logo.Parent = f

    local mono = Instance.new("TextLabel")
    mono.Name = "LogoFallback"
    mono.BackgroundTransparency = 1
    mono.Size = UDim2.fromOffset(39, 39)
    mono.Position = UDim2.fromOffset(7, 7)
    mono.Font = Enum.Font.GothamBlack
    mono.Text = "N"
    mono.TextSize = 26
    mono.TextColor3 = col
    mono.Visible = false
    mono.Parent = f
    VH.applyNexOsLogo(logo, mono)

    local lbl = Instance.new("TextLabel")
    lbl.Name = "Label"
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -62, 0, 22)
    lbl.Position = UDim2.fromOffset(51, twoLines and 7 or 6)
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 15
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextTransparency = 1
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = TAG_TEXT
    lbl.Parent = f

    local sub
    if twoLines then
        sub = Instance.new("TextLabel")
        sub.Name = "Sub"
        sub.BackgroundTransparency = 1
        sub.Size = UDim2.new(1, -62, 0, 15)
        sub.Position = UDim2.fromOffset(51, 29)
        sub.Font = Enum.Font.GothamMedium
        sub.TextSize = 9
        sub.TextColor3 = Color3.fromRGB(190, 205, 220)
        sub.TextTransparency = 1
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.TextTruncate = Enum.TextTruncate.AtEnd
        sub.Text = "EXECUTOR · " .. ((type(u.executor) == "string" and u.executor ~= "") and u.executor:sub(1, 20) or "NEXOS USER")
        sub.Parent = f
    end

    if rank then
        local glow = Instance.new("UIStroke", f)
        glow.Color = col
        glow.Thickness = 3
        glow.Transparency = 0.55
        local tw = game:GetService("TweenService")
        task.spawn(function()
            while bb.Parent do
                pcall(function() tw:Create(glow, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.9}):Play() end)
                task.wait(1.1)
                if not bb.Parent then break end
                pcall(function() tw:Create(glow, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.45}):Play() end)
                task.wait(1.1)
            end
        end)
    end

    bb.Parent = head

    -- Entrada suave y aparición conjunta del logo y los textos.
    tween(f, 0.28, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.12}, Enum.EasingStyle.Back)
    tween(st, 0.28, {Transparency = 0.08})
    tween(logo, 0.35, {ImageTransparency = 0})
    tween(lbl, 0.28, {TextTransparency = 0})
    if sub then tween(sub, 0.28, {TextTransparency = 0}) end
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
    -- aplica en vivo el cambio del slider de distancia
    for _, e in pairs(pool) do
        if e.gui and e.gui.Parent then e.gui.MaxDistance = tagDistance() end
    end
end

task.spawn(function()
    while State.uiRunning ~= false and S.ShowPresenceTag ~= false and _G.NexOsPresenceGen == myPresenceGen do
        pcall(sync)
        task.wait(1.5) -- antes 3: para que el tag aparezca mas rapido una vez el chat ya arranco
    end
    for _, e in pairs(pool) do pcall(function() e.gui:Destroy() end) end
end)
