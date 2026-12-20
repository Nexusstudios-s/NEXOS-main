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

local notify = Utils.notify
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
local function execute(text)
    text = trim((tostring(text or ""):gsub("^[;/]+", "")))
    if text == "" then return end
    table.insert(history, text)
    if #history > 30 then table.remove(history, 1) end
    historyIdx = #history + 1

    local cmd, rest = text:match("^(%S+)%s*(.-)$")
    cmd = cmd:lower()
    local name = commands[cmd] and cmd or aliases[cmd]
    if name then
        local ok, err = pcall(commands[name].run, rest)
        if not ok then notify("Command error: " .. tostring(err), RED) end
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
end

-- ============================================================================
-- Sugerencias
-- ============================================================================
local function buildSuggestions(text)
    local out = {}
    local t = tostring(text or ""):gsub("^[;/]+", "")
    local cmd, rest = t:match("^(%S+)%s+(.*)$")
    if cmd then
        local name = commands[cmd:lower()] and cmd:lower() or aliases[cmd:lower()]
        local def = name and commands[name]
        if def and def.arg == "module" then
            local q = norm(rest)
            for _, m in ipairs(moduleNames()) do
                if q == "" or norm(m):find(q, 1, true) then
                    table.insert(out, { label = m, desc = "módulo", insert = name .. " " .. m })
                    if #out >= MAX_SUGGESTIONS then break end
                end
            end
            return out
        elseif def and def.arg == "player" then
            local q = rest:lower()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and (q == "" or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                    table.insert(out, { label = p.DisplayName, desc = "@" .. p.Name, insert = name .. " " .. p.Name })
                    if #out >= MAX_SUGGESTIONS then break end
                end
            end
            return out
        elseif def then
            table.insert(out, { label = def.usage, desc = def.desc, insert = nil })
            return out
        end
    end

    local q = t:lower()
    local names = {}
    for n in pairs(commands) do table.insert(names, n) end
    table.sort(names)
    for _, n in ipairs(names) do
        if q == "" or n:sub(1, #q) == q then
            table.insert(out, { label = commands[n].usage, desc = commands[n].desc, insert = n .. (((commands[n].arg or commands[n].usage:find("<")) and " ") or "") })
        end
        if #out >= MAX_SUGGESTIONS then return out end
    end
    if q ~= "" then
        local nq = norm(q)
        for _, m in ipairs(moduleNames()) do
            if norm(m):find(nq, 1, true) then
                table.insert(out, { label = m, desc = "módulo", insert = m })
                if #out >= MAX_SUGGESTIONS then break end
            end
        end
    end
    return out
end

local function renderSuggestions()
    for i, entry in ipairs(sugRows) do
        local s = suggestions[i]
        local row = entry.Row
        row.Visible = s ~= nil
        if s then
            entry.Label.Text = s.label
            entry.Desc.Text = s.desc or ""
            row.BackgroundTransparency = (i == selected) and 0.25 or 1
            row.BackgroundColor3 = accent()
        end
    end
    sugFrame.Visible = #suggestions > 0
    sugFrame.Size = UDim2.new(1, 0, 0, #suggestions * 22 + (#suggestions > 0 and 6 or 0))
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
    frame.Position = UDim2.new(0.5, 0, 0.16, 0)
    frame.Size = UDim2.new(0, 440, 0, 38)
    frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
    frame.BackgroundTransparency = 0.08
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke")
    stroke.Name = "Accent"; stroke.Thickness = 1.5; stroke.Color = accent(); stroke.Transparency = 0.15
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = frame
    scale = Instance.new("UIScale"); scale.Scale = 1; scale.Parent = frame

    local prompt = Instance.new("TextLabel")
    prompt.BackgroundTransparency = 1
    prompt.Size = UDim2.new(0, 28, 1, 0); prompt.Position = UDim2.new(0, 8, 0, 0)
    prompt.Font = Enum.Font.GothamBold; prompt.TextSize = 18; prompt.Text = ">"
    prompt.TextColor3 = accent(); prompt.Name = "Prompt"; prompt.Parent = frame

    box = Instance.new("TextBox")
    box.Name = "Input"
    box.BackgroundTransparency = 1
    box.Size = UDim2.new(1, -48, 1, 0); box.Position = UDim2.new(0, 36, 0, 0)
    box.Font = Enum.Font.GothamMedium; box.TextSize = 15
    box.TextColor3 = Color3.fromRGB(240, 240, 248)
    box.PlaceholderText = "Type a command or module…  (help)"
    box.PlaceholderColor3 = Color3.fromRGB(110, 112, 125)
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.Text = ""
    box.Parent = frame

    sugFrame = Instance.new("Frame")
    sugFrame.Name = "Suggestions"
    sugFrame.Position = UDim2.new(0, 0, 1, 6)
    sugFrame.Size = UDim2.new(1, 0, 0, 0)
    sugFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
    sugFrame.BackgroundTransparency = 0.08
    sugFrame.BorderSizePixel = 0
    sugFrame.Visible = false
    sugFrame.Parent = frame
    Instance.new("UICorner", sugFrame).CornerRadius = UDim.new(0, 10)
    local sStroke = Instance.new("UIStroke"); sStroke.Thickness = 1; sStroke.Color = Color3.fromRGB(70, 72, 90)
    sStroke.Transparency = 0.3; sStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; sStroke.Parent = sugFrame
    local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 3); pad.PaddingBottom = UDim.new(0, 3)
    pad.PaddingLeft = UDim.new(0, 4); pad.PaddingRight = UDim.new(0, 4); pad.Parent = sugFrame
    local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = sugFrame

    for i = 1, MAX_SUGGESTIONS do
        local row = Instance.new("TextButton")
        row.Name = "Row" .. i; row.LayoutOrder = i
        row.Size = UDim2.new(1, 0, 0, 22)
        row.BackgroundTransparency = 1; row.BorderSizePixel = 0; row.AutoButtonColor = false
        row.Text = ""; row.Visible = false; row.Parent = sugFrame
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel")
        lbl.Name = "Label"; lbl.BackgroundTransparency = 1; lbl.Size = UDim2.new(0.55, 0, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
        lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd; lbl.TextColor3 = Color3.fromRGB(235, 236, 245); lbl.Parent = row
        local desc = Instance.new("TextLabel")
        desc.Name = "Desc"; desc.BackgroundTransparency = 1; desc.Size = UDim2.new(0.45, -12, 1, 0); desc.Position = UDim2.new(0.55, 0, 0, 0)
        desc.Font = Enum.Font.Gotham; desc.TextSize = 11; desc.TextXAlignment = Enum.TextXAlignment.Right
        desc.TextTruncate = Enum.TextTruncate.AtEnd; desc.TextColor3 = Color3.fromRGB(140, 142, 158); desc.Parent = row
        row.Activated:Connect(function()
            applySuggestion(suggestions[i])
            box:CaptureFocus()
        end)
        sugRows[i] = { Row = row, Label = lbl, Desc = desc }
    end

    box:GetPropertyChangedSignal("Text"):Connect(function()
        if box.Text:find("\t", 1, true) then box.Text = box.Text:gsub("\t", "") return end
        refresh()
    end)
    box.FocusLost:Connect(function(enter)
        if not enter and mouseOverSuggestions() then return end -- clic en una sugerencia
        local text = box.Text
        local picked = (selected > 0) and suggestions[selected] or nil
        if enter and picked and picked.insert and trim(picked.insert) ~= trim(text) then
            -- Enter con una sugerencia elegida con flechas: ejecútala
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
    frame.Prompt.TextColor3 = c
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
