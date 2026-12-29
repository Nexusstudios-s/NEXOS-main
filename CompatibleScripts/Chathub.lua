-- ChatHub transport settings. The project-wide pause still takes priority.
local USE_SECURE_RPC = false
local ENABLE_REMOTE_HISTORY = false
local CLIENT_SENDS_UPDATED_AT = false

-- Suspend standalone launches as well as the NexOs entry points.
if not _G.VoidHub or not _G.VoidHub.State or _G.VoidHub.State.networkPaused ~= false then
    if type(_G.ChatHub_Cleanup) == "function" then pcall(_G.ChatHub_Cleanup) end
    return
end

if _G.ChatHub_Reloading then return end

if _G.ChatHub_Loaded or _G.ChatHub_Running or _G.ChatHub_Cleanup then
    _G.ChatHub_Reloading = true
    pcall(function()
        if _G.ChatHub_Cleanup then
            _G.ChatHub_Cleanup()
        end
    end)
    pcall(function()
        local CoreGui = game:GetService("CoreGui")
        local Players = game:GetService("Players")
        local lp = Players.LocalPlayer
        local old = CoreGui:FindFirstChild("ChatRoom") or (lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("ChatRoom"))
        if old then old:Destroy() end
        local oldHud = CoreGui:FindFirstChild("SpectateHud") or (lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("SpectateHud"))
        if oldHud then oldHud:Destroy() end
    end)
    _G.ChatHub_Loaded = nil
    _G.ChatHub_Running = nil
    _G.ChatHub_Reloading = nil
    print("[ChatHub] Existing session detected. Cleaned up and reloading...")
end

_G.ChatHub_Running = true

local request = (type(http) == "table" and http.request) or http_request
    or (type(syn) == "table" and syn.request) or request
if type(request) ~= "function" then
    _G.ChatHub_Running = false
    warn("Your executor does not support HTTP requests.")
    return
end

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

local function safeTeleportToInstance(placeId, jobId)
    local vh = _G.VoidHub
    if type(vh) == "table" and vh.Utils and vh.Utils.teleportToPlaceInstance then
        vh.Utils.teleportToPlaceInstance(placeId, jobId)
        return
    end
    if type(vh) == "table" then
        if vh.Config and vh.Config.saveTeleportSession then pcall(vh.Config.saveTeleportSession, "chathub_tp", true) end
        if vh.Utils and vh.Utils.setupAutoReinject then pcall(vh.Utils.setupAutoReinject, true) end
    end
    pcall(function() TeleportService:TeleportToPlaceInstance(placeId, jobId, Players.LocalPlayer) end)
end
local MarketplaceService = game:GetService("MarketplaceService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

local HubTheme = nil

local SUPABASE_URL = "https://pokoeanuojxpuaujnmzh.supabase.co"
local SUPABASE_KEY = "sb_publishable_0GpwqGwukNbNYKhVkZupeg_1Df5frWm"

--------------------------------------------------------------------------------
-- BETTER FILTER CONFIGURATION
-- You can set _G.BETTER_FILTER_URL or edit this URL to host Betterfilter.lua
-- in ANY separate repository (e.g. secondary GitHub repo, Gist, Pastebin).
--------------------------------------------------------------------------------
local BETTER_FILTER_URL = _G.BETTER_FILTER_URL or "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/Betterfilter.lua"
local BETTER_FILTER_CACHE_FILE = "Betterfilter.lua"

local KEY_FILENAME = "admin_key.txt"
local function loadLocalAdminKey()
    if isfile and readfile and isfile(KEY_FILENAME) then
        local raw = readfile(KEY_FILENAME)
        if raw then return string.match(raw, "^%s*(.-)%s*$") or "" end
    end
    return ""
end
local ADMIN_KEY = loadLocalAdminKey()

local JobId = game.JobId
local PlaceId = game.PlaceId
local RealUsername = LocalPlayer.Name
local UserId = LocalPlayer.UserId

-- ===== Privacidad de red (boton ⚙ de la barra del chat y opciones del menu) =====
-- Hide my username  -> los demas ven "Anon-xxxxx" (nombre, avatar e ID reales no se envian)
-- Hide my executor  -> los demas ven "Hidden"
-- Hide game         -> los demas ven "Hidden" en vez del juego (el ID de servidor se mantiene para el chat del servidor)
-- Shared activity   -> si tu actividad se guarda en el historial remoto
local PrivS = (_G.VoidHub and _G.VoidHub.State and _G.VoidHub.State.S) or {}
if PrivS.NetworkKeepHistory == nil then PrivS.NetworkKeepHistory = true end
local function privSave()
    local cfg = _G.VoidHub and _G.VoidHub.Config
    if cfg and cfg.saveConfig then pcall(cfg.saveConfig) end
end
local function privAlias()
    if type(PrivS.NetworkAnonId) ~= "string" or #PrivS.NetworkAnonId < 4 then
        local chars, t = "abcdefghjkmnpqrstuvwxyz23456789", {}
        for i = 1, 5 do
            local r = math.random(1, #chars)
            t[i] = chars:sub(r, r)
        end
        PrivS.NetworkAnonId = table.concat(t)
    end
    return "Anon-" .. PrivS.NetworkAnonId
end
local function computeNetUsername()
    return PrivS.NetworkHideUsername == true and privAlias() or RealUsername
end
local function netUserId()
    if PrivS.NetworkHideUsername ~= true then return UserId end
    local alias, h = privAlias(), 7
    for i = 1, #alias do h = (h * 31 + alias:byte(i)) % 2147483647 end
    return -(h + 1) -- id falso y negativo: no revela tu cuenta ni choca con otros anonimos
end
local Username = computeNetUsername()
local IsAdmin = false
local IsSubAdmin = false
local SelectedTarget = "none"

local lastChatTime = -math.huge
-- Misma guarda que en PresenceTag: si el Chat Hub se re-ejecuta sin salir del juego, esta ejecucion
-- se convierte en la "vigente"; la anterior se detecta vieja y se cierra sola (running=false) en su
-- siguiente vuelta, en vez de quedar los dos duplicando presencia / peticiones de fondo para siempre.
_G.NexOsChatHubGen = (_G.NexOsChatHubGen or 0) + 1
local myChatHubGen = _G.NexOsChatHubGen
local running = true
local currentTab = "users"
local soundEnabled = true
local searchQuery = ""
local historyFilter = "ALL"
local currentHistorySubTab = "log"
local cachedUsersData = {}
local cachedAdminPool = {}
local cachedUserIds = {}
local cachedUserExecutors = {}
local cachedHistoryData = {}
local userExecutorsHistory = {}
local pendingChatRedraw = false
local Net = {
    channels = {global={messages={}}, server={messages={}}},
    online={}, offline={}, frames={}, jobs={}, blocked={}, failures={}, untilTime=0,
    nextCount=0, nextHistory=0, offlineOffset=0, searchVersion=0,
}
function Net.spawn(fn)
    if not running then return end
    return task.spawn(function()
        local thread = coroutine.running()
        Net.jobs[thread] = true
        local ok, err = pcall(fn)
        Net.jobs[thread] = nil
        if not ok and running then warn("[ChatHub] Background task failed") end
    end)
end

-- One Supabase adapter. No request bodies, headers or credentials in logs.
function Net.call(method, path, payload, prefer)
    local route = path:match("^[^?]+")
    local now = os.clock()
    if not running then return nil, "closed" end
    if now < Net.untilTime or now < (Net.blocked[route] or 0) then return nil, "retry later" end
    local headers = {apikey=SUPABASE_KEY}
    if prefer then headers.Prefer = prefer end
    local args = {Url=SUPABASE_URL .. "/rest/v1/" .. path, Method=method, Headers=headers, Timeout=12}
    if payload then
        headers["Content-Type"] = "application/json"
        args.Body = HttpService:JSONEncode(payload)
    end
    local ok, response = pcall(request, args)
    if not running then return nil, "closed" end
    local res = ok and type(response) == "table" and response or {}
    local code
    for _, k in ipairs({"StatusCode","Status","status_code","status"}) do
        local n = tonumber(res[k])
        if n and n >= 100 and n <= 599 then code=n; break end
    end
    local body = res.Body or res.body
    if code and code >= 200 and code < 300 then
        local data
        if method == "HEAD" or (prefer and prefer:find("return=minimal",1,true)) then
            data = true
        elseif type(body)=="string" then
            local decoded, value = pcall(HttpService.JSONDecode,HttpService,body)
            if path=="rpc/delete_chat_message" and decoded then
                if value==false or (type(value)=="table" and (value.success==false or value.error)) then return nil,"Denied" end
                data=value==true or type(value)=="table"
            elseif decoded and value ~= nil then data=value end
        end
        if data then
            Net.failures[route], Net.blocked[route] = nil, nil
            return data, nil, res.Headers or res.headers or {}
        end
    end
    local n = math.min(6,(Net.failures[route] or 0)+1)
    Net.failures[route]=n
    local delay = math.min(300, 4 * 2^(n-1))
    if code==402 then delay=900
    elseif code==404 then delay=300
    elseif code==401 or code==403 then delay=math.max(60,delay)
    elseif code==429 then
        local h = res.Headers or res.headers or {}
        delay=math.max(delay,30,tonumber(h["Retry-After"] or h["retry-after"]) or 0)
    end
    local untilTime=os.clock()+delay
    Net.blocked[route]=untilTime
    if code==402 or code==429 then Net.untilTime=untilTime end
    local reason=code and ("HTTP "..code) or "transport failure"
    if code and code>=200 and code<300 then reason="invalid JSON" end
    if n==1 then warn("[ChatHub] "..route.." / "..reason.." / retry in "..delay.."s") end
    return nil,reason
end

function Net.channel()
    return Net.channels[currentTab]
end

local lastUsersSignature = ""
local pendingUsersRedraw = false
local pendingHistoryRedraw = false
local pendingOfflineUsers = {}
local renderedOfflineIndex = 0
local isRenderingOfflineBatch = false

local spectatingPlayer = nil
local originalCameraSubject = nil

local gameName = "Roblox Game"
local CUI = {
    BAO_URL = "https://media.discordapp.net/stickers/1499067663496777729.png",
    BAO_PATHS = { "NexOs_Assets/bao_sticker.png", "NexOs-main/NexOs_Assets/bao_sticker.png", "NexOs/NexOs_Assets/bao_sticker.png" },
    CARBON_URL = "https://i.imgur.com/y7SdbnI.png",
    CARBON_PATHS = { "NexOs/NexOs_Assets/carbon_bg.png", "NexOs-main/NexOs_Assets/carbon_bg.png", "NexOs_Assets/carbon_bg.png" },
    ICONS = {
        chat = "rbxassetid://7733993369",
        users = "rbxassetid://7743876054",
        globe = "rbxassetid://7733954760",
        clock = "rbxassetid://7733734848",
        sliders = "rbxassetid://7734058803",
        search = "rbxassetid://7734052925",
        trash = "rbxassetid://7743873772",
    },
    cache = {},
    scrollBars = {},
    carbonTargets = {},
    KNOWN_EXECUTORS = {
        { pattern = "potassium", official = "Potassium" },
        { pattern = "volt", official = "Volt" },
        { pattern = "wave", official = "Wave" },
        { pattern = "synapse", official = "SynapseZ" },
        { pattern = "solara", official = "Solara" },
        { pattern = "lucid", official = "Lucid" },
        { pattern = "lynx", official = "Lynx" },
        { pattern = "real", official = "Real" },
        { pattern = "madium", official = "Madium" },
        { pattern = "atomic", official = "Atomic" },
        { pattern = "isaeva", official = "Isaeva" },
        { pattern = "volcano", official = "Volcano" },
        { pattern = "athena", official = "Athena" },
        { pattern = "velocity", official = "Velocity" },
        { pattern = "sirhurt", official = "SirHurt" },
        { pattern = "xeno", official = "Xeno" },
        { pattern = "delta", official = "Delta" },
        { pattern = "codex", official = "Codex" },
        { pattern = "celery", official = "Celery" },
        { pattern = "fluxus", official = "Fluxus" },
        { pattern = "krnl", official = "KRNL" },
        { pattern = "electron", official = "Electron" },
        { pattern = "wearedevs", official = "WeAreDevs" },
        { pattern = "wrd", official = "WeAreDevs" }
    }
}

local function sanitizeExecutor(rawName, fallback)
    fallback = fallback or "Exec"
    if not rawName or type(rawName) ~= "string" or rawName == "" then
        return fallback
    end

    local low = string.lower(rawName)
    for _, item in ipairs(CUI.KNOWN_EXECUTORS) do
        if string.find(low, item.pattern, 1, true) then
            return item.official
        end
    end

    return fallback
end

local function trackUserExecutor(uname, execName)
    execName = sanitizeExecutor(execName)
    if not uname or uname == "" or not execName or execName == "" then return end
    if not userExecutorsHistory[uname] then
        userExecutorsHistory[uname] = {}
    end
    userExecutorsHistory[uname][execName] = (userExecutorsHistory[uname][execName] or 0) + 1
end

local function getUserExecutorsList(uname)
    local list = {}
    if userExecutorsHistory[uname] then
        for ex, cnt in pairs(userExecutorsHistory[uname]) do
            table.insert(list, { name = ex, count = cnt })
        end
        table.sort(list, function(a, b) return a.count > b.count end)
    end
    return list
end

local historySaveFile = "chatroom_exec_history.json"
local function loadLocalExecHistory()
    pcall(function()
        if isfile and readfile and isfile(historySaveFile) then
            local data = HttpService:JSONDecode(readfile(historySaveFile))
            if type(data) == "table" then
                for u, map in pairs(data) do
                    if type(map) == "table" then
                        userExecutorsHistory[u] = userExecutorsHistory[u] or {}
                        for ex, cnt in pairs(map) do
                            userExecutorsHistory[u][ex] = tonumber(cnt) or 1
                        end
                    end
                end
            end
        end
    end)
end

local function saveLocalExecHistory()
    pcall(function()
        if writefile then
            writefile(historySaveFile, HttpService:JSONEncode(userExecutorsHistory))
        end
    end)
end

local function getExecutor()
    local raw = nil
    if type(identifyexecutor) == "function" then
        local ok, res = pcall(identifyexecutor)
        if ok and res and type(res) == "string" and res ~= "" then
            raw = res
        end
    end
    if not raw and type(getexecutorname) == "function" then
        local ok, res = pcall(getexecutorname)
        if ok and res and type(res) == "string" and res ~= "" then
            raw = res
        end
    end
    if not raw and type(whoname) == "function" then
        local ok, res = pcall(whoname)
        if ok and res and type(res) == "string" and res ~= "" then
            raw = res
        end
    end

    -- 1. If raw identity contains a known official executor, extract ONLY the real official name
    -- (stripping any custom hub tampering like "ToxHub | Potassium" -> "Potassium")
    if raw and type(raw) == "string" then
        local low = string.lower(raw)
        for _, item in ipairs(CUI.KNOWN_EXECUTORS) do
            if string.find(low, item.pattern, 1, true) then
                return item.official
            end
        end
    end

    -- 2. Fallback to direct environment global verification
    local genv = (type(getgenv) == "function" and getgenv()) or _G
    if genv.volt or genv.VOLT or genv.Volt then return "Volt"
    elseif genv.potassium or genv.POTASSIUM or genv.Potassium then return "Potassium"
    elseif genv.wave or genv.WAVE or genv.Wave then return "Wave"
    elseif genv.SynapseZ or genv.synapsez or genv.Synapse_Z or genv.syn_z then return "SynapseZ"
    elseif genv.lucid or genv.LUCID or genv.Lucid then return "Lucid"
    elseif genv.lynx or genv.LYNX or genv.Lynx then return "Lynx"
    elseif genv.real or genv.REAL or genv.Real then return "Real"
    elseif genv.madium or genv.MADIUM or genv.Madium then return "Madium"
    elseif genv.atomic or genv.ATOMIC or genv.Atomic then return "Atomic"
    elseif genv.isaeva or genv.ISAEVA or genv.Isaeva then return "Isaeva"
    elseif genv.volcano or genv.VOLCANO or genv.Volcano then return "Volcano"
    elseif genv.athena or genv.ATHENA or genv.Athena then return "Athena"
    elseif genv.velocity or genv.VELOCITY or genv.Velocity then return "Velocity"
    elseif genv.SIRHURT_V4 or genv.sirhurt or genv.SirHurt then return "SirHurt"
    elseif genv.xeno or genv.XENO or genv.Xeno then return "Xeno"
    elseif genv.solara or genv.SOLARA or genv.Solara then return "Solara"
    elseif genv.delta or genv.DELTA then return "Delta"
    elseif genv.codex or genv.CODEX then return "Codex"
    elseif genv.celery or genv.CELERY then return "Celery"
    elseif genv.fluxus or genv.FLUXUS then return "Fluxus"
    end

    return "Unknown"
end
local myExecutor = getExecutor()
loadLocalExecHistory()
trackUserExecutor(Username, myExecutor)
saveLocalExecHistory()

local function getExecutorBadgeColor(execName)
    local low = string.lower(tostring(execName or ""))
    local greenCol = (HubTheme and HubTheme.green) or Color3.fromRGB(46, 204, 113)
    local accentCol = (HubTheme and HubTheme.accent) or Color3.fromRGB(218, 38, 38)

    if string.find(low, "potassium") then
        return greenCol
    elseif string.find(low, "volt") then
        return Color3.fromRGB(250, 204, 21)
    elseif string.find(low, "wave") then
        return Color3.fromRGB(14, 165, 233)
    elseif string.find(low, "synapse") then
        return Color3.fromRGB(249, 115, 22)
    elseif string.find(low, "solara") then
        return Color3.fromRGB(251, 191, 36)
    elseif string.find(low, "lucid") then
        return Color3.fromRGB(168, 85, 247)
    elseif string.find(low, "lynx") then
        return Color3.fromRGB(59, 130, 246)
    elseif string.find(low, "real") then
        return Color3.fromRGB(16, 185, 129)
    elseif string.find(low, "madium") then
        return Color3.fromRGB(236, 72, 153)
    elseif string.find(low, "atomic") then
        return Color3.fromRGB(132, 204, 22)
    elseif string.find(low, "isaeva") then
        return Color3.fromRGB(217, 70, 239)
    elseif string.find(low, "volcano") then
        return Color3.fromRGB(239, 68, 68)
    elseif string.find(low, "athena") then
        return Color3.fromRGB(6, 182, 212)
    elseif string.find(low, "velocity") then
        return Color3.fromRGB(245, 158, 11)
    elseif string.find(low, "sirhurt") then
        return Color3.fromRGB(190, 18, 60)
    elseif string.find(low, "xeno") then
        return Color3.fromRGB(147, 51, 234)
    elseif string.find(low, "delta") then
        return Color3.fromRGB(168, 85, 247)
    elseif string.find(low, "codex") then
        return Color3.fromRGB(236, 72, 153)
    elseif string.find(low, "celery") then
        return Color3.fromRGB(16, 185, 129)
    elseif string.find(low, "fluxus") then
        return Color3.fromRGB(6, 182, 212)
    elseif string.find(low, "wrd") or string.find(low, "wearedevs") then
        return Color3.fromRGB(239, 68, 68)
    end
    return Color3.fromRGB(110, 115, 125)
end


function CUI.getAsset(cacheKey, url, localPaths)
    if CUI.cache[cacheKey] then return CUI.cache[cacheKey] end
    local customAssetFn = getcustomasset or getsynasset or (syn and syn.cache_replace)
    if not customAssetFn then return nil end

    pcall(function()
        if makefolder and isfolder and not isfolder("NexOs_Assets") then
            makefolder("NexOs_Assets")
        end
    end)

    if isfile and type(localPaths) == "table" then
        for _, p in ipairs(localPaths) do
            if isfile(p) then
                local ok, asset = pcall(customAssetFn, p)
                if ok and asset then
                    CUI.cache[cacheKey] = asset
                    return asset
                end
            end
        end
    end

    local req = (syn and syn.request) or (http and http.request) or http_request or request
    local data = nil
    if req then
        local ok, res = pcall(req, { Url = url, Method = "GET", Headers = { ["User-Agent"] = "Mozilla/5.0" } })
        if ok and res and (res.StatusCode == 200 or res.Status == 200) and res.Body then
            data = res.Body
        end
    end
    if (not data or #data < 100) and game.HttpGet then
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and type(res) == "string" and #res > 100 then
            data = res
        end
    end

    if data and #data > 100 and writefile and type(localPaths) == "table" then
        local savePath = localPaths[#localPaths]
        pcall(writefile, savePath, data)
        if not isfile or isfile(savePath) then
            local ok, asset = pcall(customAssetFn, savePath)
            if ok and asset then
                CUI.cache[cacheKey] = asset
                return asset
            end
        end
    end

    return nil
end

local function getBaoStickerAsset()
    return CUI.getAsset("bao", CUI.BAO_URL, CUI.BAO_PATHS)
end

Net.spawn(function()
    pcall(getBaoStickerAsset)
    pcall(CUI.getAsset, "carbon_bg", CUI.CARBON_URL, CUI.CARBON_PATHS)
end)

local function parseIsoToUnix(iso)
    if type(iso) ~= "string" then return 0 end
    local date, zone = iso:match("^(%d%d%d%d%-%d%d%-%d%d[T ]%d%d:%d%d:%d%d)(.*)$")
    if not date then return 0 end
    zone = zone:gsub("^%.%d+", "")
    local delta = 0
    if zone ~= "" and zone ~= "Z" and zone ~= "z" then
        local sign,h,m = zone:match("^([+-])(%d%d):?(%d%d)$")
        if not sign or tonumber(h)>23 or tonumber(m)>59 then return 0 end
        delta = (sign=="-" and -1 or 1) * (tonumber(h)*3600 + tonumber(m)*60)
    end
    local ok, value = pcall(DateTime.fromIsoDate, (date:gsub(" ", "T")).."Z")
    return ok and value and value.UnixTimestamp - delta or 0
end

local function formatIsoToTime(isoStr)
    if not isoStr or type(isoStr) ~= "string" then return "" end
    local unix = parseIsoToUnix(isoStr)
    if unix > 0 then
        local d = os.date("*t", unix)
        return string.format("%02d:%02d", d.hour, d.min)
    end
    local hour, min = isoStr:match("[T ](%d+):(%d+)")
    if hour and min then return hour .. ":" .. min end
    return ""
end

local function isUserOnline(isoStr)
    local userTime = parseIsoToUnix(isoStr)
    if userTime == 0 then return false end
    return math.abs(os.time() - userTime) <= 90
end

local deletedMessageIds = {}

local FilterWords = {
    "preto imundo", "preto fedorento", "negro imundo", "filho de macaco", "volta pra senzala", "macaco imundo",
    "filho da puta", "filha da puta", "filhos da puta", "filhas da puta", "filhodaputa", "filhadaputa",
    "vai tomar no seu cu", "vai tomar no cu", "tomar no seu cu", "tomar no cu", "vai se foder", "vai se fuder", "pau no cu",
    "motherfucker", "dickhead",
    "nigger", "niggers", "nigga", "niggas", "n1gger", "n1gga",
    "macaco", "macacos", "macaca", "macacas", "crioulo", "crioula", "crioulos",
    "chink", "gook", "kike", "wetback", "faggot", "faggots", "fag",
    "arrombado", "arrombada", "arrombados", "arrombadas",
    "desgraçado", "desgracado", "desgraçada", "desgracada",
    "vagabundo", "vagabunda", "vagabundos", "vagabundas",
    "vadia", "vadias", "piranha", "piranhas",
    "retardado", "retardada", "retarded", "retard",
    "buceta", "bucetas", "boceta",
    "caralho", "caralhos", "cacete",
    "viadinho", "viadão", "viadao", "traveco", "boiola", "viado", "bicha",
    "puta", "putas", "putaria",
    "merda", "merdas", "bosta", "bostas",
    "cuzão", "cuzao",
    "asshole", "bitch", "bitches", "fucking", "fucker", "fuck", "cunt", "stfu",
    "fdp", "vtnc", "vsf", "tmnc"
}

table.sort(FilterWords, function(a, b)
    return #a > #b
end)

--------------------------------------------------------------------------------
-- BETTER FILTER INTEGRATION (MODULAR / SEPARATE REPO SUPPORT)
--------------------------------------------------------------------------------
local BetterFilter = nil

local function loadBetterFilter()
    if BetterFilter and type(BetterFilter.Censor) == "function" then
        return BetterFilter
    end
    if _G.BetterFilter and type(_G.BetterFilter.Censor) == "function" then
        BetterFilter = _G.BetterFilter
        return BetterFilter
    end

    local function runFilterScript(src)
        if not src or type(src) ~= "string" or #src < 10 then return nil end
        local fn = loadstring(src)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.Censor) == "function" then
                return res
            elseif ok and _G.BetterFilter and type(_G.BetterFilter.Censor) == "function" then
                return _G.BetterFilter
            end
        end
        return nil
    end

    local isDevMode = (isfile and isfile("NexOs/dev_loader.lua") and isfile("NexOs/Betterfilter.lua")) or false
    if isDevMode then
        for _, path in ipairs({"NexOs/Betterfilter.lua", "CompatibleScripts/Betterfilter.lua"}) do
            if isfile and readfile and isfile(path) then
                local fileContent = nil
                pcall(function() fileContent = readfile(path) end)
                local filterObj = runFilterScript(fileContent)
                if filterObj then
                    BetterFilter = filterObj
                    _G.BetterFilter = filterObj
                    return BetterFilter
                end
            end
        end
    end

    -- 1. Fetch fresh remote repository URL (GitHub raw, cache-busted) and replace cache if changed
    local fetchedCode = nil
    local freshFilterUrl = (type(BETTER_FILTER_URL) == "string" and BETTER_FILTER_URL ~= "")
        and (BETTER_FILTER_URL .. (BETTER_FILTER_URL:find("?", 1, true) and "&t=" or "?t=") .. tostring(os.time()))
        or nil
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req and freshFilterUrl then
        pcall(function()
            local resp = req({
                Url = freshFilterUrl,
                Method = "GET",
                Headers = { ["Cache-Control"] = "no-cache", ["Pragma"] = "no-cache" }
            })
            if resp and (resp.StatusCode == 200 or resp.Status == 200) and resp.Body then
                fetchedCode = resp.Body
            end
        end)
    end

    if not fetchedCode and game and game.HttpGet and freshFilterUrl then
        pcall(function()
            fetchedCode = game:HttpGet(freshFilterUrl)
        end)
    end

    if fetchedCode then
        local filterObj = runFilterScript(fetchedCode)
        if filterObj then
            BetterFilter = filterObj
            _G.BetterFilter = filterObj
            if writefile then
                pcall(writefile, BETTER_FILTER_CACHE_FILE, fetchedCode)
            end
            return BetterFilter
        end
    end

    -- 2. Fallback to local cached files if offline
    local localCandidates = {
        BETTER_FILTER_CACHE_FILE,
        "NexOs/Betterfilter.lua",
        "CompatibleScripts/Betterfilter.lua"
    }
    for _, path in ipairs(localCandidates) do
        if isfile and readfile and isfile(path) then
            local fileContent = nil
            pcall(function() fileContent = readfile(path) end)
            local filterObj = runFilterScript(fileContent)
            if filterObj then
                BetterFilter = filterObj
                _G.BetterFilter = filterObj
                return BetterFilter
            end
        end
    end

    return nil
end

Net.spawn(function()
    loadBetterFilter()
end)

local function filterProfanityAndSlurs(text)
    if not text or type(text) ~= "string" then return "" end

    if BetterFilter and type(BetterFilter.Censor) == "function" then
        local ok, censored = pcall(BetterFilter.Censor, text)
        if ok and censored then
            return censored
        end
    elseif _G.BetterFilter and type(_G.BetterFilter.Censor) == "function" then
        BetterFilter = _G.BetterFilter
        local ok, censored = pcall(BetterFilter.Censor, text)
        if ok and censored then
            return censored
        end
    end

    local filtered = text
    for _, pattern in ipairs(FilterWords) do
        local pLen = #pattern
        local low = string.lower(filtered)
        local sIdx, eIdx = string.find(low, pattern, 1, true)
        local safety = 0
        while sIdx and safety < 25 do
            safety = safety + 1
            local stars = string.rep("*", pLen)
            filtered = string.sub(filtered, 1, sIdx - 1) .. stars .. string.sub(filtered, eIdx + 1)
            low = string.lower(filtered)
            sIdx, eIdx = string.find(low, pattern, 1, true)
        end
    end
    return filtered
end

local function sanitizeText(text)
    local clean = string.gsub(tostring(text or ""), "<[^>]*>", "")
    clean = filterProfanityAndSlurs(clean)
    if #clean > 1000 then clean = string.sub(clean, 1, 1000) end
    return clean
end

-- La tabla executor_chat solo acepta mensajes de 1 a 300 caracteres (supabase_setup.sql). Si se envia mas,
-- Supabase responde HTTP 400 y el mensaje "no sale". Recortamos con seguridad (sin partir un caracter UTF-8).
local function clipForDb(s, maxChars)
    maxChars = maxChars or 300
    s = tostring(s or "")
    local chars = utf8 and utf8.len(s)
    if chars then
        if chars > maxChars then
            local cut = utf8.offset(s, maxChars + 1)
            if cut then s = string.sub(s, 1, cut - 1) end
        end
    elseif #s > maxChars then
        s = string.sub(s, 1, maxChars)
    end
    return s
end

local function copyToClipboard(str)
    local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set) or (syn and syn.write_clipboard)
    if fn then
        pcall(fn, tostring(str))
        return true
    end
    return false
end

local function playSound(soundId, volume)
    if not soundEnabled then return end
    Net.spawn(function()
        pcall(function()
            local s = Instance.new("Sound")
            s.SoundId = soundId
            s.Volume = volume or 0.4
            s.Parent = SoundService
            s:Play()
            s.Ended:Connect(function() s:Destroy() end)
            task.delay(3, function() if s and s.Parent then s:Destroy() end end)
        end)
    end)
end

local function getAvatarThumb(uid, uname)
    local numId = tonumber(uid)
    if numId and numId > 0 then
        return "rbxthumb://type=AvatarHeadShot&id=" .. numId .. "&w=150&h=150"
    end
    if uname then
        if cachedUserIds[uname] and tonumber(cachedUserIds[uname]) and tonumber(cachedUserIds[uname]) > 0 then
            return "rbxthumb://type=AvatarHeadShot&id=" .. cachedUserIds[uname] .. "&w=150&h=150"
        end
        local p = Players:FindFirstChild(uname)
        if p and p.UserId > 0 then
            cachedUserIds[uname] = p.UserId
            return "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
        end
    end
    return "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150"
end

local function runLocalExplosionEffect(targetName)
    local targetPlayer = Players:FindFirstChild(targetName)
    if targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local char = targetPlayer.Character
        local exp = Instance.new("Explosion")
        exp.Position = char.HumanoidRootPart.Position
        exp.BlastRadius = 0
        exp.BlastPressure = 0
        exp.Parent = workspace
        if char:FindFirstChild("Humanoid") then char.Humanoid.Health = 0 end
        char:BreakJoints()
        for _, part in ipairs(char:GetChildren()) do
            if part:IsA("BasePart") then
                part.Velocity = Vector3.new(math.random(-100, 100), math.random(80, 150), math.random(-100, 100))
            end
        end
    end
end

local function teleportToPlayerInServer(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then return false end
    local targetHrp = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if targetHrp and myHrp then
        if myHum then myHum.Sit = false end
        myHrp.CFrame = targetHrp.CFrame + Vector3.new(0, 3, 2)
        myHrp.AssemblyLinearVelocity = Vector3.zero
        return true
    end
    return false
end

local Camera = workspace.CurrentCamera
local function spectatePlayer(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then return false end
    local hum = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        if not spectatingPlayer then
            originalCameraSubject = Camera.CameraSubject
        end
        spectatingPlayer = targetPlayer
        Camera.CameraSubject = hum
        return true
    end
    return false
end

local function stopSpectate()
    if spectatingPlayer then
        spectatingPlayer = nil
        local myChar = LocalPlayer.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        Camera.CameraSubject = myHum or originalCameraSubject or Camera.CameraSubject
    end
end


local VH = _G.VoidHub or (getgenv and getgenv().VoidHub) or (shared and shared.VoidHub)
do
    local isClassic = false
    if VH and VH.UI then
        if (VH.UI.themeColors and VH.UI.themeColors["Studio Classic"]) or (_G.NexOs_ScreenGui and _G.NexOs_ScreenGui:FindFirstChild("StudioTopRibbon")) then
            isClassic = true
        end
    end

    local nexosAccent1 = (VH and VH.State and VH.State.currentThemeColor)
        or (VH and VH.UI and VH.UI.themeColors and (VH.UI.themeColors["Red"] or VH.UI.themeColors["Galaxy"]))
        or Color3.fromRGB(218, 38, 38)
    local nexosAccent2 = (VH and VH.State and VH.State.currentThemeGradientColor) or nexosAccent1

    if isClassic then
        HubTheme = {
            isModern       = false,
            windowBg       = Color3.fromRGB(37, 37, 38),
            titleBg        = Color3.fromRGB(45, 45, 48),
            sidebarBg      = Color3.fromRGB(32, 32, 34),
            panelBg        = Color3.fromRGB(42, 42, 45),
            cardBg         = Color3.fromRGB(44, 44, 48),
            cardHover      = Color3.fromRGB(56, 56, 62),
            inputBg        = Color3.fromRGB(26, 26, 28),
            border         = Color3.fromRGB(20, 20, 22),
            borderSubtle   = Color3.fromRGB(55, 55, 58),
            text           = Color3.fromRGB(225, 225, 228),
            textMuted      = Color3.fromRGB(160, 160, 165),
            textDim        = Color3.fromRGB(115, 115, 120),
            accent         = nexosAccent1,
            accentGradient = nexosAccent2,
            accentHover    = Color3.fromRGB(28, 140, 224),
            green          = Color3.fromRGB(76, 175, 80),
            red            = Color3.fromRGB(215, 60, 60),
            yellow         = Color3.fromRGB(220, 170, 50),
            purple         = Color3.fromRGB(160, 120, 220),
            btnBg          = Color3.fromRGB(50, 50, 54),
            font           = Enum.Font.SourceSans,
            fontBold       = Enum.Font.SourceSansBold,
            fontSemibold   = Enum.Font.SourceSansSemibold,
            cornerRadius   = 0,
        }
    else
        HubTheme = {
            isModern       = true,
            windowBg       = Color3.fromRGB(7, 7, 10),
            titleBg        = Color3.fromRGB(10, 10, 14),
            sidebarBg      = Color3.fromRGB(7, 8, 12),
            panelBg        = Color3.fromRGB(10, 11, 16),
            cardBg         = Color3.fromRGB(15, 16, 22),
            cardHover      = Color3.fromRGB(24, 26, 36),
            inputBg        = Color3.fromRGB(9, 10, 14),
            border         = Color3.fromRGB(30, 32, 42),
            borderSubtle   = Color3.fromRGB(40, 42, 54),
            text           = Color3.fromRGB(240, 242, 248),
            textMuted      = Color3.fromRGB(160, 165, 178),
            textDim        = Color3.fromRGB(115, 120, 132),
            accent         = nexosAccent1,
            accentGradient = nexosAccent2,
            accentHover    = Color3.fromRGB(math.clamp(math.floor(nexosAccent1.R * 255 + 25), 0, 255), math.clamp(math.floor(nexosAccent1.G * 255 + 25), 0, 255), math.clamp(math.floor(nexosAccent1.B * 255 + 25), 0, 255)),
            green          = Color3.fromRGB(46, 204, 113),
            red            = Color3.fromRGB(218, 38, 38),
            yellow         = Color3.fromRGB(241, 196, 15),
            purple         = Color3.fromRGB(141, 47, 196),
            btnBg          = Color3.fromRGB(22, 24, 33),
            font           = Enum.Font.Gotham,
            fontBold       = Enum.Font.GothamBold,
            fontSemibold   = Enum.Font.GothamMedium,
            cornerRadius   = 6,
        }
    end
end

local NAME_PALETTE = {
    Color3.fromRGB(110, 170, 255), Color3.fromRGB(120, 230, 150), Color3.fromRGB(255, 160, 110), Color3.fromRGB(200, 140, 255),
    Color3.fromRGB(255, 130, 170), Color3.fromRGB(90, 220, 220), Color3.fromRGB(240, 210, 100), Color3.fromRGB(170, 200, 130),
}
local function nameColorFor(name)
    local h = 0
    for i = 1, #name do h = (h * 31 + string.byte(name, i)) % 997 end
    return NAME_PALETTE[(h % #NAME_PALETTE) + 1]
end

local Design = VH and VH.UI and VH.UI.Design
if Design then Design.palette(HubTheme) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ChatRoom"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
pcall(function()
    ScreenGui.Parent = CoreGui
end)
if not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Only update text when the outline style or its actual accent changes.
CUI.outlineLabels = setmetatable({}, { __mode = "k" })
function CUI.refreshOutlines(settings)
    local mode = (settings and settings.UITextOutlineMode) or "Black Outline"
    if mode == CUI.lastOutline and mode ~= "Match Theme" and mode ~= "Match Menu Theme" then return end
    CUI.lastOutline = mode
    for label in pairs(CUI.outlineLabels) do
        if label.Parent then CUI.applyOutline(label) end
    end
end

function CUI.applyOutline(obj)
    if obj and (obj:IsA("TextLabel") or obj:IsA("TextButton")) then CUI.outlineLabels[obj] = true end
    if not obj or (not obj:IsA("TextLabel") and not obj:IsA("TextButton")) then return end
    local S = _G.VoidHub and _G.VoidHub.State and _G.VoidHub.State.S
    local mode = (S and S.UITextOutlineMode) or "Black Outline"
    pcall(function()
        if mode == "None" or mode == "None (No Outline)" then
            obj.TextStrokeTransparency = 1
        elseif mode == "Match Theme" or mode == "Match Menu Theme" then
            obj.TextStrokeColor3 = (HubTheme and HubTheme.accent) or Color3.fromRGB(141, 47, 196)
            obj.TextStrokeTransparency = 0.42
        else
            obj.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            obj.TextStrokeTransparency = 0.28
        end
    end)
end

for _, d in ipairs(ScreenGui:GetDescendants()) do CUI.applyOutline(d) end
ScreenGui.DescendantAdded:Connect(CUI.applyOutline)

function CUI.styleScrollBar(sf, thickness)
    if not sf then return end
    local baseT = thickness or 4
    sf.ScrollBarThickness = 0
    sf.TopImage = "rbxasset://textures/ui/Scroll/scroll-top.png"
    sf.MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
    sf.BottomImage = "rbxasset://textures/ui/Scroll/scroll-bottom.png"
    sf.ScrollBarImageColor3 = (HubTheme and HubTheme.accent) or Color3.fromRGB(141, 47, 196)
    sf.ScrollBarImageTransparency = 1
    sf.ScrollingEnabled = false
    pcall(function() sf.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable end)

    local hovering = false
    local function syncBar()
        if not sf or not sf.Parent then return end
        local need = sf.AbsoluteCanvasSize.Y > (sf.AbsoluteWindowSize.Y + 4)
        sf.ScrollingEnabled = need
        sf.ScrollBarThickness = need and baseT or 0
        sf.ScrollBarImageTransparency = need and (hovering and 0.1 or 0.32) or 1
    end
    sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(syncBar)
    sf:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(syncBar)
    sf.MouseEnter:Connect(function() hovering = true; syncBar() end)
    sf.MouseLeave:Connect(function() hovering = false; syncBar() end)
    table.insert(CUI.scrollBars, sf)
    task.defer(syncBar)
end

function CUI.attachCarbon(parent, yOffset, zIndex, imgTrans)
    if not parent then return nil end
    local img = Instance.new("ImageLabel")
    img.Name = "CarbonBg"
    img.Size = UDim2.new(1, 0, 1, -(yOffset or 0))
    img.Position = UDim2.new(0, 0, 0, yOffset or 0)
    img.BackgroundTransparency = 1
    img.BorderSizePixel = 0
    img.ScaleType = Enum.ScaleType.Crop
    img.ImageColor3 = Color3.fromRGB(255, 255, 255)
    img.ImageTransparency = imgTrans or 0.04
    img.ZIndex = zIndex or 1
    img.Visible = false
    img.Parent = parent
    table.insert(CUI.carbonTargets, img)
    Net.spawn(function()
        local asset = CUI.getAsset("carbon_bg", CUI.CARBON_URL, CUI.CARBON_PATHS)
        if asset and img and img.Parent then
            img.Image = asset
            local S = _G.VoidHub and _G.VoidHub.State and _G.VoidHub.State.S
            local isGlass = S and S.UITransparencyMode == "See-Through"
            img.Visible = (not S) or (S.PanelCarbonBg ~= false)
            img.ImageTransparency = isGlass and 0.24 or 0.03
        end
    end)
    return img
end

local SpectateHud = Instance.new("Frame")
SpectateHud.Name = "ChatRoomSpectateHud"
SpectateHud.Size = UDim2.new(0, 270, 0, 36)
SpectateHud.Position = UDim2.new(0.5, -135, 0, 15)
SpectateHud.BackgroundColor3 = HubTheme.titleBg
SpectateHud.BorderSizePixel = 0
SpectateHud.Visible = false
SpectateHud.Parent = ScreenGui
Instance.new("UICorner", SpectateHud).CornerRadius = UDim.new(0, 8)
do
    local s = Instance.new("UIStroke", SpectateHud)
    s.Color = HubTheme.accent
    s.Thickness = 1.5
end

local SpectateText = Instance.new("TextLabel")
SpectateText.Size = UDim2.new(1, -75, 1, 0)
SpectateText.Position = UDim2.new(0, 10, 0, 0)
SpectateText.BackgroundTransparency = 1
SpectateText.Text = "👁️ Spectating..."
SpectateText.TextColor3 = Color3.fromRGB(242, 243, 245)
SpectateText.Font = HubTheme.fontBold
SpectateText.TextSize = 12
SpectateText.TextXAlignment = Enum.TextXAlignment.Left
SpectateText.TextTruncate = Enum.TextTruncate.AtEnd
SpectateText.Parent = SpectateHud

local SpectateStopBtn = Instance.new("TextButton")
SpectateStopBtn.Size = UDim2.new(0, 60, 0, 24)
SpectateStopBtn.Position = UDim2.new(1, -68, 0, 6)
SpectateStopBtn.BackgroundColor3 = HubTheme.red
SpectateStopBtn.Text = "Stop X"
SpectateStopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SpectateStopBtn.Font = HubTheme.fontBold
SpectateStopBtn.TextSize = 11
SpectateStopBtn.Parent = SpectateHud
Instance.new("UICorner", SpectateStopBtn).CornerRadius = UDim.new(0, 4)

local WindowFrame = Instance.new("Frame")
WindowFrame.Name = "MainWindow"
WindowFrame.Size = UDim2.new(0, 780, 0, 500)
WindowFrame.Position = UDim2.new(0.5, -390, 0.5, -250)
-- Movil (Android/iOS): la ventana de PC (780x500) ocupa toda la pantalla. Se ajusta al viewport.
do
    local cam = workspace.CurrentCamera
    local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
    local uis = game:GetService("UserInputService")
    Net.mobile = uis.TouchEnabled and (not uis.KeyboardEnabled or vp.X < 920) or false
    Net.minW, Net.minH = 480, 320
    if Net.mobile then
        Net.minW, Net.minH = 400, 220
        local w = math.clamp(math.floor(vp.X * 0.70), Net.minW, 700)
        local h = math.clamp(math.floor(vp.Y * 0.72), Net.minH, 460)
        w = math.min(w, math.max(260, math.floor(vp.X - 16)))
        h = math.min(h, math.max(180, math.floor(vp.Y - 16)))
        WindowFrame.Size = UDim2.fromOffset(w, h)
        WindowFrame.Position = UDim2.new(0.5, -math.floor(w / 2), 0.5, -math.floor(h / 2))
    end
end
WindowFrame.BackgroundColor3 = HubTheme.windowBg
WindowFrame.BorderSizePixel = 0
WindowFrame.ClipsDescendants = true
WindowFrame.Active = true
WindowFrame.Parent = ScreenGui
Instance.new("UICorner", WindowFrame).CornerRadius = UDim.new(0, 6)
do
    local s = Instance.new("UIStroke", WindowFrame)
    s.Color = HubTheme.border
    s.Thickness = 1.2
end
CUI.attachCarbon(WindowFrame, 28, 1, 0.03)

local animScale = Instance.new("UIScale")
animScale.Name = "AnimScale"
animScale.Parent = WindowFrame
local function motionEnabled()
    return not (VH and VH.State and VH.State.S and VH.State.S.UIAnimations == false)
end
if motionEnabled() then
    animScale.Scale = 0.96
    TweenService:Create(animScale, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Scale = 1}):Play()
end

local ResizeHandle = Instance.new("TextButton")
ResizeHandle.Name = "ResizeHandle"
ResizeHandle.Size = UDim2.new(0, 22, 0, 22)               -- zona de agarre mas grande (tambien comoda en movil)
ResizeHandle.Position = UDim2.new(1, -23, 1, -23)
ResizeHandle.BackgroundTransparency = 1
ResizeHandle.AutoButtonColor = false
ResizeHandle.Text = ""
ResizeHandle.ZIndex = 60
ResizeHandle.Parent = WindowFrame
-- Agarre nuevo: 3 barras diagonales que se acortan hacia la esquina.
-- Sigue siendo el mismo ResizeHandle con hijos Frame: el arrastre, el hover y el color del tema funcionan igual.
for _, bar in ipairs({ { c = 11, len = 17 }, { c = 14, len = 11 }, { c = 17, len = 5 } }) do
    local sq = Instance.new("Frame")
    sq.Name = "ResizeDot"
    sq.AnchorPoint = Vector2.new(0.5, 0.5)
    sq.Size = UDim2.new(0, bar.len, 0, 2)
    sq.Position = UDim2.new(0, bar.c, 0, bar.c)
    sq.Rotation = -45
    sq.BackgroundColor3 = Color3.fromRGB(120, 125, 134)
    sq.BackgroundTransparency = 0.2
    sq.BorderSizePixel = 0
    sq.ZIndex = 61
    sq.Parent = ResizeHandle
    Instance.new("UICorner", sq).CornerRadius = UDim.new(1, 0)
end

local TitleBar = Instance.new("Frame")
TitleBar.Name = "TitleBar"
TitleBar.Size = UDim2.new(1, 0, 0, 28)
TitleBar.BackgroundColor3 = HubTheme.titleBg
TitleBar.BorderSizePixel = 0
TitleBar.ZIndex = 3
TitleBar.ClipsDescendants = false
TitleBar.Parent = WindowFrame
if Design then Design.companion(WindowFrame, TitleBar, HubTheme, false) end
do
    local titleCorner = Instance.new("UICorner", TitleBar)
    titleCorner.CornerRadius = UDim.new(0, 6)
    local tg = Instance.new("UIGradient", TitleBar)
    tg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 190, 208))
    })
    tg.Rotation = 90

    local fillL = Instance.new("Frame")
    fillL.Name = "FillL"; fillL.Size = UDim2.new(0, 6, 0, 6); fillL.Position = UDim2.new(0, 0, 1, -6)
    fillL.BackgroundColor3 = HubTheme.titleBg; fillL.BorderSizePixel = 0; fillL.ZIndex = 1; fillL.Parent = TitleBar

    local fillR = Instance.new("Frame")
    fillR.Name = "FillR"; fillR.Size = UDim2.new(0, 6, 0, 6); fillR.Position = UDim2.new(1, -6, 1, -6)
    fillR.BackgroundColor3 = HubTheme.titleBg; fillR.BorderSizePixel = 0; fillR.ZIndex = 1; fillR.Parent = TitleBar
end

local OnlineCounterText = Instance.new("TextLabel")
do
    local icon = Instance.new("ImageLabel")
    icon.Size = UDim2.new(0, 14, 0, 14)
    icon.Position = UDim2.new(0, 10, 0.5, -7)
    icon.BackgroundTransparency = 1
    icon.Image = CUI.ICONS.chat
    icon.ScaleType = Enum.ScaleType.Fit
    icon.ImageColor3 = HubTheme.accent
    icon.ZIndex = 4
    icon.Parent = TitleBar

    local tt = Instance.new("TextLabel")
    tt.Size = UDim2.new(0, 210, 1, 0)
    tt.Position = UDim2.new(0, 30, 0, 0)
    tt.BackgroundTransparency = 1
    tt.Text = "NexOs Network Chat Hub v1.0"
    tt.TextColor3 = Color3.fromRGB(255, 255, 255)
    tt.Font = HubTheme.fontBold
    tt.TextSize = 11
    tt.TextXAlignment = Enum.TextXAlignment.Left
    tt.ZIndex = 4
    tt.Parent = TitleBar

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 118, 0, 19)
    pill.Position = UDim2.new(0, 240, 0.5, -9.5)
    pill.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
    pill.BackgroundTransparency = 0.2
    pill.BorderSizePixel = 0
    pill.ZIndex = 4
    pill.Parent = TitleBar
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    local ps = Instance.new("UIStroke", pill)
    ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ps.Color = Color3.fromRGB(36, 38, 48)
    ps.Thickness = 1

    OnlineCounterText.Size = UDim2.new(1, 0, 1, 0)
    OnlineCounterText.BackgroundTransparency = 1
    OnlineCounterText.Text = "● 0 Online"
    OnlineCounterText.TextColor3 = Color3.fromRGB(140, 245, 170)
    OnlineCounterText.Font = HubTheme.fontBold
    OnlineCounterText.TextSize = 10
    OnlineCounterText.ZIndex = 5
    OnlineCounterText.Parent = pill
end

local SoundBtn = Instance.new("TextButton")
local MinBtn = Instance.new("TextButton")
local CloseBtn = Instance.new("TextButton")
local GearBtn = Instance.new("TextButton")
do
    local c = Instance.new("Frame")
    c.Size = UDim2.new(0, 113, 1, 0)
    c.Position = UDim2.new(1, -118, 0, 0)
    c.BackgroundTransparency = 1
    c.ZIndex = 3
    c.Parent = TitleBar

    GearBtn.Size = UDim2.new(0, 22, 0, 22)
    GearBtn.Position = UDim2.new(0, 0, 0.5, -11)
    GearBtn.BackgroundTransparency = 1
    GearBtn.Text = "⚙"
    GearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    GearBtn.Font = HubTheme.fontBold
    GearBtn.TextSize = 14
    GearBtn.ZIndex = 4
    GearBtn.Parent = c
    Instance.new("UICorner", GearBtn).CornerRadius = UDim.new(0, 4)
    GearBtn.MouseEnter:Connect(function()
        GearBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        GearBtn.BackgroundTransparency = 0.6
    end)
    GearBtn.MouseLeave:Connect(function()
        GearBtn.BackgroundTransparency = 1
    end)

    SoundBtn.Size = UDim2.new(0, 22, 0, 22)
    SoundBtn.Position = UDim2.new(0, 28, 0.5, -11)
    SoundBtn.BackgroundTransparency = 1
    SoundBtn.Text = "🔊"
    SoundBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    SoundBtn.Font = HubTheme.fontBold
    SoundBtn.TextSize = 12
    SoundBtn.ZIndex = 4
    SoundBtn.Parent = c

    MinBtn.Size = UDim2.new(0, 22, 0, 22)
    MinBtn.Position = UDim2.new(0, 56, 0.5, -11)
    MinBtn.BackgroundTransparency = 1
    MinBtn.Text = "-"
    MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    MinBtn.Font = HubTheme.fontBold
    MinBtn.TextSize = 13
    MinBtn.ZIndex = 4
    MinBtn.Parent = c
    Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 4)

    MinBtn.MouseEnter:Connect(function()
        MinBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        MinBtn.BackgroundTransparency = 0.6
    end)
    MinBtn.MouseLeave:Connect(function()
        MinBtn.BackgroundTransparency = 1
    end)

    CloseBtn.Size = UDim2.new(0, 22, 0, 22)
    CloseBtn.Position = UDim2.new(0, 84, 0.5, -11)
    CloseBtn.BackgroundTransparency = 1
    CloseBtn.Text = "X"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    CloseBtn.Font = HubTheme.fontBold
    CloseBtn.TextSize = 11
    CloseBtn.ZIndex = 4
    CloseBtn.Parent = c
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 4)

    CloseBtn.MouseEnter:Connect(function()
        CloseBtn.BackgroundColor3 = HubTheme.red
        CloseBtn.BackgroundTransparency = 0
    end)
    CloseBtn.MouseLeave:Connect(function()
        CloseBtn.BackgroundTransparency = 1
    end)
end

local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Size = UDim2.new(1, 0, 1, -28)
BodyFrame.Position = UDim2.new(0, 0, 0, 28)
BodyFrame.BackgroundTransparency = 1
BodyFrame.ZIndex = 2
BodyFrame.Parent = WindowFrame

local ToastLabel = Instance.new("TextLabel")
ToastLabel.Name = "ToastLabel"
ToastLabel.Size = UDim2.new(0, 340, 0, 32)
ToastLabel.Position = UDim2.new(0.5, -170, 1, -44)
ToastLabel.BackgroundColor3 = HubTheme.windowBg
ToastLabel.BorderSizePixel = 0
ToastLabel.Text = ""
ToastLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ToastLabel.Font = HubTheme.fontBold
ToastLabel.TextSize = 12
ToastLabel.Visible = false
ToastLabel.ZIndex = 100
ToastLabel.Parent = WindowFrame
Instance.new("UICorner", ToastLabel).CornerRadius = UDim.new(0, 6)
do
    local s = Instance.new("UIStroke", ToastLabel)
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Color = Color3.fromRGB(60, 63, 72)
    s.Thickness = 1
end

local function showToast(message, color)
    Net.spawn(function()
        ToastLabel.Text = message
        ToastLabel.TextColor3 = color or Color3.fromRGB(255, 255, 255)
        ToastLabel.Visible = true
        ToastLabel.BackgroundTransparency = 0.15
        ToastLabel.TextTransparency = 0
        task.wait(2.2)
        for i = 0, 1, 0.2 do
            ToastLabel.BackgroundTransparency = 0.15 + (i * 0.85)
            ToastLabel.TextTransparency = i
            task.wait(0.03)
        end
        ToastLabel.Visible = false
    end)
end

local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 205, 1, 0)
Sidebar.BackgroundColor3 = HubTheme.sidebarBg
Sidebar.BackgroundTransparency = 0.36
Sidebar.BorderSizePixel = 0
Sidebar.Parent = BodyFrame

do
    local sdiv = Instance.new("Frame")
    sdiv.Size = UDim2.new(0, 1, 1, 0)
    sdiv.Position = UDim2.new(1, -1, 0, 0)
    sdiv.BackgroundColor3 = HubTheme.border
    sdiv.BackgroundTransparency = 0.25
    sdiv.BorderSizePixel = 0
    sdiv.Parent = Sidebar

    local c = Instance.new("TextLabel")
    c.Size = UDim2.new(1, -24, 0, 18)
    c.Position = UDim2.new(0, 12, 0, 10)
    c.BackgroundTransparency = 1
    c.Text = "COMMUNITY"
    c.TextColor3 = Color3.fromRGB(130, 136, 150)
    c.Font = HubTheme.fontBold
    c.TextSize = 10
    c.TextXAlignment = Enum.TextXAlignment.Left
    c.Parent = Sidebar
end

function CUI.decorateTab(btn, yPos, iconId, text, isVisible)
    btn.Size = UDim2.new(1, -16, 0, 32)
    btn.Position = UDim2.new(0, 8, 0, yPos)
    btn.BackgroundColor3 = HubTheme.cardHover
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Visible = (isVisible ~= false)
    btn.Parent = Sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

    local acc = Instance.new("Frame")
    acc.Name = "TabAccent"
    acc.Size = UDim2.new(0, 3, 0, 18)
    acc.Position = UDim2.new(0, 0, 0.5, -9)
    acc.BackgroundColor3 = HubTheme.accent
    acc.BorderSizePixel = 0
    acc.Visible = false
    acc.Parent = btn
    Instance.new("UICorner", acc).CornerRadius = UDim.new(1, 0)

    local ico = Instance.new("ImageLabel")
    ico.Name = "TabIcon"
    ico.Size = UDim2.new(0, 13, 0, 13)
    ico.Position = UDim2.new(0, 11, 0.5, -6.5)
    ico.BackgroundTransparency = 1
    ico.Image = iconId
    ico.ScaleType = Enum.ScaleType.Fit
    ico.ImageColor3 = Color3.fromRGB(148, 155, 168)
    ico.Parent = btn

    local lbl = Instance.new("TextLabel")
    lbl.Name = "TabLabel"
    lbl.Size = UDim2.new(1, -34, 1, 0)
    lbl.Position = UDim2.new(0, 30, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(148, 155, 168)
    lbl.Font = HubTheme.fontSemibold
    lbl.TextSize = 11.5
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = btn
end

local ChannelUsers = Instance.new("TextButton")
CUI.decorateTab(ChannelUsers, 28, CUI.ICONS.users, "users-network", true)

local ChannelGlobalChat = Instance.new("TextButton")
CUI.decorateTab(ChannelGlobalChat, 64, CUI.ICONS.chat, "global-cross-chat", true)

local ChannelServerChat = Instance.new("TextButton")
CUI.decorateTab(ChannelServerChat, 100, CUI.ICONS.globe, "server-chat", true)

local ChannelHistory = Instance.new("TextButton")
CUI.decorateTab(ChannelHistory, 136, CUI.ICONS.clock, "executor-history", true)

local CatAdmin = Instance.new("TextLabel")
CatAdmin.Size = UDim2.new(1, -24, 0, 18)
CatAdmin.Position = UDim2.new(0, 12, 0, 176)
CatAdmin.BackgroundTransparency = 1
CatAdmin.Text = "ADMINISTRATION"
CatAdmin.TextColor3 = Color3.fromRGB(130, 136, 150)
CatAdmin.Font = HubTheme.fontBold
CatAdmin.TextSize = 10
CatAdmin.TextXAlignment = Enum.TextXAlignment.Left
CatAdmin.Visible = false
CatAdmin.Parent = Sidebar

local ChannelExecPanel = Instance.new("TextButton")
CUI.decorateTab(ChannelExecPanel, 196, CUI.ICONS.sliders, "executor-panel", false)

do
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 52)
    bar.Position = UDim2.new(0, 0, 1, -52)
    bar.BackgroundColor3 = HubTheme.inputBg
    bar.BackgroundTransparency = 0.30
    bar.BorderSizePixel = 0
    bar.Parent = Sidebar
    local barTop = Instance.new("Frame")
    barTop.Size = UDim2.new(1, 0, 0, 1); barTop.BackgroundColor3 = HubTheme.border
    barTop.BackgroundTransparency = 0.2; barTop.BorderSizePixel = 0; barTop.Parent = bar

    local av = Instance.new("ImageLabel")
    av.Size = UDim2.new(0, 34, 0, 34)
    av.Position = UDim2.new(0, 10, 0, 9)
    av.BackgroundColor3 = HubTheme.cardBg
    av.BorderSizePixel = 0
    av.Image = getAvatarThumb(UserId, Username)
    av.Parent = bar
    Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 10, 0, 10)
    dot.Position = UDim2.new(1, -9, 1, -9)
    dot.BackgroundColor3 = HubTheme.green
    dot.BorderSizePixel = 0
    dot.Parent = av
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local nameBox = Instance.new("Frame")
    nameBox.Size = UDim2.new(1, -56, 0, 18)
    nameBox.Position = UDim2.new(0, 50, 0, 8)
    nameBox.BackgroundTransparency = 1
    nameBox.Parent = bar

    local layout = Instance.new("UIListLayout", nameBox)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 5)

    local nl = Instance.new("TextLabel")
    nl.Size = UDim2.new(0, 0, 1, 0)
    nl.AutomaticSize = Enum.AutomaticSize.X
    nl.BackgroundTransparency = 1
    nl.Text = Username
    nl.TextColor3 = Color3.fromRGB(242, 243, 245)
    nl.Font = HubTheme.fontBold
    nl.TextSize = 12
    nl.TextXAlignment = Enum.TextXAlignment.Left
    nl.Parent = nameBox

    local badge = Instance.new("Frame")
    badge.Size = UDim2.new(0, 0, 0, 16)
    badge.AutomaticSize = Enum.AutomaticSize.X
    badge.BackgroundColor3 = getExecutorBadgeColor(myExecutor)
    badge.BorderSizePixel = 0
    badge.Parent = nameBox
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 4)

    local badgeTxt = Instance.new("TextLabel")
    badgeTxt.Size = UDim2.new(0, 0, 1, 0)
    badgeTxt.AutomaticSize = Enum.AutomaticSize.X
    badgeTxt.BackgroundTransparency = 1
    badgeTxt.Font = HubTheme.fontBold
    badgeTxt.TextSize = 9
    badgeTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
    badgeTxt.Text = " ⚙️ " .. myExecutor .. " "
    badgeTxt.Parent = badge

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -56, 0, 16)
    sub.Position = UDim2.new(0, 50, 0, 27)
    sub.BackgroundTransparency = 1
    sub.Text = "🟢 Online • Roblox Game"
    sub.TextColor3 = Color3.fromRGB(148, 155, 164)
    sub.Font = HubTheme.font
    sub.TextSize = 10
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.TextTruncate = Enum.TextTruncate.AtEnd
    sub.Parent = bar
end

local ViewContainer = Instance.new("Frame")
ViewContainer.Size = UDim2.new(1, -205, 1, 0)
ViewContainer.Position = UDim2.new(0, 205, 0, 0)
ViewContainer.BackgroundTransparency = 1
ViewContainer.Parent = BodyFrame

local UsersView = Instance.new("Frame")
UsersView.Size = UDim2.new(1, -20, 1, -16)
UsersView.Position = UDim2.new(0, 10, 0, 8)
UsersView.BackgroundTransparency = 1
UsersView.Parent = ViewContainer

local SearchBox = Instance.new("TextBox")
local SearchClearBtn = Instance.new("TextButton")
do
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, 32)
    c.BackgroundColor3 = Color3.fromRGB(13, 14, 20)
    c.BackgroundTransparency = 0.22
    c.BorderSizePixel = 0
    c.Parent = UsersView
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 6)
    local s = Instance.new("UIStroke", c)
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Color = Color3.fromRGB(36, 38, 50)
    s.Thickness = 1

    local icon = Instance.new("ImageLabel")
    icon.Size = UDim2.new(0, 13, 0, 13)
    icon.Position = UDim2.new(0, 9, 0.5, -6.5)
    icon.BackgroundTransparency = 1
    icon.Image = CUI.ICONS.search
    icon.ScaleType = Enum.ScaleType.Fit
    icon.ImageColor3 = Color3.fromRGB(145, 152, 168)
    icon.Parent = c

    SearchBox.Size = UDim2.new(1, -62, 1, 0)
    SearchBox.Position = UDim2.new(0, 30, 0, 0)
    SearchBox.BackgroundTransparency = 1
    SearchBox.PlaceholderText = "Search network users or games in real-time..."
    SearchBox.PlaceholderColor3 = Color3.fromRGB(120, 125, 134)
    SearchBox.TextColor3 = Color3.fromRGB(242, 243, 245)
    SearchBox.Font = HubTheme.font
    SearchBox.TextSize = 12
    SearchBox.TextXAlignment = Enum.TextXAlignment.Left
    SearchBox.ClearTextOnFocus = true
    SearchBox.Text = ""
    SearchBox.Parent = c

    SearchClearBtn.Size = UDim2.new(0, 24, 0, 24)
    SearchClearBtn.Position = UDim2.new(1, -28, 0.5, -12)
    SearchClearBtn.BackgroundTransparency = 1
    SearchClearBtn.Text = "X"
    SearchClearBtn.TextColor3 = Color3.fromRGB(148, 155, 164)
    SearchClearBtn.Font = HubTheme.fontBold
    SearchClearBtn.TextSize = 12
    SearchClearBtn.Parent = c
end

local UsersScroller = Instance.new("ScrollingFrame")
UsersScroller.Size = UDim2.new(1, 0, 1, -40)
UsersScroller.Position = UDim2.new(0, 0, 0, 40)
UsersScroller.BackgroundTransparency = 1
UsersScroller.BorderSizePixel = 0
UsersScroller.Parent = UsersView
CUI.styleScrollBar(UsersScroller, 4)

do
    local layout = Instance.new("UIListLayout", UsersScroller)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 7)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        UsersScroller.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
    end)
end

local ChatView = Instance.new("Frame")
ChatView.Size = UDim2.new(1, -20, 1, -16)
ChatView.Position = UDim2.new(0, 10, 0, 8)
ChatView.BackgroundTransparency = 1
ChatView.Visible = false
ChatView.Parent = ViewContainer

local ChatChannelTitle = Instance.new("TextLabel")
local ChatChannelDesc = Instance.new("TextLabel")
do
    local h = Instance.new("Frame")
    h.Size = UDim2.new(1, 0, 0, 28)
    h.BackgroundTransparency = 1
    h.Parent = ChatView

    ChatChannelTitle.Size = UDim2.new(0.5, 0, 1, 0)
    ChatChannelTitle.BackgroundTransparency = 1
    ChatChannelTitle.Text = "🌐  Global Chat"
    ChatChannelTitle.TextColor3 = Color3.fromRGB(242, 243, 245)
    ChatChannelTitle.Font = HubTheme.fontBold
    ChatChannelTitle.TextSize = 13
    ChatChannelTitle.TextXAlignment = Enum.TextXAlignment.Left
    ChatChannelTitle.Parent = h

    ChatChannelDesc.Size = UDim2.new(0.5, -90, 1, 0)
    ChatChannelDesc.Position = UDim2.new(0.5, 0, 0, 0)
    ChatChannelDesc.BackgroundTransparency = 1
    ChatChannelDesc.Text = "Roblox chat:  \": mensaje\"  -> llega aqui"
    ChatChannelDesc.TextColor3 = Color3.fromRGB(120, 125, 134)
    ChatChannelDesc.Font = HubTheme.font
    ChatChannelDesc.TextSize = 11
    ChatChannelDesc.TextXAlignment = Enum.TextXAlignment.Right
    ChatChannelDesc.Parent = h

    local ClearAllBtn = Instance.new("TextButton")
    ClearAllBtn.Size = UDim2.new(0, 80, 0, 20)
    ClearAllBtn.Position = UDim2.new(1, -80, 0, 4)
    ClearAllBtn.BackgroundColor3 = Color3.fromRGB(36, 20, 26)
    ClearAllBtn.BackgroundTransparency = 0.16
    ClearAllBtn.BorderSizePixel = 0
    ClearAllBtn.Font = HubTheme.fontBold
    ClearAllBtn.Text = "    Clear"
    ClearAllBtn.TextColor3 = Color3.fromRGB(240, 108, 118)
    ClearAllBtn.TextSize = 10.5
    ClearAllBtn.Parent = h
    local clrIcon = Instance.new("ImageLabel")
    clrIcon.Size = UDim2.new(0, 11, 0, 11); clrIcon.Position = UDim2.new(0, 10, 0.5, -5.5)
    clrIcon.BackgroundTransparency = 1; clrIcon.Image = CUI.ICONS.trash
    clrIcon.ScaleType = Enum.ScaleType.Fit; clrIcon.ImageColor3 = Color3.fromRGB(240, 108, 118)
    clrIcon.Parent = ClearAllBtn
    Instance.new("UICorner", ClearAllBtn).CornerRadius = UDim.new(0, 4)
    local cStroke = Instance.new("UIStroke", ClearAllBtn)
    cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    cStroke.Color = Color3.fromRGB(70, 32, 40)
    cStroke.Thickness = 1

    ClearAllBtn.MouseEnter:Connect(function()
        ClearAllBtn.BackgroundColor3 = Color3.fromRGB(205, 42, 48)
        ClearAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        clrIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    end)
    ClearAllBtn.MouseLeave:Connect(function()
        ClearAllBtn.BackgroundColor3 = Color3.fromRGB(36, 20, 26)
        ClearAllBtn.TextColor3 = Color3.fromRGB(240, 108, 118)
        clrIcon.ImageColor3 = Color3.fromRGB(240, 108, 118)
    end)

    ClearAllBtn.MouseButton1Click:Connect(function()
        local channel=Net.channel()
        if not channel then return end
        for _,message in ipairs(channel.messages) do deletedMessageIds[tostring(message.id)]=true end
        table.clear(channel.messages)
        for _,frame in pairs(Net.frames) do frame:Destroy() end
        table.clear(Net.frames)
        Net.scroller.CanvasSize = UDim2.fromOffset(0,0)
        showToast("Chat cleared!", HubTheme.accent)
    end)
end

local ChatScrolling = Instance.new("ScrollingFrame")
Net.scroller = ChatScrolling
ChatScrolling.Size = UDim2.new(1, 0, 1, -96)
ChatScrolling.Position = UDim2.new(0, 0, 0, 30)
ChatScrolling.BackgroundTransparency = 1
ChatScrolling.BorderSizePixel = 0
ChatScrolling.ClipsDescendants = true
ChatScrolling.Parent = ChatView
CUI.styleScrollBar(ChatScrolling, 4)

do
    local layout = Instance.new("UIListLayout", ChatScrolling)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        ChatScrolling.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
        ChatScrolling.CanvasPosition = Vector2.new(0, math.max(0, ChatScrolling.CanvasSize.Y.Offset - ChatScrolling.AbsoluteSize.Y))
    end)
end

local TextBox = Instance.new("TextBox")
local SendBtn = Instance.new("TextButton")
local sendChatMessage
local handleSendMessage

--------------------------------------------------------------------------------
-- REPLY SYSTEM STATE & HELPERS
--------------------------------------------------------------------------------
local activeReply = nil
local ReplyPreviewBar = nil
local ReplyPreviewText = nil
local CancelReplyBtn = nil
local replyAccentBar = nil

local function cancelReplying()
    activeReply = nil
    if ReplyPreviewBar then
        ReplyPreviewBar.Visible = false
    end
    if ChatScrolling then
        ChatScrolling.Size = UDim2.new(1, 0, 1, -96)
    end
end

local function setReplyingTo(targetUser, originalMsg)
    local cleanSnippet = string.gsub(tostring(originalMsg or ""), "<[^>]*>", "")
    cleanSnippet = string.gsub(cleanSnippet, "%[reply:@[^:]+:.-%]", "")
    cleanSnippet = string.gsub(cleanSnippet, "%[sticker:bao%]", "🥟 [Bao Sticker]")
    cleanSnippet = string.gsub(cleanSnippet, "[\r\n%c]", " ")
    cleanSnippet = string.gsub(cleanSnippet, "%]", "")
    cleanSnippet = string.gsub(cleanSnippet, "%[", "")
    cleanSnippet = string.match(cleanSnippet, "^%s*(.-)%s*$") or cleanSnippet
    if #cleanSnippet > 38 then
        cleanSnippet = string.sub(cleanSnippet, 1, 35) .. "..."
    end
    if cleanSnippet == "" then
        cleanSnippet = "Message"
    end

    activeReply = {
        username = targetUser,
        snippet = cleanSnippet
    }

    if ReplyPreviewBar and ReplyPreviewText then
        local accentCol = (HubTheme and HubTheme.accent) or Color3.fromRGB(0, 168, 255)
        local accentHex = string.format("#%02X%02X%02X",
            math.floor(accentCol.R * 255),
            math.floor(accentCol.G * 255),
            math.floor(accentCol.B * 255)
        )
        ReplyPreviewText.Text = string.format('Replying to <b><font color="%s">@%s</font></b>: <font color="#9aa0a6">"%s"</font>', accentHex, targetUser, cleanSnippet)
        ReplyPreviewBar.Visible = true
        if replyAccentBar then
            replyAccentBar.BackgroundColor3 = accentCol
        end
        if ChatScrolling then
            ChatScrolling.Size = UDim2.new(1, 0, 1, -122)
            ChatScrolling.CanvasPosition = Vector2.new(0, math.max(0, ChatScrolling.CanvasSize.Y.Offset - ChatScrolling.AbsoluteSize.Y))
        end
    end

    TextBox:CaptureFocus()
    pcall(function()
        TextBox.CursorPosition = #TextBox.Text + 1
    end)
    showToast("Replying to @" .. targetUser, HubTheme.accent)
end
do
    local bar = Instance.new("ScrollingFrame")
    bar.Size = UDim2.new(1, 0, 0, 24)
    bar.Position = UDim2.new(0, 0, 1, -62)
    bar.BackgroundTransparency = 1
    bar.BorderSizePixel = 0
    bar.ScrollBarThickness = 0
    bar.CanvasSize = UDim2.new(0, 480, 0, 0)
    bar.ScrollingDirection = Enum.ScrollingDirection.X
    bar.Parent = ChatView

    local layout = Instance.new("UIListLayout", bar)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)

    -- Bao sticker exclusively in the picker bar
    local baoBarBtn = Instance.new("ImageButton")
    baoBarBtn.Size = UDim2.new(0, 28, 0, 22)
    baoBarBtn.BackgroundColor3 = HubTheme.cardBg
    baoBarBtn.BorderSizePixel = 0
    baoBarBtn.AutoButtonColor = true
    baoBarBtn.Parent = bar
    Instance.new("UICorner", baoBarBtn).CornerRadius = UDim.new(0, 4)
    local baoBStroke = Instance.new("UIStroke", baoBarBtn)
    baoBStroke.Color = Color3.fromRGB(50, 50, 60)
    baoBStroke.Thickness = 1

    local baoBarAsset = getBaoStickerAsset()
    if baoBarAsset then
        baoBarBtn.Image = baoBarAsset
    else
        local baoBarLbl = Instance.new("TextLabel", baoBarBtn)
        baoBarLbl.Size = UDim2.new(1, 0, 1, 0)
        baoBarLbl.BackgroundTransparency = 1
        baoBarLbl.Text = "🥟"
        baoBarLbl.TextSize = 14
    end

    baoBarBtn.MouseEnter:Connect(function()
        baoBStroke.Color = HubTheme.accent
        baoBarBtn.BackgroundColor3 = HubTheme.cardHover or Color3.fromRGB(40, 40, 50)
    end)
    baoBarBtn.MouseLeave:Connect(function()
        baoBStroke.Color = Color3.fromRGB(50, 50, 60)
        baoBarBtn.BackgroundColor3 = HubTheme.cardBg
    end)

    baoBarBtn.MouseButton1Click:Connect(function()
        if TextBox.Text == "" then
            sendChatMessage("[sticker:bao]")
        else
            TextBox.Text = TextBox.Text .. "[sticker:bao] "
            TextBox:CaptureFocus()
            pcall(function() TextBox.CursorPosition = #TextBox.Text + 1 end)
        end
    end)

    local emojis = {"😀", "😂", "🔥", "❤️", "💀", "👑", "🚀", "👍", "🎮", "⚡", "👋", "🎉", "✨", "👀", "💯"}
    for _, em in ipairs(emojis) do
        local emBtn = Instance.new("TextButton")
        emBtn.Size = UDim2.new(0, 26, 0, 22)
        emBtn.BackgroundColor3 = HubTheme.cardBg
        emBtn.Text = em
        emBtn.TextSize = 12
        emBtn.Parent = bar
        Instance.new("UICorner", emBtn).CornerRadius = UDim.new(0, 4)
        emBtn.MouseButton1Click:Connect(function()
            TextBox.Text = TextBox.Text .. em .. " "
            TextBox:CaptureFocus()
        end)
    end

    local inputC = Instance.new("Frame")
    inputC.Size = UDim2.new(1, 0, 0, 34)
    inputC.Position = UDim2.new(0, 0, 1, -34)
    inputC.BackgroundTransparency = 1
    inputC.Parent = ChatView

    -- TextBox takes clean full width up to the Send button
    TextBox.Size = UDim2.new(1, -86, 1, 0)
    TextBox.Position = UDim2.new(0, 0, 0, 0)
    TextBox.BackgroundColor3 = Color3.fromRGB(11, 12, 18)
    TextBox.BackgroundTransparency = 0.1
    TextBox.TextColor3 = Color3.fromRGB(242, 243, 245)
    TextBox.PlaceholderColor3 = Color3.fromRGB(120, 125, 134)
    TextBox.PlaceholderText = "Escribe al chat global...   (@mencion  |  ;comando)"
    TextBox.Font = HubTheme.font
    TextBox.TextSize = 13
    TextBox.TextXAlignment = Enum.TextXAlignment.Left
    TextBox.ClearTextOnFocus = false
    TextBox.Text = ""
    TextBox.Parent = inputC
    Instance.new("UIPadding", TextBox).PaddingLeft = UDim.new(0, 14)
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 12)
    local tbStroke = Instance.new("UIStroke", TextBox)
    tbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    tbStroke.Color = Color3.fromRGB(42, 42, 50)
    tbStroke.Thickness = 1

    TextBox.Focused:Connect(function()
        tbStroke.Color = HubTheme.accent
    end)
    TextBox.FocusLost:Connect(function(enterPressed)
        tbStroke.Color = Color3.fromRGB(42, 42, 50)
        if enterPressed then
            handleSendMessage()
        end
    end)

    -- Vibrant green Send button with crisp gradient & contrast
    SendBtn.Size = UDim2.new(0, 80, 1, 0)
    SendBtn.Position = UDim2.new(1, -80, 0, 0)
    SendBtn.BackgroundColor3 = HubTheme.accent
    SendBtn.BorderSizePixel = 0
    SendBtn.Text = "Send  ➤"
    SendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    SendBtn.Font = HubTheme.fontBold
    SendBtn.TextSize = 12
    SendBtn.AutoButtonColor = false
    SendBtn.ZIndex = 5
    SendBtn.Visible = true
    SendBtn.Parent = inputC
    Instance.new("UICorner", SendBtn).CornerRadius = UDim.new(0, 12)

    local sendBorder = Instance.new("UIStroke", SendBtn)
    sendBorder.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    sendBorder.Color = HubTheme.accentHover
    sendBorder.Transparency = 0.65
    sendBorder.Thickness = 1

    local sendGrad = Instance.new("UIGradient", SendBtn)
    sendGrad.Name = "SendGradient"
    sendGrad.Color = ColorSequence.new(HubTheme.accent, HubTheme.accentGradient or HubTheme.accent)
    sendGrad.Rotation = 90

    SendBtn.MouseEnter:Connect(function()
        SendBtn.BackgroundColor3 = HubTheme.accentHover
        SendBtn.BackgroundTransparency = 0.08
    end)
    SendBtn.MouseLeave:Connect(function()
        SendBtn.BackgroundColor3 = HubTheme.accent
        SendBtn.BackgroundTransparency = 0
    end)
end

local HistoryView = Instance.new("Frame")
HistoryView.Name = "HistoryView"
HistoryView.Size = UDim2.new(1, -20, 1, -16)
HistoryView.Position = UDim2.new(0, 10, 0, 8)
HistoryView.BackgroundTransparency = 1
HistoryView.Visible = false
HistoryView.Parent = ViewContainer

local TabLogBtn = Instance.new("TextButton")
local TabChartBtn = Instance.new("TextButton")
do
    local h = Instance.new("Frame")
    h.Size = UDim2.new(1, 0, 0, 26)
    h.BackgroundTransparency = 1
    h.Parent = HistoryView

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0.4, 0, 1, 0)
    title.BackgroundTransparency = 1
    title.Text = "📊 # executor-history"
    title.TextColor3 = Color3.fromRGB(242, 243, 245)
    title.Font = HubTheme.fontBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = h

    local subTabs = Instance.new("Frame")
    subTabs.Size = UDim2.new(0, 230, 0, 24)
    subTabs.Position = UDim2.new(1, -230, 0, 1)
    subTabs.BackgroundColor3 = HubTheme.sidebarBg
    subTabs.BorderSizePixel = 0
    subTabs.Parent = h
    Instance.new("UICorner", subTabs).CornerRadius = UDim.new(0, 6)

    TabLogBtn.Size = UDim2.new(0.5, -2, 1, -4)
    TabLogBtn.Position = UDim2.new(0, 2, 0, 2)
    TabLogBtn.BackgroundColor3 = HubTheme.accent
    TabLogBtn.Text = "📜 Audit Log"
    TabLogBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TabLogBtn.Font = HubTheme.fontBold
    TabLogBtn.TextSize = 10
    TabLogBtn.Parent = subTabs
    Instance.new("UICorner", TabLogBtn).CornerRadius = UDim.new(0, 4)

    TabChartBtn.Size = UDim2.new(0.5, -2, 1, -4)
    TabChartBtn.Position = UDim2.new(0.5, 0, 0, 2)
    TabChartBtn.BackgroundTransparency = 1
    TabChartBtn.Text = "📊 Analytics Chart"
    TabChartBtn.TextColor3 = Color3.fromRGB(148, 155, 164)
    TabChartBtn.Font = HubTheme.fontBold
    TabChartBtn.TextSize = 10
    TabChartBtn.Parent = subTabs
    Instance.new("UICorner", TabChartBtn).CornerRadius = UDim.new(0, 4)
end

local StatUsersVal, StatTopExecVal, StatGamesVal
do
    local statFrame = Instance.new("Frame")
    statFrame.Size = UDim2.new(1, 0, 0, 52)
    statFrame.Position = UDim2.new(0, 0, 0, 28)
    statFrame.BackgroundTransparency = 1
    statFrame.Parent = HistoryView

    local function createStatCard(title, posScale, sizeScale)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(sizeScale, -6, 1, 0)
        card.Position = UDim2.new(posScale, 0, 0, 0)
        card.BackgroundColor3 = HubTheme.cardBg
        card.BackgroundTransparency = 0.28
        card.BorderSizePixel = 0
        card.Parent = statFrame
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
        local cg = Instance.new("UIGradient", card)
        cg.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(185, 190, 206))
        cg.Rotation = 90
        local cStroke = Instance.new("UIStroke", card)
        cStroke.Color = Color3.fromRGB(36, 38, 50)
        cStroke.Thickness = 1

        local tLabel = Instance.new("TextLabel")
        tLabel.Size = UDim2.new(1, -12, 0, 16)
        tLabel.Position = UDim2.new(0, 8, 0, 6)
        tLabel.BackgroundTransparency = 1
        tLabel.Text = title
        tLabel.TextColor3 = Color3.fromRGB(148, 155, 164)
        tLabel.Font = HubTheme.fontBold
        tLabel.TextSize = 9
        tLabel.TextXAlignment = Enum.TextXAlignment.Left
        tLabel.Parent = card

        local vLabel = Instance.new("TextLabel")
        vLabel.Size = UDim2.new(1, -12, 0, 22)
        vLabel.Position = UDim2.new(0, 8, 0, 22)
        vLabel.BackgroundTransparency = 1
        vLabel.Text = "0"
        vLabel.TextColor3 = Color3.fromRGB(242, 243, 245)
        vLabel.Font = HubTheme.fontBold
        vLabel.TextSize = 13
        vLabel.TextXAlignment = Enum.TextXAlignment.Left
        vLabel.TextTruncate = Enum.TextTruncate.AtEnd
        vLabel.Parent = card

        return vLabel
    end

    StatUsersVal = createStatCard("👥 UNIQUE USERS", 0, 0.33)
    StatTopExecVal = createStatCard("⚡ TOP EXECUTOR", 0.335, 0.33)
    StatGamesVal = createStatCard("🎮 ACTIVE GAMES", 0.67, 0.33)
end

local FilterContainer = Instance.new("Frame")
FilterContainer.Size = UDim2.new(1, 0, 0, 28)
FilterContainer.Position = UDim2.new(0, 0, 0, 86)
FilterContainer.BackgroundTransparency = 1
FilterContainer.Parent = HistoryView

local HistoryFilterBar = Instance.new("ScrollingFrame")
do
    local leftBtn = Instance.new("TextButton")
    leftBtn.Size = UDim2.new(0, 22, 1, 0)
    leftBtn.Position = UDim2.new(0, 0, 0, 0)
    leftBtn.BackgroundColor3 = HubTheme.cardBg
    leftBtn.Text = "<"
    leftBtn.TextColor3 = Color3.fromRGB(220, 222, 226)
    leftBtn.Font = HubTheme.fontBold
    leftBtn.TextSize = 13
    leftBtn.Parent = FilterContainer
    Instance.new("UICorner", leftBtn).CornerRadius = UDim.new(0, 4)

    leftBtn.MouseEnter:Connect(function()
        leftBtn.BackgroundColor3 = HubTheme.cardHover
    end)
    leftBtn.MouseLeave:Connect(function()
        leftBtn.BackgroundColor3 = HubTheme.cardBg
    end)

    HistoryFilterBar.Size = UDim2.new(1, -52, 1, 0)
    HistoryFilterBar.Position = UDim2.new(0, 26, 0, 0)
    HistoryFilterBar.BackgroundTransparency = 1
    HistoryFilterBar.BorderSizePixel = 0
    HistoryFilterBar.ScrollBarThickness = 4
    HistoryFilterBar.ScrollBarImageColor3 = HubTheme.accent
    HistoryFilterBar.AutomaticCanvasSize = Enum.AutomaticSize.X
    HistoryFilterBar.CanvasSize = UDim2.new(0, 0, 0, 0)
    HistoryFilterBar.ScrollingDirection = Enum.ScrollingDirection.X
    HistoryFilterBar.Parent = FilterContainer

    local layout = Instance.new("UIListLayout", HistoryFilterBar)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)

    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        HistoryFilterBar.CanvasSize = UDim2.new(0, layout.AbsoluteContentSize.X + 20, 0, 0)
    end)

    local rightBtn = Instance.new("TextButton")
    rightBtn.Size = UDim2.new(0, 22, 1, 0)
    rightBtn.Position = UDim2.new(1, -22, 0, 0)
    rightBtn.BackgroundColor3 = HubTheme.cardBg
    rightBtn.Text = ">"
    rightBtn.TextColor3 = Color3.fromRGB(220, 222, 226)
    rightBtn.Font = HubTheme.fontBold
    rightBtn.TextSize = 13
    rightBtn.Parent = FilterContainer
    Instance.new("UICorner", rightBtn).CornerRadius = UDim.new(0, 4)

    rightBtn.MouseEnter:Connect(function()
        rightBtn.BackgroundColor3 = HubTheme.cardHover
    end)
    rightBtn.MouseLeave:Connect(function()
        rightBtn.BackgroundColor3 = HubTheme.cardBg
    end)

    leftBtn.MouseButton1Click:Connect(function()
        HistoryFilterBar.CanvasPosition = Vector2.new(math.max(0, HistoryFilterBar.CanvasPosition.X - 140), 0)
    end)

    rightBtn.MouseButton1Click:Connect(function()
        HistoryFilterBar.CanvasPosition = Vector2.new(HistoryFilterBar.CanvasPosition.X + 140, 0)
    end)
end

local HistoryScroller = Instance.new("ScrollingFrame")
HistoryScroller.Size = UDim2.new(1, 0, 1, -120)
HistoryScroller.Position = UDim2.new(0, 0, 0, 120)
HistoryScroller.BackgroundTransparency = 1
HistoryScroller.BorderSizePixel = 0
HistoryScroller.Parent = HistoryView
CUI.styleScrollBar(HistoryScroller, 4)

do
    local layout = Instance.new("UIListLayout", HistoryScroller)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)

    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        HistoryScroller.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
    end)
end

local ChartScroller = Instance.new("ScrollingFrame")
ChartScroller.Size = UDim2.new(1, 0, 1, -88)
ChartScroller.Position = UDim2.new(0, 0, 0, 88)
ChartScroller.BackgroundTransparency = 1
ChartScroller.BorderSizePixel = 0
ChartScroller.Visible = false
ChartScroller.Parent = HistoryView
CUI.styleScrollBar(ChartScroller, 4)

do
    local layout = Instance.new("UIListLayout", ChartScroller)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        ChartScroller.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 20)
    end)
end

local openUserProfile

local function refreshHistoryUI(historyData, usersData)
    if not WindowFrame.Visible or currentTab ~= "history" then
        pendingHistoryRedraw = true
        return
    end
    pendingHistoryRedraw = false
    for _, child in ipairs(HistoryScroller:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for _, child in ipairs(ChartScroller:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for _, child in ipairs(HistoryFilterBar:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    local entries = {}
    if historyData and type(historyData) == "table" and #historyData > 0 then
        entries = historyData
    else
        for _, u in ipairs(usersData or {}) do
            table.insert(entries, {
                username = u.username,
                user_id = u.user_id,
                executor = u.executor,
                current_game = u.current_game,
                logged_at = u.updated_at
            })
        end
    end

    local execCounts = {}
    local userSeen = {}
    local gamesSeen = {}
    local gameCounts = {}
    local totalEntries = #entries

    for _, e in ipairs(entries) do
        local exec = tostring(e.executor or "Unknown")
        execCounts[exec] = (execCounts[exec] or 0) + 1
        if e.username then userSeen[e.username] = true end
        if e.current_game then
            gamesSeen[e.current_game] = true
            gameCounts[e.current_game] = (gameCounts[e.current_game] or 0) + 1
        end
    end

    local topExecName = "None"
    local topExecCount = 0
    local sortedExecs = {}
    for name, count in pairs(execCounts) do
        table.insert(sortedExecs, { name = name, count = count })
        if count > topExecCount then
            topExecCount = count
            topExecName = name
        end
    end
    table.sort(sortedExecs, function(a, b) return a.count > b.count end)

    local sortedGames = {}
    for gName, gCount in pairs(gameCounts) do
        table.insert(sortedGames, { name = gName, count = gCount })
    end
    table.sort(sortedGames, function(a, b) return a.count > b.count end)

    local topPercent = totalEntries > 0 and math.floor((topExecCount / totalEntries) * 100) or 0
    local uniqueUsersCount = 0
    for _ in pairs(userSeen) do uniqueUsersCount = uniqueUsersCount + 1 end
    local uniqueGamesCount = 0
    for _ in pairs(gamesSeen) do uniqueGamesCount = uniqueGamesCount + 1 end

    StatUsersVal.Text = tostring(uniqueUsersCount > 0 and uniqueUsersCount or totalEntries)
    StatTopExecVal.Text = topExecName .. " (" .. topPercent .. "%)"
    StatGamesVal.Text = tostring(uniqueGamesCount)

    local function createFilterPill(label, targetFilter)
        local pill = Instance.new("TextButton")
        pill.Size = UDim2.new(0, 0, 1, 0)
        pill.AutomaticSize = Enum.AutomaticSize.X
        pill.BackgroundColor3 = (historyFilter == targetFilter) and HubTheme.accent or HubTheme.cardBg
        pill.Text = "  " .. label .. "  "
        pill.TextColor3 = Color3.fromRGB(242, 243, 245)
        pill.Font = HubTheme.fontBold
        pill.TextSize = 10
        pill.Parent = HistoryFilterBar
        Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 4)
        pill.MouseButton1Click:Connect(function()
            historyFilter = targetFilter
            refreshHistoryUI(historyData, usersData)
        end)
    end

    createFilterPill("ALL (" .. totalEntries .. ")", "ALL")
    for _, item in ipairs(sortedExecs) do
        createFilterPill(item.name .. " (" .. item.count .. ")", item.name)
    end

    for _, item in ipairs(entries) do
        local uName = tostring(item.username or "Unknown")
        local uExec = sanitizeExecutor(tostring(item.executor or "Unknown"))
        local uGame = tostring(item.current_game or "Roblox")
        local uTime = formatIsoToTime(item.logged_at)

        if historyFilter == "ALL" or historyFilter == uExec then
            local Row = Instance.new("Frame")
            Row.Size = UDim2.new(1, -6, 0, 44)
            Row.BackgroundColor3 = HubTheme.cardBg
            Row.BackgroundTransparency = 0.28
            Row.BorderSizePixel = 0
            Row.Parent = HistoryScroller
            Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 6)
            local rStroke = Instance.new("UIStroke", Row)
            rStroke.Color = Color3.fromRGB(32, 34, 46); rStroke.Transparency = 0.35; rStroke.Thickness = 1

            local Av = Instance.new("ImageButton")
            Av.Size = UDim2.new(0, 32, 0, 32)
            Av.Position = UDim2.new(0, 8, 0.5, -16)
            Av.BackgroundColor3 = HubTheme.sidebarBg
            Av.BorderSizePixel = 0
            Av.Image = getAvatarThumb(item.user_id, uName)
            Av.Parent = Row
            Instance.new("UICorner", Av).CornerRadius = UDim.new(1, 0)

            Av.MouseButton1Click:Connect(function()
                local found = nil
                for _, u in ipairs(cachedUsersData) do
                    if u.username == uName then
                        found = u
                        break
                    end
                end
                if not found then
                    found = {
                        username = uName,
                        user_id = item.user_id or 0,
                        is_admin = cachedAdminPool[uName] or false,
                        updated_at = item.logged_at,
                        current_game = uGame,
                        executor = uExec,
                        job_id = item.job_id or "none",
                        place_id = item.place_id or PlaceId
                    }
                end
                openUserProfile(found)
            end)

            local UserTagFrame = Instance.new("Frame")
            UserTagFrame.Size = UDim2.new(0.48, -48, 1, 0)
            UserTagFrame.Position = UDim2.new(0, 46, 0, 0)
            UserTagFrame.BackgroundTransparency = 1
            UserTagFrame.Parent = Row

            local UserTagLayout = Instance.new("UIListLayout", UserTagFrame)
            UserTagLayout.FillDirection = Enum.FillDirection.Horizontal
            UserTagLayout.VerticalAlignment = Enum.VerticalAlignment.Center
            UserTagLayout.Padding = UDim.new(0, 6)

            local NameLbl = Instance.new("TextLabel")
            NameLbl.Size = UDim2.new(0, 0, 1, 0)
            NameLbl.AutomaticSize = Enum.AutomaticSize.X
            NameLbl.BackgroundTransparency = 1
            NameLbl.Font = HubTheme.fontBold
            NameLbl.TextSize = 12
            NameLbl.TextColor3 = cachedAdminPool[uName] and Color3.fromRGB(255, 235, 59) or Color3.fromRGB(242, 243, 245)
            NameLbl.Text = (cachedAdminPool[uName] and "👑 " or "") .. uName
            NameLbl.TextXAlignment = Enum.TextXAlignment.Left
            NameLbl.Parent = UserTagFrame

            local ExecPill = Instance.new("Frame")
            ExecPill.Size = UDim2.new(0, 0, 0, 18)
            ExecPill.AutomaticSize = Enum.AutomaticSize.X
            ExecPill.BackgroundColor3 = getExecutorBadgeColor(uExec)
            ExecPill.BorderSizePixel = 0
            ExecPill.Parent = UserTagFrame
            Instance.new("UICorner", ExecPill).CornerRadius = UDim.new(0, 4)

            local ExecLbl = Instance.new("TextLabel")
            ExecLbl.Size = UDim2.new(0, 0, 1, 0)
            ExecLbl.AutomaticSize = Enum.AutomaticSize.X
            ExecLbl.BackgroundTransparency = 1
            ExecLbl.Font = HubTheme.fontBold
            ExecLbl.TextSize = 9
            ExecLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            ExecLbl.Text = " ⚙️ " .. uExec .. " "
            ExecLbl.Parent = ExecPill

            local GameLbl = Instance.new("TextLabel")
            GameLbl.Size = UDim2.new(0.32, -10, 1, 0)
            GameLbl.Position = UDim2.new(0.52, 0, 0, 0)
            GameLbl.BackgroundTransparency = 1
            GameLbl.Font = HubTheme.font
            GameLbl.TextSize = 11
            GameLbl.TextColor3 = Color3.fromRGB(148, 155, 164)
            GameLbl.Text = "🎮 " .. uGame
            GameLbl.TextXAlignment = Enum.TextXAlignment.Left
            GameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            GameLbl.Parent = Row

            local TimeLbl = Instance.new("TextLabel")
            TimeLbl.Size = UDim2.new(0, 60, 1, 0)
            TimeLbl.Position = UDim2.new(1, -68, 0, 0)
            TimeLbl.BackgroundTransparency = 1
            TimeLbl.Font = HubTheme.font
            TimeLbl.TextSize = 10
            TimeLbl.TextColor3 = Color3.fromRGB(120, 125, 134)
            TimeLbl.Text = uTime ~= "" and uTime or "Recent"
            TimeLbl.TextXAlignment = Enum.TextXAlignment.Right
            TimeLbl.Parent = Row
        end
    end

    local SectionHeader1 = Instance.new("Frame")
    SectionHeader1.Size = UDim2.new(1, 0, 0, 24)
    SectionHeader1.BackgroundTransparency = 1
    SectionHeader1.Parent = ChartScroller

    local SecTitle1 = Instance.new("TextLabel")
    SecTitle1.Size = UDim2.new(1, 0, 1, 0)
    SecTitle1.BackgroundTransparency = 1
    SecTitle1.Text = "📈 EXECUTOR MARKET SHARE & DISTRIBUTION"
    SecTitle1.TextColor3 = Color3.fromRGB(148, 155, 164)
    SecTitle1.Font = HubTheme.fontBold
    SecTitle1.TextSize = 10
    SecTitle1.TextXAlignment = Enum.TextXAlignment.Left
    SecTitle1.Parent = SectionHeader1

    local medals = {"🥇 #1", "🥈 #2", "🥉 #3"}
    for idx, item in ipairs(sortedExecs) do
        local sharePct = totalEntries > 0 and (item.count / totalEntries) or 0
        local sharePctText = string.format("%.1f%%", sharePct * 100)

        local BarCard = Instance.new("Frame")
        BarCard.Size = UDim2.new(1, -6, 0, 48)
        BarCard.BackgroundColor3 = HubTheme.inputBg
        BarCard.BorderSizePixel = 0
        BarCard.Parent = ChartScroller
        Instance.new("UICorner", BarCard).CornerRadius = UDim.new(0, 6)

        local InfoRow = Instance.new("Frame")
        InfoRow.Size = UDim2.new(1, -16, 0, 20)
        InfoRow.Position = UDim2.new(0, 8, 0, 6)
        InfoRow.BackgroundTransparency = 1
        InfoRow.Parent = BarCard

        local RankLbl = Instance.new("TextLabel")
        RankLbl.Size = UDim2.new(0, 36, 1, 0)
        RankLbl.BackgroundTransparency = 1
        RankLbl.Text = medals[idx] or ("#" .. idx)
        RankLbl.TextColor3 = (idx == 1 and Color3.fromRGB(255, 215, 0)) or (idx == 2 and Color3.fromRGB(192, 192, 192)) or (idx == 3 and Color3.fromRGB(205, 127, 50)) or Color3.fromRGB(148, 155, 164)
        RankLbl.Font = HubTheme.fontBold
        RankLbl.TextSize = 11
        RankLbl.TextXAlignment = Enum.TextXAlignment.Left
        RankLbl.Parent = InfoRow

        local ExecNameLbl = Instance.new("TextLabel")
        ExecNameLbl.Size = UDim2.new(0.5, 0, 1, 0)
        ExecNameLbl.Position = UDim2.new(0, 40, 0, 0)
        ExecNameLbl.BackgroundTransparency = 1
        ExecNameLbl.Text = "⚙️ " .. item.name
        ExecNameLbl.TextColor3 = Color3.fromRGB(242, 243, 245)
        ExecNameLbl.Font = HubTheme.fontBold
        ExecNameLbl.TextSize = 12
        ExecNameLbl.TextXAlignment = Enum.TextXAlignment.Left
        ExecNameLbl.Parent = InfoRow

        local ShareLbl = Instance.new("TextLabel")
        ShareLbl.Size = UDim2.new(0.4, 0, 1, 0)
        ShareLbl.Position = UDim2.new(0.6, 0, 0, 0)
        ShareLbl.BackgroundTransparency = 1
        ShareLbl.Text = string.format("%d users  •  %s", item.count, sharePctText)
        ShareLbl.TextColor3 = Color3.fromRGB(219, 222, 225)
        ShareLbl.Font = HubTheme.fontSemibold
        ShareLbl.TextSize = 11
        ShareLbl.TextXAlignment = Enum.TextXAlignment.Right
        ShareLbl.Parent = InfoRow

        local TrackBar = Instance.new("Frame")
        TrackBar.Size = UDim2.new(1, -16, 0, 8)
        TrackBar.Position = UDim2.new(0, 8, 0, 30)
        TrackBar.BackgroundColor3 = Color3.fromRGB(22, 23, 26)
        TrackBar.BorderSizePixel = 0
        TrackBar.Parent = BarCard
        Instance.new("UICorner", TrackBar).CornerRadius = UDim.new(1, 0)

        local FillBar = Instance.new("Frame")
        FillBar.Size = UDim2.new(math.clamp(sharePct, 0.015, 1), 0, 1, 0)
        FillBar.BackgroundColor3 = getExecutorBadgeColor(item.name)
        FillBar.BorderSizePixel = 0
        FillBar.Parent = TrackBar
        Instance.new("UICorner", FillBar).CornerRadius = UDim.new(1, 0)
    end

    local SectionHeader2 = Instance.new("Frame")
    SectionHeader2.Size = UDim2.new(1, 0, 0, 30)
    SectionHeader2.BackgroundTransparency = 1
    SectionHeader2.Parent = ChartScroller

    local SecTitle2 = Instance.new("TextLabel")
    SecTitle2.Size = UDim2.new(1, 0, 1, 0)
    SecTitle2.Position = UDim2.new(0, 0, 0, 6)
    SecTitle2.BackgroundTransparency = 1
    SecTitle2.Text = "🎮 TOP GAMES ACROSS NETWORK"
    SecTitle2.TextColor3 = Color3.fromRGB(148, 155, 164)
    SecTitle2.Font = HubTheme.fontBold
    SecTitle2.TextSize = 10
    SecTitle2.TextXAlignment = Enum.TextXAlignment.Left
    SecTitle2.Parent = SectionHeader2

    local topGameMax = (sortedGames[1] and sortedGames[1].count > 0) and sortedGames[1].count or 1
    for _, g in ipairs(sortedGames) do
        local gRatio = g.count / topGameMax

        local GCard = Instance.new("Frame")
        GCard.Size = UDim2.new(1, -6, 0, 42)
        GCard.BackgroundColor3 = HubTheme.panelBg
        GCard.BorderSizePixel = 0
        GCard.Parent = ChartScroller
        Instance.new("UICorner", GCard).CornerRadius = UDim.new(0, 6)

        local GName = Instance.new("TextLabel")
        GName.Size = UDim2.new(0.65, -12, 0, 18)
        GName.Position = UDim2.new(0, 8, 0, 4)
        GName.BackgroundTransparency = 1
        GName.Text = "🎮 " .. g.name
        GName.TextColor3 = Color3.fromRGB(242, 243, 245)
        GName.Font = HubTheme.fontSemibold
        GName.TextSize = 11
        GName.TextXAlignment = Enum.TextXAlignment.Left
        GName.TextTruncate = Enum.TextTruncate.AtEnd
        GName.Parent = GCard

        local GCount = Instance.new("TextLabel")
        GCount.Size = UDim2.new(0.35, -12, 0, 18)
        GCount.Position = UDim2.new(0.65, 0, 0, 4)
        GCount.BackgroundTransparency = 1
        GCount.Text = tostring(g.count) .. " active players"
        GCount.TextColor3 = Color3.fromRGB(120, 125, 134)
        GCount.Font = HubTheme.font
        GCount.TextSize = 10
        GCount.TextXAlignment = Enum.TextXAlignment.Right
        GCount.Parent = GCard

        local GTrack = Instance.new("Frame")
        GTrack.Size = UDim2.new(1, -16, 0, 6)
        GTrack.Position = UDim2.new(0, 8, 0, 26)
        GTrack.BackgroundColor3 = Color3.fromRGB(20, 21, 24)
        GTrack.BorderSizePixel = 0
        GTrack.Parent = GCard
        Instance.new("UICorner", GTrack).CornerRadius = UDim.new(1, 0)

        local GFill = Instance.new("Frame")
        GFill.Size = UDim2.new(math.clamp(gRatio, 0.02, 1), 0, 1, 0)
        GFill.BackgroundColor3 = Color3.fromRGB(59, 130, 246)
        GFill.BorderSizePixel = 0
        GFill.Parent = GTrack
        Instance.new("UICorner", GFill).CornerRadius = UDim.new(1, 0)
    end

    if currentHistorySubTab == "chart" then
        TabChartBtn.BackgroundColor3 = HubTheme.accent
        TabChartBtn.BackgroundTransparency = 0
        TabChartBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        TabLogBtn.BackgroundTransparency = 1
        TabLogBtn.TextColor3 = Color3.fromRGB(148, 155, 164)
        FilterContainer.Visible = false
        HistoryScroller.Visible = false
        ChartScroller.Visible = true
    else
        TabLogBtn.BackgroundColor3 = HubTheme.accent
        TabLogBtn.BackgroundTransparency = 0
        TabLogBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        TabChartBtn.BackgroundTransparency = 1
        TabChartBtn.TextColor3 = Color3.fromRGB(148, 155, 164)
        FilterContainer.Visible = true
        HistoryScroller.Visible = true
        ChartScroller.Visible = false
    end
end

TabLogBtn.MouseButton1Click:Connect(function()
    currentHistorySubTab = "log"
    TabLogBtn.BackgroundColor3 = HubTheme.accent
    TabLogBtn.BackgroundTransparency = 0
    TabLogBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TabChartBtn.BackgroundTransparency = 1
    TabChartBtn.TextColor3 = Color3.fromRGB(148, 155, 164)

    FilterContainer.Visible = true
    HistoryScroller.Visible = true
    ChartScroller.Visible = false
end)

TabChartBtn.MouseButton1Click:Connect(function()
    currentHistorySubTab = "chart"
    TabChartBtn.BackgroundColor3 = HubTheme.accent
    TabChartBtn.BackgroundTransparency = 0
    TabChartBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TabLogBtn.BackgroundTransparency = 1
    TabLogBtn.TextColor3 = Color3.fromRGB(148, 155, 164)

    FilterContainer.Visible = false
    HistoryScroller.Visible = false
    ChartScroller.Visible = true
end)

local ExecPanelFrame = Instance.new("Frame")
ExecPanelFrame.Size = UDim2.new(1, -20, 1, -20)
ExecPanelFrame.Position = UDim2.new(0, 10, 0, 10)
ExecPanelFrame.BackgroundTransparency = 1
ExecPanelFrame.Visible = false
ExecPanelFrame.Parent = ViewContainer

local TargetScroller = Instance.new("ScrollingFrame")
TargetScroller.Size = UDim2.new(0, 200, 1, 0)
TargetScroller.BackgroundColor3 = HubTheme.sidebarBg
TargetScroller.BackgroundTransparency = 0.34
TargetScroller.BorderSizePixel = 0
TargetScroller.Parent = ExecPanelFrame
CUI.styleScrollBar(TargetScroller, 4)
do
    local layout = Instance.new("UIListLayout", TargetScroller)
    layout.Padding = UDim.new(0, 4)
    Instance.new("UICorner", TargetScroller).CornerRadius = UDim.new(0, 6)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        TargetScroller.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
    end)
end

local ActiveTargetTitle = Instance.new("TextLabel")
local BringBtn = Instance.new("TextButton")
local TeleportToMeBtn = Instance.new("TextButton")
local RemoteKillBtn = Instance.new("TextButton")
local RemoteExplodeBtn = Instance.new("TextButton")
local CodeBox = Instance.new("TextBox")
local RemoteExecuteCodeBtn = Instance.new("TextButton")
do
    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(1, -210, 1, 0)
    panel.Position = UDim2.new(0, 210, 0, 0)
    panel.BackgroundColor3 = HubTheme.cardBg
    panel.BackgroundTransparency = 0.30
    panel.BorderSizePixel = 0
    panel.Parent = ExecPanelFrame
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 6)
    local pStroke = Instance.new("UIStroke", panel)
    pStroke.Color = Color3.fromRGB(34, 36, 48); pStroke.Thickness = 1

    local topAction = Instance.new("Frame")
    topAction.Size = UDim2.new(1, 0, 0, 140)
    topAction.BackgroundTransparency = 1
    topAction.Parent = panel

    ActiveTargetTitle.Size = UDim2.new(1, 0, 0, 25)
    ActiveTargetTitle.Position = UDim2.new(0, 10, 0, 5)
    ActiveTargetTitle.BackgroundTransparency = 1
    ActiveTargetTitle.Text = "Selected Target: none"
    ActiveTargetTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    ActiveTargetTitle.Font = HubTheme.fontBold
    ActiveTargetTitle.TextSize = 13
    ActiveTargetTitle.TextXAlignment = Enum.TextXAlignment.Left
    ActiveTargetTitle.Parent = topAction

    BringBtn.Size = UDim2.new(0, 115, 0, 28)
    BringBtn.Position = UDim2.new(0, 10, 0, 35)
    BringBtn.BackgroundColor3 = HubTheme.accent
    BringBtn.Text = "Bring User (Server)"
    BringBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    BringBtn.Font = HubTheme.fontBold
    BringBtn.TextSize = 10
    BringBtn.Parent = topAction
    Instance.new("UICorner", BringBtn).CornerRadius = UDim.new(0, 4)

    TeleportToMeBtn.Size = UDim2.new(1, -145, 0, 28)
    TeleportToMeBtn.Position = UDim2.new(0, 135, 0, 35)
    TeleportToMeBtn.BackgroundColor3 = HubTheme.green
    TeleportToMeBtn.Text = "Teleport User to Me"
    TeleportToMeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TeleportToMeBtn.Font = HubTheme.fontBold
    TeleportToMeBtn.TextSize = 10
    TeleportToMeBtn.Parent = topAction
    Instance.new("UICorner", TeleportToMeBtn).CornerRadius = UDim.new(0, 4)

    RemoteKillBtn.Size = UDim2.new(0, 115, 0, 28)
    RemoteKillBtn.Position = UDim2.new(0, 10, 0, 70)
    RemoteKillBtn.BackgroundColor3 = HubTheme.red
    RemoteKillBtn.Text = "Remote Kill"
    RemoteKillBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    RemoteKillBtn.Font = HubTheme.fontBold
    RemoteKillBtn.TextSize = 11
    RemoteKillBtn.Parent = topAction
    Instance.new("UICorner", RemoteKillBtn).CornerRadius = UDim.new(0, 4)

    RemoteExplodeBtn.Size = UDim2.new(1, -145, 0, 28)
    RemoteExplodeBtn.Position = UDim2.new(0, 135, 0, 70)
    RemoteExplodeBtn.BackgroundColor3 = Color3.fromRGB(230, 126, 34)
    RemoteExplodeBtn.Text = "Remote Explode"
    RemoteExplodeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    RemoteExplodeBtn.Font = HubTheme.fontBold
    RemoteExplodeBtn.TextSize = 11
    RemoteExplodeBtn.Parent = topAction
    Instance.new("UICorner", RemoteExplodeBtn).CornerRadius = UDim.new(0, 4)

    local envLbl = Instance.new("TextLabel")
    envLbl.Size = UDim2.new(1, -20, 0, 20)
    envLbl.Position = UDim2.new(0, 10, 0, 110)
    envLbl.BackgroundTransparency = 1
    envLbl.Text = "Remote Environment Executor"
    envLbl.TextColor3 = Color3.fromRGB(181, 186, 193)
    envLbl.Font = HubTheme.fontBold
    envLbl.TextSize = 11
    envLbl.TextXAlignment = Enum.TextXAlignment.Left
    envLbl.Parent = topAction

    local scroller = Instance.new("ScrollingFrame")
    scroller.Size = UDim2.new(1, -20, 1, -185)
    scroller.Position = UDim2.new(0, 10, 0, 135)
    scroller.BackgroundColor3 = Color3.fromRGB(22, 23, 26)
    scroller.BorderSizePixel = 0
    scroller.ScrollBarThickness = 4
    scroller.CanvasSize = UDim2.new(2, 0, 5, 0)
    scroller.Parent = panel
    Instance.new("UICorner", scroller).CornerRadius = UDim.new(0, 5)

    CodeBox.Size = UDim2.new(1, -10, 1, -10)
    CodeBox.Position = UDim2.new(0, 8, 0, 8)
    CodeBox.BackgroundTransparency = 1
    CodeBox.TextColor3 = Color3.fromRGB(168, 228, 125)
    CodeBox.Font = Enum.Font.Code
    CodeBox.TextSize = 12
    CodeBox.TextXAlignment = Enum.TextXAlignment.Left
    CodeBox.TextYAlignment = Enum.TextYAlignment.Top
    CodeBox.ClearTextOnFocus = false
    CodeBox.MultiLine = true
    CodeBox.PlaceholderText = ""
    CodeBox.Text = ""
    CodeBox.Parent = scroller

    RemoteExecuteCodeBtn.Size = UDim2.new(1, -20, 0, 32)
    RemoteExecuteCodeBtn.Position = UDim2.new(0, 10, 1, -40)
    RemoteExecuteCodeBtn.BackgroundColor3 = HubTheme.green
    RemoteExecuteCodeBtn.Text = "Deploy Cross-Game Execution String"
    RemoteExecuteCodeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    RemoteExecuteCodeBtn.Font = HubTheme.fontBold
    RemoteExecuteCodeBtn.TextSize = 12
    RemoteExecuteCodeBtn.Parent = panel
    Instance.new("UICorner", RemoteExecuteCodeBtn).CornerRadius = UDim.new(0, 4)
end

local ProfileModal = Instance.new("Frame")
ProfileModal.Name = "UserProfileModal"
ProfileModal.Size = UDim2.new(0, 390, 0, 345)
ProfileModal.Position = UDim2.new(0.5, -195, 0.5, -172)
ProfileModal.BackgroundColor3 = HubTheme.panelBg
ProfileModal.BackgroundTransparency = 0.04
ProfileModal.ClipsDescendants = true
ProfileModal.BorderSizePixel = 0
ProfileModal.Visible = false
ProfileModal.ZIndex = 50
ProfileModal.Parent = ViewContainer
Instance.new("UICorner", ProfileModal).CornerRadius = UDim.new(0, 10)
CUI.attachCarbon(ProfileModal, 0, 50, 0.04)

do
    local s = Instance.new("UIStroke", ProfileModal)
    s.Color = Color3.fromRGB(56, 58, 68)
    s.Thickness = 1.5

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 26, 0, 26)
    closeBtn.Position = UDim2.new(1, -32, 0, 8)
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(181, 186, 193)
    closeBtn.Font = HubTheme.fontBold
    closeBtn.TextSize = 14
    closeBtn.ZIndex = 52
    closeBtn.Parent = ProfileModal
    closeBtn.MouseButton1Click:Connect(function() ProfileModal.Visible = false end)
end

local ProfileAvatar = Instance.new("ImageLabel")
ProfileAvatar.Size = UDim2.new(0, 56, 0, 56)
ProfileAvatar.Position = UDim2.new(0, 16, 0, 16)
ProfileAvatar.BackgroundColor3 = HubTheme.cardBg
ProfileAvatar.BorderSizePixel = 0
ProfileAvatar.ZIndex = 51
ProfileAvatar.Parent = ProfileModal
Instance.new("UICorner", ProfileAvatar).CornerRadius = UDim.new(1, 0)

local ProfileName = Instance.new("TextLabel")
local ProfileExecBadge = Instance.new("Frame")
local ProfileExecText = Instance.new("TextLabel")
do
    local nameC = Instance.new("Frame")
    nameC.Size = UDim2.new(1, -120, 0, 22)
    nameC.Position = UDim2.new(0, 82, 0, 16)
    nameC.BackgroundTransparency = 1
    nameC.ZIndex = 51
    nameC.Parent = ProfileModal

    local layout = Instance.new("UIListLayout", nameC)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 6)

    ProfileName.Size = UDim2.new(0, 0, 1, 0)
    ProfileName.AutomaticSize = Enum.AutomaticSize.X
    ProfileName.BackgroundTransparency = 1
    ProfileName.Font = HubTheme.fontBold
    ProfileName.TextSize = 14
    ProfileName.TextXAlignment = Enum.TextXAlignment.Left
    ProfileName.TextColor3 = Color3.fromRGB(242, 243, 245)
    ProfileName.ZIndex = 51
    ProfileName.Parent = nameC

    ProfileExecBadge.Size = UDim2.new(0, 0, 0, 18)
    ProfileExecBadge.AutomaticSize = Enum.AutomaticSize.X
    ProfileExecBadge.BackgroundColor3 = HubTheme.green
    ProfileExecBadge.BorderSizePixel = 0
    ProfileExecBadge.ZIndex = 51
    ProfileExecBadge.Parent = nameC
    Instance.new("UICorner", ProfileExecBadge).CornerRadius = UDim.new(0, 4)

    ProfileExecText.Size = UDim2.new(0, 0, 1, 0)
    ProfileExecText.AutomaticSize = Enum.AutomaticSize.X
    ProfileExecText.BackgroundTransparency = 1
    ProfileExecText.Font = HubTheme.fontBold
    ProfileExecText.TextSize = 10
    ProfileExecText.TextColor3 = Color3.fromRGB(255, 255, 255)
    ProfileExecText.Text = " ⚙️ Exec "
    ProfileExecText.ZIndex = 52
    ProfileExecText.Parent = ProfileExecBadge
end

local ProfileRole = Instance.new("TextLabel")
ProfileRole.Size = UDim2.new(1, -120, 0, 18)
ProfileRole.Position = UDim2.new(0, 82, 0, 40)
ProfileRole.BackgroundTransparency = 1
ProfileRole.Font = HubTheme.fontSemibold
ProfileRole.TextSize = 11
ProfileRole.TextXAlignment = Enum.TextXAlignment.Left
ProfileRole.TextColor3 = Color3.fromRGB(148, 155, 164)
ProfileRole.ZIndex = 51
ProfileRole.Parent = ProfileModal

local ProfileDetailsText = Instance.new("TextLabel")
do
    local detailsF = Instance.new("Frame")
    detailsF.Size = UDim2.new(1, -32, 0, 78)
    detailsF.Position = UDim2.new(0, 16, 0, 80)
    detailsF.BackgroundColor3 = Color3.fromRGB(20, 21, 24)
    detailsF.BorderSizePixel = 0
    detailsF.ZIndex = 51
    detailsF.Parent = ProfileModal
    Instance.new("UICorner", detailsF).CornerRadius = UDim.new(0, 6)

    ProfileDetailsText.Size = UDim2.new(1, -16, 1, -6)
    ProfileDetailsText.Position = UDim2.new(0, 8, 0, 3)
    ProfileDetailsText.BackgroundTransparency = 1
    ProfileDetailsText.Font = HubTheme.font
    ProfileDetailsText.TextSize = 11
    ProfileDetailsText.TextXAlignment = Enum.TextXAlignment.Left
    ProfileDetailsText.TextYAlignment = Enum.TextYAlignment.Top
    ProfileDetailsText.TextColor3 = Color3.fromRGB(181, 186, 193)
    ProfileDetailsText.RichText = true
    ProfileDetailsText.ZIndex = 52
    ProfileDetailsText.Parent = detailsF
end

local ProfileUsedExecsScroller = Instance.new("ScrollingFrame")
do
    local usedC = Instance.new("Frame")
    usedC.Size = UDim2.new(1, -32, 0, 24)
    usedC.Position = UDim2.new(0, 16, 0, 164)
    usedC.BackgroundTransparency = 1
    usedC.ZIndex = 51
    usedC.Parent = ProfileModal

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 84, 1, 0)
    lbl.Position = UDim2.new(0, 0, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = HubTheme.fontBold
    lbl.TextSize = 9
    lbl.TextColor3 = Color3.fromRGB(148, 155, 164)
    lbl.Text = "EXECUTORES:"
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 52
    lbl.Parent = usedC

    ProfileUsedExecsScroller.Size = UDim2.new(1, -88, 1, 0)
    ProfileUsedExecsScroller.Position = UDim2.new(0, 88, 0, 0)
    ProfileUsedExecsScroller.BackgroundTransparency = 1
    ProfileUsedExecsScroller.BorderSizePixel = 0
    ProfileUsedExecsScroller.ScrollBarThickness = 2
    ProfileUsedExecsScroller.ScrollBarImageColor3 = HubTheme.accent
    ProfileUsedExecsScroller.AutomaticCanvasSize = Enum.AutomaticSize.X
    ProfileUsedExecsScroller.ScrollingDirection = Enum.ScrollingDirection.X
    ProfileUsedExecsScroller.ZIndex = 52
    ProfileUsedExecsScroller.Parent = usedC

    local layout = Instance.new("UIListLayout", ProfileUsedExecsScroller)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 4)

    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        ProfileUsedExecsScroller.CanvasSize = UDim2.new(0, layout.AbsoluteContentSize.X + 10, 0, 0)
    end)
end

local ProfileBtnMention = Instance.new("TextButton")
local ProfileBtnAction = Instance.new("TextButton")
local ProfileBtnSpectate = Instance.new("TextButton")
local ProfileBtnCopyLink = Instance.new("TextButton")
do
    local btnsF = Instance.new("Frame")
    btnsF.Size = UDim2.new(1, -32, 0, 110)
    btnsF.Position = UDim2.new(0, 16, 0, 196)
    btnsF.BackgroundTransparency = 1
    btnsF.ZIndex = 51
    btnsF.Parent = ProfileModal

    ProfileBtnMention.Size = UDim2.new(0.5, -4, 0, 32)
    ProfileBtnMention.Position = UDim2.new(0, 0, 0, 0)
    ProfileBtnMention.BackgroundColor3 = HubTheme.accent
    ProfileBtnMention.Text = "💬 Mention in Chat"
    ProfileBtnMention.TextColor3 = Color3.fromRGB(255, 255, 255)
    ProfileBtnMention.Font = HubTheme.fontBold
    ProfileBtnMention.TextSize = 11
    ProfileBtnMention.ZIndex = 52
    ProfileBtnMention.Parent = btnsF
    Instance.new("UICorner", ProfileBtnMention).CornerRadius = UDim.new(0, 4)

    ProfileBtnAction.Size = UDim2.new(0.5, -4, 0, 32)
    ProfileBtnAction.Position = UDim2.new(0.5, 4, 0, 0)
    ProfileBtnAction.BackgroundColor3 = HubTheme.green
    ProfileBtnAction.Text = "⚡ Teleport to User"
    ProfileBtnAction.TextColor3 = Color3.fromRGB(255, 255, 255)
    ProfileBtnAction.Font = HubTheme.fontBold
    ProfileBtnAction.TextSize = 11
    ProfileBtnAction.ZIndex = 52
    ProfileBtnAction.Parent = btnsF
    Instance.new("UICorner", ProfileBtnAction).CornerRadius = UDim.new(0, 4)

    ProfileBtnSpectate.Size = UDim2.new(0.5, -4, 0, 32)
    ProfileBtnSpectate.Position = UDim2.new(0, 0, 0, 38)
    ProfileBtnSpectate.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
    ProfileBtnSpectate.Text = "👁️ Spectate"
    ProfileBtnSpectate.TextColor3 = Color3.fromRGB(220, 222, 226)
    ProfileBtnSpectate.Font = HubTheme.fontBold
    ProfileBtnSpectate.TextSize = 11
    ProfileBtnSpectate.ZIndex = 52
    ProfileBtnSpectate.Parent = btnsF
    Instance.new("UICorner", ProfileBtnSpectate).CornerRadius = UDim.new(0, 4)

    ProfileBtnCopyLink.Size = UDim2.new(0.5, -4, 0, 32)
    ProfileBtnCopyLink.Position = UDim2.new(0.5, 4, 0, 38)
    ProfileBtnCopyLink.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
    ProfileBtnCopyLink.Text = "🔗 Copy Profile URL"
    ProfileBtnCopyLink.TextColor3 = Color3.fromRGB(220, 222, 226)
    ProfileBtnCopyLink.Font = HubTheme.fontBold
    ProfileBtnCopyLink.TextSize = 11
    ProfileBtnCopyLink.ZIndex = 52
    ProfileBtnCopyLink.Parent = btnsF
    Instance.new("UICorner", ProfileBtnCopyLink).CornerRadius = UDim.new(0, 4)

    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(1, 0, 0, 26)
    backBtn.Position = UDim2.new(0, 0, 0, 76)
    backBtn.BackgroundTransparency = 1
    backBtn.Text = "Close Profile"
    backBtn.TextColor3 = Color3.fromRGB(148, 155, 164)
    backBtn.Font = HubTheme.font
    backBtn.TextSize = 11
    backBtn.ZIndex = 52
    backBtn.Parent = btnsF
    backBtn.MouseButton1Click:Connect(function() ProfileModal.Visible = false end)
end

local selectTab
local currentProfileUser = nil

ProfileBtnMention.MouseButton1Click:Connect(function()
    if not currentProfileUser then return end
    local uName = tostring(currentProfileUser.username or "")
    ProfileModal.Visible = false
    selectTab("global")
    TextBox.Text = "@" .. uName .. " "
    TextBox:CaptureFocus()
end)

ProfileBtnAction.MouseButton1Click:Connect(function()
    if not currentProfileUser then return end
    local uName = tostring(currentProfileUser.username or "")
    local inSameServer = (currentProfileUser.job_id == JobId)
    if inSameServer and uName ~= Username then
        local p = Players:FindFirstChild(uName)
        if p and teleportToPlayerInServer(p) then
            showToast("Teleported to " .. uName, HubTheme.green)
        else
            showToast("Player not found in server", HubTheme.red)
        end
    elseif isUserOnline(currentProfileUser.updated_at) and uName ~= Username then
        if currentProfileUser.place_id and currentProfileUser.job_id then
            showToast("Connecting to " .. uName .. "'s server...", HubTheme.green)
            safeTeleportToInstance(currentProfileUser.place_id, currentProfileUser.job_id)
        end
    end
end)

ProfileBtnSpectate.MouseButton1Click:Connect(function()
    if not currentProfileUser then return end
    local uName = tostring(currentProfileUser.username or "")
    local p = Players:FindFirstChild(uName)
    if p and spectatePlayer(p) then
        SpectateText.Text = "👁️ Spectating: " .. uName
        SpectateHud.Visible = true
        ProfileModal.Visible = false
        showToast("Spectating " .. uName, HubTheme.accent)
    else
        showToast("Could not spectate target", HubTheme.red)
    end
end)

ProfileBtnCopyLink.MouseButton1Click:Connect(function()
    if not currentProfileUser then return end
    local uId = tonumber(currentProfileUser.user_id) or 0
    local profileUrl = "https://www.roblox.com/users/" .. tostring(uId > 0 and uId or "") .. "/profile"
    if copyToClipboard(profileUrl) then
        showToast("Roblox profile link copied!", HubTheme.green)
    else
        showToast("User ID: " .. tostring(uId), HubTheme.accent)
    end
end)

openUserProfile = function(user)
    if not user then return end
    currentProfileUser = user
    local uName = tostring(user.username or "Unknown")
    local uId = tonumber(user.user_id) or 0
    local isOnline = isUserOnline(user.updated_at)
    local inSameServer = (user.job_id == JobId)
    local uExec = sanitizeExecutor(tostring(user.executor or "Exec"))

    ProfileAvatar.Image = getAvatarThumb(uId, uName)
    ProfileName.Text = uName

    ProfileExecBadge.BackgroundColor3 = getExecutorBadgeColor(uExec)
    ProfileExecText.Text = " ⚙️ " .. uExec .. " "

    if user.is_admin == true then
        ProfileRole.Text = "👑 Network Administrator"
        ProfileRole.TextColor3 = Color3.fromRGB(255, 235, 59)
    elseif user.is_sub_admin == true then
        ProfileRole.Text = "🛡️ Sub-Admin / Moderator"
        ProfileRole.TextColor3 = Color3.fromRGB(168, 85, 247)
    elseif uName == Username then
        ProfileRole.Text = "👤 You (Current Client)"
        ProfileRole.TextColor3 = HubTheme.accent
    else
        ProfileRole.Text = isOnline and "🟢 Community Member" or "⚪ Offline User"
        ProfileRole.TextColor3 = isOnline and HubTheme.green or Color3.fromRGB(148, 155, 164)
    end

    for _, ch in ipairs(ProfileUsedExecsScroller:GetChildren()) do
        if ch:IsA("Frame") then ch:Destroy() end
    end

    local usedExecList = getUserExecutorsList(uName)
    if #usedExecList == 0 then
        table.insert(usedExecList, { name = uExec, count = 1 })
    end

    for _, it in ipairs(usedExecList) do
        local pill = Instance.new("Frame")
        pill.Size = UDim2.new(0, 0, 1, 0)
        pill.AutomaticSize = Enum.AutomaticSize.X
        pill.BackgroundColor3 = getExecutorBadgeColor(it.name)
        pill.BorderSizePixel = 0
        pill.ZIndex = 53
        pill.Parent = ProfileUsedExecsScroller
        Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 4)

        local pillText = Instance.new("TextLabel")
        pillText.Size = UDim2.new(0, 0, 1, 0)
        pillText.AutomaticSize = Enum.AutomaticSize.X
        pillText.BackgroundTransparency = 1
        pillText.Font = HubTheme.fontBold
        pillText.TextSize = 9
        pillText.TextColor3 = Color3.fromRGB(255, 255, 255)
        local countStr = it.count > 1 and (" (" .. it.count .. "x)") or ""
        pillText.Text = " ⚙️ " .. it.name .. countStr .. " "
        pillText.ZIndex = 54
        pillText.Parent = pill
    end

    local execHistoryStrings = {}
    for _, it in ipairs(usedExecList) do
        table.insert(execHistoryStrings, it.name .. (it.count > 1 and (" (x" .. it.count .. ")") or ""))
    end
    local execHistoryStr = table.concat(execHistoryStrings, ", ")

    local serverText = inSameServer and "<font color='rgb(88,101,242)'><b>In this server</b></font>" or "<font color='rgb(148,155,164)'>Other server</font>"
    ProfileDetailsText.Text = string.format(
        "<b>User ID:</b> %s\n<b>Game:</b> %s\n<b>Current Executor:</b> %s\n<b>Executores Usados:</b> %s\n<b>Location:</b> %s\n<b>Status:</b> %s",
        tostring(uId > 0 and uId or "Unknown"),
        sanitizeText(user.current_game or "Roblox"),
        sanitizeText(uExec),
        sanitizeText(execHistoryStr),
        serverText,
        isOnline and "<font color='rgb(35,165,90)'>Online</font>" or ("Last seen: " .. tostring(user.updated_at or "Unknown"))
    )

    if inSameServer and uName ~= Username then
        ProfileBtnAction.Text = "⚡ TP to Player"
        ProfileBtnAction.BackgroundColor3 = HubTheme.accent
        ProfileBtnAction.Visible = true
        ProfileBtnSpectate.Visible = true
        ProfileBtnSpectate.Text = "👁️ Spectate"
    elseif isOnline and uName ~= Username then
        ProfileBtnAction.Text = "🚀 Join Game"
        ProfileBtnAction.BackgroundColor3 = HubTheme.green
        ProfileBtnAction.Visible = true
        ProfileBtnSpectate.Visible = false
    else
        ProfileBtnAction.Visible = false
        ProfileBtnSpectate.Visible = false
    end

    ProfileModal.Visible = true
end

local fetchData
local fetchChat
local fetchUsers
local refreshUIList
local refreshChatUI
local isFetchingChat = false
local isFetchingUsers = false

selectTab = function(tab)
    currentTab = tab
    local allSideBtns = { ChannelUsers, ChannelServerChat, ChannelGlobalChat, ChannelHistory, ChannelExecPanel }
    for _, b in ipairs(allSideBtns) do
        b.BackgroundColor3 = Color3.fromRGB(22, 24, 33)
        b.BackgroundTransparency = 1
        local acc = b:FindFirstChild("TabAccent"); if acc then acc.Visible = false end
        local ico = b:FindFirstChild("TabIcon"); if ico then ico.ImageColor3 = Color3.fromRGB(148, 155, 168) end
        local lbl = b:FindFirstChild("TabLabel")
        if lbl then lbl.TextColor3 = Color3.fromRGB(148, 155, 168) else b.TextColor3 = Color3.fromRGB(148, 155, 168) end
    end
    UsersView.Visible = false; ChatView.Visible = false; HistoryView.Visible = false; ExecPanelFrame.Visible = false; ProfileModal.Visible = false

    local activeBtn = nil
    if tab == "users" then
        activeBtn = ChannelUsers
        UsersView.Visible = true
        if pendingUsersRedraw or lastUsersSignature == "" then
            refreshUIList(searchQuery~="" and Net.results or cachedUsersData)
        end
        if fetchUsers then fetchUsers(true) end
    elseif tab == "server" then
        activeBtn = ChannelServerChat
        TextBox.PlaceholderText = "Escribe al chat de este servidor...   (@mencion  |  ;comando)"
        ChatChannelTitle.Text = "🎮  Server Chat"
        ChatChannelDesc.Text = "Local server chat • Job: " .. string.sub(JobId, 1, 8) .. "..."
        ChatView.Visible = true
        pendingChatRedraw = true
        refreshChatUI(Net.channel().messages, cachedAdminPool)
        if fetchChat then fetchChat(true) end
    elseif tab == "global" then
        activeBtn = ChannelGlobalChat
        TextBox.PlaceholderText = "Escribe al chat global...   (@mencion  |  ;comando)"
        ChatChannelTitle.Text = "🌐  Global Chat"
        ChatChannelDesc.Text = "Roblox chat:  \": mensaje\"  -> llega aqui"
        ChatView.Visible = true
        pendingChatRedraw = true
        refreshChatUI(Net.channel().messages, cachedAdminPool)
        if fetchChat then fetchChat(true) end
    elseif tab == "history" then
        activeBtn = ChannelHistory
        HistoryView.Visible = true
        if Net.history then Net.history() end
    elseif tab == "exec" then
        activeBtn = ChannelExecPanel
        ExecPanelFrame.Visible = true
    end

    if activeBtn then
        activeBtn.BackgroundColor3 = Color3.fromRGB(26, 28, 38)
        activeBtn.BackgroundTransparency = 0.25
        local acc = activeBtn:FindFirstChild("TabAccent"); if acc then acc.BackgroundColor3 = HubTheme.accent; acc.Visible = true end
        local ico = activeBtn:FindFirstChild("TabIcon"); if ico then ico.ImageColor3 = HubTheme.accent end
        local lbl = activeBtn:FindFirstChild("TabLabel")
        if lbl then lbl.TextColor3 = Color3.fromRGB(255, 255, 255) else activeBtn.TextColor3 = Color3.fromRGB(255, 255, 255) end
    end
end

ChannelUsers.MouseButton1Click:Connect(function() selectTab("users") end)
ChannelServerChat.MouseButton1Click:Connect(function() selectTab("server") end)
ChannelGlobalChat.MouseButton1Click:Connect(function() selectTab("global") end)
ChannelHistory.MouseButton1Click:Connect(function() selectTab("history") end)
ChannelExecPanel.MouseButton1Click:Connect(function() selectTab("exec") end)

local function createCategoryHeader(titleText, color)
    local Header = Instance.new("Frame")
    Header.Size = UDim2.new(1, -6, 0, 22)
    Header.BackgroundTransparency = 1
    Header.Parent = UsersScroller

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, 0, 1, 0)
    Label.BackgroundTransparency = 1
    Label.Text = string.upper(titleText)
    Label.TextColor3 = color or Color3.fromRGB(148, 155, 164)
    Label.Font = HubTheme.fontBold
    Label.TextSize = 10
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Header
end

local function createUserRow(user, online)
    local uName = tostring(user.username or "Unknown")
    local uId = tonumber(user.user_id) or 0
    local uExec = sanitizeExecutor(tostring(user.executor or "Exec"))
    if uId > 0 then cachedUserIds[uName] = uId end
    cachedUserExecutors[uName] = uExec

    local inSameServer = (user.job_id == JobId)
    local PlayerRow = Instance.new("Frame")
    PlayerRow.Size = UDim2.new(1, -6, 0, 48)
    PlayerRow.BackgroundColor3 = online and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(11, 12, 16)
    PlayerRow.BackgroundTransparency = 0.25
    PlayerRow.BorderSizePixel = 0
    PlayerRow.Parent = UsersScroller
    Instance.new("UICorner", PlayerRow).CornerRadius = UDim.new(0, 6)
    do
        local pg = Instance.new("UIGradient", PlayerRow)
        pg.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(188, 192, 208))
        pg.Rotation = 90
        local ps = Instance.new("UIStroke", PlayerRow)
        ps.Color = inSameServer and HubTheme.accent or Color3.fromRGB(34, 36, 48)
        ps.Transparency = inSameServer and 0.35 or 0.25
        ps.Thickness = 1
        PlayerRow.MouseEnter:Connect(function()
            PlayerRow.BackgroundTransparency = 0.10
            ps.Transparency = 0.05
        end)
        PlayerRow.MouseLeave:Connect(function()
            PlayerRow.BackgroundTransparency = 0.25
            ps.Transparency = inSameServer and 0.35 or 0.25
        end)
    end

    local AvatarImg = Instance.new("ImageButton")
    AvatarImg.Size = UDim2.new(0, 34, 0, 34)
    AvatarImg.Position = UDim2.new(0, 8, 0, 7)
    AvatarImg.BackgroundColor3 = HubTheme.windowBg
    AvatarImg.BorderSizePixel = 0
    AvatarImg.Image = getAvatarThumb(uId, uName)
    AvatarImg.Parent = PlayerRow
    Instance.new("UICorner", AvatarImg).CornerRadius = UDim.new(1, 0)

    local StatusDot = Instance.new("Frame")
    StatusDot.Size = UDim2.new(0, 9, 0, 9)
    StatusDot.Position = UDim2.new(1, -8, 1, -8)
    StatusDot.BackgroundColor3 = online and HubTheme.green or Color3.fromRGB(120, 125, 134)
    StatusDot.BorderSizePixel = 0
    StatusDot.Parent = AvatarImg
    Instance.new("UICorner", StatusDot).CornerRadius = UDim.new(1, 0)

    AvatarImg.MouseButton1Click:Connect(function()
        openUserProfile(user)
    end)

    local NameContainer = Instance.new("Frame")
    NameContainer.Size = UDim2.new(0.6, -40, 0, 20)
    NameContainer.Position = UDim2.new(0, 50, 0, 4)
    NameContainer.BackgroundTransparency = 1
    NameContainer.Parent = PlayerRow

    local NameContLayout = Instance.new("UIListLayout", NameContainer)
    NameContLayout.FillDirection = Enum.FillDirection.Horizontal
    NameContLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    NameContLayout.Padding = UDim.new(0, 6)

    local NameLabel = Instance.new("TextButton")
    NameLabel.Size = UDim2.new(0, 0, 1, 0)
    NameLabel.AutomaticSize = Enum.AutomaticSize.X
    NameLabel.BackgroundTransparency = 1
    NameLabel.Font = HubTheme.fontSemibold
    NameLabel.TextSize = 13
    NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    NameLabel.AutoButtonColor = true

    if user.is_admin == true or user.is_sub_admin == true then
        NameLabel.Text = uName
        NameLabel.TextColor3 = user.is_admin and Color3.fromRGB(255, 235, 59) or Color3.fromRGB(216, 180, 254)
        local badge = Instance.new("Frame")
        badge.Name = "RankBadge"
        badge.AutomaticSize = Enum.AutomaticSize.X
        badge.Size = UDim2.new(0, 0, 0, 16)
        badge.BackgroundColor3 = user.is_admin and Color3.fromRGB(80, 62, 12) or Color3.fromRGB(58, 32, 90)
        badge.BorderSizePixel = 0
        badge.LayoutOrder = -1
        Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 5)
        local stroke = Instance.new("UIStroke", badge)
        stroke.Thickness = 1
        stroke.Color = user.is_admin and Color3.fromRGB(255, 214, 64) or Color3.fromRGB(168, 85, 247)
        stroke.Transparency = 0.25
        local grad = Instance.new("UIGradient", badge)
        grad.Rotation = 90
        grad.Color = user.is_admin
            and ColorSequence.new(Color3.fromRGB(255, 214, 90), Color3.fromRGB(150, 110, 10))
            or ColorSequence.new(Color3.fromRGB(190, 140, 255), Color3.fromRGB(90, 50, 140))
        local pad = Instance.new("UIPadding", badge)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
        local badgeTxt = Instance.new("TextLabel")
        badgeTxt.Size = UDim2.new(0, 0, 1, 0)
        badgeTxt.AutomaticSize = Enum.AutomaticSize.X
        badgeTxt.BackgroundTransparency = 1
        badgeTxt.Font = HubTheme.fontBold
        badgeTxt.TextSize = 9
        badgeTxt.TextColor3 = Color3.fromRGB(20, 16, 6)
        badgeTxt.Text = user.is_admin and "👑 ADMIN" or "🛡️ MOD"
        badgeTxt.Parent = badge
        badge.Parent = NameContainer
    elseif uName == Username then
        NameLabel.TextColor3 = HubTheme.accent
        NameLabel.Text = uName .. " (You)"
    else
        NameLabel.TextColor3 = online and Color3.fromRGB(242, 243, 245) or Color3.fromRGB(130, 135, 145)
        NameLabel.Text = uName
    end
    NameLabel.Parent = NameContainer

    NameLabel.MouseButton1Click:Connect(function()
        selectTab(currentTab == "users" and "global" or currentTab)
        local mention = "@" .. uName .. " "
        if string.find(TextBox.Text, mention, 1, true) == nil then
            if TextBox.Text == "" or string.sub(TextBox.Text, -1) == " " then
                TextBox.Text = TextBox.Text .. mention
            else
                TextBox.Text = TextBox.Text .. " " .. mention
            end
        end
        TextBox:CaptureFocus()
        pcall(function() TextBox.CursorPosition = #TextBox.Text + 1 end)
        showToast("Mentioning @" .. uName, HubTheme.accent)
    end)

    local RowExecBadge = Instance.new("Frame")
    RowExecBadge.Size = UDim2.new(0, 0, 0, 16)
    RowExecBadge.AutomaticSize = Enum.AutomaticSize.X
    RowExecBadge.BackgroundColor3 = getExecutorBadgeColor(uExec)
    RowExecBadge.BorderSizePixel = 0
    RowExecBadge.Parent = NameContainer
    Instance.new("UICorner", RowExecBadge).CornerRadius = UDim.new(0, 4)

    local RowExecText = Instance.new("TextLabel")
    RowExecText.Size = UDim2.new(0, 0, 1, 0)
    RowExecText.AutomaticSize = Enum.AutomaticSize.X
    RowExecText.BackgroundTransparency = 1
    RowExecText.Font = HubTheme.fontBold
    RowExecText.TextSize = 9
    RowExecText.TextColor3 = Color3.fromRGB(255, 255, 255)
    RowExecText.Text = " ⚙️ " .. uExec .. " "
    RowExecText.Parent = RowExecBadge

    local Subtitle = Instance.new("TextLabel")
    Subtitle.Size = UDim2.new(0.55, -40, 0, 16)
    Subtitle.Position = UDim2.new(0, 50, 0, 25)
    Subtitle.BackgroundTransparency = 1
    Subtitle.Font = HubTheme.font
    Subtitle.TextSize = 10
    Subtitle.TextXAlignment = Enum.TextXAlignment.Left
    Subtitle.TextTruncate = Enum.TextTruncate.AtEnd

    if online then
        if inSameServer then
            Subtitle.Text = "⚡ In this server! • Server Job: " .. string.sub(user.job_id or "none", 1, 8)
            Subtitle.TextColor3 = HubTheme.accent
        else
            local usedList = getUserExecutorsList(uName)
            if #usedList > 1 then
                local usedNames = {}
                for _, it in ipairs(usedList) do table.insert(usedNames, it.name) end
                Subtitle.Text = "🎮 " .. tostring(user.current_game or "Roblox") .. " • " .. #usedList .. " execs: " .. table.concat(usedNames, ", ")
            else
                Subtitle.Text = "🎮 " .. tostring(user.current_game or "Roblox")
            end
            Subtitle.TextColor3 = Color3.fromRGB(120, 125, 134)
        end
    else
        Subtitle.Text = "Last seen: " .. tostring(user.updated_at or "Unknown")
        Subtitle.TextColor3 = Color3.fromRGB(90, 94, 102)
    end
    Subtitle.Parent = PlayerRow

    if online and uName ~= Username then
        if inSameServer then
            local TpBtn = Instance.new("TextButton")
            TpBtn.Size = UDim2.new(0, 50, 0, 26)
            TpBtn.Position = UDim2.new(1, -115, 0, 11)
            TpBtn.BackgroundColor3 = HubTheme.accent
            TpBtn.Text = "⚡ TP"
            TpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            TpBtn.Font = HubTheme.fontBold
            TpBtn.TextSize = 10
            TpBtn.Parent = PlayerRow
            Instance.new("UICorner", TpBtn).CornerRadius = UDim.new(0, 4)
            TpBtn.MouseButton1Click:Connect(function()
                local p = Players:FindFirstChild(uName)
                if p and teleportToPlayerInServer(p) then
                    showToast("Teleported to " .. uName, HubTheme.green)
                else
                    showToast("Player not found in server", HubTheme.red)
                end
            end)

            local SpecBtn = Instance.new("TextButton")
            SpecBtn.Size = UDim2.new(0, 50, 0, 26)
            SpecBtn.Position = UDim2.new(1, -60, 0, 11)
            SpecBtn.BackgroundColor3 = Color3.fromRGB(48, 50, 56)
            SpecBtn.Text = "👁️ Watch"
            SpecBtn.TextColor3 = Color3.fromRGB(220, 222, 226)
            SpecBtn.Font = HubTheme.fontBold
            SpecBtn.TextSize = 10
            SpecBtn.Parent = PlayerRow
            Instance.new("UICorner", SpecBtn).CornerRadius = UDim.new(0, 4)
            SpecBtn.MouseButton1Click:Connect(function()
                local p = Players:FindFirstChild(uName)
                if p and spectatePlayer(p) then
                    SpectateText.Text = "👁️ Spectating: " .. uName
                    SpectateHud.Visible = true
                    showToast("Spectating " .. uName, HubTheme.accent)
                else
                    showToast("Could not spectate", HubTheme.red)
                end
            end)
        else
            local JoinBtn = Instance.new("TextButton")
            JoinBtn.Size = UDim2.new(0, 68, 0, 26)
            JoinBtn.Position = UDim2.new(1, -78, 0, 11)
            JoinBtn.BackgroundColor3 = HubTheme.green
            JoinBtn.Text = "🚀 Join"
            JoinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            JoinBtn.Font = HubTheme.fontBold
            JoinBtn.TextSize = 10
            JoinBtn.Parent = PlayerRow
            Instance.new("UICorner", JoinBtn).CornerRadius = UDim.new(0, 4)
            JoinBtn.MouseButton1Click:Connect(function()
                if user.place_id and user.job_id then
                    showToast("Teleporting to " .. uName .. "...", HubTheme.green)
                    safeTeleportToInstance(user.place_id, user.job_id)
                end
            end)
        end
    end
end

local function loadNextOfflineBatch(count)
    if isRenderingOfflineBatch then return end
    if not pendingOfflineUsers or #pendingOfflineUsers == 0 then return end
    if renderedOfflineIndex >= #pendingOfflineUsers then return end
    isRenderingOfflineBatch = true
    local batchSize = count or 30
    local stopIndex = math.min(renderedOfflineIndex + batchSize, #pendingOfflineUsers)
    for i = renderedOfflineIndex + 1, stopIndex do
        createUserRow(pendingOfflineUsers[i], false)
    end
    renderedOfflineIndex = stopIndex
    isRenderingOfflineBatch = false
end

refreshUIList = function(data)
    if not data then return end
    if not WindowFrame.Visible or currentTab ~= "users" then
        pendingUsersRedraw = true
        return
    end

    local onlineList = {}
    local offlineList = {}
    local seen = {}
    local q = string.lower(searchQuery)

    for _, user in ipairs(data) do
        local uName = tostring(user.username or "Unknown")
        if not seen[uName] then
            seen[uName] = true
            local gameStr = string.lower(tostring(user.current_game or ""))
            local execStr = string.lower(tostring(user.executor or ""))
            local nameStr = string.lower(uName)

            local matches = (q == "") or string.find(nameStr, q, 1, true) or string.find(gameStr, q, 1, true) or string.find(execStr, q, 1, true)
            if matches then
                if isUserOnline(user.updated_at) then
                    table.insert(onlineList, user)
                else
                    table.insert(offlineList, user)
                end
            end
        end
    end

    local keys={searchQuery,tostring(IsAdmin or IsSubAdmin),tostring(Net.total),tostring(Net.onlineCount),tostring(Net.offlineDone)}
    for _,list in ipairs({onlineList,offlineList}) do
        table.insert(keys,tostring(#list))
        for _,u in ipairs(list) do
            table.insert(keys,table.concat({u.username,tostring(u.executor),tostring(u.current_game),tostring(u.job_id),tostring(u.is_admin),tostring(u.is_sub_admin)},"/"))
        end
    end
    local sig=table.concat(keys,"|")
    if sig == lastUsersSignature and not pendingUsersRedraw then
        return
    end
    lastUsersSignature = sig
    pendingUsersRedraw = false

    for _, child in ipairs(UsersScroller:GetChildren()) do if child:IsA("Frame") then child:Destroy() end end
    for _, child in ipairs(TargetScroller:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end

    if Net.more then Net.more:Destroy(); Net.more=nil end
    local online=Net.onlineCount or #onlineList
    OnlineCounterText.Text = searchQuery~="" and (tostring(#onlineList+#offlineList).." matches")
        or string.format("● %d Online • %s Total", online, tostring(Net.total or "—"))
    local usersLbl = ChannelUsers and ChannelUsers:FindFirstChild("TabLabel")
    if usersLbl then
        usersLbl.Text = string.format("users-network (%d)", online)
    end

    createCategoryHeader("Online Network — " .. #onlineList, HubTheme.green)
    for _, user in ipairs(onlineList) do
        createUserRow(user, true)

        local uName = tostring(user.username or "Unknown")
        if uName ~= Username then
            local TargetSelectorBtn = Instance.new("TextButton")
            TargetSelectorBtn.Size = UDim2.new(1, -10, 0, 34)
            TargetSelectorBtn.BackgroundColor3 = (SelectedTarget == uName) and HubTheme.cardHover or HubTheme.cardBg
            TargetSelectorBtn.Text = "      🟢 " .. uName
            TargetSelectorBtn.TextColor3 = Color3.fromRGB(219, 222, 225)
            TargetSelectorBtn.Font = HubTheme.fontSemibold
            TargetSelectorBtn.TextSize = 11
            TargetSelectorBtn.TextXAlignment = Enum.TextXAlignment.Left
            TargetSelectorBtn.Parent = TargetScroller
            Instance.new("UICorner", TargetSelectorBtn).CornerRadius = UDim.new(0, 4)

            local targetThumb = Instance.new("ImageLabel")
            targetThumb.Size = UDim2.new(0, 22, 0, 22)
            targetThumb.Position = UDim2.new(0, 6, 0.5, -11)
            targetThumb.BackgroundTransparency = 1
            targetThumb.Image = getAvatarThumb(user.user_id, uName)
            targetThumb.Parent = TargetSelectorBtn
            Instance.new("UICorner", targetThumb).CornerRadius = UDim.new(1, 0)

            TargetSelectorBtn.MouseButton1Click:Connect(function()
                SelectedTarget = uName
                ActiveTargetTitle.Text = "Selected Target: " .. uName
                for _, btn in ipairs(TargetScroller:GetChildren()) do
                    if btn:IsA("TextButton") then btn.BackgroundColor3 = HubTheme.cardBg end
                end
                TargetSelectorBtn.BackgroundColor3 = HubTheme.cardHover
            end)
        end
    end

    pendingOfflineUsers = offlineList
    renderedOfflineIndex = 0
    if #offlineList > 0 then
        local offlineTitle = (IsAdmin or IsSubAdmin) and ("Offline Registry (Admin History) — " .. #offlineList) or ("Offline Registry — " .. #offlineList)
        createCategoryHeader(offlineTitle, Color3.fromRGB(110, 115, 122))
        loadNextOfflineBatch(#offlineList)
    end
    if searchQuery=="" and not Net.offlineDone and (not Net.total or Net.total>(Net.onlineCount or #onlineList)+Net.offlineOffset) then
        local more=Instance.new("TextButton")
        more.Name="OfflinePage"
        more.Size=UDim2.new(1,-10,0,32)
        more.BackgroundColor3=HubTheme.cardBg
        more.BorderSizePixel=0
        more.TextColor3=Color3.fromRGB(217,220,230)
        more.Font=HubTheme.fontSemibold
        more.TextSize=12
        more.Text="Load Offline Users"
        more.LayoutOrder=1000000
        more.Parent=UsersScroller
        Instance.new("UICorner",more).CornerRadius=UDim.new(0,4)
        more.Activated:Connect(function()
            if not Net.queuedOffline then fetchUsers(true,true) end
        end)
        Net.more=more
    end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    searchQuery=SearchBox.Text:match("^%s*(.-)%s*$")
    Net.searchVersion+=1
    local version=Net.searchVersion
    pendingUsersRedraw=true
    Net.searchPending=searchQuery~=""
    Net.results={}
    if not Net.searchPending then
        refreshUIList(cachedUsersData)
        fetchUsers(true)
        return
    end
    Net.spawn(function()
        task.wait(0.6)
        if running and version==Net.searchVersion then
            Net.searchPending=false
            fetchUsers(true)
        end
    end)
end)
SearchClearBtn.MouseButton1Click:Connect(function() SearchBox.Text="" end)

refreshChatUI = function(messages, adminPool)
    if not messages then return end
    cachedAdminPool = adminPool or cachedAdminPool
    if not WindowFrame.Visible or (currentTab ~= "server" and currentTab ~= "global") then
        pendingChatRedraw = true
        return
    end

    local changed = Net.renderedChannel ~= currentTab
    local scrollEnd = changed or ChatScrolling.AbsoluteCanvasSize.Y - ChatScrolling.AbsoluteWindowSize.Y - ChatScrolling.CanvasPosition.Y < 36
    local keep = {}
    for _, msg in ipairs(messages) do keep[tostring(msg.id)] = true end
    for key, frame in pairs(Net.frames) do
        if changed or not keep[key] or deletedMessageIds[key] or not frame.Parent then
            frame:Destroy()
            Net.frames[key] = nil
        end
    end
    Net.renderedChannel = currentTab
    pendingChatRedraw = false
    local hasMention, added = false, false

    for _, msg in ipairs(messages) do
        local msgKey = tostring(msg.id or (tostring(msg.username or "") .. "_" .. tostring(msg.created_at or "") .. "_" .. tostring(msg.message or "")))
        if Net.frames[msgKey] or deletedMessageIds[msgKey] then
            continue
        end
        local uName = tostring(msg.username or "Unknown")
        local displayMsg = sanitizeText(msg.message)
        local timeStr = formatIsoToTime(msg.created_at)
        local isMentioned = string.find(string.lower(displayMsg), "@" .. string.lower(Username), 1, true) ~= nil
        if isMentioned and uName ~= Username then hasMention = true end

        local uExec = cachedUserExecutors[uName]
        if not uExec or uExec == "" then
            for _, h in ipairs(cachedHistoryData) do
                if h.username == uName and h.executor then
                    uExec = h.executor
                    break
                end
            end
        end
        uExec = sanitizeExecutor(uExec)

        local MsgFrame = Instance.new("Frame")
        MsgFrame.Size = UDim2.new(1, 0, 0, 0)
        MsgFrame.AutomaticSize = Enum.AutomaticSize.Y
        local isMine = (uName == Username)
        local nameCol = isMine and HubTheme.accent or nameColorFor(uName)
        MsgFrame.BackgroundColor3 = isMentioned and Color3.fromRGB(48, 40, 24)
            or (isMine and Color3.fromRGB(13, 14, 21):Lerp(HubTheme.accent, 0.16) or Color3.fromRGB(13, 14, 21))
        MsgFrame.BackgroundTransparency = isMentioned and 0.28 or (isMine and 0.4 or 0.52)
        MsgFrame.BorderSizePixel = 0
        MsgFrame.Parent = ChatScrolling
        Net.frames[msgKey] = MsgFrame
        added = true
        if not changed then
            local targetTrans = MsgFrame.BackgroundTransparency
            MsgFrame.BackgroundTransparency = 1
            pcall(function()
                TweenService:Create(MsgFrame, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = targetTrans }):Play()
            end)
        end
        Instance.new("UICorner", MsgFrame).CornerRadius = UDim.new(0, 10)
        do
            local g = Instance.new("UIGradient")
            g.Rotation = 90
            g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.25) })
            g.Parent = MsgFrame
            local stripe = Instance.new("Frame")
            stripe.Name = "UserStripe"
            stripe.Size = UDim2.new(0, 3, 1, -10)
            stripe.Position = UDim2.new(0, -6, 0, 5)
            stripe.BackgroundColor3 = nameCol
            stripe.BorderSizePixel = 0
            stripe.Parent = MsgFrame
            Instance.new("UICorner", stripe).CornerRadius = UDim.new(1, 0)
        end
        local ms = Instance.new("UIStroke", MsgFrame)
        ms.Color = isMentioned and HubTheme.yellow or (uName == Username and HubTheme.accent or Color3.fromRGB(30, 32, 44))
        ms.Transparency = isMentioned and 0.35 or (uName == Username and 0.4 or 0.45)
        ms.Thickness = 1

        local pad = Instance.new("UIPadding", MsgFrame)
        pad.PaddingTop = UDim.new(0, 6)
        pad.PaddingBottom = UDim.new(0, 6)
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 8)

        if isMentioned then
            local accent = Instance.new("Frame")
            accent.Size = UDim2.new(0, 3, 1, 0)
            accent.Position = UDim2.new(0, -6, 0, 0)
            accent.BackgroundColor3 = HubTheme.yellow
            accent.BorderSizePixel = 0
            accent.Parent = MsgFrame
        end

        local AvatarBtn = Instance.new("ImageButton")
        AvatarBtn.Size = UDim2.new(0, 32, 0, 32)
        AvatarBtn.Position = UDim2.new(0, 0, 0, 0)
        AvatarBtn.BackgroundColor3 = HubTheme.sidebarBg
        AvatarBtn.BorderSizePixel = 0
        AvatarBtn.Image = getAvatarThumb(cachedUserIds[uName], uName)
        AvatarBtn.Parent = MsgFrame
        Instance.new("UICorner", AvatarBtn).CornerRadius = UDim.new(1, 0)
        do
            local ring = Instance.new("UIStroke", AvatarBtn)
            ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            ring.Color = nameCol
            ring.Thickness = 2
            ring.Transparency = 0.25
        end

        AvatarBtn.MouseButton1Click:Connect(function()
            local found = nil
            for _, u in ipairs(cachedUsersData) do
                if u.username == uName then
                    found = u
                    break
                end
            end
            if not found then
                found = {
                    username = uName,
                    user_id = cachedUserIds[uName] or 0,
                    is_admin = adminPool[uName] or false,
                    updated_at = msg.created_at,
                    current_game = "Unknown",
                    executor = uExec,
                    job_id = msg.job_id or "none",
                    place_id = PlaceId
                }
            end
            openUserProfile(found)
        end)

        local ContentFrame = Instance.new("Frame")
        ContentFrame.Size = UDim2.new(1, -40, 0, 0)
        ContentFrame.Position = UDim2.new(0, 40, 0, 0)
        ContentFrame.AutomaticSize = Enum.AutomaticSize.Y
        ContentFrame.BackgroundTransparency = 1
        ContentFrame.Parent = MsgFrame

        local contentLayout = Instance.new("UIListLayout", ContentFrame)
        contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
        contentLayout.Padding = UDim.new(0, 2)

        local HeaderLine = Instance.new("Frame")
        HeaderLine.LayoutOrder = 1
        HeaderLine.Size = UDim2.new(1, 0, 0, 18)
        HeaderLine.BackgroundTransparency = 1
        HeaderLine.Parent = ContentFrame

        local HeaderLayout = Instance.new("UIListLayout", HeaderLine)
        HeaderLayout.FillDirection = Enum.FillDirection.Horizontal
        HeaderLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        HeaderLayout.SortOrder = Enum.SortOrder.LayoutOrder
        HeaderLayout.Padding = UDim.new(0, 6)

        local NameBtn = Instance.new("TextButton")
        NameBtn.LayoutOrder = 1
        NameBtn.Size = UDim2.new(0, 0, 1, 0)
        NameBtn.AutomaticSize = Enum.AutomaticSize.X
        NameBtn.BackgroundTransparency = 1
        NameBtn.Font = HubTheme.fontBold
        NameBtn.TextSize = 12
        NameBtn.TextXAlignment = Enum.TextXAlignment.Left
        NameBtn.ZIndex = 4
        NameBtn.AutoButtonColor = true

        local originalNameCol = Color3.fromRGB(242, 243, 245)
        if adminPool[uName] then
            originalNameCol = Color3.fromRGB(255, 235, 59)
            NameBtn.Text = "👑 " .. uName
        elseif uName == Username then
            originalNameCol = HubTheme.accent
            NameBtn.Text = uName .. "  (you)"
        else
            originalNameCol = nameCol
            NameBtn.Text = uName
        end
        NameBtn.TextColor3 = originalNameCol
        NameBtn.Parent = HeaderLine

        NameBtn.MouseEnter:Connect(function()
            NameBtn.TextColor3 = HubTheme.accent
        end)
        NameBtn.MouseLeave:Connect(function()
            NameBtn.TextColor3 = originalNameCol
        end)

        NameBtn.MouseButton1Click:Connect(function()
            local mention = "@" .. uName .. " "
            if string.find(TextBox.Text, mention, 1, true) == nil then
                if TextBox.Text == "" or string.sub(TextBox.Text, -1) == " " then
                    TextBox.Text = TextBox.Text .. mention
                else
                    TextBox.Text = TextBox.Text .. " " .. mention
                end
            end
            TextBox:CaptureFocus()
            pcall(function()
                TextBox.CursorPosition = #TextBox.Text + 1
            end)
            showToast("Mentioning @" .. uName, HubTheme.accent)
        end)

        local ChatExecBadge = Instance.new("Frame")
        ChatExecBadge.LayoutOrder = 2
        ChatExecBadge.Size = UDim2.new(0, 0, 0, 15)
        ChatExecBadge.AutomaticSize = Enum.AutomaticSize.X
        ChatExecBadge.BackgroundColor3 = getExecutorBadgeColor(uExec)
        ChatExecBadge.BorderSizePixel = 0
        ChatExecBadge.Parent = HeaderLine
        Instance.new("UICorner", ChatExecBadge).CornerRadius = UDim.new(0, 3)

        local ChatExecText = Instance.new("TextLabel")
        ChatExecText.Size = UDim2.new(0, 0, 1, 0)
        ChatExecText.AutomaticSize = Enum.AutomaticSize.X
        ChatExecText.BackgroundTransparency = 1
        ChatExecText.Font = HubTheme.fontBold
        ChatExecText.TextSize = 9
        ChatExecText.TextColor3 = Color3.fromRGB(255, 255, 255)
        ChatExecText.Text = " ⚙️ " .. uExec .. " "
        ChatExecText.Parent = ChatExecBadge

        local TimeLabel = Instance.new("TextLabel")
        TimeLabel.LayoutOrder = 3
        TimeLabel.Size = UDim2.new(0, 0, 1, 0)
        TimeLabel.AutomaticSize = Enum.AutomaticSize.X
        TimeLabel.BackgroundTransparency = 1
        TimeLabel.Text = timeStr
        TimeLabel.TextColor3 = Color3.fromRGB(120, 125, 134)
        TimeLabel.Font = HubTheme.font
        TimeLabel.TextSize = 10
        TimeLabel.Parent = HeaderLine

        local ReplyBtn = Instance.new("TextButton")
        ReplyBtn.LayoutOrder = 4
        ReplyBtn.Size = UDim2.new(0, 48, 0, 16)
        ReplyBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
        ReplyBtn.BackgroundTransparency = 0.55
        ReplyBtn.BorderSizePixel = 0
        ReplyBtn.Font = HubTheme.fontBold
        ReplyBtn.TextSize = 10
        ReplyBtn.TextColor3 = Color3.fromRGB(160, 175, 205)
        ReplyBtn.Text = "↩ Reply"
        ReplyBtn.ZIndex = 5
        ReplyBtn.AutoButtonColor = true
        ReplyBtn.Parent = HeaderLine
        Instance.new("UICorner", ReplyBtn).CornerRadius = UDim.new(0, 3)

        ReplyBtn.MouseEnter:Connect(function()
            ReplyBtn.BackgroundColor3 = HubTheme.accent
            ReplyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            ReplyBtn.BackgroundTransparency = 0
        end)
        ReplyBtn.MouseLeave:Connect(function()
            ReplyBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
            ReplyBtn.TextColor3 = Color3.fromRGB(160, 175, 205)
            ReplyBtn.BackgroundTransparency = 0.55
        end)

        ReplyBtn.MouseButton1Click:Connect(function()
            setReplyingTo(uName, displayMsg)
        end)

        local DelBtn = Instance.new("TextButton")
        DelBtn.LayoutOrder = 5
        DelBtn.Size = UDim2.new(0, 18, 0, 16)
        DelBtn.BackgroundColor3 = Color3.fromRGB(36, 20, 24)
        DelBtn.BackgroundTransparency = 0.65
        DelBtn.BorderSizePixel = 0
        DelBtn.Font = HubTheme.fontBold
        DelBtn.TextSize = 11
        DelBtn.TextColor3 = Color3.fromRGB(240, 96, 108)
        DelBtn.Text = "X"
        DelBtn.ZIndex = 5
        DelBtn.AutoButtonColor = true
        DelBtn.Parent = HeaderLine
        Instance.new("UICorner", DelBtn).CornerRadius = UDim.new(0, 3)

        DelBtn.MouseEnter:Connect(function()
            DelBtn.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
            DelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            DelBtn.BackgroundTransparency = 0
        end)
        DelBtn.MouseLeave:Connect(function()
            DelBtn.BackgroundColor3 = Color3.fromRGB(36, 20, 24)
            DelBtn.TextColor3 = Color3.fromRGB(240, 96, 108)
            DelBtn.BackgroundTransparency = 0.65
        end)

        DelBtn.MouseButton1Click:Connect(function()
            if Net.deleting then return end
            local admin = (IsAdmin or IsSubAdmin) and ADMIN_KEY ~= "" and msg.id ~= nil
            if admin then
                Net.deleting = true
                local ok,reason = Net.call("POST","rpc/delete_chat_message",{
                    p_admin_key=ADMIN_KEY, p_sender_user_id=UserId, p_message_id=msg.id
                })
                Net.deleting = false
                if not running then return end
                if not ok then
                    showToast("Delete failed: "..tostring(reason),HubTheme.red)
                    return
                end
            end
            deletedMessageIds[msgKey] = true
            Net.frames[msgKey] = nil
            MsgFrame:Destroy()
            pcall(function()
                local l = ChatScrolling:FindFirstChildOfClass("UIListLayout")
                if l then
                    ChatScrolling.CanvasSize = UDim2.new(0, 0, 0, l.AbsoluteContentSize.Y + 8)
                end
            end)
            showToast(admin and "Message deleted" or "Hidden locally", HubTheme.accent)
        end)

        -- Parse reply header if present: [reply:@user:snippet] body
        local isReply, replyUser, replySnippet, msgBody = false, nil, nil, displayMsg
        local rUser, rSnip, rText = string.match(displayMsg, "^%[reply:@([^:]+):([^%]]-)%]%s*(.*)$")
        if rUser and rSnip then
            isReply = true
            replyUser = rUser
            replySnippet = rSnip
            msgBody = rText or ""
        end

        if isReply then
            local ReplyLine = Instance.new("Frame")
            ReplyLine.LayoutOrder = 2
            ReplyLine.Size = UDim2.new(1, 0, 0, 15)
            ReplyLine.BackgroundTransparency = 1
            ReplyLine.Parent = ContentFrame

            local ReplyLabel = Instance.new("TextLabel")
            ReplyLabel.Size = UDim2.new(1, 0, 1, 0)
            ReplyLabel.BackgroundTransparency = 1
            ReplyLabel.Font = HubTheme.font
            ReplyLabel.TextSize = 10
            ReplyLabel.TextXAlignment = Enum.TextXAlignment.Left
            ReplyLabel.RichText = true
            ReplyLabel.TextTruncate = Enum.TextTruncate.AtEnd

            local accentCol = (HubTheme and HubTheme.accent) or Color3.fromRGB(0, 168, 255)
            local accentHex = string.format("#%02X%02X%02X",
                math.floor(accentCol.R * 255),
                math.floor(accentCol.G * 255),
                math.floor(accentCol.B * 255)
            )

            ReplyLabel.Text = string.format(
                '<font color="#8c929d">⤷ <i>Replying to</i> </font><b><font color="%s">@%s</font></b> <font color="#6c727d">"%s"</font>',
                accentHex,
                replyUser,
                replySnippet
            )
            ReplyLabel.Parent = ReplyLine
        end

        local isBaoSticker = (msgBody == "[sticker:bao]")
            or (string.find(msgBody, "%[sticker:bao%]") ~= nil)
            or (string.find(msgBody, "1499067663496777729") ~= nil)
            or (string.find(string.lower(msgBody), ":bao:") ~= nil)

        if isBaoSticker then
            local stickerContainer = Instance.new("Frame")
            stickerContainer.LayoutOrder = 3
            stickerContainer.Size = UDim2.new(0, 85, 0, 85)
            stickerContainer.BackgroundTransparency = 1
            stickerContainer.BorderSizePixel = 0
            stickerContainer.Parent = ContentFrame

            local stickerImg = Instance.new("ImageLabel")
            stickerImg.Size = UDim2.new(1, 0, 1, 0)
            stickerImg.BackgroundTransparency = 1
            stickerImg.BorderSizePixel = 0

            local baoAsset = getBaoStickerAsset()
            if baoAsset then
                stickerImg.Image = baoAsset
                stickerImg.Parent = stickerContainer
            else
                local fallbackLbl = Instance.new("TextLabel")
                fallbackLbl.Size = UDim2.new(1, 0, 1, 0)
                fallbackLbl.BackgroundTransparency = 1
                fallbackLbl.Font = HubTheme.fontBold
                fallbackLbl.TextSize = 13
                fallbackLbl.TextColor3 = HubTheme.accent
                fallbackLbl.Text = "🥟 [Bao Sticker]"
                fallbackLbl.Parent = stickerContainer
            end
        else
            local MsgText = Instance.new("TextLabel")
            MsgText.LayoutOrder = 3
            MsgText.Size = UDim2.new(1, 0, 0, 0)
            MsgText.AutomaticSize = Enum.AutomaticSize.Y
            MsgText.BackgroundTransparency = 1
            MsgText.Font = HubTheme.font
            MsgText.TextSize = 14
            MsgText.LineHeight = 1.08
            MsgText.TextColor3 = Color3.fromRGB(226, 229, 236)
            MsgText.TextXAlignment = Enum.TextXAlignment.Left
            MsgText.TextWrapped = true
            MsgText.RichText = true
            local hexA = string.format("#%02X%02X%02X", math.floor(HubTheme.accent.R * 255), math.floor(HubTheme.accent.G * 255), math.floor(HubTheme.accent.B * 255))
            MsgText.Text = (string.gsub(msgBody, "(https?://%S+)", '<u><font color="#6EB5FF">%1</font></u>'))
            MsgText.Parent = ContentFrame

            -- Chips de enlaces: clic = copiar al portapapeles
            local links = {}
            for url in string.gmatch(msgBody, "https?://%S+") do
                links[#links + 1] = (string.gsub(url, "[%.,;:!%?%)]+$", ""))
                if #links >= 3 then break end
            end
            if #links > 0 then
                local chips = Instance.new("Frame")
                chips.LayoutOrder = 4
                chips.Size = UDim2.new(1, 0, 0, 0)
                chips.AutomaticSize = Enum.AutomaticSize.Y
                chips.BackgroundTransparency = 1
                chips.Parent = ContentFrame
                local cl = Instance.new("UIListLayout", chips)
                cl.FillDirection = Enum.FillDirection.Horizontal
                cl.Wraps = true
                cl.Padding = UDim.new(0, 6)
                for _, url in ipairs(links) do
                    local shown = string.gsub(url, "^https?://", "")
                    if #shown > 38 then shown = string.sub(shown, 1, 36) .. ".." end
                    local chip = Instance.new("TextButton")
                    chip.Size = UDim2.new(0, 0, 0, 22)
                    chip.AutomaticSize = Enum.AutomaticSize.X
                    chip.BackgroundColor3 = Color3.fromRGB(26, 40, 64)
                    chip.BackgroundTransparency = 0.15
                    chip.BorderSizePixel = 0
                    chip.Font = HubTheme.fontBold
                    chip.TextSize = 11
                    chip.TextColor3 = Color3.fromRGB(150, 200, 255)
                    chip.Text = "  🔗 " .. shown .. "  ·  copiar  "
                    chip.AutoButtonColor = true
                    chip.Parent = chips
                    Instance.new("UICorner", chip).CornerRadius = UDim.new(0, 8)
                    local cs = Instance.new("UIStroke", chip)
                    cs.Color = Color3.fromRGB(70, 120, 200); cs.Transparency = 0.5; cs.Thickness = 1
                    chip.MouseButton1Click:Connect(function()
                        if copyToClipboard(url) then showToast("Link copiado", HubTheme.green)
                        else showToast("Tu executor no tiene portapapeles", HubTheme.red) end
                    end)
                end
            end
        end
    end

    if added and not changed and soundEnabled then
        playSound(hasMention and "rbxassetid://9114223177" or "rbxassetid://6895079853", hasMention and 0.6 or 0.35)
    end
    if not scrollEnd or not added then return end
    task.defer(function()
        if running and ChatScrolling and ChatScrolling.Parent then
            ChatScrolling.CanvasPosition = Vector2.new(0, math.max(0, ChatScrolling.CanvasSize.Y.Offset - ChatScrolling.AbsoluteSize.Y))
        end
    end)
end

local function updatePresence()
    local hideGame = PrivS.NetworkHideGame == true
    local data = {
        user_id = netUserId(), username = Username, job_id = JobId,
        place_id = hideGame and 0 or PlaceId,
        current_game = hideGame and "Hidden" or gameName,
        executor = PrivS.NetworkHideExecutor == true and "Hidden" or myExecutor,
    }
    if CLIENT_SENDS_UPDATED_AT then data.updated_at=os.date("!%Y-%m-%dT%H:%M:%SZ") end
    Net.call("POST","executor_sync?on_conflict=username",data,"resolution=merge-duplicates,return=minimal")
end

-- ===== Panel de privacidad (boton ⚙) =====
local function applyPrivacy()
    Username = computeNetUsername()
    privSave()
    if running then task.spawn(updatePresence) end
end
_G.ChatHub_ApplyPrivacy = applyPrivacy

do
    local PrivacyPanel = Instance.new("Frame")
    PrivacyPanel.Name = "PrivacyPanel"
    PrivacyPanel.Size = UDim2.new(0, 270, 0, 0)
    PrivacyPanel.AutomaticSize = Enum.AutomaticSize.Y
    PrivacyPanel.Position = UDim2.new(1, -278, 0, 34)
    PrivacyPanel.BackgroundColor3 = HubTheme.panelBg
    PrivacyPanel.BorderSizePixel = 0
    PrivacyPanel.Visible = false
    PrivacyPanel.ZIndex = 80
    PrivacyPanel.Parent = WindowFrame
    Instance.new("UICorner", PrivacyPanel).CornerRadius = UDim.new(0, 8)
    local panelStroke = Instance.new("UIStroke", PrivacyPanel)
    panelStroke.Color = Color3.fromRGB(78, 80, 96)
    panelStroke.Transparency = 0.25
    local pad = Instance.new("UIPadding", PrivacyPanel)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
    local list = Instance.new("UIListLayout", PrivacyPanel)
    list.Padding = UDim.new(0, 8)
    list.SortOrder = Enum.SortOrder.LayoutOrder

    local function newLabel(parent, text, size, color, font)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextSize = size
        l.TextColor3 = color
        l.Font = font
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.ZIndex = 82
        l.Parent = parent
        return l
    end

    local heading = newLabel(PrivacyPanel, "Privacy", 14, HubTheme.text, HubTheme.fontBold)
    heading.Size = UDim2.new(1, 0, 0, 18)
    heading.LayoutOrder = 0

    local OFF_COLOR = Color3.fromRGB(58, 60, 72)
    local function makeRow(order, labelText)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.LayoutOrder = order
        row.ZIndex = 81
        row.Parent = PrivacyPanel
        local label = newLabel(row, labelText, 13, HubTheme.text, HubTheme.font)
        label.Size = UDim2.new(1, -110, 1, 0)
        return row
    end

    local function makeToggle(order, labelText, key, onMessage, offMessage)
        local row = makeRow(order, labelText)
        local switch = Instance.new("TextButton")
        switch.Size = UDim2.new(0, 40, 0, 20)
        switch.Position = UDim2.new(1, -40, 0.5, -10)
        switch.Text = ""
        switch.AutoButtonColor = false
        switch.BorderSizePixel = 0
        switch.ZIndex = 82
        switch.Parent = row
        Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 16, 0, 16)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.ZIndex = 83
        knob.Parent = switch
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
        local function paint(animate)
            local on = PrivS[key] == true
            local goal = {BackgroundColor3 = on and HubTheme.accent or OFF_COLOR}
            local knobGoal = {Position = on and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}
            if animate then
                TweenService:Create(switch, TweenInfo.new(0.15), goal):Play()
                TweenService:Create(knob, TweenInfo.new(0.15), knobGoal):Play()
            else
                switch.BackgroundColor3 = goal.BackgroundColor3
                knob.Position = knobGoal.Position
            end
        end
        paint(false)
        switch.MouseButton1Click:Connect(function()
            PrivS[key] = not (PrivS[key] == true)
            paint(true)
            applyPrivacy()
            if PrivS[key] then
                showToast(type(onMessage) == "function" and onMessage() or onMessage, HubTheme.accent)
            else
                showToast(offMessage, HubTheme.accent)
            end
        end)
    end

    makeToggle(1, "Hide my username", "NetworkHideUsername",
        function() return "Ahora apareces como " .. privAlias() end, "Vuelves a aparecer con tu nombre")
    makeToggle(2, "Hide my executor", "NetworkHideExecutor",
        "Tu executor ahora aparece como Hidden", "Tu executor vuelve a ser visible")

    -- Shared activity: Kept in history / Not saved
    do
        local row = makeRow(3, "Shared activity")
        local valueBtn = Instance.new("TextButton")
        valueBtn.Size = UDim2.new(0, 104, 0, 22)
        valueBtn.Position = UDim2.new(1, -104, 0.5, -11)
        valueBtn.BackgroundColor3 = OFF_COLOR
        valueBtn.BorderSizePixel = 0
        valueBtn.AutoButtonColor = false
        valueBtn.Font = HubTheme.fontBold
        valueBtn.TextSize = 12
        valueBtn.ZIndex = 82
        valueBtn.Parent = row
        Instance.new("UICorner", valueBtn).CornerRadius = UDim.new(0, 6)
        local function paintValue()
            local kept = PrivS.NetworkKeepHistory ~= false
            valueBtn.Text = kept and "Kept in history" or "Not saved"
            valueBtn.TextColor3 = kept and HubTheme.text or HubTheme.textMuted
        end
        paintValue()
        valueBtn.MouseButton1Click:Connect(function()
            PrivS.NetworkKeepHistory = not (PrivS.NetworkKeepHistory ~= false)
            paintValue()
            applyPrivacy()
            showToast(PrivS.NetworkKeepHistory and "Tu actividad se guarda en el historial"
                or "Tu actividad ya no se guarda en el historial (lo anterior no se borra)", HubTheme.accent)
        end)
    end

    makeToggle(4, "Hide game", "NetworkHideGame",
        "El juego y el lugar ahora aparecen como Hidden", "El juego vuelve a ser visible")

    local note = newLabel(PrivacyPanel, "Se aplica al instante. Tu entrada anterior en la lista desaparece sola en cuanto caduca.",
        11, HubTheme.textDim, HubTheme.font)
    note.Size = UDim2.new(1, 0, 0, 0)
    note.AutomaticSize = Enum.AutomaticSize.Y
    note.TextWrapped = true
    note.LayoutOrder = 5

    GearBtn.MouseButton1Click:Connect(function()
        PrivacyPanel.Visible = not PrivacyPanel.Visible
    end)
end

function Net.history()
    if Net.historyBusy or not Net.visible() or currentTab~="history" then return end
    Net.historyBusy=true
    Net.spawn(function()
        if ENABLE_REMOTE_HISTORY and os.clock()>=Net.nextHistory then
            Net.nextHistory=os.clock()+60
            local result=Net.call("GET","executor_history?select=user_id,username,executor,current_game,logged_at&order=logged_at.desc&limit=50")
            if result then cachedHistoryData=result end
        elseif not ENABLE_REMOTE_HISTORY then
            cachedHistoryData={}
            local active={}
            for _,user in ipairs(Net.online) do
                if user.username then active[user.username]=user end
            end
            for name,counts in pairs(userExecutorsHistory) do
                for executor,count in pairs(counts) do
                    local user=active[name]
                    table.insert(cachedHistoryData,{username=name,user_id=cachedUserIds[name] or (user and user.user_id),
                        executor=executor,count=count,current_game=user and user.current_game,logged_at=user and user.updated_at})
                end
            end
            table.sort(cachedHistoryData,function(a,b)
                if a.username==b.username then return a.executor<b.executor end
                return a.username<b.username
            end)
        end
        Net.historyBusy=false
        if running and WindowFrame.Visible and currentTab=="history" then refreshHistoryUI(cachedHistoryData,cachedUsersData) end
    end)
end

-- Traduce el motivo tecnico de Net.call a algo que se entienda, y avisa en pantalla (antes fallaba en silencio).
function Net.explain(reason)
    reason = tostring(reason or "")
    local code = tonumber(reason:match("HTTP (%d+)"))
    if code == 400 then return "Mensaje rechazado por Supabase (maximo 300 caracteres o formato invalido)"
    elseif code == 401 or code == 403 then return "Supabase rechazo el permiso: revisa la clave y ejecuta Supabase/supabase_setup.sql"
    elseif code == 404 then return "Falta la tabla del chat en Supabase: ejecuta Supabase/supabase_setup.sql"
    elseif code == 402 then return "Supabase sin cuota o proyecto pausado (Dashboard > Restore project)"
    elseif code == 429 then return "Demasiadas peticiones, espera un momento"
    elseif code and code >= 500 then return "Supabase no responde (HTTP " .. code .. ")"
    elseif reason == "transport failure" then return "Sin respuesta: tu executor bloquea HTTP a supabase.co o no hay internet"
    elseif reason == "retry later" then return "Reintentando la conexion, prueba de nuevo en unos segundos"
    end
    return "Error del chat: " .. reason
end
local lastErrorToastAt = -math.huge
function Net.reportError(reason)
    if reason == "closed" then return end
    if os.clock() - lastErrorToastAt < 20 then return end
    lastErrorToastAt = os.clock()
    showToast(Net.explain(reason), HubTheme.red)
end

sendChatMessage = function(text)
    if not running or not Net.channel() then return end
    if activeReply and activeReply.username then
        text = string.format("[reply:@%s:%s] %s", activeReply.username, activeReply.snippet, text)
        cancelReplying()
    end
    local cleanMsg = clipForDb(sanitizeText(text))
    if cleanMsg == "" then return end
    if tick() - lastChatTime < 0.6 then
        showToast("Sending too fast, please wait...", HubTheme.red)
        return
    end
    lastChatTime = tick()

    if string.sub(cleanMsg, 1, 3) == "/e " then
        pcall(function() Players:Chat(cleanMsg) end)
    end

    local targetPayload = { username = Username, message = cleanMsg }
    if currentTab == "server" then targetPayload.job_id = JobId end

    local channel=currentTab
    Net.blocked.executor_chat=nil -- una accion manual reintenta ya, sin esperar el backoff
    Net.spawn(function()
        local ok,reason=Net.call("POST","executor_chat",targetPayload,"return=minimal")
        if not running then return end
        if not ok then showToast(Net.explain(reason),HubTheme.red)
        elseif channel==currentTab then fetchChat(true) end
    end)
end

function Net.visible()
    return running and WindowFrame.Visible and BodyFrame.Visible and ScreenGui.Enabled
end

-- Incremental chat, with one independent cursor per channel.
fetchChat = function(force)
    local channel=Net.channel()
    if not channel or not Net.visible() then return end
    if not force and os.clock()<(channel.nextPoll or 0) then return end
    if isFetchingChat then
        if force then Net.queuedChatRefresh=true end
        return
    end
    local name=currentTab
    channel.nextPoll=os.clock()+3
    isFetchingChat=true
    Net.spawn(function()
        local ok=pcall(function()
            local filter=name=="global" and "job_id=is.null" or "job_id=eq."..HttpService:UrlEncode(JobId)
            local order=channel.lastChatId and ("&id=gt."..channel.lastChatId.."&order=id.asc") or "&order=id.desc"
            local batch,failWhy=Net.call("GET","executor_chat?select=id,username,message,created_at&"..filter..order.."&limit=25")
            if not batch then
                if failWhy and failWhy~="retry later" then Net.reportError(failWhy) end
                return
            end
            if #batch==0 or not running then return end
            local initial=not channel.lastChatId
            for i=1,#batch do
                local msg=batch[initial and #batch+1-i or i]
                local id=tonumber(msg.id)
                if id and id>(channel.lastChatId or -1) and type(msg.message)=="string" then
                    channel.lastChatId=id
                    table.insert(channel.messages,msg)
                end
            end
            while #channel.messages>150 do table.remove(channel.messages,1) end
            if name==currentTab and Net.visible() then refreshChatUI(channel.messages,cachedAdminPool) end
        end)
        isFetchingChat=false
        if not ok and running then warn("[ChatHub] Invalid chat response") end
        if Net.queuedChatRefresh then
            Net.queuedChatRefresh=false
            task.defer(fetchChat,true)
        end
    end)
end

-- Directory snapshots contain data only. Never run commands from a response.
Net.columns="user_id,username,executor,is_admin,is_sub_admin,current_game,job_id,place_id,updated_at"
function Net.onlineUsers()
    -- Tolerancia de 180 s (la presencia se reescribe cada 30 s): una peticion fallida o un retraso no debe
    -- hacer desaparecer la etiqueta. El tag solo existe si el jugador sigue en el servidor, asi que no hay "fantasmas".
    local result={}
    for _,u in ipairs(Net.online) do
        local t=parseIsoToUnix(u.updated_at)
        if t~=0 and math.abs(os.time()-t)<=180 then table.insert(result,table.clone(u)) end
    end
    return result
end
_G.ChatHub_GetOnlineUsers=Net.onlineUsers
if VH then VH.getCachedNetworkUsers=Net.onlineUsers end

function Net.searchFilter(q)
    local safe=q:gsub("[%c%%%*(),%.:;\\\"]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
    if safe=="" then return nil end
    local term="ilike.*"..HttpService:UrlEncode((safe:gsub("_","\\_"))).."*"
    return "&or=(username."..term..",current_game."..term..",executor."..term..")&limit=20"
end

function Net.page(query,offline)
    local base="executor_sync?select="..Net.columns.."&order=updated_at.desc,user_id.asc"
    if query~="" then
        local filter=Net.searchFilter(query)
        if not filter then return {} end
        return Net.call("GET",base..filter)
    end
    local cutoff=HttpService:UrlEncode(os.date("!%Y-%m-%dT%H:%M:%SZ",os.time()-90))
    if offline then
        Net.offlineCutoff=Net.offlineCutoff or cutoff
        return Net.call("GET",base.."&updated_at=lt."..Net.offlineCutoff.."&limit=25&offset="..Net.offlineOffset)
    end
    if USE_SECURE_RPC then
        local result,err=Net.call("POST","rpc/get_network_snapshot",{p_username=Username})
        if not result then return nil,err end
        local snap=result[1] or result
        if type(snap.online_users)~="table" then return nil,"invalid snapshot" end
        Net.total,Net.onlineCount=tonumber(snap.total_count),tonumber(snap.online_count)
        return snap.online_users
    end
    local rows,reason,headers=Net.call("GET",base.."&updated_at=gte."..cutoff.."&limit=200",nil,"count=exact")
    if not rows then return nil,reason end
    local range=headers["Content-Range"] or headers["content-range"] or ""
    Net.onlineCount=tonumber(range:match("/(%d+)$")) or #rows
    if os.clock()>=Net.nextCount then
        local n=Net.call("POST","rpc/nx_user_count",{})
        local function extractCount(v)
            if type(v)=="number" then return v end
            if type(v)=="string" then return tonumber(v) end
            if type(v)=="table" then
                local row=v[1]
                if row==nil then row=v end
                if type(row)=="number" then return row end
                if type(row)=="table" then
                    for _,val in pairs(row) do
                        local num=tonumber(val)
                        if num then return num end
                    end
                end
            end
            return nil
        end
        local total=extractCount(n)
        if not total and n ~= nil and not Net.nxCountShapeWarned then
            -- Si esto sigue sin funcionar, este aviso en la consola (F9) dice
            -- exactamente que forma tiene la respuesta, para ajustar la lectura.
            Net.nxCountShapeWarned=true
            local ok,dump=pcall(HttpService.JSONEncode,HttpService,n)
            warn("[ChatHub] nx_user_count respondio algo que no se pudo leer como numero: "..tostring(ok and dump or type(n)))
        end
        if total then
            Net.total=total
            Net.nextCount=os.clock()+60
        else
            -- Si fallo (red, rate limit, etc.) no se espera el minuto completo: se reintenta
            -- pronto para no dejar el "Total" pegado en "-" mas tiempo del necesario.
            Net.nextCount=os.clock()+8
        end
    end
    return rows
end

function Net.publish(rows,query,offline)
    for _,u in ipairs(rows) do
        if type(u)~="table" or type(u.username)~="string" or u.username=="" then return end
    end
    if query~="" then
        Net.results=rows
    elseif offline then
        Net.offlineOffset+=#rows
        Net.offlineDone=#rows<25
        for _,u in ipairs(rows) do table.insert(Net.offline,u) end
    else
        Net.online=rows
        local previous=cachedUserExecutors
        cachedAdminPool={}
        IsAdmin,IsSubAdmin=false,false
        local dirty=false
        for _,u in ipairs(rows) do
            local ex=sanitizeExecutor(u.executor)
            if ex and ex~=previous[u.username] then trackUserExecutor(u.username,ex); dirty=true end
            cachedUserExecutors[u.username]=ex
            if u.user_id then cachedUserIds[u.username]=u.user_id end
            if u.is_admin==true or u.is_sub_admin==true then cachedAdminPool[u.username]=true end
            if tostring(u.user_id)==tostring(UserId) then IsAdmin,IsSubAdmin=u.is_admin==true,u.is_sub_admin==true end
        end
        if dirty then saveLocalExecHistory() end
        local showAdmin=(IsAdmin or IsSubAdmin) and ADMIN_KEY~=""
        ChannelExecPanel.Visible,CatAdmin.Visible=showAdmin,showAdmin
        if VH and VH.forceRefreshNetworkUsers then pcall(VH.forceRefreshNetworkUsers) end
    end
    local merged=table.clone(Net.online)
    local seen={}
    for _,u in ipairs(merged) do seen[u.username]=true end
    for _,u in ipairs(Net.offline) do
        if not seen[u.username] then
            seen[u.username]=true
            table.insert(merged,u)
        end
    end
    cachedUsersData=merged
    if currentTab=="users" and WindowFrame.Visible then
        refreshUIList(((query~="" or searchQuery~="") and Net.results) or merged)
    else pendingUsersRedraw=true end
end

fetchUsers = function(force,offline,background)
    -- background=true: refresco de presencia que NO depende de la ventana (alimenta las etiquetas de la cabeza).
    -- Antes esta funcion salia siempre que el chat estuviera cerrado o en otra pestana, asi que la lista de
    -- usuarios online envejecia (>90 s = "offline") y las etiquetas desaparecian hasta abrir la pestana Users.
    if not background and (not Net.visible() or currentTab~="users" or Net.searchPending) then return end
    if background then offline=false end
    if offline and Net.offlineBusy then return end
    if isFetchingUsers then
        if force then Net.queuedUsersRefresh=true end
        if offline then Net.queuedOffline=true end
        return
    end
    local query,version=searchQuery,Net.searchVersion
    if background then query="" end
    if query~="" and not force then return end
    if offline and (query~="" or Net.offlineDone) then return end
    if query=="" and not offline then Net.nextUsers=os.clock()+28 end
    isFetchingUsers=true
    Net.offlineBusy=offline==true
    Net.spawn(function()
        local ok=pcall(function()
            local rows,reason=Net.page(query,offline)
            if not running or version~=Net.searchVersion then return end
            if rows then Net.publish(rows,query,offline)
            elseif currentTab=="users" and WindowFrame.Visible then
                OnlineCounterText.Text="Cached  /  "..tostring(reason)
                pendingUsersRedraw=true
            end
        end)
        isFetchingUsers=false
        Net.offlineBusy=false
        if not ok and running then warn("[ChatHub] Directory update failed") end
        if Net.queuedUsersRefresh or Net.queuedOffline then
            local nextOffline=Net.queuedOffline and query==searchQuery
            Net.queuedUsersRefresh,Net.queuedOffline=false,false
            task.defer(fetchUsers,true,nextOffline,background)
        end
    end)
end

fetchData = function()
    fetchChat(true)
    fetchUsers(true)
end

handleSendMessage = function()
    local text = TextBox.Text
    if text and text:match("%S") then
        TextBox.Text = ""
        -- ";fly", ";ws 50"... ejecuta un comando de la Command Bar en vez de enviarlo al chat global
        local cmd = text:match("^%s*;(%a.*)$")
        if cmd then
            local bar = VH and VH.CommandBar
            if bar and bar.execute then
                task.spawn(bar.execute, cmd)
                showToast("Command: " .. cmd, HubTheme.accent)
            else
                showToast("Command Bar is not loaded", HubTheme.red)
            end
            return
        end
        sendChatMessage(text)
    end
end

SendBtn.MouseButton1Click:Connect(function()
    handleSendMessage()
end)

-- This client has no remote execution or forced player actions.
for _,button in ipairs({BringBtn,TeleportToMeBtn,RemoteKillBtn,RemoteExplodeBtn,RemoteExecuteCodeBtn}) do
    button.AutoButtonColor=false
    button.TextTransparency=0.45
    button.Activated:Connect(function() showToast("Remote actions are disabled", HubTheme.red) end)
end

local bindPointer = (VH and VH.UI and VH.UI.bindPointer) or function(handle, service, begin, move, finish)
    local owner, motion, release, blur
    local function stop(cancelled)
        if not owner then return end
        owner = nil
        motion:Disconnect()
        release:Disconnect()
        blur:Disconnect()
        if finish then finish(cancelled) end
    end
    handle.Destroying:Connect(function() stop(true) end)
    handle.InputBegan:Connect(function(input)
        local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
        if owner or (not mouse and input.UserInputType ~= Enum.UserInputType.Touch) then return end
        owner = input
        local origin = input.Position
        motion = service.InputChanged:Connect(function(nextInput)
            if owner ~= input then return end
            if (mouse and nextInput.UserInputType == Enum.UserInputType.MouseMovement)
                or (not mouse and nextInput == input) then
                move(nextInput, nextInput.Position - origin)
            end
        end)
        release = service.InputEnded:Connect(function(ended)
            if owner == input and (ended == input or (mouse and ended.UserInputType == input.UserInputType)) then
                stop(ended.UserInputState == Enum.UserInputState.Cancel)
            end
        end)
        blur = service.WindowFocusReleased:Connect(function() stop(true) end)
        begin(input)
    end)
end

do
    local startPos
    bindPointer(TitleBar, UserInputService, function()
        startPos = WindowFrame.Position
    end, function(_, delta)
        WindowFrame.Position = startPos + UDim2.fromOffset(delta.X, delta.Y)
    end)
end

local visibilityTween
local requestedVisible = WindowFrame.Visible
local function setVisible(visible, onDone)
    requestedVisible = visible
    if Net.onVisible then pcall(Net.onVisible, visible) end
    if visibilityTween then
        local old = visibilityTween
        visibilityTween = nil
        old:Cancel()
    end
    local function finish()
        WindowFrame.Visible = visible
        animScale.Scale = 1
        if onDone then onDone() end
    end
    if not motionEnabled() or (not visible and not WindowFrame.Visible) then
        finish()
        return
    end
    if not WindowFrame.Visible then animScale.Scale = 0.96 end
    WindowFrame.Visible = true
    local tween = TweenService:Create(animScale,
        TweenInfo.new(visible and 0.23 or 0.14, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        {Scale = visible and 1 or 0.96})
    visibilityTween = tween
    tween.Completed:Once(function(status)
        if visibilityTween ~= tween or status ~= Enum.PlaybackState.Completed then return end
        visibilityTween = nil
        finish()
    end)
    tween:Play()
end

local function animateOpen() setVisible(true) end
local function animateClose(onDone) setVisible(false, onDone) end

-- Boton flotante "-" / "+" (solo movil): oculta o muestra la ventana del chat sin cerrar el modulo.
do
    if Net.mobile then
        local btn = Instance.new("TextButton")
        btn.Name = "ChatToggle"
        btn.Size = UDim2.fromOffset(36, 36)
        btn.Position = UDim2.new(1, -56, 0.5, -18)
        btn.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
        btn.BackgroundTransparency = 0.1
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 26
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = requestedVisible and "-" or "+"
        btn.ZIndex = 100
        btn.Visible = true
        btn.Parent = ScreenGui
        Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
        local st = Instance.new("UIStroke", btn)
        st.Color = HubTheme.accent or Color3.fromRGB(141, 47, 196)
        st.Thickness = 1.4
        Net.toggleBtn = btn

        Net.onVisible = function(visible)
            if btn.Parent then btn.Text = visible and "-" or "+" end
        end

        local startPos, moved = nil, 0
        bindPointer(btn, UserInputService, function()
            startPos = btn.Position
            moved = 0
        end, function(_, delta)
            moved = math.max(moved, math.abs(delta.X) + math.abs(delta.Y))
            if moved < 8 then return end
            local cam = workspace.CurrentCamera
            local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
            local nx = startPos.X.Offset + delta.X
            local ny = startPos.Y.Offset + delta.Y
            -- se mantiene dentro de la pantalla
            local ax = startPos.X.Scale * vp.X + nx
            local ay = startPos.Y.Scale * vp.Y + ny
            nx = nx + (math.clamp(ax, 4, vp.X - 40) - ax)
            ny = ny + (math.clamp(ay, 4, vp.Y - 40) - ay)
            btn.Position = UDim2.new(startPos.X.Scale, nx, startPos.Y.Scale, ny)
        end, function(cancelled)
            if cancelled or moved >= 8 then return end
            setVisible(not requestedVisible)
        end)
    end
end
local shortcut = UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.RightControl or input.KeyCode == Enum.KeyCode.Insert then
        setVisible(not requestedVisible)
    end
end)
ScreenGui.Destroying:Connect(function() shortcut:Disconnect() end)

SoundBtn.MouseButton1Click:Connect(function()
    soundEnabled = not soundEnabled
    SoundBtn.Text = soundEnabled and "🔊" or "🔇"
    showToast(soundEnabled and "Chat sounds enabled" or "Chat sounds muted", Color3.fromRGB(148, 155, 164))
end)

do
    local lastUnminimizedSize = WindowFrame.Size
    local resizing = false
    local sizeTween
    local startSize = Vector2.zero
    local minimized = false

    local function colorResizeDots(col, trans)
        for _, ch in ipairs(ResizeHandle:GetChildren()) do
            if ch:IsA("Frame") then
                ch.BackgroundColor3 = col
                ch.BackgroundTransparency = trans
            end
        end
    end

    ResizeHandle.MouseEnter:Connect(function()
        colorResizeDots(HubTheme.accent, 0)
    end)
    ResizeHandle.MouseLeave:Connect(function()
        if not resizing then
            colorResizeDots(Color3.fromRGB(120, 125, 134), 0.2)
        end
    end)

    bindPointer(ResizeHandle, UserInputService, function()
        resizing = not minimized
        if not resizing then return end
        startSize = Vector2.new(WindowFrame.Size.X.Offset, WindowFrame.Size.Y.Offset)
        colorResizeDots(HubTheme.accent, 0)
    end, function(_, delta)
        if not resizing or minimized then return end
        local width = math.clamp(startSize.X + delta.X, Net.minW or 480, 1920)
        local height = math.clamp(startSize.Y + delta.Y, Net.minH or 320, 1080)
        WindowFrame.Size = UDim2.fromOffset(width, height)
        lastUnminimizedSize = WindowFrame.Size
    end, function()
        resizing = false
        colorResizeDots(Color3.fromRGB(120, 125, 134), 0.2)
    end)

    MinBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        MinBtn.Text = minimized and "+" or "-"
        for _, name in ipairs({"FillL", "FillR"}) do
            local fill = TitleBar:FindFirstChild(name)
            if fill then fill.Visible = not minimized end
        end

        if sizeTween then sizeTween:Cancel() end
        resizing = false
        BodyFrame.Visible = false
        ResizeHandle.Visible = false
        local target = minimized and UDim2.fromOffset(lastUnminimizedSize.X.Offset, 28) or lastUnminimizedSize
        local function finish()
            BodyFrame.Visible = not minimized
            ResizeHandle.Visible = not minimized
        end
        if not motionEnabled() then
            WindowFrame.Size = target
            finish()
            return
        end
        sizeTween = TweenService:Create(WindowFrame,
            TweenInfo.new(0.21, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = target})
        sizeTween.Completed:Once(function(status)
            if status == Enum.PlaybackState.Completed then finish() end
        end)
        sizeTween:Play()
    end)
end

SpectateStopBtn.MouseButton1Click:Connect(function()
    stopSpectate()
    SpectateHud.Visible = false
    showToast("Stopped spectating", HubTheme.red)
end)

local function cleanupSelf(skipGui)
    if not running then return end
    running=false
    for thread in pairs(Net.jobs) do
        if thread~=coroutine.running() then pcall(task.cancel,thread) end
    end
    table.clear(Net.jobs)
    if Net.themeList then
        local index=table.find(Net.themeList,Net.themeHandler)
        if index then table.remove(Net.themeList,index) end
    end
    if _G.ChatHub_GetOnlineUsers==Net.onlineUsers then _G.ChatHub_GetOnlineUsers=nil end
    if VH and VH.getCachedNetworkUsers==Net.onlineUsers then
        VH.getCachedNetworkUsers=nil
        if VH.clearNetworkTags then pcall(VH.clearNetworkTags) end
    end
    _G.ChatHub_Send = nil
    _G.ChatHub_SetMirror = nil
    _G.ChatHub_ApplyPrivacy = nil
    Net.mirrorCb = nil
    _G.ChatHub_Cleanup=nil
    _G.ChatHub_Running = false
    _G.ChatHub_Loaded = false
    _G.ChatHub_SetVisible = nil
    _G.ChatHub_Window = nil
    _G.ChatHub_ScreenGui = nil
    stopSpectate()
    pcall(function() if SpectateHud and SpectateHud.Parent then SpectateHud:Destroy() end end)
    pcall(function() if not skipGui and ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end end)
end
_G.ChatHub_Cleanup = cleanupSelf
ScreenGui.Destroying:Connect(function() if running then cleanupSelf(true) end end)

_G.ChatHub_SetVisible = function(vis)
    if Net.toggleBtn and Net.toggleBtn.Parent then Net.toggleBtn.Visible = vis and true or false end
    if WindowFrame and WindowFrame.Parent then
        if vis then
            animateOpen()
        else
            animateClose()
        end
    end
end
_G.ChatHub_Window = WindowFrame
_G.ChatHub_ScreenGui = ScreenGui

CloseBtn.MouseButton1Click:Connect(function()
    if Net.toggleBtn and Net.toggleBtn.Parent then Net.toggleBtn.Visible = false end
    animateClose(function()
        if VH and VH.State and VH.State.S then
            VH.State.S.NetworkChat = false
            if VH.UI and VH.UI.moduleLabels and VH.UI.moduleLabels["Network Chat Hub"] then
                VH.UI.moduleLabels["Network Chat Hub"].TextColor3 = Color3.fromRGB(200, 200, 200)
            end
        end
        showToast("Chat Room hidden (Press R-Ctrl or Insert)", Color3.fromRGB(148, 155, 164))
    end)
end)

function Net.refreshVisibleTab()
    if Net.visible() then
        if currentTab == "users" then
            if pendingUsersRedraw or lastUsersSignature == "" then
                refreshUIList(searchQuery~="" and Net.results or cachedUsersData)
            end
            if fetchUsers then fetchUsers(true) end
        elseif currentTab == "server" or currentTab == "global" then
            Net.blocked.executor_chat = nil -- al abrir/cambiar de pestana se reintenta aunque hubiera un fallo previo
            refreshChatUI(Net.channel().messages, cachedAdminPool)
            if fetchChat then fetchChat(true) end
        elseif currentTab == "history" then
            if Net.history then Net.history() end
        end
    end
end
WindowFrame:GetPropertyChangedSignal("Visible"):Connect(Net.refreshVisibleTab)
BodyFrame:GetPropertyChangedSignal("Visible"):Connect(Net.refreshVisibleTab)
ScreenGui:GetPropertyChangedSignal("Enabled"):Connect(Net.refreshVisibleTab)

-- ============================================================================
-- Puente con el chat de Roblox (usado por Modules/Misc/ChatBridge.lua)
--   _G.ChatHub_Send(texto)        -> envia al chat global
--   _G.ChatHub_SetMirror(cb|nil)  -> cb(msg) por cada mensaje global NUEVO (aunque la ventana este cerrada)
-- ============================================================================
_G.ChatHub_Send = function(text)
    if not running or type(text) ~= "string" then return false, "hub" end
    -- Siempre al chat GLOBAL, sin importar en que pestana este el menu (users, server, history...)
    local clean = clipForDb(sanitizeText(text))
    if clean == "" then return false, "mensaje vacio" end
    if tick() - lastChatTime < 0.6 then return false, "muy rapido, espera un momento" end
    lastChatTime = tick()
    Net.blocked.executor_chat = nil
    Net.spawn(function()
        local ok, reason = Net.call("POST", "executor_chat", { username = Username, message = clean }, "return=minimal")
        if not running then return end
        if not ok then
            showToast(Net.explain(reason), HubTheme.red)
        elseif currentTab == "global" then
            fetchChat(true)
        end
    end)
    return true
end
_G.ChatHub_SetMirror = function(cb)
    Net.mirrorCb = cb
end
Net.spawn(function()
    local lastId
    while running do
        local cb = Net.mirrorCb
        if cb then
            local order = lastId and ("&id=gt." .. lastId .. "&order=id.asc") or "&order=id.desc"
            local batch = Net.call("GET", "executor_chat?select=id,username,message,created_at&job_id=is.null" .. order .. "&limit=20")
            if type(batch) == "table" then
                if #batch == 0 then
                    lastId = lastId or 0
                elseif not lastId then
                    for _, m in ipairs(batch) do
                        local id = tonumber(m.id)
                        if id and id > (lastId or -1) then lastId = id end
                    end
                else
                    for _, m in ipairs(batch) do
                        local id = tonumber(m.id)
                        if id and id > lastId then
                            lastId = id
                            if m.username ~= Username and type(m.message) == "string" then
                                pcall(cb, { username = m.username, message = sanitizeText(m.message), created_at = m.created_at })
                            end
                        end
                    end
                end
            end
        else
            lastId = nil
        end
        task.wait(4)
    end
end)

-- Refresco de presencia en segundo plano: antes la lista de usuarios (de la que dependen las
-- etiquetas sobre la cabeza) SOLO se actualizaba con la ventana de chat abierta en la pestana
-- "Users". Por eso la etiqueta de otros jugadores tardaba en salir o no salia hasta abrir el chat.
-- Ahora se refresca sola cada 15s pase lo que pase con la ventana.
Net.spawn(function()
    task.wait(3)
    if running then fetchUsers(true,false,true) end      -- primera carga rapida, sin esperar 15 s
    while running do
        task.wait(12)
        if _G.NexOsChatHubGen ~= myChatHubGen then cleanupSelf(false); return end
        if not (Net.visible() and currentTab=="users" and searchQuery=="") then
            fetchUsers(true,false,true)
        end
    end
end)
Net.spawn(function()
    local ok,info=pcall(function() return MarketplaceService:GetProductInfo(PlaceId) end)
    if not running then return end
    if ok and info and info.Name then gameName=info.Name end
    Net.gameResolved=true
end)
Net.spawn(function()
    local deadline=os.clock()+3
    while running and not Net.gameResolved and os.clock()<deadline do task.wait(0.1) end
    if not running then return end
    if ENABLE_REMOTE_HISTORY and PrivS.NetworkKeepHistory ~= false then
        local hideGame = PrivS.NetworkHideGame == true
        Net.call("POST","executor_history",{user_id=netUserId(),username=Username,
            executor=PrivS.NetworkHideExecutor == true and "Hidden" or myExecutor,
            current_game=hideGame and "Hidden" or gameName,place_id=hideGame and 0 or PlaceId,job_id=JobId},"return=minimal")
    end
    while running do
        if _G.NexOsChatHubGen ~= myChatHubGen then cleanupSelf(false); return end
        updatePresence()
        task.wait(30)
    end
end)
Net.spawn(function()
    while running do
        if _G.NexOsChatHubGen ~= myChatHubGen then cleanupSelf(false); return end
        if Net.visible() then
            if Net.channel() then fetchChat(false)
            elseif currentTab=="users" and os.clock()>=(Net.nextUsers or 0) then
                fetchUsers(false)
            end
        end
        task.wait(4)
    end
end)

local function syncWithNexOsTheme()
    local currentVH = _G.VoidHub
    local curS = currentVH and currentVH.State and currentVH.State.S
    local c1 = currentVH and currentVH.State and currentVH.State.currentThemeColor
    local c2 = (currentVH and currentVH.State and currentVH.State.currentThemeGradientColor) or c1

    if not c1 or (c1.R == 0 and c1.G == 0 and c1.B == 0) then
        if currentVH and currentVH.UI and currentVH.UI.themeColors then
            c1 = currentVH.UI.themeColors["Red"] or currentVH.UI.themeColors["Galaxy"] or Color3.fromRGB(218, 38, 38)
            c2 = c1
        else
            c1 = HubTheme.accent or Color3.fromRGB(218, 38, 38)
            c2 = HubTheme.accentGradient or Color3.fromRGB(180, 28, 28)
        end
    end

    HubTheme.accent = c1
    HubTheme.accentGradient = c2

    -- 1.1 Sidebar active accent & Carbon visibility / transparency sync
    for _, b in ipairs({ ChannelUsers, ChannelServerChat, ChannelGlobalChat, ChannelHistory, ChannelExecPanel }) do
        local acc = b and b:FindFirstChild("TabAccent")
        if acc and acc.Visible then
            acc.BackgroundColor3 = c1
            local ico = b:FindFirstChild("TabIcon"); if ico then ico.ImageColor3 = c1 end
        end
    end
    for _, sf in ipairs(CUI.scrollBars) do
        if sf and sf.Parent then sf.ScrollBarImageColor3 = c1 end
    end
    local showCarb = (not curS) or (curS.PanelCarbonBg ~= false)
    local isGlass = curS and curS.UITransparencyMode == "See-Through"
    local carbTint = (currentVH and currentVH.UI and currentVH.UI.getCarbonTintColor) and currentVH.UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
    if WindowFrame and WindowFrame.Parent then
        WindowFrame.BackgroundTransparency = isGlass and (showCarb and 0.14 or 0.24) or 0
    end
    for _, img in ipairs(CUI.carbonTargets) do
        if img and img.Parent then
            img.Visible = showCarb and (img.Image ~= "")
            img.ImageTransparency = isGlass and 0.24 or 0.03
            img.ImageColor3 = carbTint
        end
    end
    if ScreenGui then
        CUI.refreshOutlines(curS)
    end

    -- 2. Keep Send button green
    if SendBtn and SendBtn.Parent then
        SendBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
        local sg = SendBtn:FindFirstChild("SendGradient")
        if sg then
            sg.Color = ColorSequence.new(Color3.fromRGB(46, 204, 113), Color3.fromRGB(28, 155, 86))
        end
    end

    -- 2.1 Reply preview accent bar
    if replyAccentBar and replyAccentBar.Parent then
        replyAccentBar.BackgroundColor3 = c1
    end

    -- 3. Resize Handle
    if ResizeHandle and ResizeHandle.Parent then
        for _, ch in ipairs(ResizeHandle:GetChildren()) do
            if ch:IsA("Frame") then ch.BackgroundColor3 = c1 end
        end
    end

    -- 4. Spectate HUD
    if SpectateHud and SpectateHud.Parent then
        local st = SpectateHud:FindFirstChildOfClass("UIStroke")
        if st then st.Color = c1 end
    end

    local current=({users=ChannelUsers,global=ChannelGlobalChat,server=ChannelServerChat,history=ChannelHistory,exec=ChannelExecPanel})[currentTab]
    local accent=current and current:FindFirstChild("TabAccent")
    if accent then accent.BackgroundColor3=c1 end

    return true
end

pcall(function()
    local currentVH = _G.VoidHub
    if currentVH and currentVH.UI and type(currentVH.UI.themeToggles) == "table" then
        Net.themeList=currentVH.UI.themeToggles
        Net.themeHandler=function()
            if running then pcall(syncWithNexOsTheme) end
        end
        table.insert(Net.themeList,Net.themeHandler)
    end
end)

Net.spawn(function()
    local lastSig = ""
    while running do
        task.wait(0.25)
        if running then
            local currentVH = _G.VoidHub
            local st = currentVH and currentVH.State
            local curS = st and st.S
            local c = st and st.currentThemeColor
            local carbTint = (currentVH and currentVH.UI and currentVH.UI.getCarbonTintColor) and currentVH.UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
            local sig = tostring(c) .. "|" .. tostring(carbTint) .. "|" .. tostring((not curS) or (curS.PanelCarbonBg ~= false)) .. "|" .. tostring(curS and curS.UITransparencyMode or "Classic") .. "|" .. tostring(curS and curS.UITextOutlineMode or "Black Outline")
            if sig ~= lastSig then
                lastSig = sig
                pcall(syncWithNexOsTheme)
            end
        end
    end
end)

pcall(syncWithNexOsTheme)

_G.ChatHub_Loaded = true
