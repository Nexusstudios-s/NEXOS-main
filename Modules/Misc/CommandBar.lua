-- NexOs Command Bar
-- Barra de comandos rápida: abre con una tecla (por defecto ";"), escribe y Enter.
--   fly            -> alterna el módulo "Fly Mode" (también acepta nombres parciales: "esp box")
--   on/off/toggle <módulo>
--   ws <n>  jp <n>  gravity <n>  fov <n>
--   tp <jugador>  view <jugador>  unview  card <jugador>
--   rejoin  hop  servers  re  help
-- Tab autocompleta, flechas navegan sugerencias/historial, Esc cierra.
-- No usa el chat de Roblox, así que otros jugadores NO ven tus comandos.
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local RunService = Services.RunService or game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local Workspace = Services.Workspace or game:GetService("Workspace")
local LP = Services.LP or Players.LocalPlayer

local rawNotify = Utils.notify
local currentSource = nil -- "chat" cuando el comando viene del chat de Roblox
local function notify(msg, color)
    rawNotify(msg, color)
    if currentSource == "chat" and VH.ChatBridge and VH.ChatBridge.info then
        pcall(VH.ChatBridge.info, tostring(msg))
    end
end
local registerModule = UI.registerModule
local addKeybindOption = UI.addKeybindOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig

if S.CommandBarActive == nil then S.CommandBarActive = true end
if typeof(S.CommandBarKey) ~= "EnumItem" then S.CommandBarKey = Enum.KeyCode.Semicolon end

local MAX_SUGGESTIONS = 7
local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)
local GRAY = Color3.fromRGB(160, 160, 165)

local gui, frame, box, sugFrame, scale
local sugRows = {}
local suggestions = {}
local selected = 0
local isOpen = false
local history, historyIdx = {}, 0
local conns = {}

local function accent()
    return State.currentThemeColor or Color3.fromRGB(141, 47, 196)
end

local function norm(s)
    return (tostring(s or ""):lower():gsub("[^%w]", ""))
end

local function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- ============================================================================
-- Búsqueda de módulos y jugadores
-- ============================================================================
local function moduleNames()
    local list = {}
    for name in pairs(UI.moduleButtons or {}) do
        if name ~= "Command Bar" then table.insert(list, name) end
    end
    table.sort(list)
    return list
end

local function findModule(query)
    local q = norm(query)
    if q == "" then return nil end
    local best, bestScore
    for name, item in pairs(UI.moduleButtons or {}) do
        local n = norm(name)
        local score
        if n == q then score = 0
        elseif n:sub(1, #q) == q then score = 100 + #n
        elseif n:find(q, 1, true) then score = 1000 + #n end
        if score and (not bestScore or score < bestScore) then best, bestScore = name, score end
    end
    if best then return best, UI.moduleButtons[best] end
    return nil
end

local function findPlayer(query)
    local q = tostring(query or ""):lower()
    if q == "" then return nil end
    local best, bestScore
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local n, d = p.Name:lower(), p.DisplayName:lower()
            local score
            if n == q or d == q then score = 0
            elseif n:sub(1, #q) == q or d:sub(1, #q) == q then score = 100
            elseif n:find(q, 1, true) or d:find(q, 1, true) then score = 200 end
            if score and (not bestScore or score < bestScore) then best, bestScore = p, score end
        end
    end
    return best
end

local function humanoid()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function root()
    local c = LP.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
end

-- ============================================================================
-- Comandos
-- ============================================================================
local commands = {}   -- [nombre] = { desc, usage, arg = "module"|"player"|nil, run = function(args) }
local aliases = {}

local function addCommand(name, def, ...)
    commands[name] = def
    for _, a in ipairs({ ... }) do aliases[a] = name end
end

local function setModule(arg, mode)
    local name, item = findModule(arg)
    if not item then notify("Module not found: " .. tostring(arg), RED); return end
    if not item.IsToggle then
        -- Módulo de acción: ejecuta su callback y, si tiene panel (p. ej. Server Browser), lo abre
        pcall(item.SetActive, true)
        if item.HasOptions and item.OpenOptions then pcall(item.OpenOptions, false) end
        notify(name .. " executed", GREEN)
        return
    end
    local want
    if mode == "on" then want = true elseif mode == "off" then want = false else want = not item.IsActive() end
    item.SetActive(want)
    notify(name .. (want and " enabled" or " disabled"), want and GREEN or GRAY)
end

addCommand("toggle", { desc = "Alterna un módulo", usage = "toggle <módulo>", arg = "module",
    run = function(a) setModule(a, "toggle") end }, "t")
addCommand("on", { desc = "Enciende un módulo", usage = "on <módulo>", arg = "module",
    run = function(a) setModule(a, "on") end })
addCommand("off", { desc = "Apaga un módulo", usage = "off <módulo>", arg = "module",
    run = function(a) setModule(a, "off") end })

addCommand("ws", { desc = "WalkSpeed", usage = "ws <número>",
    run = function(a)
        local n, h = tonumber(a), humanoid()
        if not n or not h then notify("Usage: ws <number>", RED); return end
        h.WalkSpeed = math.clamp(n, 0, 1000); notify("WalkSpeed = " .. n, GREEN)
    end }, "speed", "walkspeed")
addCommand("jp", { desc = "JumpPower", usage = "jp <número>",
    run = function(a)
        local n, h = tonumber(a), humanoid()
        if not n or not h then notify("Usage: jp <number>", RED); return end
        pcall(function() h.UseJumpPower = true end)
        h.JumpPower = math.clamp(n, 0, 1000); notify("JumpPower = " .. n, GREEN)
    end }, "jump", "jumppower")
addCommand("gravity", { desc = "Gravedad del mundo", usage = "gravity <número>",
    run = function(a)
        local n = tonumber(a)
        if not n then notify("Usage: gravity <number>", RED); return end
        Workspace.Gravity = math.clamp(n, 0, 500); notify("Gravity = " .. n, GREEN)
    end }, "grav")
addCommand("fov", { desc = "Campo de visión", usage = "fov <número>",
    run = function(a)
        local n, cam = tonumber(a), Workspace.CurrentCamera
        if not n or not cam then notify("Usage: fov <number>", RED); return end
        cam.FieldOfView = math.clamp(n, 1, 120); notify("FOV = " .. n, GREEN)
    end })

addCommand("tp", { desc = "Teletransporta junto a un jugador", usage = "tp <jugador>", arg = "player",
    run = function(a)
        local p, r = findPlayer(a), root()
        local tr = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if not p then notify("Player not found: " .. tostring(a), RED); return end
        if not r or not tr then notify("Character not ready", RED); return end
        r.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
        notify("Teleported to " .. p.DisplayName, GREEN)
    end }, "goto", "to")
addCommand("view", { desc = "Espectea a un jugador", usage = "view <jugador>", arg = "player",
    run = function(a)
        local p = findPlayer(a)
        if not p then notify("Player not found: " .. tostring(a), RED); return end
        if Utils.spectatePlayer then Utils.spectatePlayer(p) end
    end }, "spectate", "spec")
addCommand("unview", { desc = "Deja de espectear", usage = "unview",
    run = function() if Utils.spectatePlayer then Utils.spectatePlayer(nil) end end }, "unspectate", "unspec")
addCommand("card", { desc = "Abre la tarjeta de un jugador", usage = "card <jugador>", arg = "player",
    run = function(a)
        local p = findPlayer(a)
        if not p then notify("Player not found: " .. tostring(a), RED); return end
        if VH.PlayerCard and VH.PlayerCard.open then VH.PlayerCard.open(p)
        else notify("Player Card module is not loaded", RED) end
    end }, "info", "inspect")

addCommand("re", { desc = "Reaparecer", usage = "re",
    run = function() local h = humanoid(); if h then h.Health = 0 end end }, "respawn", "reset")
addCommand("rejoin", { desc = "Volver a entrar al mismo servidor", usage = "rejoin",
    run = function()
        notify("Rejoining...", GRAY)
        pcall(function()
            if #Players:GetPlayers() <= 1 then LP:Kick("\nRejoining..."); task.wait(); TeleportService:Teleport(game.PlaceId, LP)
            else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
        end)
    end }, "rj")
addCommand("servers", { desc = "Abre el buscador de servidores", usage = "servers",
    run = function()
        if VH.ServerBrowser and VH.ServerBrowser.open then VH.ServerBrowser.open()
        else notify("Server Browser module is not loaded", RED) end
    end }, "sb")
addCommand("hop", { desc = "Salta a otro servidor al azar", usage = "hop",
    run = function()
        if VH.ServerBrowser and VH.ServerBrowser.hop then VH.ServerBrowser.hop()
        else notify("Server Browser module is not loaded", RED) end
    end }, "serverhop")

addCommand("g", { desc = "Manda un mensaje al chat global de NexOs", usage = "g <mensaje>",
    run = function(a)
        if VH.ChatBridge then VH.ChatBridge.sendGlobal(a)
        else notify("Chat Bridge module is not loaded", RED) end
    end }, "global")
addCommand("say", { desc = "Dice algo en el chat de Roblox", usage = "say <mensaje>",
    run = function(a)
        if not VH.ChatBridge then notify("Chat Bridge module is not loaded", RED); return end
        if not VH.ChatBridge.say(a) then notify("No se pudo enviar al chat de Roblox", RED) end
    end }, "chat")
addCommand("gmode", { desc = "Modo global: el chat de Roblox escribe al global", usage = "gmode",
    run = function()
        if VH.ChatBridge then VH.ChatBridge.setGlobalMode(not S.ChatBridgeGlobalMode)
        else notify("Chat Bridge module is not loaded", RED) end
    end })
addCommand("mirror", { desc = "Muestra el chat global en el chat de Roblox", usage = "mirror",
    run = function()
        if VH.ChatBridge then VH.ChatBridge.setMirror(not S.ChatBridgeMirror)
        else notify("Chat Bridge module is not loaded", RED) end
    end })
addCommand("farm", { desc = "Auto Farm: farm on/off/scan", usage = "farm [on|off|scan]",
    run = function(a)
        a = trim(a):lower()
        if a == "scan" then
            local f = VH.AutoFarm
            if not f or not f.scan then notify("Auto Farm module is not loaded", RED); return end
            notify("Scanning...", GRAY)
            f.scan(function(npcs, items, prompts)
                notify(string.format("Farm: %d mobs, %d items, %d prompts", #npcs, #items, #prompts), GREEN)
            end)
        elseif a == "on" or a == "off" then
            setModule("Auto Farm", a)
        else
            setModule("Auto Farm", "toggle")
        end
    end }, "autofarm")
addCommand("kill", { desc = "Auto Kill: kill <jugador> | kill all", usage = "kill <jugador|all>", arg = "player",
    run = function(a)
        local ak = VH.AutoKill
        if not ak then notify("Auto Kill module is not loaded", RED); return end
        a = trim(a)
        if a == "" or a:lower() == "all" then ak.kill("all"); return end
        local p = findPlayer(a)
        if not p then notify("Player not found: " .. a, RED); return end
        ak.kill(p.Name)
    end }, "autokill", "k")
addCommand("unkill", { desc = "Apaga Auto Kill", usage = "unkill",
    run = function() if VH.AutoKill then VH.AutoKill.stop() end end }, "stopkill")
addCommand("allies", { desc = "Lista tus aliados detectados (team check)", usage = "allies",
    run = function()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and Utils.isAlly and Utils.isAlly(p) then table.insert(list, p.DisplayName) end
        end
        notify(#list > 0 and ("Aliados: " .. table.concat(list, ", ")) or "No se detectaron aliados", #list > 0 and GREEN or GRAY)
    end }, "team")

local function showHelp()
    local names = {}
    for n in pairs(commands) do table.insert(names, n) end
    table.sort(names)
    notify("Commands: " .. table.concat(names, ", ") .. "  |  or type any module name", Color3.fromRGB(110, 180, 225))
end
addCommand("help", { desc = "Lista los comandos", usage = "help", run = showHelp }, "cmds", "?")

-- ============================================================================
-- Ejecución
-- ============================================================================
local function execute(text, source)
    currentSource = source
    text = trim((tostring(text or ""):gsub("^[;/]+", "")))
    if text == "" then currentSource = nil; return end
    table.insert(history, text)
    if #history > 30 then table.remove(history, 1) end
    historyIdx = #history + 1

    local cmd, rest = text:match("^(%S+)%s*(.-)$")
    cmd = cmd:lower()
    local name = commands[cmd] and cmd or aliases[cmd]
    if name then
        local ok, err = pcall(commands[name].run, rest)
        if not ok then notify("Command error: " .. tostring(err), RED) end
        currentSource = nil
        return
    end
    -- Sin comando: intenta alternar un módulo con el texto completo
    local modName, item = findModule(text)
    if item then
        local ok, err = pcall(setModule, text, "toggle")
        if not ok then notify("Command error: " .. tostring(err), RED) end
    else
        notify("Unknown command: " .. cmd .. "  (type 'help')", RED)
    end
    currentSource = nil
end

-- ============================================================================
-- Sugerencias
-- ============================================================================
local function moduleActive(name)
    local item = UI.moduleButtons and UI.moduleButtons[name]
    if item and item.IsToggle and item.IsActive then
        local ok, v = pcall(item.IsActive)
        return ok and v == true
    end
    return nil
end

-- Coincidencia difusa: prefijo > contiene > letras en orden (subsecuencia)
local function fuzzyScore(query, name)
    local q, n = norm(query), norm(name)
    if q == "" then return 500 end
    if n == q then return 0 end
    if n:sub(1, #q) == q then return 10 + #n end
    local at = n:find(q, 1, true)
    if at then return 100 + at + #n end
    local i = 1
    for c in q:gmatch(".") do
        i = n:find(c, i, true)
        if not i then return nil end
        i = i + 1
    end
    return 400 + #n
end

local function moduleMatches(query, limit, prefixInsert)
    local scored = {}
    for _, m in ipairs(moduleNames()) do
        local sc = fuzzyScore(query, m)
        if sc then scored[#scored + 1] = { m = m, sc = sc } end
    end
    table.sort(scored, function(x, y) if x.sc ~= y.sc then return x.sc < y.sc end return x.m < y.m end)
    local out = {}
    for i = 1, math.min(limit, #scored) do
        local m = scored[i].m
        out[#out + 1] = { label = m, desc = "module", kind = "MOD", active = moduleActive(m), insert = (prefixInsert or "") .. m }
    end
    return out
end

local function buildSuggestions(text)
    local out = {}
    local t = tostring(text or ""):gsub("^[;/]+", "")
    local cmd, rest = t:match("^(%S+)%s+(.*)$")
    if cmd then
        local name = commands[cmd:lower()] and cmd:lower() or aliases[cmd:lower()]
        local def = name and commands[name]
        if def and def.arg == "module" then
            return moduleMatches(rest, MAX_SUGGESTIONS, name .. " ")
        elseif def and def.arg == "player" then
            local q = rest:lower()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and (q == "" or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                    table.insert(out, { label = p.DisplayName, desc = "@" .. p.Name, kind = "PLR", insert = name .. " " .. p.Name })
                    if #out >= MAX_SUGGESTIONS then break end
                end
            end
            return out
        elseif def then
            table.insert(out, { label = def.usage, desc = def.desc, kind = "CMD", insert = nil })
            return out
        end
    end

    local q = t:lower()
    local names = {}
    for n in pairs(commands) do table.insert(names, n) end
    table.sort(names)
    for _, n in ipairs(names) do
        if q == "" or n:sub(1, #q) == q then
            table.insert(out, { label = commands[n].usage, desc = commands[n].desc, kind = "CMD", insert = n .. (((commands[n].arg or commands[n].usage:find("<")) and " ") or "") })
        end
        if #out >= MAX_SUGGESTIONS then return out end
    end
    if q ~= "" then
        for _, m in ipairs(moduleMatches(q, MAX_SUGGESTIONS - #out, "")) do table.insert(out, m) end
    end
    return out
end

local KIND_COLORS = {
    CMD = Color3.fromRGB(110, 170, 255),
    MOD = Color3.fromRGB(120, 230, 150),
    PLR = Color3.fromRGB(255, 190, 90),
}
local ROW_H = 30
local FOOT_H = 22

local function renderSuggestions()
    for i, entry in ipairs(sugRows) do
        local s = suggestions[i]
        local row = entry.Row
        row.Visible = s ~= nil
        if s then
            entry.Label.Text = s.label
            entry.Desc.Text = s.desc or ""
            local kc = KIND_COLORS[s.kind or "CMD"] or GRAY
            entry.Chip.Text = s.kind or "CMD"
            entry.Chip.TextColor3 = kc
            entry.ChipBg.BackgroundColor3 = kc
            if s.active ~= nil then
                entry.Dot.Visible = true
                entry.Dot.BackgroundColor3 = s.active and GREEN or Color3.fromRGB(90, 92, 105)
                entry.Desc.Text = s.active and "ON" or "OFF"
                entry.Desc.TextColor3 = s.active and GREEN or Color3.fromRGB(140, 142, 158)
            else
                entry.Dot.Visible = false
                entry.Desc.TextColor3 = Color3.fromRGB(140, 142, 158)
            end
            local sel = (i == selected)
            row.BackgroundTransparency = sel and 0.7 or 1
            row.BackgroundColor3 = accent()
            entry.Bar.Visible = sel
            entry.Bar.BackgroundColor3 = accent()
        end
    end
    local n = #suggestions
    sugFrame.Visible = n > 0
    sugFrame.Size = UDim2.new(1, 0, 0, n * ROW_H + FOOT_H + 10)
end

local function refresh()
    if not box then return end
    suggestions = buildSuggestions(box.Text)
    selected = 0
    renderSuggestions()
end

local function applySuggestion(s)
    if not s or not s.insert then return end
    box.Text = s.insert
    box.CursorPosition = #box.Text + 1
end

-- ============================================================================
-- GUI
-- ============================================================================
local function closeBar()
    if not isOpen then return end
    isOpen = false
    if gui then
        if scale and S.UIAnimations ~= false then
            local tw = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.94 })
            tw:Play()
            task.delay(0.12, function() if not isOpen and frame then frame.Visible = false end end)
        else
            frame.Visible = false
        end
        if box and box:IsFocused() then pcall(function() box:ReleaseFocus() end) end
    end
end

local function mouseOverSuggestions()
    if not sugFrame or not sugFrame.Visible then return false end
    local m = UserInputService:GetMouseLocation()
    local p, sz = sugFrame.AbsolutePosition, sugFrame.AbsoluteSize
    return m.X >= p.X and m.X <= p.X + sz.X and m.Y >= p.Y and m.Y <= p.Y + sz.Y
end

local function build()
    if gui and gui.Parent then return end
    gui = Instance.new("ScreenGui")
    gui.Name = "NexOsCommandBar"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local parent = (type(gethui) == "function" and gethui()) or Services.CoreGui
    local ok = parent and pcall(function() gui.Parent = parent end)
    if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

    frame = Instance.new("Frame")
    frame.Name = "Bar"
    frame.AnchorPoint = Vector2.new(0.5, 0)
    frame.Position = UDim2.new(0.5, 0, 0.14, 0)
    frame.Size = UDim2.new(0, 560, 0, 46)
    frame.BackgroundColor3 = Color3.fromRGB(14, 15, 22)
    frame.BackgroundTransparency = 0.06
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
    local grad = Instance.new("UIGradient")
    grad.Rotation = 90
    grad.Color = ColorSequence.new(Color3.fromRGB(30, 31, 44), Color3.fromRGB(12, 13, 19))
    grad.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Name = "Accent"; stroke.Thickness = 1.6; stroke.Color = accent(); stroke.Transparency = 0.1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = frame
    scale = Instance.new("UIScale"); scale.Scale = 1; scale.Parent = frame

    local shadow = Instance.new("ImageLabel")
    shadow.Name = "Shadow"; shadow.BackgroundTransparency = 1
    shadow.AnchorPoint = Vector2.new(0.5, 0.5); shadow.Position = UDim2.new(0.5, 0, 0.5, 6)
    shadow.Size = UDim2.new(1, 50, 1, 50); shadow.ZIndex = 0
    shadow.Image = "rbxassetid://1316045217"; shadow.ImageColor3 = Color3.new(0, 0, 0)
    shadow.ImageTransparency = 0.45; shadow.ScaleType = Enum.ScaleType.Slice
    shadow.SliceCenter = Rect.new(10, 10, 118, 118); shadow.Parent = frame

    -- icono redondeado a la izquierda
    local iconBg = Instance.new("Frame")
    iconBg.Name = "IconBg"; iconBg.Size = UDim2.new(0, 30, 0, 30); iconBg.Position = UDim2.new(0, 8, 0.5, -15)
    iconBg.BackgroundColor3 = accent(); iconBg.BackgroundTransparency = 0.7; iconBg.BorderSizePixel = 0; iconBg.Parent = frame
    Instance.new("UICorner", iconBg).CornerRadius = UDim.new(0, 9)
    local prompt = Instance.new("TextLabel")
    prompt.BackgroundTransparency = 1
    prompt.Size = UDim2.new(1, 0, 1, 0)
    prompt.Font = Enum.Font.GothamBlack; prompt.TextSize = 16; prompt.Text = ">_"
    prompt.TextColor3 = accent(); prompt.Name = "Prompt"; prompt.Parent = iconBg

    box = Instance.new("TextBox")
    box.Name = "Input"
    box.BackgroundTransparency = 1
    box.Size = UDim2.new(1, -112, 1, 0); box.Position = UDim2.new(0, 48, 0, 0)
    box.Font = Enum.Font.GothamMedium; box.TextSize = 16
    box.TextColor3 = Color3.fromRGB(242, 242, 250)
    box.PlaceholderText = "Comando o modulo...   (help)"
    box.PlaceholderColor3 = Color3.fromRGB(110, 112, 128)
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.Text = ""
    box.Parent = frame

    local esc = Instance.new("TextLabel")
    esc.Name = "EscHint"; esc.BackgroundColor3 = Color3.fromRGB(40, 42, 56); esc.BackgroundTransparency = 0.2
    esc.Size = UDim2.new(0, 36, 0, 20); esc.Position = UDim2.new(1, -46, 0.5, -10)
    esc.Font = Enum.Font.GothamBold; esc.TextSize = 10; esc.Text = "ESC"
    esc.TextColor3 = Color3.fromRGB(150, 152, 170); esc.BorderSizePixel = 0; esc.Parent = frame
    Instance.new("UICorner", esc).CornerRadius = UDim.new(0, 6)

    sugFrame = Instance.new("Frame")
    sugFrame.Name = "Suggestions"
    sugFrame.Position = UDim2.new(0, 0, 1, 8)
    sugFrame.Size = UDim2.new(1, 0, 0, 0)
    sugFrame.BackgroundColor3 = Color3.fromRGB(14, 15, 22)
    sugFrame.BackgroundTransparency = 0.06
    sugFrame.BorderSizePixel = 0
    sugFrame.Visible = false
    sugFrame.Parent = frame
    Instance.new("UICorner", sugFrame).CornerRadius = UDim.new(0, 14)
    local sGrad = Instance.new("UIGradient"); sGrad.Rotation = 90
    sGrad.Color = ColorSequence.new(Color3.fromRGB(26, 27, 38), Color3.fromRGB(12, 13, 19)); sGrad.Parent = sugFrame
    local sStroke = Instance.new("UIStroke"); sStroke.Thickness = 1; sStroke.Color = Color3.fromRGB(70, 72, 92)
    sStroke.Transparency = 0.35; sStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; sStroke.Parent = sugFrame
    local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 5); pad.PaddingBottom = UDim.new(0, 5)
    pad.PaddingLeft = UDim.new(0, 5); pad.PaddingRight = UDim.new(0, 5); pad.Parent = sugFrame
    local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = sugFrame

    for i = 1, MAX_SUGGESTIONS do
        local row = Instance.new("TextButton")
        row.Name = "Row" .. i; row.LayoutOrder = i
        row.Size = UDim2.new(1, 0, 0, ROW_H)
        row.BackgroundTransparency = 1; row.BorderSizePixel = 0; row.AutoButtonColor = false
        row.Text = ""; row.Visible = false; row.Parent = sugFrame
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

        local bar = Instance.new("Frame")
        bar.Name = "SelBar"; bar.Size = UDim2.new(0, 3, 0, 16); bar.Position = UDim2.new(0, 2, 0.5, -8)
        bar.BackgroundColor3 = accent(); bar.BorderSizePixel = 0; bar.Visible = false; bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local chipBg = Instance.new("Frame")
        chipBg.Name = "ChipBg"; chipBg.Size = UDim2.new(0, 34, 0, 16); chipBg.Position = UDim2.new(0, 10, 0.5, -8)
        chipBg.BackgroundTransparency = 0.82; chipBg.BorderSizePixel = 0; chipBg.Parent = row
        Instance.new("UICorner", chipBg).CornerRadius = UDim.new(0, 5)
        local chip = Instance.new("TextLabel")
        chip.Name = "Chip"; chip.BackgroundTransparency = 1; chip.Size = UDim2.new(1, 0, 1, 0)
        chip.Font = Enum.Font.GothamBold; chip.TextSize = 9; chip.Text = "CMD"; chip.Parent = chipBg

        local dot = Instance.new("Frame")
        dot.Name = "Dot"; dot.Size = UDim2.new(0, 7, 0, 7); dot.Position = UDim2.new(0, 52, 0.5, -3)
        dot.BorderSizePixel = 0; dot.Visible = false; dot.Parent = row
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

        local lbl = Instance.new("TextLabel")
        lbl.Name = "Label"; lbl.BackgroundTransparency = 1; lbl.Size = UDim2.new(0.55, -50, 1, 0); lbl.Position = UDim2.new(0, 64, 0, 0)
        lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 13; lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd; lbl.TextColor3 = Color3.fromRGB(238, 239, 248); lbl.Parent = row
        local desc = Instance.new("TextLabel")
        desc.Name = "Desc"; desc.BackgroundTransparency = 1; desc.Size = UDim2.new(0.45, -14, 1, 0); desc.Position = UDim2.new(0.55, 0, 0, 0)
        desc.Font = Enum.Font.Gotham; desc.TextSize = 11; desc.TextXAlignment = Enum.TextXAlignment.Right
        desc.TextTruncate = Enum.TextTruncate.AtEnd; desc.TextColor3 = Color3.fromRGB(140, 142, 158); desc.Parent = row
        row.Activated:Connect(function()
            applySuggestion(suggestions[i])
            box:CaptureFocus()
        end)
        row.MouseMoved:Connect(function()
            if selected ~= i then selected = i; renderSuggestions() end
        end)
        sugRows[i] = { Row = row, Label = lbl, Desc = desc, Chip = chip, ChipBg = chipBg, Dot = dot, Bar = bar }
    end

    local foot = Instance.new("TextLabel")
    foot.Name = "Footer"; foot.LayoutOrder = 100; foot.BackgroundTransparency = 1
    foot.Size = UDim2.new(1, 0, 0, FOOT_H); foot.Font = Enum.Font.Gotham; foot.TextSize = 10
    foot.TextColor3 = Color3.fromRGB(110, 112, 130)
    foot.Text = "Tab autocompletar    Up/Down elegir    Enter ejecutar    Esc cerrar    chat de Roblox: ;comando"
    foot.Parent = sugFrame

    box:GetPropertyChangedSignal("Text"):Connect(function()
        if box.Text:find("\t", 1, true) then box.Text = box.Text:gsub("\t", "") return end
        refresh()
    end)
    box.FocusLost:Connect(function(enter)
        if not enter and mouseOverSuggestions() then return end -- clic en una sugerencia
        local text = box.Text
        local picked = (selected > 0) and suggestions[selected] or nil
        if enter and picked and picked.insert and trim(picked.insert) ~= trim(text) then
            -- Enter con una sugerencia elegida con flechas: ejecutala
            text = picked.insert
        end
        closeBar()
        box.Text = ""
        if enter then task.spawn(execute, text) end
    end)
end

local function openBar()
    if not S.CommandBarActive then return end
    build()
    if isOpen then return end
    isOpen = true
    local c = accent()
    frame.Accent.Color = c
    frame.IconBg.BackgroundColor3 = c
    frame.IconBg.Prompt.TextColor3 = c
    frame.Visible = true
    if S.UIAnimations ~= false then
        scale.Scale = 0.94
        TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    else
        scale.Scale = 1
    end
    box.Text = ""
    box:CaptureFocus()
    -- La tecla que abrió la barra no debe escribirse dentro
    task.defer(function() RunService.RenderStepped:Wait(); if isOpen then box.Text = "" end; refresh() end)
end

-- ============================================================================
-- Entrada de teclado
-- ============================================================================
table.insert(conns, UserInputService.InputBegan:Connect(function(input, gp)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

    if isOpen and box and box:IsFocused() then
        if input.KeyCode == Enum.KeyCode.Tab then
            local s = suggestions[selected > 0 and selected or 1]
            applySuggestion(s)
        elseif input.KeyCode == Enum.KeyCode.Down then
            if #suggestions > 0 then selected = (selected % #suggestions) + 1; renderSuggestions() end
        elseif input.KeyCode == Enum.KeyCode.Up then
            if #suggestions > 0 and box.Text ~= "" then
                selected = (selected <= 1) and #suggestions or (selected - 1); renderSuggestions()
            elseif #history > 0 then
                historyIdx = math.max(1, historyIdx - 1)
                box.Text = history[historyIdx] or ""; box.CursorPosition = #box.Text + 1
            end
        end
        return
    end

    if gp then return end
    if not S.CommandBarActive then return end
    local key = S.CommandBarKey
    if typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
        if UserInputService:GetFocusedTextBox() then return end
        openBar()
    end
end))

local function cleanup()
    closeBar()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if gui then pcall(function() gui:Destroy() end); gui = nil end
    VH.CommandBar = nil
end
Utils.registerCleanup("CommandBar", cleanup)

VH.CommandBar = { open = openBar, close = closeBar, execute = execute, addCommand = addCommand }

registerModule("Misc", "Command Bar", 640, 80, true, S.CommandBarActive, function(v)
    S.CommandBarActive = v
    if not v then closeBar() end
    saveConfig()
end, function(drawer)
    addKeybindOption(drawer, "Open Key", S.CommandBarKey or Enum.KeyCode.Semicolon, function(k)
        S.CommandBarKey = k
        saveConfig()
    end)
    addButtonOption(drawer, "Show Commands", showHelp)
end, false)
