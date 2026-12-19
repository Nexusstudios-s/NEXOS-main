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

    if LOCAL_FIRST then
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
end)
