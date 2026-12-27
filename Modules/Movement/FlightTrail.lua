-- NexOs Flight Trail: rastro de vuelo configurable (estilo, colores, arcoiris, ancho, duracion...)
-- y COMPARTIDO por Supabase: los demas usuarios del menu que esten en tu mismo servidor ven tu rastro.
-- Quien no usa NexOs no lee la tabla, asi que no ve nada. Tabla: Supabase/supabase_trails.sql (nx_trails).
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local HttpService = game:GetService("HttpService")
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addButtonOption = UI.addButtonOption
local addSectionHeader = UI.addSectionHeader
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

-- ---------------------------------------------------------------- config
local SUPABASE_URL = "https://pokoeanuojxpuaujnmzh.supabase.co"
local SUPABASE_KEY = "sb_publishable_0GpwqGwukNbNYKhVkZupeg_1Df5frWm"
local TABLE = "nx_trails"
local KEEPALIVE = 25      -- s: refresca tu fila mientras vuelas
local POLL = 3            -- s: lee los rastros de los demas
local STALE = 100         -- s: ignora filas mas viejas que esto

local function default(k, v) if S[k] == nil then S[k] = v end end
default("TrailOn", true)
default("TrailStyle", "Dual")
default("TrailMode", "Gradient")
default("TrailC1R", 225); default("TrailC1G", 250); default("TrailC1B", 255)
default("TrailC2R", 65);  default("TrailC2G", 190); default("TrailC2B", 255)
default("TrailLife", 0.24)
default("TrailWidth", 0.6)
default("TrailEmission", 0.85)
default("TrailAlpha", 0.12)
default("TrailSpeed", 1.0)
default("TrailShare", true)
default("TrailSeeOthers", true)

local STYLES = {"Dual", "Single", "Triple", "Wings", "Ribbon"}
local MODES = {"Solid", "Gradient", "Rainbow", "Rainbow Fast", "Pulse"}
local PRESETS = {
    ["Hielo"]    = {mode = "Gradient", c1 = {225, 250, 255}, c2 = {65, 190, 255}},
    ["Fuego"]    = {mode = "Gradient", c1 = {255, 235, 120}, c2 = {255, 60, 0}},
    ["Neon"]     = {mode = "Gradient", c1 = {255, 0, 200},   c2 = {0, 255, 240}},
    ["Galaxia"]  = {mode = "Gradient", c1 = {170, 110, 255}, c2 = {0, 210, 255}},
    ["Oro"]      = {mode = "Gradient", c1 = {255, 245, 160}, c2 = {255, 170, 0}},
    ["Toxico"]   = {mode = "Gradient", c1 = {190, 255, 80},  c2 = {0, 170, 90}},
    ["Arcoiris"] = {mode = "Rainbow"},
}
local PRESET_NAMES = {"Hielo", "Fuego", "Neon", "Galaxia", "Oro", "Toxico", "Arcoiris"}

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- config actual como tabla plana (es lo que se sube a Supabase)
local function currentConfig()
    return {
        style = S.TrailStyle, mode = S.TrailMode,
        c1 = {S.TrailC1R, S.TrailC1G, S.TrailC1B},
        c2 = {S.TrailC2R, S.TrailC2G, S.TrailC2B},
        life = S.TrailLife, width = S.TrailWidth, emis = S.TrailEmission,
        alpha = S.TrailAlpha, speed = S.TrailSpeed,
    }
end

-- valida lo que llega de otros (nunca confies en datos ajenos)
local function sanitize(cfg)
    if type(cfg) ~= "table" then return nil end
    local function col(t, d)
        if type(t) ~= "table" then return d end
        return {clamp(tonumber(t[1]) or d[1], 0, 255), clamp(tonumber(t[2]) or d[2], 0, 255), clamp(tonumber(t[3]) or d[3], 0, 255)}
    end
    local style = table.find(STYLES, cfg.style) and cfg.style or "Dual"
    local mode = table.find(MODES, cfg.mode) and cfg.mode or "Gradient"
    return {
        style = style, mode = mode,
        c1 = col(cfg.c1, {225, 250, 255}), c2 = col(cfg.c2, {65, 190, 255}),
        life = clamp(tonumber(cfg.life) or 0.24, 0.05, 2),
        width = clamp(tonumber(cfg.width) or 0.6, 0.1, 3),
        emis = clamp(tonumber(cfg.emis) or 0.85, 0, 1),
        alpha = clamp(tonumber(cfg.alpha) or 0.12, 0, 0.9),
        speed = clamp(tonumber(cfg.speed) or 1, 0.1, 4),
    }
end

-- ---------------------------------------------------------------- dibujo
local function colorSequenceFor(cfg, t)
    local c1 = Color3.fromRGB(cfg.c1[1], cfg.c1[2], cfg.c1[3])
    local c2 = Color3.fromRGB(cfg.c2[1], cfg.c2[2], cfg.c2[3])
    local mode = cfg.mode
    if mode == "Solid" then
        return ColorSequence.new(c1)
    elseif mode == "Gradient" then
        return ColorSequence.new(c1, c2)
    elseif mode == "Pulse" then
        local k = 0.5 + 0.5 * math.sin(t * 3 * cfg.speed)
        return ColorSequence.new(c1:Lerp(c2, k), c2:Lerp(c1, k))
    else -- Rainbow / Rainbow Fast
        local rate = (mode == "Rainbow Fast" and 0.9 or 0.3) * cfg.speed
        local pts = {}
        for i = 0, 6 do
            pts[#pts + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((t * rate - i / 6 * 0.9) % 1, 0.85, 1))
        end
        return ColorSequence.new(pts)
    end
end

local function layout(style, width)
    -- lista de {x, ancho multiplicador}
    if style == "Single" then return {{0, 1}}
    elseif style == "Triple" then return {{-0.65, 0.8}, {0, 1}, {0.65, 0.8}}
    elseif style == "Wings" then return {{-1.7, 1.15}, {1.7, 1.15}}
    elseif style == "Ribbon" then return {{0, 2.2}}
    end
    return {{-0.42, 1}, {0.42, 1}}
end

local records = {}   -- [key] = {root=, objs={}, trails={}, cfg=}
local animated = {}  -- lista de records con color animado

local function destroyRecord(key)
    local r = records[key]
    if not r then return end
    for _, o in ipairs(r.objs) do pcall(function() o:Destroy() end) end
    records[key] = nil
end

local function buildRecord(key, root, cfg)
    destroyRecord(key)
    if not (root and root.Parent) then return end
    local r = {root = root, objs = {}, trails = {}, cfg = cfg}
    local t0 = os.clock()
    for i, slot in ipairs(layout(cfg.style, cfg.width)) do
        local x, wm = slot[1], slot[2]
        local seg = cfg.width * (cfg.style == "Ribbon" and 1.6 or 1)
        local a0 = Instance.new("Attachment")
        a0.Name = "NEXOS_TrailA" .. key .. i
        a0.Position = Vector3.new(x, -0.12, 0.55)
        a0.Parent = root
        local a1 = Instance.new("Attachment")
        a1.Name = "NEXOS_TrailB" .. key .. i
        a1.Position = Vector3.new(x, -0.12, 0.55 + seg * wm)
        a1.Parent = root
        local tr = Instance.new("Trail")
        tr.Name = "NEXOS_Trail" .. key .. i
        tr.Attachment0, tr.Attachment1 = a0, a1
        tr.Lifetime = cfg.life * (cfg.style == "Ribbon" and 1.8 or 1)
        tr.MinLength = 0.05
        tr.FaceCamera = true
        tr.LightEmission = cfg.emis
        tr.LightInfluence = 0
        tr.Color = colorSequenceFor(cfg, t0)
        tr.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, cfg.alpha), NumberSequenceKeypoint.new(1, 1)
        })
        tr.WidthScale = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)
        })
        tr.Enabled = true
        tr.Parent = root
        r.trails[#r.trails + 1] = tr
        r.objs[#r.objs + 1] = tr; r.objs[#r.objs + 1] = a0; r.objs[#r.objs + 1] = a1
    end
    r.animated = cfg.mode == "Rainbow" or cfg.mode == "Rainbow Fast" or cfg.mode == "Pulse"
    records[key] = r
end

-- anima arcoiris / pulso (20 veces por segundo, solo si hay algo animado)
do
    local acc = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.05 then return end
        acc = 0
        local now = os.clock()
        for key, r in pairs(records) do
            if r.animated then
                if not (r.root and r.root.Parent) then
                    destroyRecord(key)
                else
                    local seq = colorSequenceFor(r.cfg, now)
                    for _, tr in ipairs(r.trails) do pcall(function() tr.Color = seq end) end
                end
            end
        end
    end)
    Utils.registerCleanup("FlightTrailAnim", function() conn:Disconnect() end)
end

-- ---------------------------------------------------------------- red (Supabase)
local httpRequest = request or http_request or (syn and syn.request) or (http and http.request)
local lastPush, pendingPush = 0, false
local lastFlyingActive = false

local function netOk()
    return httpRequest and not State.networkPaused and S.TrailShare ~= false
end

local function rest(method, path, body, prefer)
    if not httpRequest then return nil end
    local headers = {apikey = SUPABASE_KEY}
    if prefer then headers.Prefer = prefer end
    local args = {Url = SUPABASE_URL .. "/rest/v1/" .. path, Method = method, Headers = headers, Timeout = 10}
    if body then
        headers["Content-Type"] = "application/json"
        args.Body = HttpService:JSONEncode(body)
    end
    local ok, res = pcall(httpRequest, args)
    if not ok or type(res) ~= "table" then return nil end
    local code = tonumber(res.StatusCode or res.Status or res.status_code) or 0
    if code < 200 or code >= 300 then
        if not State._trailWarned then
            State._trailWarned = true
            warn("[FlightTrail] Supabase respondio " .. tostring(code) .. " (corre Supabase/supabase_trails.sql en el SQL Editor)")
        end
        return nil
    end
    return res.Body or res.body or true
end

local function push(active)
    if not netOk() then return end
    lastPush = os.clock()
    task.spawn(function()
        rest("POST", TABLE .. "?on_conflict=username", {
            username = LP.Name, job_id = game.JobId, active = active and true or false,
            config = currentConfig(),
        }, "resolution=merge-duplicates,return=minimal")
    end)
end

local function schedulePush(active)
    if pendingPush then return end
    pendingPush = true
    task.delay(0.7, function()
        pendingPush = false
        push(active)
    end)
end

-- ---------------------------------------------------------------- efectos propios (reemplaza los de Utils)
local origStart, origStop = Utils.startFlightEffects, Utils.stopFlightEffects
local ownRoot = nil

local function startOwn(root)
    if not (root and root:IsA("BasePart")) then return end
    if S.TrailOn == false then
        destroyRecord("me")
        return
    end
    ownRoot = root
    buildRecord("me", root, sanitize(currentConfig()))
    lastFlyingActive = true
    push(true)
end

local function stopOwn()
    destroyRecord("me")
    ownRoot = nil
    if lastFlyingActive then
        lastFlyingActive = false
        push(false)
    end
end

if origStop then pcall(origStop) end
Utils.startFlightEffects = function(root) startOwn(root) end
Utils.stopFlightEffects = function() stopOwn() end

-- rebuild al cambiar opciones mientras vuelas
local function refreshOwn()
    if ownRoot and ownRoot.Parent and S.TrailOn ~= false then
        buildRecord("me", ownRoot, sanitize(currentConfig()))
        schedulePush(true)
    elseif S.TrailOn == false then
        destroyRecord("me")
    end
end

-- keepalive mientras vuelas
task.spawn(function()
    while State.uiRunning ~= false do
        task.wait(2)
        if lastFlyingActive and os.clock() - lastPush > KEEPALIVE then push(true) end
    end
end)

-- ---------------------------------------------------------------- rastros de otros usuarios del menu
local function isoAgo(seconds)
    return os.date("!%Y-%m-%dT%H:%M:%SZ", os.time() - seconds)
end

local function pollOthers()
    local body = rest("GET", string.format(
        "%s?job_id=eq.%s&active=eq.true&updated_at=gt.%s&select=username,config&limit=50",
        TABLE, game.JobId, isoAgo(STALE)))
    if type(body) ~= "string" then return end
    local ok, rows = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok or type(rows) ~= "table" then return end
    local seen = {}
    for _, row in ipairs(rows) do
        local name = row.username
        if type(name) == "string" and name ~= LP.Name then
            seen[name] = true
            local p = Players:FindFirstChild(name)
            local c = p and p.Character
            local root = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
            local cfg = sanitize(row.config)
            if root and cfg then
                local sig = HttpService:JSONEncode(cfg)
                local r = records["p_" .. name]
                if not r or r.root ~= root or r.sig ~= sig or not r.root.Parent then
                    buildRecord("p_" .. name, root, cfg)
                    if records["p_" .. name] then records["p_" .. name].sig = sig end
                end
            else
                destroyRecord("p_" .. name)
            end
        end
    end
    for key in pairs(records) do
        if key:sub(1, 2) == "p_" and not seen[key:sub(3)] then destroyRecord(key) end
    end
end

task.spawn(function()
    while State.uiRunning ~= false do
        task.wait(POLL)
        if S.TrailSeeOthers ~= false and netOk() and #Players:GetPlayers() > 1 then
            pcall(pollOthers)
        else
            for key in pairs(records) do if key:sub(1, 2) == "p_" then destroyRecord(key) end end
        end
    end
end)

Utils.registerCleanup("FlightTrail", function()
    for key in pairs(records) do destroyRecord(key) end
    if lastFlyingActive then lastFlyingActive = false; push(false) end
    if origStart then Utils.startFlightEffects = origStart end
    if origStop then Utils.stopFlightEffects = origStop end
end)

-- ---------------------------------------------------------------- UI
local function setCol(slot, rgb)
    S["Trail" .. slot .. "R"], S["Trail" .. slot .. "G"], S["Trail" .. slot .. "B"] = rgb[1], rgb[2], rgb[3]
end

registerModule("Movement", "Flight Trail", 360, 400, true, S.TrailOn, function(v)
    S.TrailOn = v
    if not v then destroyRecord("me"); if lastFlyingActive then push(false); lastFlyingActive = false end
    elseif S.Fly or S.FlyBypass then
        local hrp = Utils.getHRP and Utils.getHRP()
        if hrp then startOwn(hrp) end
    end
    saveConfig()
end, function(drawer)
    local sliders = {}
    local function slider(label, min, max, key, scale)
        scale = scale or 1
        sliders[key] = addSliderOption(drawer, label, min, max, math.round(S[key] * scale), function(v)
            S[key] = v / scale
            refreshOwn(); saveConfig()
        end)
    end
    addSectionHeader(drawer, "Estilo")
    addDropdownOption(drawer, "Forma", STYLES, table.find(STYLES, S.TrailStyle) or 1, function(_, opt)
        S.TrailStyle = opt; refreshOwn(); saveConfig()
    end)
    local modeDrop = addDropdownOption(drawer, "Color", MODES, table.find(MODES, S.TrailMode) or 2, function(_, opt)
        S.TrailMode = opt; refreshOwn(); saveConfig()
    end)
    addDropdownOption(drawer, "Preset", PRESET_NAMES, 1, function(_, opt)
        local p = PRESETS[opt]
        if not p then return end
        S.TrailMode = p.mode
        if p.c1 then setCol("C1", p.c1); setCol("C2", p.c2) end
        for _, k in ipairs({"TrailC1R", "TrailC1G", "TrailC1B", "TrailC2R", "TrailC2G", "TrailC2B"}) do
            if sliders[k] and sliders[k].Set then pcall(sliders[k].Set, S[k]) end
        end
        if modeDrop and modeDrop.Set then pcall(modeDrop.Set, S.TrailMode) end
        refreshOwn(); saveConfig()
    end)
    addSectionHeader(drawer, "Color 1 (inicio)")
    slider("Rojo 1", 0, 255, "TrailC1R"); slider("Verde 1", 0, 255, "TrailC1G"); slider("Azul 1", 0, 255, "TrailC1B")
    addSectionHeader(drawer, "Color 2 (final)")
    slider("Rojo 2", 0, 255, "TrailC2R"); slider("Verde 2", 0, 255, "TrailC2G"); slider("Azul 2", 0, 255, "TrailC2B")
    addSectionHeader(drawer, "Forma del rastro")
    slider("Duracion (x100 ms)", 5, 200, "TrailLife", 100)
    slider("Ancho (x10)", 1, 30, "TrailWidth", 10)
    slider("Brillo (%)", 0, 100, "TrailEmission", 100)
    slider("Transparencia (%)", 0, 90, "TrailAlpha", 100)
    slider("Velocidad arcoiris (x10)", 1, 40, "TrailSpeed", 10)
    addSectionHeader(drawer, "Compartir (solo usuarios del menu)")
    addToggleOption(drawer, "Compartir mi rastro", S.TrailShare ~= false, function(v)
        S.TrailShare = v
        if not v and lastFlyingActive then
            S.TrailShare = true; push(false); S.TrailShare = false
        end
        saveConfig()
    end)
    addToggleOption(drawer, "Ver rastros de otros", S.TrailSeeOthers ~= false, function(v)
        S.TrailSeeOthers = v; saveConfig()
    end)
    addButtonOption(drawer, "Probar rastro (4 s)", function()
        local hrp = Utils.getHRP and Utils.getHRP()
        if not hrp then return end
        startOwn(hrp)
        task.delay(4, function()
            if not (S.Fly or S.FlyBypass) then stopOwn() end
        end)
    end)
end, false)
