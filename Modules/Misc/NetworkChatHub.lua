local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local UI = VH.UI
if State.networkPaused then
    S.NetworkChat = false
    if type(_G.ChatHub_Cleanup) == "function" then pcall(_G.ChatHub_Cleanup) end
    UI.registerModule("Misc", "Network Chat Hub", 720, 50, false, false, function()
        UI.warnNetworkPaused("Network Chat Hub")
    end)
    return
end

local LP = Services.LP

local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

local REMOTE_URL = "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/CompatibleScripts/Chathub.lua"
-- Se elimino el respaldo de terceros: ejecutaba codigo ajeno con loadstring si GitHub fallaba.
local FALLBACK_URL = nil
-- true = si existe NexOs/CompatibleScripts/Chathub.lua (tu copia con TU Supabase) se usa esa y NO se descarga ni sobrescribe nada.
local LOCAL_FIRST = false
local CACHE_FILE = "chatroom_cache.lua"

local function httpFetchFresh(url)
    local reqFn = (syn and syn.request) or (http and http.request) or http_request or request
    if reqFn then
        local ok, res = pcall(reqFn, {
            Url = url,
            Method = "GET",
            Headers = {
                ["Cache-Control"] = "no-cache",
                ["Pragma"] = "no-cache"
            }
        })
        if ok and type(res) == "table" then
            local status = res.StatusCode or res.status_code or res.Status or res.status or 200
            local body = res.Body or res.body or res.data or res.Data
            if (status == 200 or status == "OK") and type(body) == "string" and #body > 100 then
                return body
            end
        end
    end
    local okHttp, bodyHttp = pcall(function()
        return game:HttpGet(url)
    end)
    if okHttp and type(bodyHttp) == "string" and #bodyHttp > 100 then
        return bodyHttp
    end
    return nil
end

local function cleanupRunningChatHub()
    pcall(function()
        if _G.ChatHub_Cleanup then
            _G.ChatHub_Cleanup()
        end
    end)
    _G.ChatHub_Loaded = nil
    _G.ChatHub_Running = nil
    _G.ChatHub_Reloading = nil
end

local function replaceCachedCopies(code, isDevSession)
    if not writefile or type(code) ~= "string" or #code <= 100 then return end
    pcall(writefile, CACHE_FILE, code)
    if not isDevSession and isfile then
        for _, legacyPath in ipairs({"CompatibleScripts/Chathub.lua", "NexOs/CompatibleScripts/Chathub.lua", "Chathub.lua", "NexOs/Chathub.lua"}) do
            if isfile(legacyPath) then
                pcall(writefile, legacyPath, code)
            end
        end
    end
end

local function tryLoadLocalOverride()
    if not (isfile and readfile and loadstring) then
        return false
    end

    local overrideCandidates = {
        "CompatibleScripts/Chathub.lua",
        "NexOs/CompatibleScripts/Chathub.lua",
        "NexOsCLASSIC/CompatibleScripts/Chathub.lua",
        "Chathub.lua",
        "NexOs/Chathub.lua",
        "NexOsCLASSIC/Chathub.lua"
    }

    for _, path in ipairs(overrideCandidates) do
        if isfile(path) then
            local code = readfile(path)
            if code and #code > 100 then
                local fn = loadstring(code, path)
                if fn then
                    _G.NexOs_ChatHub_LoadedCode = code
                    task.spawn(fn)
                    return true
                end
            end
        end
    end

    return false
end

local function tryLoadCachedFallback()
    if not (isfile and readfile and loadstring) then
        return false
    end

    if isfile(CACHE_FILE) then
        local cachedCode = readfile(CACHE_FILE)
        if cachedCode and #cachedCode > 100 then
            local fn = loadstring(cachedCode, CACHE_FILE)
            if fn then
                _G.NexOs_ChatHub_LoadedCode = cachedCode
                task.spawn(fn)
                return true
            end
        end
    end

    return false
end

-- ============ Diagnostico: que esta fallando en el chat global ============
local function notifyMsg(text, color)
    local fn = VH.Utils and VH.Utils.notify
    if fn then pcall(fn, text, color or Color3.fromRGB(110, 180, 225)) end
end

local function rawRequest(url, headers)
    local reqFn = (syn and syn.request) or (http and http.request) or http_request or request
    if not reqFn then return nil, "tu executor no tiene funcion request" end
    local ok, res = pcall(reqFn, { Url = url, Method = "GET", Headers = headers or {}, Timeout = 12 })
    if not ok or type(res) ~= "table" then return nil, tostring(res) end
    local code
    for _, k in ipairs({ "StatusCode", "Status", "status_code", "status" }) do
        local n = tonumber(res[k])
        if n and n >= 100 and n <= 599 then code = n; break end
    end
    return code, tostring(res.Body or res.body or "")
end

local function describeCode(code, body)
    if code == 200 or code == 206 then return "OK" end
    local snippet = (body or ""):sub(1, 110):gsub("%s+", " ")
    if code == 401 or code == 403 then return "RECHAZADO (clave o politicas RLS) " .. snippet end
    if code == 404 then return "NO EXISTE (ejecuta Supabase/supabase_setup.sql) " .. snippet end
    if code == 402 then return "SIN CUOTA o proyecto pausado " .. snippet end
    if code == nil then return "SIN RESPUESTA (el executor bloquea HTTP o no hay internet): " .. tostring(body) end
    return "HTTP " .. code .. " " .. snippet
end

local function runDiagnostics()
    task.spawn(function()
        notifyMsg("Probando el chat global...")
        local report, problems = {}, 0
        local function add(line, bad)
            table.insert(report, line)
            if bad then problems += 1 end
        end

        -- 1) GitHub: de aqui se descarga el chat (siempre la version publicada en la rama main)
        local code, body = rawRequest(REMOTE_URL .. "?t=" .. tostring(os.time()), { ["Cache-Control"] = "no-cache" })
        local ghOk = code == 200 and #body > 100
        add(ghOk and ("GitHub: OK (" .. #body .. " bytes descargados)") or ("GitHub: FALLA " .. describeCode(code, body)), not ghOk)
        local source = ghOk and body or nil
        if ghOk then
            local hasBridge = body:find("ChatHub_Send", 1, true) ~= nil
            add(hasBridge and "Version en GitHub: nueva (incluye el puente con el chat de Roblox)"
                or "Version en GitHub: ANTIGUA. Sube tu Chathub.lua a la rama main de GitHub", not hasBridge)
        end

        -- 2) si GitHub no responde, intentar con la copia local
        if not source and isfile and readfile then
            for _, path in ipairs({ "CompatibleScripts/Chathub.lua", "NexOs/CompatibleScripts/Chathub.lua", CACHE_FILE }) do
                if isfile(path) then
                    local okRead, content = pcall(readfile, path)
                    if okRead and type(content) == "string" and #content > 100 then source = content; break end
                end
            end
        end

        local url = source and source:match('SUPABASE_URL%s*=%s*"([^"]+)"')
        local key = source and source:match('SUPABASE_KEY%s*=%s*"([^"]+)"')
        if not (url and key) then
            add("No encuentro la URL/clave de Supabase en el codigo del chat", true)
        else
            for _, path in ipairs({ "executor_chat?select=id&limit=1", "executor_sync?select=user_id&limit=1" }) do
                local c, b = rawRequest(url .. "/rest/v1/" .. path, { apikey = key })
                add(path:match("^[^?]+") .. ": " .. describeCode(c, b), not (c == 200 or c == 206))
            end
        end

        warn("[NexOs ChatHub] Diagnostico:\n - " .. table.concat(report, "\n - "))
        if problems == 0 then
            notifyMsg("Chat global: todo OK (GitHub + Supabase). Si no ves mensajes, abre la pestana Global.", Color3.fromRGB(50, 195, 75))
        else
            for _, line in ipairs(report) do
                if not line:find(": OK", 1, true) and not line:find("OK (", 1, true) and not line:find("nueva", 1, true) then
                    notifyMsg("Chat: " .. line, Color3.fromRGB(218, 38, 38))
                    break
                end
            end
            notifyMsg("Diagnostico completo en la consola (F9)", Color3.fromRGB(224, 184, 107))
        end
    end)
end

local isLaunchingChat = false
local function launchChatHub(forceReload)
    if forceReload then
        cleanupRunningChatHub()
        _G.NexOs_ChatHub_LoadedCode = nil
        if delfile and isfile then
            if isfile(CACHE_FILE) then pcall(delfile, CACHE_FILE) end
            if isfile("Betterfilter.lua") then pcall(delfile, "Betterfilter.lua") end
        end
    end

    local isDevSession = (isfile and isfile("NexOs/dev_loader.lua") and isfile("NexOs/CompatibleScripts/Chathub.lua")) or false
    if isDevSession then
        if _G.ChatHub_Loaded and _G.ChatHub_SetVisible and not forceReload then
            _G.ChatHub_SetVisible(true)
            return
        end
        if tryLoadLocalOverride() then
            return
        end
    end

    if LOCAL_FIRST or S.ChatHubLocalFirst == true then
        if _G.ChatHub_Loaded and _G.ChatHub_SetVisible and not forceReload then
            _G.ChatHub_SetVisible(true)
            return
        end
        if tryLoadLocalOverride() then
            return
        end
    end

    if isLaunchingChat and not forceReload then
        if _G.ChatHub_Loaded and _G.ChatHub_SetVisible then
            _G.ChatHub_SetVisible(true)
        end
        return
    end
    isLaunchingChat = true

    task.spawn(function()
        local freshUrl = REMOTE_URL .. "?t=" .. tostring(os.time())
        local remoteCode = httpFetchFresh(freshUrl)
        if not remoteCode and FALLBACK_URL then
            remoteCode = httpFetchFresh(FALLBACK_URL .. "?t=" .. tostring(os.time()))
        end

        if remoteCode and #remoteCode > 100 then
            replaceCachedCopies(remoteCode, isDevSession)
            if _G.ChatHub_Loaded and _G.NexOs_ChatHub_LoadedCode == remoteCode and not forceReload then
                if _G.ChatHub_SetVisible then
                    _G.ChatHub_SetVisible(true)
                end
                isLaunchingChat = false
                return
            end
            if _G.ChatHub_Loaded or _G.ChatHub_Running or _G.ChatHub_Cleanup then
                cleanupRunningChatHub()
                task.wait(0.05)
            end
            local fn = loadstring(remoteCode, "Chathub.lua")
            if fn then
                _G.NexOs_ChatHub_LoadedCode = remoteCode
                task.spawn(fn)
                isLaunchingChat = false
                return
            else
                notifyMsg("El Chathub de GitHub tiene un error de sintaxis: usando copia local/cache", Color3.fromRGB(218, 38, 38))
            end
        end

        if _G.ChatHub_Loaded and _G.ChatHub_SetVisible then
            _G.ChatHub_SetVisible(true)
        elseif not tryLoadLocalOverride() then
            tryLoadCachedFallback()
        end
        isLaunchingChat = false
    end)
end

VH.launchNetworkChatHub = launchChatHub

local enabledToggle
registerModule("Misc", "Network Chat Hub", 720, 50, true, S.NetworkChat, function(v)
    S.NetworkChat = v
    if enabledToggle then enabledToggle.Set(v) end
    if v then
        if _G.ChatHub_Loaded and _G.ChatHub_SetVisible then
            _G.ChatHub_SetVisible(true)
        else
            launchChatHub()
        end
    else
        if _G.ChatHub_SetVisible then
            _G.ChatHub_SetVisible(false)
        end
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Chat window")
    enabledToggle = UI.addToggleOption(drawer, "Enabled", S.NetworkChat, function(v)
        UI.moduleButtons["Network Chat Hub"].SetActive(v)
        enabledToggle.Set(S.NetworkChat)
    end)
    UI.addButtonOption(drawer, "Open Chat Window", function()
        launchChatHub()
    end)

    UI.addButtonOption(drawer, "Force Reload Chat", function()
        launchChatHub(true)
    end)
    UI.addButtonOption(drawer, "Test connection (diagnose chat)", runDiagnostics)
    -- Privacidad en la red (se aplica al instante si el chat esta abierto; tambien esta en el boton ⚙ del chat)
    local function applyNetPrivacy()
        saveConfig()
        if _G.ChatHub_ApplyPrivacy then pcall(_G.ChatHub_ApplyPrivacy) end
    end
    UI.addToggleOption(drawer, "Hide my username", S.NetworkHideUsername == true, function(v)
        S.NetworkHideUsername = v; applyNetPrivacy()
    end)
    UI.addToggleOption(drawer, "Hide my executor", S.NetworkHideExecutor == true, function(v)
        S.NetworkHideExecutor = v; applyNetPrivacy()
    end)
    UI.addToggleOption(drawer, "Hide game", S.NetworkHideGame == true, function(v)
        S.NetworkHideGame = v; applyNetPrivacy()
    end)
    UI.addToggleOption(drawer, "Shared activity: kept in history", S.NetworkKeepHistory ~= false, function(v)
        S.NetworkKeepHistory = v; applyNetPrivacy()
    end)
    UI.addToggleOption(drawer, "Prefer my local Chathub.lua (executor folder) over GitHub", S.ChatHubLocalFirst == true, function(v)
        S.ChatHubLocalFirst = v
        saveConfig()
        notifyMsg(v and "Se usara tu Chathub.lua local si existe en la carpeta del executor" or "Se descargara siempre de GitHub (main)")
    end)
end)
