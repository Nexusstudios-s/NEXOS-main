-- NexOs Chat Bridge
-- Conecta el menu con el chat de Roblox (TextChatService nuevo Y chat clasico):
--   ;fly  ;ws 50  ;farm on ...   escribe un comando en el chat de Roblox: se ejecuta y NO se envia al juego
--   /nx <comando>                lo mismo con /nx o /nex
--   ;g hola  |  /g hola          manda un mensaje al chat global de NexOs
--   ;gmode                       modo global: todo lo que escribas en el chat de Roblox va al chat global
--   Espejo (opcional)            los mensajes del chat global aparecen en tu chat de Roblox (solo tu los ves)
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local UserInputService = Services.UserInputService
local TextChatService = Services.TextChatService
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local function default(key, value) if S[key] == nil then S[key] = value end end
default("ChatBridgeActive", true)
default("ChatBridgePrefix", ";")
default("ChatBridgeMirror", false)
default("ChatBridgeGlobalPrefix", ":")
default("ChatBridgeGlobalMode", false)
default("ChatBridgeCopyAll", false) -- copia (sin reemplazar) todo lo que mandes en el chat normal hacia el global

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)
local GRAY = Color3.fromRGB(160, 160, 165)

local conns = {}
local bridge = {}
VH.ChatBridge = bridge

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function usesNewChat()
    if not TextChatService then return false end
    local ok, v = pcall(function() return TextChatService.ChatVersion == Enum.ChatVersion.TextChatService end)
    return ok and v
end

local function escapeRich(s)
    return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

local function accentHex()
    local c = State.currentThemeColor or Color3.fromRGB(141, 47, 196)
    local ok, hex = pcall(function() return c:ToHex() end)
    return ok and hex or "8D2FC4"
end

----------------------------------------------------------------------
-- Escribir en el chat de Roblox (solo tu lo ves)
----------------------------------------------------------------------
function bridge.display(name, message, tag)
    tag = tag or "NexOs"
    if usesNewChat() then
        local ok = pcall(function()
            local channels = TextChatService:FindFirstChild("TextChannels")
            local general = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildOfClass("TextChannel"))
            if not general then error("no channel") end
            local rich = string.format('<font color="#%s"><b>[%s]</b></font> <b>%s</b>: %s',
                accentHex(), escapeRich(tag), escapeRich(name), escapeRich(message))
            general:DisplaySystemMessage(rich)
        end)
        if ok then return end
    end
    pcall(function()
        StarterGui:SetCore("ChatMakeSystemMessage", {
            Text = string.format("[%s] %s: %s", tag, name, message),
            Color = State.currentThemeColor or Color3.fromRGB(141, 47, 196),
            Font = Enum.Font.GothamBold,
            TextSize = 16,
        })
    end)
end

function bridge.info(message)
    bridge.display("NexOs", message, "cmd")
end

-- Decir algo en el chat de Roblox (lo ve todo el servidor)
function bridge.say(message)
    message = trim(message)
    if message == "" then return false end
    if usesNewChat() then
        local ok = pcall(function()
            local channels = TextChatService:WaitForChild("TextChannels", 3)
            local general = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildOfClass("TextChannel"))
            general:SendAsync(message)
        end)
        if ok then return true end
    end
    local ok = pcall(function()
        local events = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        events:FindFirstChild("SayMessageRequest"):FireServer(message, "All")
    end)
    return ok
end

----------------------------------------------------------------------
-- Envio DIRECTO al chat global (sin depender de que el Chathub de GitHub este actualizado)
-- Usa la misma tabla (executor_chat) y las mismas claves publicas que CompatibleScripts/Chathub.lua.
----------------------------------------------------------------------
local SUPABASE_URL = "https://pokoeanuojxpuaujnmzh.supabase.co"
local SUPABASE_KEY = "sb_publishable_0GpwqGwukNbNYKhVkZupeg_1Df5frWm"

local function httpRequest(args)
    local fn = (syn and syn.request) or (http and http.request) or http_request or request
    if not fn then return nil, "tu executor no tiene funcion request" end
    local ok, res = pcall(fn, args)
    if not ok or type(res) ~= "table" then return nil, "sin respuesta" end
    local code
    for _, k in ipairs({ "StatusCode", "Status", "status_code", "status" }) do
        local n = tonumber(res[k])
        if n and n >= 100 and n <= 599 then code = n; break end
    end
    return code, tostring(res.Body or res.body or "")
end

local function explainHttp(code)
    if code == nil then return "sin respuesta: tu executor bloquea HTTP o no hay internet" end
    if code == 400 then return "Supabase rechazo el mensaje (max 300 caracteres)" end
    if code == 401 or code == 403 then return "Supabase rechazo el permiso (clave/politicas RLS: ejecuta supabase_setup.sql)" end
    if code == 404 then return "falta la tabla executor_chat (ejecuta supabase_setup.sql)" end
    if code == 402 then return "Supabase sin cuota o proyecto pausado" end
    if code == 429 then return "demasiadas peticiones, espera un momento" end
    return "HTTP " .. tostring(code)
end

local function clip300(s)
    s = tostring(s or ""):gsub("<[^>]*>", "")
    local len = utf8.len(s)
    if len and len > 300 then
        local cut = utf8.offset(s, 301)
        if cut then s = s:sub(1, cut - 1) end
    elseif not len and #s > 300 then
        s = s:sub(1, 300)
    end
    return s
end

-- Nombre con el que apareces en la red: tu usuario, o el alias "Anon-xxxxx" si activaste Hide my username.
local function netName()
    if S.NetworkHideUsername ~= true then return LP.Name end
    if type(S.NetworkAnonId) ~= "string" or #S.NetworkAnonId < 4 then
        local chars, t = "abcdefghjkmnpqrstuvwxyz23456789", {}
        for i = 1, 5 do
            local r = math.random(1, #chars)
            t[i] = chars:sub(r, r)
        end
        S.NetworkAnonId = table.concat(t)
    end
    return "Anon-" .. S.NetworkAnonId
end

local lastDirectSend = -math.huge
function bridge.directSend(message)
    message = clip300(trim(message))
    if message == "" then return false, "mensaje vacio" end
    if os.clock() - lastDirectSend < 0.6 then return false, "muy rapido, espera un momento" end
    lastDirectSend = os.clock()
    local filter = _G.BetterFilter
    if filter and type(filter.Censor) == "function" then
        local okCensor, censored = pcall(filter.Censor, message)
        if okCensor and type(censored) == "string" then message = censored end
    end
    local code = httpRequest({
        Url = SUPABASE_URL .. "/rest/v1/executor_chat",
        Method = "POST",
        Headers = { apikey = SUPABASE_KEY, ["Content-Type"] = "application/json", Prefer = "return=minimal" },
        Body = HttpService:JSONEncode({ username = netName(), message = message }),
        Timeout = 12,
    })
    if code and code >= 200 and code < 300 then return true end
    return false, explainHttp(code)
end

local directMirrorToken = 0
local function startDirectMirror()
    directMirrorToken += 1
    local token = directMirrorToken
    task.spawn(function()
        local lastId
        while token == directMirrorToken and S.ChatBridgeMirror and not _G.ChatHub_SetMirror do
            local order = lastId and ("&id=gt." .. lastId .. "&order=id.asc") or "&order=id.desc"
            local code, body = httpRequest({
                Url = SUPABASE_URL .. "/rest/v1/executor_chat?select=id,username,message,created_at&job_id=is.null" .. order .. "&limit=20",
                Method = "GET",
                Headers = { apikey = SUPABASE_KEY },
                Timeout = 12,
            })
            if code == 200 then
                local ok, batch = pcall(HttpService.JSONDecode, HttpService, body)
                if ok and type(batch) == "table" then
                    if not lastId then
                        lastId = 0
                        for _, m in ipairs(batch) do lastId = math.max(lastId, tonumber(m.id) or 0) end -- primera vez: no repetir historial
                    else
                        for _, m in ipairs(batch) do
                            local id = tonumber(m.id)
                            if id and id > lastId then
                                lastId = id
                                if m.username ~= LP.Name and m.username ~= netName() and type(m.message) == "string" then
                                    bridge.display(tostring(m.username or "?"), m.message, "Global")
                                end
                            end
                        end
                    end
                end
            end
            task.wait(4)
        end
    end)
end

----------------------------------------------------------------------
-- Chat global (Chathub)
----------------------------------------------------------------------
local function ensureHub(callback)
    if _G.ChatHub_Send then callback(); return end
    if not VH.launchNetworkChatHub then
        notify("Chat global no disponible (Network Chat Hub no cargado)", RED)
        return
    end
    notify("Conectando al chat global...", GRAY)
    pcall(VH.launchNetworkChatHub)
    task.spawn(function()
        local deadline = os.clock() + 15
        while not _G.ChatHub_Send and os.clock() < deadline do task.wait(0.25) end
        if not _G.ChatHub_Send then
            notify("No se pudo conectar al chat global", RED)
            return
        end
        -- si el usuario no tenia la ventana activada, la dejamos oculta
        if not S.NetworkChat and _G.ChatHub_SetVisible then pcall(_G.ChatHub_SetVisible, false) end
        callback()
    end)
end

function bridge.sendGlobal(message)
    message = trim(message)
    if message == "" then notify("Uso: g <mensaje>", RED); return end
    task.spawn(function()
        local ok, why
        if _G.ChatHub_Send then
            ok, why = _G.ChatHub_Send(message)           -- el Chathub tambien lo muestra en su ventana
        else
            ok, why = bridge.directSend(message)         -- Chathub no cargado / version antigua: directo a Supabase
        end
        if ok then
            bridge.display(LP.Name, message, "Global")
        else
            notify("Chat global: " .. tostring(why or "no se pudo enviar"), RED)
        end
    end)
end

local mirrorWatch = nil
local function applyMirror()
    if not _G.ChatHub_SetMirror then
        -- sin Chathub (o version antigua): el propio puente consulta el chat global
        if S.ChatBridgeMirror then startDirectMirror() else directMirrorToken += 1 end
        return
    end
    directMirrorToken += 1 -- el Chathub se encarga: detener el espejo directo
    if S.ChatBridgeMirror then
        _G.ChatHub_SetMirror(function(m)
            bridge.display(m.username or "?", m.message or "", "Global")
        end)
    else
        _G.ChatHub_SetMirror(nil)
    end
end

function bridge.setMirror(on)
    S.ChatBridgeMirror = on == true
    saveConfig()
    if on then
        applyMirror()
        notify("Espejo del chat global: ON", GREEN)
    else
        applyMirror()
        notify("Espejo del chat global: OFF", GRAY)
    end
end

function bridge.setGlobalMode(on)
    S.ChatBridgeGlobalMode = on == true
    saveConfig()
    if on then
        notify("Modo global ON: lo que escribas en el chat de Roblox va al chat global", GREEN)
    else
        notify("Modo global OFF", GRAY)
    end
end

----------------------------------------------------------------------
-- Interceptar el chat de Roblox
----------------------------------------------------------------------
local lastHandledText, lastHandledAt = nil, 0

local function parse(text)
    text = trim(text)
    if text == "" then return nil end
    local g = text:match("^/g%s+(.+)$") or text:match("^/global%s+(.+)$")
    if g then return "global", g end
    local c = text:match("^/nx%s+(.+)$") or text:match("^/nex%s+(.+)$") or text:match("^/nexos%s+(.+)$")
    if c then return "cmd", c end
    -- ":mensaje" -> chat global del menu (sin los dos puntos, el mensaje va normal al chat de Roblox)
    local gp = tostring(S.ChatBridgeGlobalPrefix or ":")
    if #gp > 0 and text:sub(1, #gp) == gp then
        local rest = trim(text:sub(#gp + 1))
        local isEmoticon = #rest < 2 or rest:match("^[%)%(DPpOo3v/\\|%*%-%]%[]+$") ~= nil
        if not isEmoticon then return "global", rest end
    end
    local pfx = tostring(S.ChatBridgePrefix or ";")
    if #pfx > 0 and text:sub(1, #pfx) == pfx then
        local rest = text:sub(#pfx + 1)
        if rest:match("^%a") then return "cmd", rest end
    end
    if S.ChatBridgeGlobalMode and text:sub(1, 1) ~= "/" then return "global", text end
    return nil
end

local function runCommand(text)
    local bar = VH.CommandBar
    if bar and bar.execute then
        task.spawn(bar.execute, text, "chat")
    else
        notify("Command Bar no esta cargada", RED)
    end
end

local function handle(kind, payload, original)
    lastHandledText, lastHandledAt = original, os.clock()
    if kind == "cmd" then
        runCommand(payload)
    elseif kind == "global" then
        bridge.sendGlobal(payload)
    end
end

-- Caja de texto del chat de Roblox. Se reconoce por: ChatInputBarConfiguration.TextBox (la oficial del
-- chat nuevo, tambien el de pestanas "Aqui / Amistades"), nombre ChatBar, ancestro ExperienceChat / Chat, o
-- (ultimo recurso) texto de ayuda de chat dentro de CoreGui. Nunca la ventana propia "ChatRoom" de NexOs.
local function isOwnGui(tb)
    local node = tb
    while node do
        local n = node.Name
        if n == "ChatRoom" or n:sub(1, 5) == "NexOs" or n:sub(1, 4) == "Void" then return true end
        node = node.Parent
    end
    return false
end

local function isChatBox(tb)
    if not tb or not tb:IsA("TextBox") or isOwnGui(tb) then return false end
    if tb.Name == "ChatBar" then return true end
    if TextChatService then
        local ok, official = pcall(function() return TextChatService.ChatInputBarConfiguration.TextBox end)
        if ok and official == tb then return true end
    end
    if tb:FindFirstAncestor("ExperienceChat") then return true end
    local chatGui = tb:FindFirstAncestor("Chat")
    if chatGui and chatGui:IsA("ScreenGui") then return true end
    local ph = tostring(tb.PlaceholderText or ""):lower()
    if (ph:find("chat", 1, true) or ph:find("/", 1, true)) and tb:IsDescendantOf(game:GetService("CoreGui")) then
        return true
    end
    return false
end

local function focusedChatBox()
    local tb = UserInputService:GetFocusedTextBox()
    if tb and isChatBox(tb) then return tb end
    return nil
end

-- INTERCEPCION PRINCIPAL: se engancha el envio del chat (TextChannel:SendAsync del chat nuevo y
-- SayMessageRequest del chat clasico). Asi ":mensaje" / ";comando" se capturan al enviar, sin importar
-- que UI de chat uses ni en que orden se procesen las teclas, y el mensaje NO llega al chat de Roblox.
local hookActive = true
local hookInstalled = false
local function installSendHook()
    if hookInstalled then return true end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
    local old
    local function hook(self, ...)
        local method = getnamecallmethod()
        if hookActive and S.ChatBridgeActive and (method == "SendAsync" or method == "FireServer")
            and (type(checkcaller) ~= "function" or not checkcaller()) then
            local msg = ...
            local isSend = false
            if method == "SendAsync" then
                -- ClassName (propiedad) y no IsA(): llamar metodos dentro del hook pisaria el namecall actual
                local ok, res = pcall(function() return typeof(self) == "Instance" and self.ClassName == "TextChannel" end)
                isSend = ok and res == true
            else
                local ok, res = pcall(function() return typeof(self) == "Instance" and self.Name == "SayMessageRequest" end)
                isSend = ok and res == true
            end
            if isSend and type(msg) == "string" then
                local kind, payload = parse(msg)
                if kind then
                    local text = msg
                    -- si el handler de teclas ya lo proceso hace un instante, solo se bloquea (sin duplicar)
                    if not (text == lastHandledText and os.clock() - lastHandledAt < 1.5) then
                        task.defer(handle, kind, payload, text)
                    end
                    return nil
                end
            end
        end
        return old(self, ...)
    end
    local ok, res = pcall(function()
        old = hookmetamethod(game, "__namecall", type(newcclosure) == "function" and newcclosure(hook) or hook)
    end)
    hookInstalled = ok and old ~= nil
    return hookInstalled
end
if installSendHook() then
    table.insert(conns, { Disconnect = function() hookActive = false end })
end

table.insert(conns, UserInputService.InputBegan:Connect(function(input)
    if not S.ChatBridgeActive then return end
    if input.KeyCode ~= Enum.KeyCode.Return and input.KeyCode ~= Enum.KeyCode.KeypadEnter then return end
    local tb = focusedChatBox()
    if not tb then return end
    local original = tb.Text
    local kind, payload = parse(original)
    if not kind then return end
    tb.Text = "" -- vacia la caja ANTES de que el chat la envie: nadie ve tu comando
    task.delay(0.03, function()
        -- si el autocompletado de emojis rellena la caja justo despues, la volvemos a vaciar
        if os.clock() - lastHandledAt < 0.25 and tb.Text ~= "" and parse(tb.Text) == nil and tb.Text:find("[^%w%s]") then
            tb.Text = ""
        end
    end)
    handle(kind, payload, original)
end))

-- El chat de Roblox convierte ":palabra" en emojis (autocompletado). En cuanto escribes ":xd" le metemos
-- un espacio (": xd") para que no salte el selector de emojis ni te cambie el texto.
local watchConn
table.insert(conns, UserInputService.TextBoxFocused:Connect(function(tb)
    if watchConn then pcall(function() watchConn:Disconnect() end); watchConn = nil end
    if not isChatBox(tb) then return end
    local busy = false
    watchConn = tb:GetPropertyChangedSignal("Text"):Connect(function()
        if busy or not S.ChatBridgeActive then return end
        local gp = tostring(S.ChatBridgeGlobalPrefix or ":")
        if #gp ~= 1 then return end
        local t = tb.Text
        if t:sub(1, 1) == gp and t:sub(2, 2):match("[%w]") and t:sub(3, 3):match("[%w]") then
            busy = true
            tb.Text = gp .. " " .. t:sub(2)
            pcall(function() tb.CursorPosition = #tb.Text + 1 end)
            busy = false
        end
    end)
end))
table.insert(conns, UserInputService.TextBoxFocusReleased:Connect(function()
    if watchConn then pcall(function() watchConn:Disconnect() end); watchConn = nil end
end))

-- Respaldo: si el mensaje llego a salir igual (por ejemplo porque tu executor no soporta
-- hookmetamethod/getnamecallmethod y la interceptacion por Enter no llego a tiempo),
-- igual se ejecuta el comando o se manda al global una vez. Ojo: en ese caso el texto
-- (ej. ": xd") ya quedo visible en el chat normal porque no se pudo bloquear a tiempo.
if LP then
    table.insert(conns, LP.Chatted:Connect(function(message)
        if not S.ChatBridgeActive then return end
        if message == lastHandledText and os.clock() - lastHandledAt < 2 then return end
        local kind, payload = parse(message)
        if kind == "cmd" or kind == "global" then
            handle(kind, payload, message)
        elseif S.ChatBridgeCopyAll then
            -- "Copiar todo": el mensaje se mando normal (no se toca ni se bloquea) y
            -- ademas se copia tal cual al chat global del menu.
            bridge.sendGlobal(message)
        end
    end))
end

-- /nx como TextChatCommand (chat nuevo): no se envia nunca al servidor
local chatCommand
if usesNewChat() then
    pcall(function()
        local container = TextChatService:FindFirstChild("TextChatCommands")
        if not container then return end
        local old = container:FindFirstChild("NexOsChatCommand")
        if old then old:Destroy() end
        chatCommand = Instance.new("TextChatCommand")
        chatCommand.Name = "NexOsChatCommand"
        chatCommand.PrimaryAlias = "/nx"
        chatCommand.SecondaryAlias = "/nex"
        chatCommand.Parent = container
        table.insert(conns, chatCommand.Triggered:Connect(function(_, unfiltered)
            if not S.ChatBridgeActive then return end
            if unfiltered == lastHandledText and os.clock() - lastHandledAt < 2 then return end
            local cmd = trim((tostring(unfiltered or ""):gsub("^/%S+%s*", "")))
            if cmd ~= "" then handle("cmd", cmd, unfiltered) end
        end))
    end)
end

-- Reafirma el espejo si el Chathub se recarga
task.spawn(function()
    while VH.ChatBridge == bridge do
        if S.ChatBridgeMirror and _G.ChatHub_SetMirror then applyMirror() end
        task.wait(10)
    end
end)

local function cleanup()
    directMirrorToken += 1
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if watchConn then pcall(function() watchConn:Disconnect() end); watchConn = nil end
    if chatCommand then pcall(function() chatCommand:Destroy() end); chatCommand = nil end
    if _G.ChatHub_SetMirror then pcall(_G.ChatHub_SetMirror, nil) end
    if VH.ChatBridge == bridge then VH.ChatBridge = nil end
end
Utils.registerCleanup("ChatBridge", cleanup)

registerModule("Misc", "Chat Bridge", 640, 110, true, S.ChatBridgeActive, function(v)
    S.ChatBridgeActive = v
    saveConfig()
end, function(drawer)
    local gpfx = addTextboxOption(drawer, "Prefijo del chat global en Roblox (por defecto :)", ":", function(txt)
        txt = trim(txt)
        if txt == "" or #txt > 3 then notify("Prefijo invalido (1-3 caracteres)", RED); return end
        S.ChatBridgeGlobalPrefix = txt
        saveConfig()
        notify("Prefijo global: " .. txt .. "mensaje", GREEN)
    end)
    gpfx.Set(S.ChatBridgeGlobalPrefix or ":")
    local pfx = addTextboxOption(drawer, "Prefijo de comandos en el chat de Roblox", ";", function(txt)
        txt = trim(txt)
        if txt == "" or #txt > 3 then notify("Prefijo invalido (1-3 caracteres)", RED); return end
        S.ChatBridgePrefix = txt
        saveConfig()
        notify("Prefijo: " .. txt, GREEN)
    end)
    pfx.Set(S.ChatBridgePrefix or ";")
    addToggleOption(drawer, "Espejo: chat global -> chat de Roblox", S.ChatBridgeMirror, function(v) bridge.setMirror(v) end)
    addToggleOption(drawer, "Modo global (todo lo que escribas va al global)", S.ChatBridgeGlobalMode, function(v) bridge.setGlobalMode(v) end)
    addToggleOption(drawer, "Copiar todo al global (sin dejar de mandarlo al chat normal)", S.ChatBridgeCopyAll, function(v)
        S.ChatBridgeCopyAll = v == true
        saveConfig()
        notify("Copiar todo al global: " .. (v and "ON" or "OFF"), v and GREEN or GRAY)
    end)
    addButtonOption(drawer, "Ayuda de comandos en el chat", function()
        bridge.info("Escribe :mensaje en el chat de Roblox para mandarlo al chat global del menu (sin los dos puntos va normal al juego).")
        bridge.info("Comandos: ;fly, ;ws 50, ;tp nombre, /nx comando. ;g mensaje tambien envia al global.")
        bridge.info("Tambien puedes escribir el nombre de cualquier modulo: ;aimbot, ;wallhack, ;auto farm")
    end)
end, false)

if S.ChatBridgeMirror then
    task.defer(applyMirror)
end
