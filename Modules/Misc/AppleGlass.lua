-- NexOs Apple Glass: tema "liquid glass" estilo Apple + bolitas flotantes de fondo.
--   * Tema "Apple Glass": sin fondo carbon, paneles de cristal translucido, borde fino, desenfoque real del juego.
--   * Bolitas flotantes (orbs) suaves: tambien en el tema Galaxy (starfield). Se pueden apagar.
-- Es una capa ADITIVA: guarda los valores originales y los restaura al salir del tema.
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local saveConfig = VH.Config.saveConfig
local THEME = "Apple Glass"

local function default(k, v) if S[k] == nil then S[k] = v end end
default("FloatingOrbs", true)
default("OrbCount", 3)          -- bolitas por ventana
default("OrbSpeed", 100)        -- %
default("OrbStyle", "Aurora")
default("GlassBlur", 14)        -- 0 = sin desenfoque
default("GlassOpacity", 55)     -- % de cristal (mas = mas transparente)
default("GlassMode", "Claro")   -- "Claro" = Liquid Glass plateado (como iOS 26) | "Oscuro"
local function isLight() return S.GlassMode ~= "Oscuro" end

UI.themeColors[THEME] = Color3.fromRGB(10, 132, 255)
local function setThemeGradient()
    if isLight() then
        UI.themeGradients[THEME] = {Color3.fromRGB(250, 251, 254), Color3.fromRGB(196, 205, 224)}
    else
        UI.themeGradients[THEME] = {Color3.fromRGB(10, 132, 255), Color3.fromRGB(94, 92, 230)}
    end
end
setThemeGradient()

local ORB_STYLES = {
    ["Aurora"]   = {{10, 132, 255}, {191, 90, 242}, {50, 215, 215}, {255, 105, 180}},
    ["Atardecer"]= {{255, 149, 0}, {255, 69, 58}, {255, 105, 180}, {191, 90, 242}},
    ["Oceano"]   = {{10, 132, 255}, {50, 215, 215}, {94, 92, 230}, {100, 210, 255}},
    ["Menta"]    = {{48, 209, 88}, {50, 215, 215}, {100, 210, 255}, {255, 214, 10}},
    ["Rosa"]     = {{255, 105, 180}, {191, 90, 242}, {255, 159, 200}, {255, 69, 120}},
}
local ORB_STYLE_NAMES = {"Aurora", "Atardecer", "Oceano", "Menta", "Rosa"}

local orig = setmetatable({}, {__mode = "k"})   -- [inst] = {bg=, bt=} / {vis=}
local orbLayers = {}                             -- {layer=Frame, orbs={...}}
local skinConn
local blur

local function isApple() return S.ThemeColor == THEME end
local function isGalaxy() return S.ThemeColor == "Galaxy" end
local function lum(c) return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 end

local function root() return _G.NexOs_ScreenGui end

-- ---------------------------------------------------------------- piel de cristal
local SKIP_NAMES = {ActiveBar = true, Star = true, Knob = true, Thumb = true, Dot = true}

local TEXT_DARK = Color3.fromRGB(28, 30, 40)

local function glassify(inst)
    if orig[inst] then return end
    if inst:GetAttribute("NxOrb") then return end
    if inst:IsA("ImageLabel") and inst:GetAttribute("CarbonMode") ~= nil then
        orig[inst] = {vis = inst.Visible}
        inst.Visible = false
        return
    end
    if inst.Name == "GalaxyStarContainer" and inst:IsA("Frame") then
        orig[inst] = {vis = inst.Visible}
        inst.Visible = false
        return
    end
    if not inst:IsA("GuiObject") or SKIP_NAMES[inst.Name] or inst.Name:find("^Nx") then return end
    local light = isLight()
    local o = {}
    -- fondo
    if not inst:IsA("TextBox") then
        local bt = inst.BackgroundTransparency
        local c = inst.BackgroundColor3
        if bt < 0.97 and lum(c) <= 0.26 then
            o.bg, o.bt = c, bt
            local glass = (S.GlassOpacity or 55) / 100
            if light then
                -- cristal blanco/plateado: mas claro cuanto mas "elevado" era el original
                local v = 0.86 + lum(c) * 0.5
                inst.BackgroundColor3 = Color3.new(v - 0.015, v, math.min(1, v + 0.03))
                inst.BackgroundTransparency = math.clamp(0.30 + bt * 0.25 + glass * 0.35, 0.32, 0.88)
            else
                inst.BackgroundColor3 = Color3.new(c.R * 0.55 + 0.11, c.G * 0.55 + 0.12, c.B * 0.55 + 0.18)
                inst.BackgroundTransparency = math.clamp(0.20 + bt * 0.4 + glass * 0.5, 0.25, 0.92)
            end
        end
    end
    -- texto: en modo claro el texto blanco pasa a gris oscuro para que se lea sobre el cristal
    if light and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
        local tc = inst.TextColor3
        if lum(tc) > 0.72 then
            o.tc, o.ts = tc, inst.TextStrokeTransparency
            inst.TextColor3 = TEXT_DARK
            inst.TextStrokeTransparency = 1
        end
    end
    if next(o) then orig[inst] = o end
end

local function unglassifyAll()
    for inst, o in pairs(orig) do
        if inst and inst.Parent then
            pcall(function()
                if o.bg then inst.BackgroundColor3 = o.bg; inst.BackgroundTransparency = o.bt end
                if o.tc then inst.TextColor3 = o.tc; inst.TextStrokeTransparency = o.ts end
                if o.vis ~= nil then inst.Visible = o.vis end
            end)
        end
    end
    table.clear(orig)
end

local function addStroke(win)
    if win:FindFirstChild("NxGlassStroke") then return end
    local st = Instance.new("UIStroke")
    st.Name = "NxGlassStroke"
    st.Color = Color3.fromRGB(255, 255, 255)
    st.Transparency = isLight() and 0.15 or 0.78
    st.Thickness = isLight() and 1.5 or 1
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = win
    if isLight() and not win:FindFirstChild("NxGlassSheenFrame") then
        -- reflejo diagonal como el cristal liquido de iOS 26
        local g = Instance.new("UIGradient")
        g.Name = "NxGlassSheen"
        g.Rotation = 35
        g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 212, 228))
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.88), NumberSequenceKeypoint.new(1, 0.7)
        })
        local f = Instance.new("Frame")
        f.Name = "NxGlassSheenFrame"
        f:SetAttribute("NxOrb", true)
        f.Size = UDim2.fromScale(1, 1)
        f.BackgroundColor3 = Color3.new(1, 1, 1)
        f.BackgroundTransparency = 0
        f.BorderSizePixel = 0
        f.ZIndex = 0
        f.Active = false
        local cr = win:FindFirstChildOfClass("UICorner")
        if cr then Instance.new("UICorner", f).CornerRadius = cr.CornerRadius end
        g.Parent = f
        f.Parent = win
    end
end

local function removeStrokes()
    local g = root()
    if not g then return end
    for _, d in ipairs(g:GetDescendants()) do
        if d.Name == "NxGlassStroke" or d.Name == "NxGlassSheenFrame" then pcall(function() d:Destroy() end) end
    end
end

-- ---------------------------------------------------------------- bolitas flotantes
local function clearOrbs()
    for _, l in ipairs(orbLayers) do pcall(function() l.layer:Destroy() end) end
    table.clear(orbLayers)
end

local function makeOrbLayer(parent, zindex)
    local pal = ORB_STYLES[S.OrbStyle] or ORB_STYLES.Aurora
    local layer = Instance.new("Frame")
    layer.Name = "NxOrbLayer"
    layer:SetAttribute("NxOrb", true)
    layer.BackgroundTransparency = 1
    layer.BorderSizePixel = 0
    layer.Size = UDim2.fromScale(1, 1)
    layer.ClipsDescendants = true
    layer.Active = false
    layer.ZIndex = zindex
    local corner = parent:FindFirstChildOfClass("UICorner")
    if corner then Instance.new("UICorner", layer).CornerRadius = corner.CornerRadius end
    local orbs = {}
    local count = math.clamp(S.OrbCount or 3, 1, 8)
    for i = 1, count do
        local c = pal[(i - 1) % #pal + 1]
        local col = Color3.fromRGB(c[1], c[2], c[3])
        local size = 0.55 + math.random() * 0.35                 -- diametro relativo al ancho
        local group = Instance.new("Frame")
        group:SetAttribute("NxOrb", true)
        group.BackgroundTransparency = 1
        group.AnchorPoint = Vector2.new(0.5, 0.5)
        group.SizeConstraint = Enum.SizeConstraint.RelativeXX
        group.Size = UDim2.fromScale(size, size)
        group.ZIndex = zindex
        group.Parent = layer
        -- 3 capas concentricas = bola con halo suave
        for k, spec in ipairs(isLight() and {{1, 0.90}, {0.72, 0.84}, {0.44, 0.76}} or {{1, 0.93}, {0.72, 0.88}, {0.44, 0.82}}) do
            local f = Instance.new("Frame")
            f:SetAttribute("NxOrb", true)
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.Position = UDim2.fromScale(0.5, 0.5)
            f.SizeConstraint = Enum.SizeConstraint.RelativeXX
            f.Size = UDim2.fromScale(spec[1], spec[1])
            f.BackgroundColor3 = col
            f.BackgroundTransparency = spec[2]
            f.BorderSizePixel = 0
            f.ZIndex = zindex
            Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
            f.Parent = group
        end
        orbs[i] = {
            frame = group,
            cx = 0.1 + math.random() * 0.8, cy = 0.1 + math.random() * 0.8,
            ax = 0.10 + math.random() * 0.22, ay = 0.10 + math.random() * 0.22,
            sx = 0.10 + math.random() * 0.16, sy = 0.08 + math.random() * 0.14,
            px = math.random() * 6.28, py = math.random() * 6.28,
        }
    end
    layer.Parent = parent
    table.insert(orbLayers, {layer = layer, orbs = orbs, parent = parent})
end

local function buildOrbs()
    clearOrbs()
    if S.FloatingOrbs == false or not (isApple() or isGalaxy()) then return end
    local g = root()
    if not g then return end
    if isGalaxy() then
        for _, d in ipairs(g:GetDescendants()) do
            if d.Name == "GalaxyStarContainer" and d:IsA("Frame") then makeOrbLayer(d, 1) end
        end
    else
        for _, w in pairs(UI.windows or {}) do
            if w.Frame and w.Frame.Parent then makeOrbLayer(w.Frame, 0) end
        end
        local main = g:FindFirstChild("MainUIContainer")
        for _, d in ipairs(main and main:GetChildren() or {}) do
            if d:IsA("Frame") and d.BackgroundTransparency < 0.99 and d.AbsoluteSize.X >= 300 and not d:FindFirstChild("NxOrbLayer") then
                makeOrbLayer(d, 0)
            end
        end
    end
end

do
    local acc = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        if #orbLayers == 0 or not State.uiVisible then return end
        acc += dt
        if acc < 1 / 24 then return end
        acc = 0
        local t = os.clock() * ((S.OrbSpeed or 100) / 100)
        for i = #orbLayers, 1, -1 do
            local l = orbLayers[i]
            if not (l.layer and l.layer.Parent) then
                table.remove(orbLayers, i)
            elseif l.parent.Visible ~= false then
                for _, o in ipairs(l.orbs) do
                    o.frame.Position = UDim2.fromScale(
                        o.cx + math.sin(t * o.sx + o.px) * o.ax,
                        o.cy + math.cos(t * o.sy + o.py) * o.ay)
                end
            end
        end
    end)
    Utils.registerCleanup("AppleGlassOrbs", function() conn:Disconnect(); clearOrbs() end)
end

-- ---------------------------------------------------------------- desenfoque real
local function setBlur(on)
    if on and (S.GlassBlur or 0) > 0 then
        if not blur or not blur.Parent then
            blur = Instance.new("BlurEffect")
            blur.Name = "NxGlassBlur"
            blur.Size = 0
            blur.Parent = Lighting
        end
        TweenService:Create(blur, TweenInfo.new(0.3), {Size = S.GlassBlur}):Play()
    elseif blur then
        local b = blur
        blur = nil
        local tw = TweenService:Create(b, TweenInfo.new(0.25), {Size = 0})
        tw:Play()
        tw.Completed:Connect(function() pcall(function() b:Destroy() end) end)
    end
end

-- ---------------------------------------------------------------- aplicar / quitar
local applying = false
local function skinAll()
    local g = root()
    if not g then return end
    for _, d in ipairs(g:GetDescendants()) do pcall(glassify, d) end
    for _, w in pairs(UI.windows or {}) do
        if w.Frame then pcall(addStroke, w.Frame) end
    end
end

local function refresh()
    if applying then return end
    applying = true
    local ok, err = pcall(function()
        if isApple() then
            skinAll()
            if not skinConn then
                local g = root()
                if g then
                    skinConn = g.DescendantAdded:Connect(function(d)
                        if isApple() then task.defer(function() pcall(glassify, d) end) end
                    end)
                end
            end
        else
            if skinConn then skinConn:Disconnect(); skinConn = nil end
            unglassifyAll()
            removeStrokes()
        end
        buildOrbs()
        setBlur(isApple() and State.uiVisible ~= false)
    end)
    applying = false
    if not ok then warn("[AppleGlass] " .. tostring(err)) end
end

VH.AppleGlass = {refresh = refresh}

-- el motor de temas / transparencia puede reponer fondos: reaplicamos despues de cada cambio
local function wrap(name)
    local f = UI[name]
    if type(f) ~= "function" or UI["_nxAG_" .. name] then return end
    UI["_nxAG_" .. name] = true
    UI[name] = function(...)
        local r = table.pack(f(...))
        task.defer(refresh)
        return table.unpack(r, 1, r.n)
    end
end
wrap("applyThemeColor")
wrap("applyTransparencyMode")
wrap("applyCarbonTint")

-- desenfoque solo con el menu visible
task.spawn(function()
    local last
    while State.uiRunning ~= false do
        local vis = isApple() and State.uiVisible ~= false
        if vis ~= last then last = vis; pcall(setBlur, vis) end
        task.wait(0.3)
    end
    pcall(setBlur, false)
end)

Utils.registerCleanup("AppleGlass", function()
    if skinConn then skinConn:Disconnect(); skinConn = nil end
    unglassifyAll(); removeStrokes(); clearOrbs()
    if blur then pcall(function() blur:Destroy() end); blur = nil end
end)

-- ---------------------------------------------------------------- UI
UI.registerModule("Misc", "Glass Theme", 180, 420, false, false, function()
    -- boton rapido: activa el tema
    UI.applyThemeColor(THEME); saveConfig()
    Utils.notify("Tema Apple Glass activado", Color3.fromRGB(10, 132, 255))
end, function(drawer)
    UI.addSectionHeader(drawer, "Tema")
    UI.addButtonOption(drawer, "Activar Apple Glass", function()
        UI.applyThemeColor(THEME); saveConfig()
    end)
    UI.addButtonOption(drawer, "Volver a Galaxy", function()
        UI.applyThemeColor("Galaxy"); saveConfig()
    end)
    UI.addDropdownOption(drawer, "Modo", {"Claro", "Oscuro"}, isLight() and 1 or 2, function(_, opt)
        S.GlassMode = opt
        setThemeGradient()
        unglassifyAll(); removeStrokes(); clearOrbs()
        if isApple() then UI.applyThemeColor(THEME) else task.defer(refresh) end
        saveConfig()
    end)
    UI.addSliderOption(drawer, "Cristal (transparencia %)", 0, 100, S.GlassOpacity, function(v)
        S.GlassOpacity = v
        unglassifyAll(); task.defer(refresh); saveConfig()
    end)
    UI.addSliderOption(drawer, "Desenfoque del juego", 0, 24, S.GlassBlur, function(v)
        S.GlassBlur = v
        setBlur(false); task.defer(function() setBlur(isApple() and State.uiVisible ~= false) end); saveConfig()
    end)
    UI.addSectionHeader(drawer, "Bolitas flotantes (Apple Glass y Galaxy)")
    UI.addToggleOption(drawer, "Mostrar bolitas", S.FloatingOrbs ~= false, function(v)
        S.FloatingOrbs = v; refresh(); saveConfig()
    end)
    UI.addDropdownOption(drawer, "Paleta", ORB_STYLE_NAMES, table.find(ORB_STYLE_NAMES, S.OrbStyle) or 1, function(_, opt)
        S.OrbStyle = opt; refresh(); saveConfig()
    end)
    UI.addSliderOption(drawer, "Cantidad por ventana", 1, 8, S.OrbCount, function(v)
        S.OrbCount = v; refresh(); saveConfig()
    end)
    UI.addSliderOption(drawer, "Velocidad (%)", 20, 300, S.OrbSpeed, function(v)
        S.OrbSpeed = v; saveConfig()
    end)
end, false)

task.delay(1.5, refresh)
