local VH = _G.VoidHub or {}
local Config = {}

local Services = VH.Services or {
    HttpService = game:GetService("HttpService")
}
local State = VH.State or {}

Config.saveFavorites = function()
    pcall(function()
        if writefile and State.S then
            writefile("utility_hub_favorites.json", Services.HttpService:JSONEncode(State.S.FavoriteMaps or {}))
        end
    end)
end

Config.loadFavorites = function()
    pcall(function()
        if readfile and isfile and isfile("utility_hub_favorites.json") and State.S then
            local data = readfile("utility_hub_favorites.json")
            State.S.FavoriteMaps = Services.HttpService:JSONDecode(data) or {}
        end
    end)
end

Config.saveMobileBinds = function()
    pcall(function()
        if writefile and State.S then
            writefile("utility_hub_mobile_binds.json", Services.HttpService:JSONEncode(State.S.MobileBinds or {}))
        end
    end)
end

Config.loadMobileBinds = function()
    pcall(function()
        if readfile and isfile and isfile("utility_hub_mobile_binds.json") and State.S then
            local data = readfile("utility_hub_mobile_binds.json")
            local decoded = Services.HttpService:JSONDecode(data)
            if type(decoded) == "table" then
                State.S.MobileBinds = decoded
            end
        end
    end)
end

Config.saveCheckpoints = function()
    pcall(function()
        if writefile and State.S and State.S.CheckpointsData then
            writefile("nexos_checkpoints.json", Services.HttpService:JSONEncode(State.S.CheckpointsData))
        end
    end)
end

Config.loadCheckpoints = function()
    local loaded = nil
    pcall(function()
        if readfile and isfile and isfile("nexos_checkpoints.json") then
            local data = readfile("nexos_checkpoints.json")
            local decoded = Services.HttpService:JSONDecode(data)
            if type(decoded) == "table" then
                loaded = decoded
            end
        end
    end)
    if State.S then
        State.S.CheckpointsData = loaded or State.S.CheckpointsData or { places = {}, spawnPlaces = {} }
    end
    return State.S and State.S.CheckpointsData
end

local TP_SESSION_FILE = "nexos_tp_session.json"
local TP_SESSIONS_FILE = "nexos_tp_sessions.json"
local TP_SESSION_MAX_AGE = 1800
local TEMP_SESSION_EXCLUDED_MODULES = {
    ["Hide Loading Screen"] = true
}
local SKIP_FORCE_RETRIGGER_IF_ACTIVE = {
    ["Mobile Floating Binds"] = true,
    ["Network User Tags"] = true,
    ["Network Chat Hub"] = true
}
local TEMP_SESSION_EXCLUDED_STATE_KEYS = {
    AutoReinject = true, SaveConfigBetweenTeleports = true, SaveTempSessionOnTeleport = true,
    DisabledModules = true, DisabledModuleStyle = true, DisableModeWarningShown = true,
    LoadingScreenMode = true, Language = true, EulaAccepted = true,
    ModuleBinds = true, MobileBinds = true, FavoriteMaps = true, CheckpointsData = true,
    ModuleDisableMode = true, MobileFloatingBindsEnabled = true, MobileBindsUserOverride = true,
    MobilePromptRememberMode = true, MobileFloatingRemembered = true, DeltaKeyboardRemembered = true,
    MobileInputMode = true, UIToggleKey = true, UIScale = true, UIAutoScale = true,
    UIFont = true, UITheme = true
}
local RESET_TOGGLE_KEYS = {
    "Fly", "NoClip", "BHop", "AirWalk", "GhostMode",
    "Float", "WaterWalk", "TallAnim", "Spin", "GravityEnabled",
    "GodMode", "KillAura", "AutoClicker", "FlingActive", "FlingAllActive", "WalkFling",
    "FollowActive", "AntiAnchor", "No3DRender", "ClickTeleport", "SprintEnabled",
    "GraphicsReducer", "ForceWalkSpeed", "ForceJumpPower", "Climb",
    "AimbotActive", "AimlockActive", "SilentAim", "TriggerbotActive", "AutoplayBot", "NoBlur",
    "WallRun", "WallWalk", "FlyBypass", "PathfindingWalk",
    "RadarActive", "MinimapActive", "OutOfViewIndicators", "ESPPreviewActive",
    "ClickDelete", "CameraMaxZoomEnabled",
    "RewindActive", "UltraShadersActive", "SkyPushActive",
    "AnnoyActive", "AntiKnockbackActive", "AntiTripActive",
    "BackpackCarryActive", "BlackholeActive",
    "DashActive", "DriftActive", "NilCharActive",
    "NPCESPActive", "MapXray", "ShoulderSit2Active", "VCBoosterActive"
}
local RESET_TOGGLE_KEY_SET = {}
for _, k in ipairs(RESET_TOGGLE_KEYS) do
    RESET_TOGGLE_KEY_SET[k] = true
end
local sessionRestoreCompleted = false
local tpSessionScheduleToken = 0

local function encodeEnumOrPrimitive(v)
    if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
        return v
    elseif typeof(v) == "EnumItem" then
        return {__type = "EnumItem", Value = tostring(v)}
    end
    return nil
end

local function decodeEnumValue(v)
    if type(v) == "table" and v.__type == "EnumItem" then
        local enumType, enumName = tostring(v.Value or ""):match("^Enum%.([^%.]+)%.([^%.]+)$")
        if enumType and enumName then
            local ok, item = pcall(function() return Enum[enumType][enumName] end)
            if ok then return item, true end
        end
        return nil, true
    end
    return v, false
end

-- Skip runtime handles and bad saved entries without discarding other settings.
local function applySetting(S, key, value)
    if key == "FollowTarget" or key == "Connections" then return end
    local decoded, isEnum = decodeEnumValue(value)
    if isEnum then
        if decoded and (S[key] == nil or typeof(S[key]) == "EnumItem") then S[key] = decoded end
    elseif key == "ModuleBinds" or key == "DisabledModules" then
        if type(value) == "table" then S[key] = value end
    elseif type(S[key]) ~= "table" and typeof(S[key]) ~= "EnumItem"
        and (type(value) == "boolean" or type(value) == "number" or type(value) == "string") then
        S[key] = value
    end
end

local function syncSpectateSettings(S)
    S.SpectateTPMethod = S.SpectateTPMethod == "Tween TP" and "Tween TP" or "Normal TP"
    S.SpectateTweenSpeed = math.clamp(tonumber(S.SpectateTweenSpeed) or 100, 25, 300)
    S.FreecamSpeed = math.clamp(tonumber(S.FreecamSpeed) or 40, 10, 300)
    S.FollowActive = S.FollowActive == true
    S.FollowTarget = S.FollowActive and State.currentSpectateTarget or nil
    if VH.UI and VH.UI.syncSpectateSettings then VH.UI.syncSpectateSettings() end
end

local function getCurrentGameSessionKey()
    local gid = tonumber(game and game.GameId) or 0
    if gid > 0 then
        return "game_" .. tostring(gid)
    end
    local pid = tonumber(game and game.PlaceId) or 0
    return "place_" .. tostring(pid)
end

local function isSessionForCurrentGame(sess)
    if type(sess) ~= "table" then return false end
    local curGid = tonumber(game and game.GameId) or 0
    local curPid = tonumber(game and game.PlaceId) or 0
    local sessGid = tonumber(sess.gameId) or 0
    local sessPid = tonumber(sess.placeId) or 0
    if curGid > 0 and sessGid > 0 then
        return curGid == sessGid
    end
    if curPid > 0 and sessPid > 0 then
        return curPid == sessPid
    end
    return tostring(sess.sessionKey or "") == getCurrentGameSessionKey()
end

local function readTpSessionRaw()
    local decoded = nil
    pcall(function()
        if readfile and isfile and isfile(TP_SESSION_FILE) then
            local raw = readfile(TP_SESSION_FILE)
            local data = Services.HttpService:JSONDecode(raw)
            if type(data) == "table" then
                decoded = data
            end
        end
    end)
    return decoded
end

local function readTpSessionsMap()
    local map = {}
    pcall(function()
        if readfile and isfile and isfile(TP_SESSIONS_FILE) then
            local raw = readfile(TP_SESSIONS_FILE)
            local data = Services.HttpService:JSONDecode(raw)
            if type(data) == "table" then
                map = data
            end
        end
    end)
    return map
end

local function writeTpSessionsMap(map)
    if not writefile or type(map) ~= "table" then return end
    pcall(function()
        local nowTs = os.time()
        local cleaned = {}
        for k, entry in pairs(map) do
            if type(entry) == "table" then
                local age = math.abs(nowTs - (tonumber(entry.ts) or 0))
                if age <= TP_SESSION_MAX_AGE then
                    cleaned[k] = entry
                end
            end
        end
        writefile(TP_SESSIONS_FILE, Services.HttpService:JSONEncode(cleaned))
    end)
end

Config.cancelScheduledSessionSave = function()
    tpSessionScheduleToken = tpSessionScheduleToken + 1
end

Config.saveTeleportSession = function(reason, isTeleportEvent)
    if not writefile or not State.S then return false end
    if State.S.SaveTempSessionOnTeleport == false and State.S.SaveConfigBetweenTeleports ~= true then
        return false
    end
    if not sessionRestoreCompleted and isTeleportEvent ~= true then
        return false
    end
    if State.uiRunning == false and isTeleportEvent ~= true and reason ~= "reload" and reason ~= "player_leaving" then
        return false
    end
    if isTeleportEvent == true or reason == "reload" or reason == "auto_rejoin" or reason == "execute_teleport" or reason == "teleport_event" or reason == "player_leaving" then
        tpSessionScheduleToken = tpSessionScheduleToken + 1
    end

    local okWrite = false
    pcall(function()
        local activeModules = {}
        local UI = VH.UI
        if UI and UI.moduleButtons then
            for modName, itemObj in pairs(UI.moduleButtons) do
                if type(itemObj) == "table" and itemObj.IsToggle == true and not TEMP_SESSION_EXCLUDED_MODULES[modName] then
                    if itemObj.IsActive and itemObj.IsActive() == true and not (State.sprintTemporary and modName == "Sprint Speed Boost") then
                        table.insert(activeModules, modName)
                    end
                end
            end
            table.sort(activeModules)
        end

        local stateValues = {}
        for k, v in pairs(State.S) do
            if not TEMP_SESSION_EXCLUDED_STATE_KEYS[k] then
                if k == "SprintEnabled" and State.sprintTemporary then v = false end
                local encoded = encodeEnumOrPrimitive(v)
                if encoded ~= nil then
                    stateValues[k] = encoded
                end
            end
        end

        local prev = (isTeleportEvent == nil) and readTpSessionRaw() or nil
        local prevSameGame = prev and isSessionForCurrentGame(prev)
        local fromTp = (isTeleportEvent == true)
            or (State.isTeleporting == true)
            or (reason == "reload")
            or (prevSameGame and prev.fromTeleport == true)
            or false

        local sessionKey = getCurrentGameSessionKey()
        local payload = {
            version = "5.2",
            ts = os.time(),
            reason = tostring(reason or "session"),
            fromTeleport = fromTp,
            isLocalDev = (_G.NexOs_LocalDevBuild == true),
            sessionKey = sessionKey,
            gameId = game.GameId,
            placeId = game.PlaceId,
            jobId = game.JobId,
            activeModules = activeModules,
            stateValues = stateValues
        }
        writefile(TP_SESSION_FILE, Services.HttpService:JSONEncode(payload))
        local sessionsMap = readTpSessionsMap()
        sessionsMap[sessionKey] = payload
        writeTpSessionsMap(sessionsMap)
        okWrite = true
    end)
    return okWrite
end

Config.scheduleTeleportSessionSave = function()
    if not sessionRestoreCompleted or State.uiRunning == false then return end
    if not State.S or (State.S.SaveTempSessionOnTeleport == false and State.S.SaveConfigBetweenTeleports ~= true) then
        return
    end
    tpSessionScheduleToken = tpSessionScheduleToken + 1
    local myToken = tpSessionScheduleToken
    task.delay(0.15, function()
        if myToken == tpSessionScheduleToken and sessionRestoreCompleted and State.uiRunning ~= false then
            Config.saveTeleportSession("toggle_update", State.isTeleporting == true)
        end
    end)
end

Config.clearPendingTeleportFlag = function()
    if not writefile then return end
    pcall(function()
        local sess = readTpSessionRaw()
        if type(sess) == "table" and sess.fromTeleport == true and isSessionForCurrentGame(sess) then
            sess.fromTeleport = false
            sess.ts = os.time()
            writefile(TP_SESSION_FILE, Services.HttpService:JSONEncode(sess))
        end
        local sessionKey = getCurrentGameSessionKey()
        local sessionsMap = readTpSessionsMap()
        if type(sessionsMap[sessionKey]) == "table" and sessionsMap[sessionKey].fromTeleport == true then
            sessionsMap[sessionKey].fromTeleport = false
            sessionsMap[sessionKey].ts = os.time()
            writeTpSessionsMap(sessionsMap)
        end
    end)
end

Config.restoreTeleportSession = function()
    sessionRestoreCompleted = true
    local rawSingle = readTpSessionRaw()
    local sessionsMap = readTpSessionsMap()
    local sessionKey = getCurrentGameSessionKey()
    local perGameSess = sessionsMap[sessionKey]
    local wasAutoReinject = (_G.NexOs_FromAutoReinject == true)
    local wasReload = (_G.NexOs_IsReloading == true)
    _G.NexOs_FromAutoReinject = nil

    pcall(function()
        if delfile and isfile and isfile(TP_SESSION_FILE) then
            delfile(TP_SESSION_FILE)
        end
    end)

    local sess = nil
    if type(rawSingle) == "table" and (wasReload or isSessionForCurrentGame(rawSingle)) then
        if type(perGameSess) == "table" then
            local rawTs = tonumber(rawSingle.ts) or 0
            local mapTs = tonumber(perGameSess.ts) or 0
            if mapTs > rawTs then
                sess = perGameSess
            elseif rawTs > mapTs then
                sess = rawSingle
            else
                local rawCount = (type(rawSingle.activeModules) == "table") and #rawSingle.activeModules or 0
                local mapCount = (type(perGameSess.activeModules) == "table") and #perGameSess.activeModules or 0
                sess = (mapCount > rawCount) and perGameSess or rawSingle
            end
        else
            sess = rawSingle
        end
    elseif type(perGameSess) == "table" then
        sess = perGameSess
    end

    if type(sess) ~= "table" then
        return 0
    end

    local S = State.S
    if not S or (S.SaveTempSessionOnTeleport == false and S.SaveConfigBetweenTeleports ~= true) then
        return 0
    end

    local age = math.abs(os.time() - (tonumber(sess.ts) or 0))
    local sameGame = isSessionForCurrentGame(sess)
    local shouldRestore = (age <= TP_SESSION_MAX_AGE) and (wasReload or sameGame)
    if not shouldRestore then
        return 0
    end

    local restoredCount = 0
    local UI = VH.UI

    if type(sess.stateValues) == "table" then
        for k, v in pairs(sess.stateValues) do
            if not TEMP_SESSION_EXCLUDED_STATE_KEYS[k] and not RESET_TOGGLE_KEY_SET[k] then
                applySetting(S, k, v)
            end
        end
    end

    syncSpectateSettings(S)
    if type(sess.activeModules) == "table" and UI and UI.moduleButtons then
        for _, modName in ipairs(sess.activeModules) do
            if not TEMP_SESSION_EXCLUDED_MODULES[modName] then
                local itemObj = UI.moduleButtons[modName]
                if itemObj and itemObj.IsToggle == true and itemObj.SetActive then
                    local alreadyActive = (itemObj.IsActive and itemObj.IsActive()) == true
                    local canForceRetrigger = (not alreadyActive) or (not SKIP_FORCE_RETRIGGER_IF_ACTIVE[modName])
                    if canForceRetrigger then
                        local ok = pcall(itemObj.SetActive, true, alreadyActive)
                        if ok then
                            restoredCount = restoredCount + 1
                        end
                    end
                end
            end
        end
    end

    if UI and UI.updateAllModuleVisuals then
        pcall(UI.updateAllModuleVisuals)
    end
    if UI and UI.updateHUDArrayList then
        pcall(UI.updateHUDArrayList)
    end

    if restoredCount > 0 then
        Config.saveTeleportSession("session_restored", false)
        if VH.Utils and VH.Utils.notify then
            pcall(VH.Utils.notify, string.format("Restored %d active session module(s)", restoredCount), Color3.fromRGB(80, 210, 125))
        end
    end
    return restoredCount
end

local function verifiedConfig(path)
    if not readfile or not isfile then return end
    local ok, data, raw = pcall(function()
        if not isfile(path) then return end
        local bytes = readfile(path)
        return Services.HttpService:JSONDecode(bytes), bytes
    end)
    if ok and type(data) == "table" and next(data) and type(next(data)) == "string" then return data, raw end
end

Config.saveConfig = function()
    local ok, saved = pcall(function()
        if writefile and State.S then
            local configData = {}
            for k, v in pairs(State.S) do
                if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
                    configData[k] = v
                elseif type(v) == "table" and (k == "DisabledModules" or k == "ModuleBinds") then
                    configData[k] = v
                elseif typeof(v) == "EnumItem" then
                    configData[k] = {__type = "EnumItem", Value = tostring(v)}
                end
            end
            if State.sprintTemporary then configData.SprintEnabled = false end
            local encoded = Services.HttpService:JSONEncode(configData)
            if readfile and isfile then
                local _, last = verifiedConfig("utility_hub_config.json")
                if last == encoded then return true end
                if last then pcall(writefile, "utility_hub_config.backup.json", last) end
            end
            return writefile("utility_hub_config.json", encoded) ~= false
        end
    end)
    return ok and saved == true
end

Config.resetTogglesForTeleport = function()
    local S = State.S
    if not S then return end
    if S.SaveConfigBetweenTeleports ~= true then
        for _, k in ipairs(RESET_TOGGLE_KEYS) do
            S[k] = false
        end
    end
end

local VALID_THEME_NAMES = {
    ["Purple"] = true, ["Red"] = true, ["Green"] = true, ["Blue"] = true,
    ["Yellow"] = true, ["Cyan"] = true, ["Pink"] = true, ["Orange"] = true,
    ["Sunset"] = true, ["Emerald"] = true, ["Midnight"] = true, ["Gold Rush"] = true,
    ["Galaxy"] = true, ["Custom"] = true, ["Rainbow"] = true
}

local function migrateLegacyConfig(rawConfig)
    local S = State and State.S
    if not S then return end

    if type(S.ModuleBinds) ~= "table" then S.ModuleBinds = {} end
    if type(S.DisabledModules) ~= "table" then S.DisabledModules = {} end

    -- Migrate renamed/removed module keys from v4.9 -> v5.0
    if S.ModuleBinds["BlackHole"] ~= nil then
        if S.ModuleBinds["Part Orbit"] == nil then
            S.ModuleBinds["Part Orbit"] = S.ModuleBinds["BlackHole"]
        end
        S.ModuleBinds["BlackHole"] = nil
    end
    if S.DisabledModules["BlackHole"] ~= nil then
        if S.DisabledModules["Part Orbit"] == nil then
            S.DisabledModules["Part Orbit"] = S.DisabledModules["BlackHole"]
        end
        S.DisabledModules["BlackHole"] = nil
    end
    S.ModuleBinds["Carpet"] = nil
    S.DisabledModules["Carpet"] = nil
    S.ModuleBinds["Touch Aura"] = nil
    S.DisabledModules["Touch Aura"] = nil
    if S.ModuleBinds["Kill Aura"] ~= nil then
        if S.ModuleBinds["Tool Kill Aura"] == nil then
            S.ModuleBinds["Tool Kill Aura"] = S.ModuleBinds["Kill Aura"]
        end
        S.ModuleBinds["Kill Aura"] = nil
    end
    if S.DisabledModules["Kill Aura"] ~= nil then
        if S.DisabledModules["Tool Kill Aura"] == nil then
            S.DisabledModules["Tool Kill Aura"] = S.DisabledModules["Kill Aura"]
        end
        S.DisabledModules["Kill Aura"] = nil
    end
    if S.ModuleBinds["Clear Vision"] ~= nil then
        if S.ModuleBinds["No Blur"] == nil then
            S.ModuleBinds["No Blur"] = S.ModuleBinds["Clear Vision"]
        end
        S.ModuleBinds["Clear Vision"] = nil
    end
    if S.DisabledModules["Clear Vision"] ~= nil then
        if S.DisabledModules["No Blur"] == nil then
            S.DisabledModules["No Blur"] = S.DisabledModules["Clear Vision"]
        end
        S.DisabledModules["Clear Vision"] = nil
    end

    local prevVer = tonumber(rawConfig and rawConfig.ConfigSchemaVersion) or 0
    if prevVer < 5 then
        -- v4.9 defaulted WallWalkKey to V and PaperDollX/Y to top-left (20, 60)
        if S.WallWalkKey == Enum.KeyCode.V then
            S.WallWalkKey = Enum.KeyCode.Unknown
        end
        if S.PaperDollX == 20 and S.PaperDollY == 60 then
            S.PaperDollX = 16
            S.PaperDollY = -20
        end
        if type(S.ThemeColor) ~= "string" or not VALID_THEME_NAMES[S.ThemeColor] then
            S.ThemeColor = "Galaxy"
        end
        if S.UITransparencyMode ~= "Classic" and S.UITransparencyMode ~= "See-Through" then
            S.UITransparencyMode = "Classic"
        end
        S.ConfigSchemaVersion = 5
        Config.saveConfig()
    end

    -- Safety clamps so an old/corrupt key can never lock out the UI
    if typeof(S.UIToggleKey) ~= "EnumItem" or S.UIToggleKey == Enum.KeyCode.Unknown then
        S.UIToggleKey = Enum.KeyCode.RightControl
    end
    if type(S.UIScale) ~= "number" or S.UIScale < 0.5 or S.UIScale > 2.0 then
        S.UIScale = 1.0
    end
    local okFont, validFont = pcall(function() return Enum.Font[tostring(S.UIFont or "")] end)
    if S.UIFont ~= "RobotoBold" and (not okFont or not validFont or S.UIFont == "Unknown") then
        S.UIFont = "RobotoBold"
    end
end

Config.loadConfig = function(isStartupLoad)
    pcall(function()
        if readfile and isfile then
            local configData = verifiedConfig("utility_hub_config.json")
            if not configData then
                local backup, raw = verifiedConfig("utility_hub_config.backup.json")
                if backup then
                    configData = backup
                    if writefile then pcall(writefile,"utility_hub_config.json",raw) end
                    warn("[NexOs] Recovered settings from backup.")
                end
            end
            if type(configData) == "table" and State.S then
                for k, v in pairs(configData) do
                    applySetting(State.S, k, v)
                end
                if configData.WatermarkLabel == "NexOs v5.2" or configData.WatermarkLabel == "NexOs v5.5" then
                    State.S.WatermarkLabel = "NexOs v1.0"
                end
                if configData.UIFont == "Gotham" and not configData.UIFontChosen then State.S.UIFont = "RobotoBold" end
                migrateLegacyConfig(configData)
                for _, field in ipairs({"ModuleBinds", "DisabledModules"}) do
                    local map = State.S[field]
                    if type(map) == "table" and map["Optifine Zoom"] ~= nil then
                        if map["Scroll Zooming"] == nil then map["Scroll Zooming"] = map["Optifine Zoom"] end
                        map["Optifine Zoom"] = nil
                    end
                end
                if isStartupLoad == true then
                    Config.resetTogglesForTeleport()
                end
                if VH.UI and VH.UI.syncArrayListCarbon then VH.UI.syncArrayListCarbon() end
                if VH.UI and VH.UI.updateAllModuleVisuals then
                    pcall(VH.UI.updateAllModuleVisuals)
                end
            end
        end
    end)

    local S = State.S or {}
    syncSpectateSettings(S)
    if State.networkPaused then S.NetworkChat, S.NetworkTags = false, false end
    local oldSprint = S.ModuleBinds and S.ModuleBinds["Sprint Speed Boost"]
    if oldSprint then
        if not S.SprintKeyConfigured and (not S.SprintKey or S.SprintKey == Enum.KeyCode.Unknown or S.SprintKey == Enum.KeyCode.LeftShift) then
            pcall(function() S.SprintKey = Enum.KeyCode[oldSprint] end)
        end
        S.ModuleBinds["Sprint Speed Boost"] = nil
    end
    if not S.SprintKey or (S.SprintKey == Enum.KeyCode.Unknown and not S.SprintKeyConfigured) then
        S.SprintKey = Enum.KeyCode.LeftShift
    end
end

Config.loadConfig(true)
Config.loadFavorites()
Config.loadMobileBinds()
Config.loadCheckpoints()

VH.Config = Config
return Config