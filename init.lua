local _loaderNow = tick()
if _G.NexOs_Loading == true and _G.NexOs_LoadingTime and (_loaderNow - _G.NexOs_LoadingTime) < 15 then
    warn("[NexOs 1.0] Injection already in progress. Aborting duplicate execution.")
    return
end

local _hasLiveGui = (_G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent ~= nil)
    and (_G.VoidHub and _G.VoidHub.UI and _G.VoidHub.UI.GetMainContainer and _G.VoidHub.UI.GetMainContainer() and _G.VoidHub.UI.GetMainContainer().Parent ~= nil)
if _G.NexOs_Loaded == true and _hasLiveGui and not _G.NexOs_IsReloading then
    pcall(function()
        if _G.VoidHub and _G.VoidHub.UI then
            local c = _G.VoidHub.UI.GetMainContainer and _G.VoidHub.UI.GetMainContainer()
            if c then
                c.Visible = true
                if _G.VoidHub.State then _G.VoidHub.State.uiVisible = true end
            end
            if _G.VoidHub.Utils and _G.VoidHub.Utils.notify then
                _G.VoidHub.Utils.notify("NexOs is already running! (UI Shown)", Color3.fromRGB(141, 47, 196))
            end
        end
    end)
    return
end

_G.NexOs_Loading = true
_G.NexOs_LoadingTime = _loaderNow

if not _G.NexOs_ActiveDrawings then _G.NexOs_ActiveDrawings = {} end
local isReloadingSession = (_G.NexOs_IsReloading == true)
if isReloadingSession then
    pcall(function()
        if _G.ChatHub_Cleanup then _G.ChatHub_Cleanup() end
        _G.ChatHub_Loaded = nil
        _G.ChatHub_Running = nil
        _G.NexOs_ChatHub_LoadedCode = nil
    end)
    pcall(function()
        if _G.VoidHub and type(_G.VoidHub) == "table" and _G.VoidHub.Cleanup and _G.VoidHub.Cleanup.cleanupAll then
            _G.VoidHub.Cleanup.cleanupAll()
        end
    end)
    pcall(function()
        if _G.NexOs_ActiveDrawings then
            for d, _ in pairs(_G.NexOs_ActiveDrawings) do
                pcall(function()
                    d.Visible = false
                    if d.Remove then d:Remove()
                    elseif d.Destroy then d:Destroy() end
                end)
            end
            _G.NexOs_ActiveDrawings = {}
        end
    end)
    pcall(function()
        if cleardrawcache then
            cleardrawcache()
        end
    end)
    _G.VoidHub = nil
    _G.NexOs_Loaded = nil
    _G.NexOs_Reloading = nil
    _G.NexOs_IsReloading = nil
    print("[NexOs 1.0] Existing instance detected. Cleaned up and reloading...")
end

if _G.VoidHub and type(_G.VoidHub) == "table" and _G.VoidHub.Cleanup and _G.VoidHub.Cleanup.cleanupAll then
    pcall(_G.VoidHub.Cleanup.cleanupAll)
end

pcall(function()
    if cleardrawcache then
        cleardrawcache()
    end
end)

pcall(function()
    if delfile and isfile and isfile("autoexec/NexOs.lua") then
        delfile("autoexec/NexOs.lua")
    end
end)

pcall(function()
    local RunService = game:GetService("RunService")
    RunService:UnbindFromRenderStep("VoidESPUpdate")
    RunService:UnbindFromRenderStep("VoidAimbotUpdate")
    RunService:UnbindFromRenderStep("VoidFlyUpdate")
    RunService:UnbindFromRenderStep("VoidFreecamUpdate")
    pcall(function() RunService:UnbindFromRenderStep("WallWalkCameraRenderUpdate") end)
    pcall(function() RunService:UnbindFromRenderStep("WallWalkControlStep") end)
    pcall(function() RunService:UnbindFromRenderStep("WallWalkGravityStep") end)
end)

pcall(function()
    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer
    local char = lp and lp.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CanCollide = false end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("Sound") and string.sub(d.Name, 1, 3) == "WW_" then
                pcall(function() d:Destroy() end)
            end
        end
    end
end)

pcall(function()
    if _G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent then
        pcall(function() _G.NexOs_ScreenGui:Destroy() end)
        _G.NexOs_ScreenGui = nil
    end
    local containers = {}
    if gethui then pcall(function() table.insert(containers, gethui()) end) end
    if get_hidden_gui then pcall(function() table.insert(containers, get_hidden_gui()) end) end
    pcall(function()
        local CoreGui = game:GetService("CoreGui")
        if CoreGui then table.insert(containers, CoreGui) end
    end)
    pcall(function()
        local Players = game:GetService("Players")
        if Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui") then
            table.insert(containers, Players.LocalPlayer.PlayerGui)
        end
    end)
    pcall(function()
        local sound = game:GetService("SoundService"):FindFirstChild("xzypAudio")
        if sound then sound:Destroy() end
    end)
    for _, parent in ipairs(containers) do
        pcall(function()
            for _, child in ipairs(parent:GetChildren()) do
                if child.Name == "MeteorRobloxGUI" or child.Name == "WallWalkToggleUI" or child.Name == "DiscordNetworkHub" or child.Name == "MinimapGui" or child.Name == "VoidCustomNametag" or child.Name == "EulaFrame" or child.Name == "NexOs_PaperDollHUD" or child.Name == "NexOs_ESPPreviewGui" or child.Name == "MinimalVisualizerGui" or child.Name == "VoidNo3DCoverGui" or child.Name == "TranscendingViewportGui" or child.Name == "xzypMusicPlayer" or child.Name == "NexOs_MobileFloatingBinds" or child.Name == "NexOs_PlaceCheckpointsGui" or child.Name == "NexOs_PlayerLogsGui" or child:FindFirstChild("MainUIContainer") or child:FindFirstChild("StudioTopRibbon") then
                    pcall(function() child:Destroy() end)
                end
            end
        end)
    end
end)

_G.NexOs_LocalDevBuild = true
_G.VoidHub = {}
local VH = _G.VoidHub
if getgenv then pcall(function() getgenv().VoidHub = VH; getgenv().NexOs_LocalDevBuild = true end) end

local CoreModules = {
    "Core/Services",
    "Core/State",
    "Core/Utils",
    "Core/Config",
    "Core/Localization",
    "Core/Logger",
    "Core/Cleanup",
    "Core/UI"
}

local function logInitCrash(context, err, stack)
    if VH.Logger and VH.Logger.logCrash then
        VH.Logger.logCrash(context, err, stack)
    else
        local timestamp = os.date("%Y-%m-%d %H:%M:%S")
        local crashMsg = string.format("==================== CRASH LOG [%s] ====================\nContext: %s\nError: %s\nTraceback:\n%s\n=================================================================\n\n", timestamp, tostring(context), tostring(err), tostring(stack or "N/A"))
        warn(string.format("[NexOs CRASH] [%s] Error: %s\nTraceback:\n%s", tostring(context), tostring(err), tostring(stack or "")))
        pcall(function()
            if writefile then
                local filename = "NexOs_crash.log"
                if isfile and isfile(filename) then
                    if appendfile then appendfile(filename, crashMsg)
                    else writefile(filename, readfile(filename) .. crashMsg) end
                else writefile(filename, crashMsg) end
            end
        end)
    end
end

_G.VoidHub.readMusicPlayer = function()
    return readfile("NexOs/musicplayer.lua")
end

local function executeFile(path)
    if readfile and isfile and loadstring then
        local fullPath = "NexOs/" .. path .. ".lua"
        if not isfile(fullPath) then error("Missing " .. fullPath, 0) end
        local fn, parseErr = loadstring(readfile(fullPath), fullPath)
        if not fn then error(parseErr, 0) end
        return fn()
    end
    local target = script
    for segment in path:gmatch("[^/]+") do
        target = target and target:FindFirstChild(segment)
    end
    if not target or not target:IsA("ModuleScript") then error("Missing " .. path, 0) end
    return require(target)
end

VH.moduleErrors = {}
local function runFile(path)
    local ok, trace = xpcall(function() executeFile(path) end, function(e)
        return debug.traceback(tostring(e), 2)
    end)
    if ok then return end
    logInitCrash(path, trace:match("^[^\n]+") or path, trace)
    if path:sub(1, 5) == "Core/" then error("Failed to load " .. path, 0) end
    table.insert(VH.moduleErrors, path)
end

local Modules = {
    "Modules/Combat/GodMode",
    "Modules/Combat/AutoplayBot",
    "Modules/Combat/KillAura",
    "Modules/Combat/SilentAim",
    "Modules/Combat/NoRecoil",
    "Modules/Combat/AutoClicker",
    "Modules/Combat/Aimbot",
    "Modules/Combat/Aimlock",
    "Modules/Combat/Triggerbot",
    "Modules/Combat/FlingPlayer",
    "Modules/Combat/FlingAll",
    "Modules/Combat/WalkFling",
    "Modules/Combat/GrabPlayer",
    "Modules/Combat/AnnoyPlayer",
    "Modules/Combat/AntiKnockback",

    "Modules/Player/ResetCharacter",
    "Modules/Player/InstantRespawn",
    "Modules/Player/NametagCustomizer",
    "Modules/Player/UINameSpoof",
    "Modules/Player/CustomIdleAnimation",
    "Modules/Player/ForceShiftLock",
    "Modules/Player/UnlockMaxZoom",
    "Modules/Player/GiveBTools",
    "Modules/Player/ClickDelete",
    "Modules/Player/ClickTeleport",
    "Modules/Player/AntiAFK",
    "Modules/Player/AutoRejoin",
    "Modules/Player/SpectateFreecam",
    "Modules/Player/PlayerHub",
    "Modules/Player/HatDrop",
    "Modules/Player/ReturnByDeath",
    "Modules/Player/PlayerChecker",
    "Modules/Player/AntiTrip",
    "Modules/Player/Fakeout",
    "Modules/Player/NilCharacter",
    "Modules/Player/PlayerLogs",

    "Modules/Movement/SpeedModification",
    "Modules/Movement/SprintSpeedBoost",
    "Modules/Movement/JumpHackStrength",
    "Modules/Movement/Climb",
    "Modules/Movement/WallRun",
    "Modules/Movement/WallWalk",
    "Modules/Movement/FlyMode",
    "Modules/Movement/FlyBypass",
    "Modules/Movement/InfiniteJump",
    "Modules/Movement/AutoBunnyhop",
    "Modules/Movement/AutoWalktoMouse",
    "Modules/Movement/AirWalkPlatform",
    "Modules/Movement/NoClipPasses",
    "Modules/Movement/BlinkTeleport",
    "Modules/Movement/GhostStateMode",
    "Modules/Movement/FloatMode",
    "Modules/Movement/WaterWalk",
    "Modules/Movement/TallAnimations",
    "Modules/Movement/PlayerSpin",
    "Modules/Movement/UltraInstinct",
    "Modules/Movement/GravityModifier",
    "Modules/Movement/AntiAnchor",
    "Modules/Movement/AntiSit",
    "Modules/Movement/HeadSit",
    "Modules/Movement/AirSwim",
    "Modules/Movement/FlashbackRewind",
    "Modules/Movement/SkyPush",
    "Modules/Movement/BackpackCarry",
    "Modules/Movement/ShoulderSit",
    "Modules/Movement/Dash",
    "Modules/Movement/Drift",

    "Modules/Render/ESPBoxOutlines",
    "Modules/Render/ESPPreview",
    "Modules/Render/PaperDollHUD",
    "Modules/Render/ESPTracerLines",
    "Modules/Render/ShowPlayerNames",
    "Modules/Render/ShowHealthText",
    "Modules/Render/ShowDistanceText",
    "Modules/Render/DistanceBasedESP",
    "Modules/Render/SkeletonESP",
    "Modules/Render/Chams",
    "Modules/Render/SkipTeammates",
    "Modules/Render/LineOfSight",
    "Modules/Render/NetworkUserTags",
    "Modules/Render/MapXRay",
    "Modules/Render/NoFog",
    "Modules/Render/ClearVision",
    "Modules/Render/No3DRendering",
    "Modules/Render/LagReducer",
    "Modules/Render/FullBrightMode",
    "Modules/Render/TimeofDayCycle",
    "Modules/Render/FieldofView",
    "Modules/Render/OptifineZoom",
    "Modules/Render/OutOfViewIndicators",
    "Modules/Render/Minimap",
    "Modules/Render/Radar",
    "Modules/Render/SkyboxChanger",
    "Modules/Render/AudioVisualizer",
    "Modules/Render/ViewportESP",
    "Modules/Render/HeadsUpOverheads",
    "Modules/Render/UltraShaders",
    "Modules/Render/NPCESP",
    "Modules/Render/ItemESP",
    "Modules/Misc/PhotoMode",

    "Modules/World/InstantPrompts",
    "Modules/World/FireAllPrompts",
    "Modules/World/FireCDDetectors",
    "Modules/World/AutoTriggerPrompts",
    "Modules/World/ToolMagnet",
    "Modules/World/AutoJumpEdges",
    "Modules/World/AntiFlingSystem",
    "Modules/World/SaveCurrentLocation",
    "Modules/World/WaypointManager",
    "Modules/World/WarptoSavedLocation",
    "Modules/World/PlaceCheckpoints",
    "Modules/World/DestroyKillbricks",
    "Modules/World/DestroySeats",
    "Modules/World/AntiVoidNet",
    "Modules/World/FireTouchinterests",
    "Modules/World/Blackhole",
    "Modules/World/PartPowers",

    "Modules/Misc/ServerControls",
    "Modules/Misc/FavoritesManager",
    "Modules/Misc/OnlineFriends",
    "Modules/Misc/ChatLogger",
    "Modules/Misc/ExternalScriptsHub",
    "Modules/Misc/Fun",
    "Modules/Misc/UNCcomplianceAudits",
    "Modules/Misc/ConsoleLogViewer",
    "Modules/Misc/SettingsKeybinds",
    "Modules/Misc/HideLoadingScreen",
    "Modules/Misc/NetworkChatHub",
    "Modules/Misc/SaveGame",
    "Modules/Misc/MusicPlayer",
    "Modules/Misc/RobloxVersion",
    "Modules/Misc/AdonisBypass",
    "Modules/Misc/ChatEdit",
    "Modules/Misc/VCBooster",
    "Modules/Misc/MobileFloatingBinds",
    "Modules/Misc/PresenceTag",
    "Modules/Misc/UIPolish",
    "Modules/Misc/CommandBar",
    "Modules/Misc/ServerBrowser",
    "Modules/Player/PlayerCard", "Modules/Render/Wallhack", "Modules/World/AutoFarm", "Modules/Misc/ChatBridge", "Modules/Movement/FlyCarry", "Modules/Combat/AutoKill", "Modules/Troll/TrollHub", "Modules/Movement/FlightTrail", "Modules/Render/FPSCounter", "Modules/Misc/AppleGlass", "Modules/Player/AvatarAssets", "Modules/Combat/HitboxExpander", "Modules/Player/AntiStun", "Modules/Player/PlayerTeleport", "Modules/Movement/VehicleHub", "Modules/Misc/RemoteSpy"
}

local success, err = pcall(function()
    for _, modulePath in ipairs(CoreModules) do
        runFile(modulePath)
    end

    if VH.UI and VH.UI.InitializeUI then
        VH.UI.InitializeUI()
        local c = VH.UI.GetMainContainer and VH.UI.GetMainContainer()
        if c then c.Visible = false end
    end

    for _, modulePath in ipairs(Modules) do
        runFile(modulePath)
    end

    runFile("Core/Runtime")

    if VH.Config and VH.Config.restoreTeleportSession then
        pcall(VH.Config.restoreTeleportSession)
    end

    if VH.UI and VH.UI.selectTab then
        pcall(VH.UI.selectTab, "Modules")
    end
    if VH.UI and VH.UI.updateAllModuleVisuals then
        pcall(VH.UI.updateAllModuleVisuals)
    end
end)

if not success then
    _G.NexOs_Loading = false
    _G.NexOs_IsReloading = nil
    _G.NexOs_LoadingTime = nil
    warn("[NexOs Loader] Initialization error: " .. tostring(err))
else
    if #VH.moduleErrors > 0 then
        warn("[NexOs] Modules unavailable: " .. table.concat(VH.moduleErrors, ", "))
    else
        print("[NexOs] Loader: FileBuild")
    end
end

_G.NexOs_Loading = false
_G.NexOs_Loaded = success
_G.NexOs_IsReloading = nil
_G.NexOs_LoadingTime = nil
if success and VH.UI and VH.UI.startPostLoadSequence then
    pcall(VH.UI.startPostLoadSequence)
end
