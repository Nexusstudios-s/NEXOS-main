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
default("FloatingOrbsV2", false)   -- apagadas por defecto (el usuario las encontro feas)
default("OrbCount", 3)          -- bolitas por ventana
default("OrbSpeed", 100)        -- %
default("OrbStyle", "Aurora")
default("GlassBlur", 14)        -- 0 = sin desenfoque
default("GlassAlpha", 80)     -- % de cristal (mas = mas transparente)
default("GlassMode", "Claro")   -- "Claro" = Liquid Glass plateado (como iOS 26) | "Oscuro"
local function isLight() return S.GlassMode ~= "Oscuro" end

UI.themeColors[THEME] = Color3.fromRGB(98, 130, 224)
local function setThemeGradient()
    UI.themeGradients[THEME] = {Color3.fromRGB(98, 130, 224), Color3.fromRGB(98, 130, 224)}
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

local rawApplyTransparency = UI.applyTransparencyMode
local saved = nil   -- ajustes de UI que cambiamos y hay que devolver
local function isApple() return S.ThemeColor == THEME end
local function isGalaxy() return S.ThemeColor == "Galaxy" end
local function lum(c) return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 end

local function root() return _G.NexOs_ScreenGui end

-- ---------------------------------------------------------------- piel de cristal
local SKIP_NAMES = {ActiveBar = true, Star = true, Knob = true, Thumb = true, Dot = true}

local enforcing = false
local function targetFor(inst, bt)
    local glass = (S.GlassAlpha or 80) / 100            -- 0.3 .. 0.97
    if inst:IsA("TextBox") then return math.max(bt, math.clamp(glass - 0.2, 0.4, 0.85)) end
    return math.max(bt, glass)
end

local function glassify(inst)
    if orig[inst] then return end
    if inst:GetAttribute("NxOrb") then return end
    if inst:IsA("ImageLabel") and (inst.Name == "CarbonBg" or inst:GetAttribute("CarbonMode") ~= nil) then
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
    local bt = inst.BackgroundTransparency
    if bt >= 0.97 or lum(inst.BackgroundColor3) > 0.3 then return end
    local o = {bt = bt, bg = inst.BackgroundColor3}
    orig[inst] = o
    inst.BackgroundTransparency = targetFor(inst, bt)
    -- el menu anima la transparencia en hover/toggle: la volvemos a fijar para que siga siendo cristal
    o.conn = inst:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
        if enforcing or not isApple() then return end
        local want = targetFor(inst, inst.BackgroundTransparency)
        if inst.BackgroundTransparency < want and inst.BackgroundTransparency < 0.97 then
            enforcing = true
            inst.BackgroundTransparency = want
            enforcing = false
        end
    end)
end

local function unglassifyAll()
    for inst, o in pairs(orig) do
        if inst and inst.Parent then
            if o.conn then o.conn:Disconnect() end
            pcall(function()
                if o.bg then inst.BackgroundTransparency = o.bt end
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
    st.Transparency = 0.7
    st.Thickness = 1
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = win
    if not win:FindFirstChild("NxGlassSheenFrame") then
        -- reflejo diagonal plateado por ENCIMA del fondo y DEBAJO del contenido (el texto no se toca)
        local base = isLight() and 0.90 or 0.95                       -- transparencia al inicio del reflejo
        local boost = ((S.GlassAlpha or 80) - 80) / 100 * 0.3       -- el slider lo sube o baja
        local g = Instance.new("UIGradient")
        g.Name = "NxGlassSheen"
        g.Rotation = 35
        g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 200, 222))
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, math.clamp(base - boost, 0.2, 0.97)),
            NumberSequenceKeypoint.new(0.5, math.clamp(base + 0.22 - boost, 0.3, 0.98)),
            NumberSequenceKeypoint.new(1, math.clamp(base + 0.08 - boost, 0.25, 0.98)),
        })
        local f = Instance.new("Frame")
        f.Name = "NxGlassSheenFrame"
        f:SetAttribute("NxOrb", true)
        f.Size = UDim2.fromScale(1, 1)
        f.BackgroundColor3 = Color3.new(1, 1, 1)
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
    if S.FloatingOrbsV2 ~= true or not (isApple() or isGalaxy()) then return end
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
local skinGen = 0
local function skinAll()
    local g = root()
    if not g then return end
    skinGen += 1
    local my = skinGen
    for _, w in pairs(UI.windows or {}) do
        if w.Frame then pcall(addStroke, w.Frame) end
    end
    -- se procesa por lotes (200 instancias por frame): antes era UN solo bucle de miles de instancias y congelaba
    task.spawn(function()
        local list = g:GetDescendants()
        local n = 0
        for i = 1, #list do
            if my ~= skinGen or not isApple() then return end
            local d = list[i]
            if not orig[d] then pcall(glassify, d) end
            n += 1
            if n >= 200 then n = 0; task.wait() end
        end
    end)
end

local function refresh()
    if applying then return end
    applying = true
    local ok, err = pcall(function()
        if isApple() then
            if not saved then
                saved = {carbon = S.PanelCarbonBg, mode = S.UITransparencyMode or "Classic"}
                S.PanelCarbonBg = false
                if rawApplyTransparency then pcall(rawApplyTransparency, "See-Through") end
            end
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
            skinGen += 1   -- cancela cualquier pasada en curso
            if skinConn then skinConn:Disconnect(); skinConn = nil end
            unglassifyAll()
            removeStrokes()
            if saved then
                S.PanelCarbonBg = saved.carbon
                if rawApplyTransparency then pcall(rawApplyTransparency, saved.mode) end
                saved = nil
            end
        end
        buildOrbs()
        setBlur(isApple() and State.uiVisible ~= false)
    end)
    applying = false
    if not ok then warn("[AppleGlass] " .. tostring(err)) end
end

local refreshQueued = false
local function scheduleRefresh()
    if refreshQueued then return end
    refreshQueued = true
    task.delay(0.25, function()
        refreshQueued = false
        refresh()
    end)
end
VH.AppleGlass = {refresh = scheduleRefresh}

-- el motor de temas / transparencia puede reponer fondos: reaplicamos despues de cada cambio
local savedGradient
local function wrap(name)
    local f = UI[name]
    if type(f) ~= "function" or UI["_nxAG_" .. name] then return end
    UI["_nxAG_" .. name] = true
    UI[name] = function(...)
        if name == "applyThemeColor" then
            local want = ...
            want = want or S.ThemeColor
            if want == THEME then
                -- header en color solido: nada de degradados arcoiris que se mueven
                if not savedGradient then savedGradient = S.ThemeGradientStyle or "Linear Gradient" end
                S.ThemeGradientStyle = "Solid Color"
            elseif savedGradient then
                S.ThemeGradientStyle = savedGradient
                savedGradient = nil
            end
        end
        local r = table.pack(f(...))
        scheduleRefresh()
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
    UI.addDropdownOption(drawer, "Modo", {"Plateado", "Humo"}, isLight() and 1 or 2, function(_, opt)
        S.GlassMode = (opt == "Humo") and "Oscuro" or "Claro"
        setThemeGradient()
        unglassifyAll(); removeStrokes(); clearOrbs()
        if isApple() then UI.applyThemeColor(THEME) else scheduleRefresh() end
        saveConfig()
    end)
    UI.addSliderOption(drawer, "Transparencia del cristal (%)", 30, 97, S.GlassAlpha, function(v)
        S.GlassAlpha = v
        unglassifyAll(); removeStrokes(); scheduleRefresh(); saveConfig()
    end)
    UI.addSliderOption(drawer, "Desenfoque del juego", 0, 24, S.GlassBlur, function(v)
        S.GlassBlur = v
        setBlur(false); task.defer(function() setBlur(isApple() and State.uiVisible ~= false) end); saveConfig()
    end)
    UI.addSectionHeader(drawer, "Bolitas flotantes (Apple Glass y Galaxy)")
    UI.addToggleOption(drawer, "Mostrar bolitas", S.FloatingOrbsV2 == true, function(v)
        S.FloatingOrbsV2 = v; refresh(); saveConfig()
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

task.delay(1.5, function() if isApple() then UI.applyThemeColor(THEME) else refresh() end end)
