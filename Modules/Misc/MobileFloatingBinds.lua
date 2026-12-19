local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI
local motion = UI.Design.motion

local UserInputService = Services.UserInputService
local Workspace = Services.Workspace
local StarterGui = game:GetService("StarterGui")
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config and VH.Config.saveConfig
local saveMobileBinds = VH.Config and VH.Config.saveMobileBinds
local notify = Utils.notify

local _uiPal = (UI and UI.PALETTE) or {}
local function controlEdge(control)
    local edge = Instance.new("UIStroke", control)
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    return edge
end

local PALETTE = {
    BgWindow = _uiPal.BgWindow or _uiPal.BgPanel or Color3.fromRGB(6, 6, 9),
    BgSidebar = _uiPal.BgSidebar or Color3.fromRGB(5, 5, 8),
    BgPanel = _uiPal.BgPanel or _uiPal.BgWindow or Color3.fromRGB(8, 8, 12),
    BgSurface = _uiPal.BgSurface or Color3.fromRGB(11, 11, 16),
    BgElevated = _uiPal.BgElevated or Color3.fromRGB(16, 17, 23),
    Border = _uiPal.Border or Color3.fromRGB(38, 38, 46),
    BorderSoft = _uiPal.BorderSoft or Color3.fromRGB(26, 28, 38),
    TextPrimary = _uiPal.TextPrimary or _uiPal.TextMain or Color3.fromRGB(242, 244, 250),
    TextSecondary = _uiPal.TextSecondary or _uiPal.TextMuted or Color3.fromRGB(165, 170, 185),
    TextMuted = _uiPal.TextDim or _uiPal.TextMuted or Color3.fromRGB(108, 112, 128),
}

local LUCIDE = UI.LUCIDE_ICONS or {
    home = "rbxassetid://7733960981",
    Modules = "rbxassetid://7733970390",
    sliders = "rbxassetid://7734058803",
    palette = "rbxassetid://7734021595",
    eyeOff = "rbxassetid://7733774495",
    lock = "rbxassetid://7733992528",
    unlock = "rbxassetid://7743875263",
    search = "rbxassetid://7734052925",
    check = "rbxassetid://7733715400",
    plus = "rbxassetid://7734042071",
    pin = "rbxassetid://8997386648",
    trash2 = "rbxassetid://7743873772",
    refreshCw = "rbxassetid://7734051052",
    Combat = "rbxassetid://7733765307",
    Player = "rbxassetid://7743875962",
    Movement = "rbxassetid://7743878264",
    Render = "rbxassetid://7733774602",
    World = "rbxassetid://7733954760",
    Misc = "rbxassetid://7743868936"
}

local function t(key, ...)
    local i18n = VH and VH.I18n
    if i18n and i18n.t then return i18n.t(key, ...) end
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, key, ...)
        if ok then return formatted end
    end
    return key
end

local function isMobileDevice()
    local cam = Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    if UserInputService and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        return true
    end
    if vp.X < 920 and UserInputService and UserInputService.TouchEnabled then
        return true
    end
    return false
end

local function getExecutorLower()
    local fn = identifyexecutor or getexecutorname or (getgenv and (getgenv().identifyexecutor or getgenv().getexecutorname))
    if fn then
        local ok, name = pcall(fn)
        if ok and type(name) == "string" then return name:lower() end
    end
    return ""
end

local function isArceusOrDelta()
    local ex = getExecutorLower()
    return ex:find("arceus", 1, true) ~= nil or ex:find("delta", 1, true) ~= nil
end

local pcWarnShown = false
local function warnIfPCExperimental(showModalIfFirst)
    if not isMobileDevice() and not isArceusOrDelta() then
        if showModalIfFirst and S.PCMobileEggWarned ~= true and UI.openPCMobileEasterEggPrompt then
            pcall(UI.openPCMobileEasterEggPrompt, false)
        end
        if not pcWarnShown then
            pcWarnShown = true
            if notify then
                notify(t("Notice: Mobile Floating Binds is built for Mobile and is EXPERIMENTAL (allowed on PC for testing)."), Color3.fromRGB(245, 175, 55))
            end
        end
    end
end

local function getGuiParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    if get_hidden_gui then
        local ok, res = pcall(get_hidden_gui)
        if ok and res then return res end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then return core end
    local lp = Services.LP or game:GetService("Players").LocalPlayer
    return lp:WaitForChild("PlayerGui")
end

local function getViewportSize()
    local cam = Services.Camera or Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize
    if vp and vp.X > 10 and vp.Y > 10 then return vp end
    return Vector2.new(1280, 720)
end

-- ============================================================================
-- FULL KEY-ACTION & VIRTUAL HOLD SHORTCUT CATALOG (DOES PRACTICALLY EVERYTHING)
-- ============================================================================
local ACTION_LIST = {
    {
        id = "Action: Toggle NexOs UI", label = "NexOs", icon = LUCIDE.Misc, hold = false,
        onTap = function() if State.triggerToggleMenu then State.triggerToggleMenu() end end,
        isActive = function() return State.uiVisible == true end
    },
    {
        id = "Action: Dash Forward", label = "Dash!", icon = LUCIDE.Movement, hold = false,
        onTap = function()
            if State.triggerDashNow then State.triggerDashNow() end
            local m = UI.moduleButtons and UI.moduleButtons["Dash"]
            if m and m.IsActive and not m.IsActive() and m.SetActive then m.SetActive(true) end
        end
    },
    {
        id = "Action: Blink Forward", label = "Blink", icon = LUCIDE.Movement, hold = false,
        onTap = function() if State.triggerBlinkNow then State.triggerBlinkNow() end end
    },
    {
        id = "Action: Fly / Swim Up", label = "Up", icon = LUCIDE.Movement, hold = true,
        onHold = function(down) State.mobileFlyUp = (down == true) end,
        isActive = function() return State.mobileFlyUp == true end
    },
    {
        id = "Action: Fly / Swim Down", label = "Down", icon = LUCIDE.Movement, hold = true,
        onHold = function(down) State.mobileFlyDown = (down == true) end,
        isActive = function() return State.mobileFlyDown == true end
    },
    {
        id = "Action: Sprint Boost", label = "Sprint", icon = LUCIDE.Movement, hold = true,
        onHold = function(down)
            State.mobileSprintHold = (down == true)
            if not down and not State.shiftSprintHeld then Utils.releaseSprint() end
        end,
        isActive = function() return State.mobileSprintHold == true end
    },
    {
        id = "Action: Aimbot Hold", label = "Aimbot+", icon = LUCIDE.Combat, hold = true,
        onHold = function(down)
            if down and not S.AimbotActive then
                local m = UI.moduleButtons and UI.moduleButtons["Aimbot"]
                if m and m.SetActive then m.SetActive(true) end
            end
            State.mobileAimbotHold = (down == true)
        end,
        isActive = function() return State.mobileAimbotHold == true end
    },
    {
        id = "Action: Freecam Mode", label = "Freecam", icon = LUCIDE.Render, hold = false,
        onTap = function() if State.triggerToggleFreecam then State.triggerToggleFreecam() end end,
        isActive = function() return State.isFreecam == true end
    },
    {
        id = "Action: Rewind Time", label = "Rewind", icon = LUCIDE.Movement, hold = true,
        onHold = function(down) if State.triggerRewindHold then State.triggerRewindHold(down == true) end end,
        isActive = function()
            local m = UI.moduleButtons and UI.moduleButtons["Rewind (Flashback)"]
            return (m and m.IsActive and m.IsActive()) == true
        end
    },
    {
        id = "Action: Rewind Reset", label = "ClearRW", icon = LUCIDE.refreshCw or LUCIDE.Movement, hold = false,
        onTap = function() if State.triggerRewindReset then State.triggerRewindReset() end end
    },
    {
        id = "Action: SkyPush Lift", label = "SkyLift", icon = LUCIDE.Movement, hold = true,
        onHold = function(down) if State.triggerSkyPushLiftHold then State.triggerSkyPushLiftHold(down == true) end end
    },
    {
        id = "Action: SkyPush Prone", label = "SkyProne", icon = LUCIDE.Movement, hold = false,
        onTap = function() if State.triggerSkyPushProneToggle then State.triggerSkyPushProneToggle() end end
    },
    {
        id = "Action: Click-TP Tap Mode", label = "ClickTP", icon = LUCIDE.Player, hold = false,
        onHold = function(down) State.mobileClickTpMode = (down == true) end,
        isActive = function() return State.mobileClickTpMode == true end
    },
    {
        id = "Action: Click-Del Tap Mode", label = "ClickDel", icon = LUCIDE.Player, hold = false,
        onHold = function(down) State.mobileClickDelMode = (down == true) end,
        isActive = function() return State.mobileClickDelMode == true end
    },
    {
        id = "Action: Fire All Prompts", label = "Prompts", icon = LUCIDE.World, hold = false,
        onTap = function()
            local m = UI.moduleButtons and UI.moduleButtons["Fire All Prompts"]
            if m and m.SetActive then m.SetActive(true) end
        end
    },
    {
        id = "Action: Save Location", label = "SavePos", icon = LUCIDE.World, hold = false,
        onTap = function()
            local m = UI.moduleButtons and UI.moduleButtons["Save Current Location"]
            if m and m.SetActive then m.SetActive(true) end
        end
    },
    {
        id = "Action: Warp Location", label = "WarpPos", icon = LUCIDE.World, hold = false,
        onTap = function()
            local m = UI.moduleButtons and UI.moduleButtons["Warp to Saved Location"]
            if m and m.SetActive then m.SetActive(true) end
        end
    },
    {
        id = "Action: FE Emotes Key", label = "Emotes", icon = LUCIDE.Misc, hold = false,
        onTap = function() if State.triggerEmoteHubKey then State.triggerEmoteHubKey() end end
    },
    {
        id = "Action: AnimPicker Key", label = "Anims", icon = LUCIDE.Misc, hold = false,
        onTap = function() if State.triggerAnimPickerKey then State.triggerAnimPickerKey() end end
    },
    {
        id = "Action: Chat Macro", label = "Macro", icon = LUCIDE.Misc, hold = false,
        onTap = function() if State.triggerChatMacro then State.triggerChatMacro() end end
    },
    {
        id = "Action: Grab UserID", label = "UserID", icon = LUCIDE.Player, hold = false,
        onTap = function() if State.triggerGrabUserIdCrosshair then State.triggerGrabUserIdCrosshair() end end
    },
    {
        id = "Action: Panic Disable All", label = "PANIC", icon = LUCIDE.trash2, hold = false,
        onTap = function() if State.triggerPanicDisableAll then State.triggerPanicDisableAll() end end
    }
}

local ACTION_MAP = {}
for _, def in ipairs(ACTION_LIST) do
    ACTION_MAP[def.id] = def
end

-- Map normal UI keybind option labels -> exact Mobile Shortcut entries
local KEYBIND_TO_MOBILE = {
    ["Menu Toggle Key"]    = { target = "Action: Toggle NexOs UI", label = "NexOs", hold = false },
    ["Panic (Disable All)"]= { target = "Action: Panic Disable All", label = "PANIC", hold = false },
    ["Trigger Macro"]      = { target = "Action: Chat Macro", label = "Macro", hold = false },
    ["Trigger Macro Key"]  = { target = "Action: Chat Macro", label = "Macro", hold = false },
    ["Grab User ID"]       = { target = "Action: Grab UserID", label = "UserID", hold = false },
    ["Grab User ID (Hover)"]= { target = "Action: Grab UserID", label = "UserID", hold = false },
    ["Sprint Speed Boost"] = { target = "Action: Sprint Boost", label = "Sprint", hold = true },
    ["Dash"]               = { target = "Action: Dash Forward", label = "Dash!", hold = false },
    ["Dash Keybind"]       = { target = "Action: Dash Forward", label = "Dash!", hold = false },
    ["Blink Teleport"]     = { target = "Action: Blink Forward", label = "Blink", hold = false },
    ["Blink Key Bind"]     = { target = "Action: Blink Forward", label = "Blink", hold = false },
    ["Blink Bind"]         = { target = "Action: Blink Forward", label = "Blink", hold = false },
    ["Scroll Zooming"]      = { target = "Scroll Zooming", label = "Zoom", hold = true },
    ["Scroll Zooming Key"]  = { target = "Scroll Zooming", label = "Zoom", hold = true },
    ["Aimbot Hold Key"]    = { target = "Action: Aimbot Hold", label = "Aimbot+", hold = true },
    ["Aimbot Hold"]        = { target = "Action: Aimbot Hold", label = "Aimbot+", hold = true },
    ["Rewind (Flashback)"] = { target = "Action: Rewind Time", label = "Rewind", hold = true },
    ["Rewind Toggle Key"]  = { target = "Action: Rewind Time", label = "Rewind", hold = true },
    ["Sky Push"]           = { target = "Action: SkyPush Lift", label = "SkyLift", hold = true },
    ["Lift Target Key"]    = { target = "Action: SkyPush Lift", label = "SkyLift", hold = true },
    ["Lay Prone Key"]      = { target = "Action: SkyPush Prone", label = "SkyProne", hold = false },
    ["Click-Teleport"]     = { target = "Action: Click-TP Tap Mode", label = "ClickTP", hold = false },
    ["Click Teleport"]     = { target = "Action: Click-TP Tap Mode", label = "ClickTP", hold = false },
    ["Click-Delete"]       = { target = "Action: Click-Del Tap Mode", label = "ClickDel", hold = false },
    ["Click Delete"]       = { target = "Action: Click-Del Tap Mode", label = "ClickDel", hold = false },
    ["Spectate & Freecam"] = { target = "Action: Freecam Mode", label = "Freecam", hold = false },
    ["Freecam / Spectate"] = { target = "Action: Freecam Mode", label = "Freecam", hold = false },
    ["Fire All Prompts"]   = { target = "Action: Fire All Prompts", label = "Prompts", hold = false },
    ["Save Current Location"] = { target = "Action: Save Location", label = "SavePos", hold = false },
    ["Warp to Saved Location"] = { target = "Action: Warp Location", label = "WarpPos", hold = false },
    ["FE Emotes Hub"]      = { target = "Action: FE Emotes Key", label = "Emotes", hold = false },
    ["AnimPicker Menu"]    = { target = "Action: AnimPicker Key", label = "Anims", hold = false },
    ["Fly Bind"]           = { target = "Fly Mode", label = "Fly", hold = false },
    ["Fly Mode"]           = { target = "Fly Mode", label = "Fly", hold = false },
    ["Fly Bypass"]         = { target = "Fly Bypass", label = "FlyBP", hold = false },
    ["NoClip"]             = { target = "Noclip", label = "Noclip", hold = false },
    ["NoClip Bind"]        = { target = "Noclip", label = "Noclip", hold = false },
    ["Infinite Jump"]      = { target = "Infinite Jump", label = "InfJump", hold = false },
    ["InfJump Bind"]       = { target = "Infinite Jump", label = "InfJump", hold = false },
    ["Auto Bunnyhop"]      = { target = "Auto Bunnyhop", label = "BHop", hold = false },
    ["Bunnyhop Bind"]      = { target = "Auto Bunnyhop", label = "BHop", hold = false },
    ["Ghost Mode"]         = { target = "Ghost Mode", label = "Ghost", hold = false },
    ["Ghost Bind"]         = { target = "Ghost Mode", label = "Ghost", hold = false },
    ["Jump Power"]         = { target = "Jump Power", label = "JumpPow", hold = false },
    ["JumpStrength Bind"]  = { target = "Jump Power", label = "JumpPow", hold = false },
    ["Wall Walk"]          = { target = "Wall Walk", label = "WallWalk", hold = false },
    ["Wall Walk Key"]      = { target = "Wall Walk", label = "WallWalk", hold = false },
    ["Walk Fling"]         = { target = "Walk Fling", label = "WFling", hold = false },
    ["Walk Fling Bind"]    = { target = "Walk Fling", label = "WFling", hold = false },
    ["Auto Clicker"]       = { target = "Auto Clicker", label = "Clicker", hold = false },
    ["Auto Clicker Bind"]  = { target = "Auto Clicker", label = "Clicker", hold = false },
    ["Autoplay Bot"]       = { target = "Autoplay Bot", label = "Bot", hold = false },
    ["Autoplay Bot Bind"]  = { target = "Autoplay Bot", label = "Bot", hold = false },
    ["Tool Kill Aura"]     = { target = "Tool Kill Aura", label = "KillAura", hold = false },
    ["Triggerbot"]         = { target = "Triggerbot", label = "TrigBot", hold = false },
    ["Viewport ESP"]       = { target = "Viewport ESP", label = "V-ESP", hold = false },
    ["Toggle Keybind"]     = { target = "Viewport ESP", label = "V-ESP", hold = false },
    ["Minimap"]            = { target = "Minimap", label = "Minimap", hold = false },
    ["Minimap Key"]        = { target = "Minimap", label = "Minimap", hold = false },
    ["PaperDoll Key"]      = { target = "PaperDoll HUD", label = "Doll", hold = false },
    ["ESP Preview Key"]    = { target = "ESP Preview", label = "Preview", hold = false },
}

local BUTTON_SHAPES = { "Pill", "Square Card", "Circle", "Sharp Edge" }
local CATEGORIES = { "All", "Actions", "Movement", "Combat", "Player", "Render", "World", "Misc" }
local THEME_LIST = {
    "Galaxy", "Purple", "Red", "Green", "Blue", "Yellow", "Cyan",
    "Pink", "Orange", "Sunset", "Emerald", "Midnight", "Gold Rush", "Rainbow"
}

local DEFAULT_PACK = {
    { target = "Fly Mode", label = "Fly", x = 0.88, y = 0.36, hold = false },
    { target = "Action: Fly / Swim Up", label = "Up", x = 0.77, y = 0.36, hold = true },
    { target = "Action: Fly / Swim Down", label = "Down", x = 0.77, y = 0.46, hold = true },
    { target = "Action: Dash Forward", label = "Dash!", x = 0.88, y = 0.46, hold = false },
    { target = "Action: Blink Forward", label = "Blink", x = 0.88, y = 0.56, hold = false },
    { target = "Scroll Zooming", label = "Zoom", x = 0.77, y = 0.56, hold = true }
}

local FLIGHT_KIT = {
    { target = "Fly Mode", label = "Fly", hold = false },
    { target = "Action: Fly / Swim Up", label = "Up", hold = true },
    { target = "Action: Fly / Swim Down", label = "Down", hold = true },
    { target = "Noclip", label = "Noclip", hold = false }
}

local KEYS_KIT = {
    { target = "Action: Dash Forward", label = "Dash!", hold = false },
    { target = "Action: Blink Forward", label = "Blink", hold = false },
    { target = "Action: Sprint Boost", label = "Sprint", hold = true },
    { target = "Scroll Zooming", label = "Zoom", hold = true },
    { target = "Action: Click-TP Tap Mode", label = "ClickTP", hold = false },
    { target = "Action: Toggle NexOs UI", label = "NexOs", hold = false }
}

local overlayGui, overlayRoot, rootUiScale, bindsLayer = nil, nil, nil, nil
local dockBar, dockBgGrad, dockItemsHolder, sheetPanel, sheetScale, pageScroll = nil, nil, nil, nil, nil, nil
local modulesTopStrip, modulesSearchWrap, modulesSearchBox, modulesSearchClear, modulesSearchIcon, modulesSearchStroke, modulesCatBar = nil, nil, nil, nil, nil, nil, nil
local sheetUserDragged, dockUserDragged, dockDragSuppressClick = false, false, false
local suppressAutoOpenSheet = false
local shHeaderRef, fillLRef, fillRRef, shOffBtnRef = nil, nil, nil, nil
local dockItems = {}
local liveButtonRefs = {}
local guiConnections = {}
local pillConnections = {}
local syncLoopRunning = false
local lockToggleControl, mainToggleControl, shapeDropRef = nil, nil, nil
local actionFlashUntil = {}

local sheetOpen = false
local activeDockTab = "Home"
local selectedCatFilter = "All"
local searchQuery = ""

S.MobileBinds = type(S.MobileBinds) == "table" and S.MobileBinds or {}
S.MobileBindScale = tonumber(S.MobileBindScale) or 1.0
S.MobileBindOpacity = tonumber(S.MobileBindOpacity) or 0.88
S.MobileOptionOpacity = tonumber(S.MobileOptionOpacity) or 0.48
if not table.find(BUTTON_SHAPES, S.MobileBindShape) then S.MobileBindShape = "Pill" end

local function isGlassTheme()
    return S.UITransparencyMode == "See-Through"
end

local function getCardTrans(boost)
    local op = math.clamp(tonumber(S.MobileOptionOpacity) or 0.48, 0.10, 0.90)
    local eff = isGlassTheme() and (op * 0.70) or op
    return math.clamp(1 - eff - (boost or 0), 0.12, 0.92)
end

local function getGalaxyColor()
    if UI.getGalaxyBgColor then return UI.getGalaxyBgColor() end
    return Color3.fromRGB(10, 11, 16)
end

local function getThemePair()
    local col1 = (State and State.currentThemeColor) or Color3.fromRGB(141, 47, 196)
    local col2 = (State and State.currentThemeGradientColor) or col1
    if S.ThemeColor == "Rainbow" or S.ThemeGradientStyle == "Rainbow Animated" then
        local h = (tick() * 0.22) % 1
        col1 = Color3.fromHSV(h, 0.82, 1)
        col2 = Color3.fromHSV((h + 0.28) % 1, 0.82, 1)
    end
    return col1, col2
end

local function computeEffectiveBindScale()
    local vp = getViewportSize()
    local ref = isMobileDevice()
        and math.clamp(math.min(vp.X / 844, vp.Y / 390), 0.74, 1.32)
        or math.clamp(math.min(vp.X / 1366, vp.Y / 768), 0.78, 1.28)
    local userMult = math.clamp(tonumber(S.MobileBindScale) or 1.0, 0.65, 1.80)
    return math.clamp(ref * userMult, 0.55, 2.0)
end

local function sanitizeBindEntries()
    if type(S.MobileBinds) ~= "table" then S.MobileBinds = {} end
    local clean, seen = {}, {}
    for _, item in ipairs(S.MobileBinds) do
        if type(item) == "table" and type(item.target) == "string" and item.target ~= "" and not seen[item.target] then
            seen[item.target] = true
            item.x = math.clamp(tonumber(item.x) or 0.85, 0.05, 0.95)
            item.y = math.clamp(tonumber(item.y) or 0.50, 0.10, 0.90)
            item.hold = (item.hold == true)
            item.label = type(item.label) == "string" and item.label or ""
            table.insert(clean, item)
        end
    end
    S.MobileBinds = clean
end
sanitizeBindEntries()

local function getBindByTarget(targetName)
    for idx, item in ipairs(S.MobileBinds) do
        if item.target == targetName then return item, idx end
    end
    return nil, nil
end

local function getModuleObj(targetName)
    return UI and UI.moduleButtons and UI.moduleButtons[targetName]
end

local function getModuleCategoryIcon(targetName)
    local act = ACTION_MAP[targetName]
    if act and act.icon then return act.icon end
    local cat = UI and UI.moduleCategories and UI.moduleCategories[targetName]
    return LUCIDE[cat] or LUCIDE.Modules or ""
end

local function isActionEntry(targetName)
    return ACTION_MAP[targetName] ~= nil
end

local scaleSliderRef, opacitySliderRef, optOpacitySliderRef, autoEnableCtrl, autoOpenCtrl, modeDropRef, dockPcCtrl = nil, nil, nil, nil, nil, nil, nil
local lastMeasuredDockOffY = nil

local function getCurrentMobileModeId()
    local m = S.MobileInputMode
    if m == "keyboard" or m == "modules" or m == "both" then return m end
    if S.DeltaKeyboardRemembered == true and S.MobileFloatingBindsEnabled == true then return "both" end
    if S.MobileFloatingBindsEnabled == true then return "modules" end
    return "keyboard"
end

local function computeDockBottomOffset()
    local backpackEnabled = true
    pcall(function()
        backpackEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
    end)
    local liveHotbarH = 0
    local hotbarVisible = false
    pcall(function()
        local cg = game:GetService("CoreGui")
        local rg = cg and cg:FindFirstChild("RobloxGui")
        local bp = rg and rg:FindFirstChild("Backpack")
        local hb = bp and bp:FindFirstChild("Hotbar")
        if hb and hb.Visible and hb.AbsoluteSize.Y > 10 then
            hotbarVisible = true
            local vp = getViewportSize()
            local distBottom = vp.Y - hb.AbsolutePosition.Y
            if distBottom > 20 and distBottom < 200 then
                liveHotbarH = distBottom
            end
        end
    end)
    if not backpackEnabled and not hotbarVisible then
        return -18
    end
    local minScreenClearPx = hotbarVisible and (liveHotbarH + 14) or ((isMobileDevice() or UserInputService.TouchEnabled) and 92 or 84)
    return -math.clamp(math.ceil(minScreenClearPx), 78, 160)
end

local function syncAllMobileOptionControls()
    if lockToggleControl and lockToggleControl.Set then lockToggleControl.Set(S.MobileBindLock == true) end
    if shapeDropRef and shapeDropRef.Set then shapeDropRef.Set(S.MobileBindShape or "Pill") end
    if modeDropRef and modeDropRef.Set then
        local m = getCurrentMobileModeId()
        modeDropRef.Set(m == "both" and "Both" or (m == "modules" and "Modules Only" or "Keyboard"))
    end
    if scaleSliderRef and scaleSliderRef.Set then scaleSliderRef.Set(math.round((S.MobileBindScale or 1.0) * 100)) end
    if opacitySliderRef and opacitySliderRef.Set then opacitySliderRef.Set(math.round((S.MobileBindOpacity or 0.88) * 100)) end
    if optOpacitySliderRef and optOpacitySliderRef.Set then optOpacitySliderRef.Set(math.round((S.MobileOptionOpacity or 0.48) * 100)) end
    if autoEnableCtrl and autoEnableCtrl.Set then autoEnableCtrl.Set(S.MobileBindsAutoShow == true) end
    if autoOpenCtrl and autoOpenCtrl.Set then autoOpenCtrl.Set(S.MobileAutoOpenFieldUI ~= false) end
    if dockPcCtrl and dockPcCtrl.Set then dockPcCtrl.Set(S.ShowMobileDockOnPC == true) end
    if UI._syncShowMobileDockToggles then pcall(UI._syncShowMobileDockToggles, S.ShowMobileDockOnPC == true) end
    if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
    if UI._syncMobilePromptStatus then pcall(UI._syncMobilePromptStatus) end
end
UI._syncMobileAllControls = syncAllMobileOptionControls

local function updateSheetPageLayout()
    if not pageScroll or not pageScroll.Parent then return end
    local isMods = (activeDockTab == "Modules")
    if modulesTopStrip then modulesTopStrip.Visible = isMods end
    if isMods then
        pageScroll.Position = UDim2.new(0, 7, 0, 102)
        pageScroll.Size = UDim2.new(1, -14, 1, -107)
    else
        pageScroll.Position = UDim2.new(0, 7, 0, 37)
        pageScroll.Size = UDim2.new(1, -14, 1, -42)
    end
end

local function layoutDockAndSheet()
    local vp = getViewportSize()
    local virtW, virtH = vp.X, vp.Y
    local dockOffY = computeDockBottomOffset()
    lastMeasuredDockOffY = dockOffY
    if dockBar and dockBar.Parent then
        if not dockUserDragged then
            dockBar.Position = UDim2.new(0.5, 0, 1, dockOffY)
        end
        if UI.clampFrameToViewport then
            UI.clampFrameToViewport(dockBar, false, 1, 12)
        end
    end
    if sheetPanel and sheetPanel.Parent then
        local anchorBottomY = dockOffY - 64
        local sw = math.min(456, math.max(1, math.floor(virtW - 24)))
        local maxFitH = math.max(176, math.floor(virtH + anchorBottomY - 40))
        local sh = math.min(364, maxFitH)
        sheetPanel.Size = UDim2.fromOffset(sw, sh)
        if not sheetUserDragged then
            sheetPanel.Position = UDim2.new(0.5, 0, 1, anchorBottomY)
        end
        if UI.clampFrameToViewport then
            UI.clampFrameToViewport(sheetPanel, false, 1, 12)
        end
    end
    updateSheetPageLayout()
end

local function isTargetActive(targetName, forHoldPill)
    local act = ACTION_MAP[targetName]
    if act then
        if act.isActive then return act.isActive() == true end
        local flashEnd = actionFlashUntil[targetName]
        if flashEnd and os.clock() < flashEnd then return true end
        return false
    end
    if UI.isModuleDisabled and UI.isModuleDisabled(targetName) then
        return false
    end
    if targetName == "Scroll Zooming" then
        if forHoldPill then
            return State.optifineZoomWanted == true
        end
        local mod = getModuleObj(targetName)
        return ((mod and mod.IsActive and mod.IsActive()) == true) or (State.optifineZoomWanted == true)
    end
    local mod = getModuleObj(targetName)
    if mod and mod.IsToggle == false then
        local flashEnd = actionFlashUntil[targetName]
        if flashEnd and os.clock() < flashEnd then return true end
    end
    if mod and mod.IsActive then return mod.IsActive() == true end
    return false
end

local function setTargetActive(targetName, stateBool, isHoldGesture)
    local act = ACTION_MAP[targetName]
    if act then
        if act.onHold then
            act.onHold(stateBool == true)
        elseif stateBool and act.onTap then
            actionFlashUntil[targetName] = os.clock() + 0.24
            act.onTap()
        end
        if UI.playSound then UI.playSound(stateBool and "toggle_on" or "toggle_off") end
        return
    end
    if stateBool == true and UI.isModuleDisabled and UI.isModuleDisabled(targetName) then
        if notify then notify(t("'%s' is disabled in Module Manager", t(targetName)), Color3.fromRGB(180, 180, 185)) end
        return
    end
    if targetName == "Scroll Zooming" then
        local mod = getModuleObj(targetName)
        if isHoldGesture and State.triggerOptifineZoomHold then
            State.triggerOptifineZoomHold(stateBool == true)
            if not stateBool and mod and mod.IsActive and mod.IsActive() and S.OptifineZoomMode ~= "Hold Key" and mod.SetActive then
                mod.SetActive(false)
            end
            if UI.playSound then UI.playSound(stateBool and "toggle_on" or "toggle_off") end
            return
        end
        if not stateBool then
            if State.triggerOptifineZoomHold then State.triggerOptifineZoomHold(false) end
            if mod and mod.SetActive then mod.SetActive(false) end
            if UI.playSound then UI.playSound("toggle_off") end
            return
        end
    end
    local mod = getModuleObj(targetName)
    if not mod then return end
    if mod.SetActive then
        mod.SetActive(stateBool == true)
        if UI.playSound then UI.playSound(stateBool and "toggle_on" or "toggle_off") end
    end
end

local function triggerTargetTap(targetName, directToggleOnly)
    local act = ACTION_MAP[targetName]
    if act then
        if act.onHold then
            local nextState = not isTargetActive(targetName, true)
            act.onHold(nextState)
            if UI.playSound then UI.playSound(nextState and "toggle_on" or "toggle_off") end
        elseif act.onTap then
            actionFlashUntil[targetName] = os.clock() + 0.24
            act.onTap()
            if UI.playSound then UI.playSound("click") end
        end
        return
    end
    local mod = getModuleObj(targetName)
    if not mod then return end
    if UI.isModuleDisabled and UI.isModuleDisabled(targetName) then
        if targetName == "Scroll Zooming" and State.triggerOptifineZoomHold then State.triggerOptifineZoomHold(false) end
        if mod.IsActive and mod.IsActive() and mod.SetActive then mod.SetActive(false) end
        if notify then notify(t("'%s' is disabled in Module Manager", t(targetName)), Color3.fromRGB(180, 180, 185)) end
        return
    end

    if mod.IsToggle == false then
        local hasField = (UI.moduleHasInputFields and UI.moduleHasInputFields(targetName) == true)
        local unconfiguredField = hasField and (not UI.isModuleFieldConfigured or not UI.isModuleFieldConfigured(targetName))
        if (not directToggleOnly) and UI.openModuleSettingsInUI and mod.HasOptions and ((not mod.SetActive) or (unconfiguredField and S.MobileAutoOpenFieldUI ~= false)) then
            UI.openModuleSettingsInUI(targetName, true)
            if UI.playSound then UI.playSound("click") end
        elseif mod.SetActive then
            mod.SetActive(true)
            actionFlashUntil[targetName] = os.clock() + 0.22
            if UI.playSound then UI.playSound("click") end
        elseif UI.openModuleSettingsInUI and mod.HasOptions then
            UI.openModuleSettingsInUI(targetName, true)
            if UI.playSound then UI.playSound("click") end
        end
        return
    end

    local cur = isTargetActive(targetName, false)
    if cur then
        actionFlashUntil[targetName] = nil
        if targetName == "Scroll Zooming" and State.triggerOptifineZoomHold then
            State.triggerOptifineZoomHold(false)
        end
        if mod.SetActive then
            mod.SetActive(false)
            if UI.playSound then UI.playSound("toggle_off") end
        end
        return
    end

    local isFieldUnconfigured = (not UI.isModuleFieldConfigured or not UI.isModuleFieldConfigured(targetName))
    local wantsFieldJump = (not directToggleOnly)
        and (S.MobileAutoOpenFieldUI ~= false)
        and (UI.moduleHasInputFields and UI.moduleHasInputFields(targetName) == true)
        and isFieldUnconfigured
        and (not UI.isModuleMenuOpen or not UI.isModuleMenuOpen(targetName))
    if wantsFieldJump and UI.openModuleSettingsInUI then
        UI.openModuleSettingsInUI(targetName, true)
        if UI.playSound then UI.playSound("click") end
        return
    end

    if mod.SetActive then
        mod.SetActive(true)
        if targetName == "Scroll Zooming" and S.OptifineZoomMode ~= "Hold Key" and S.OptifineZoomMode ~= "Direct On/Off" and State.triggerOptifineZoomHold then
            State.triggerOptifineZoomHold(true)
        end
        if UI.playSound then UI.playSound("toggle_on") end
    end
end

local function releaseAllActiveHolds()
    State.mobileFlyUp = false
    State.mobileFlyDown = false
    State.mobileSprintHold = false
    State.mobileAimbotHold = false
    if State.triggerOptifineZoomHold then
        pcall(State.triggerOptifineZoomHold, false)
    end
    for _, entry in ipairs(S.MobileBinds) do
        if entry.hold and isTargetActive(entry.target, true) then
            pcall(setTargetActive, entry.target, false, true)
        end
    end
end

local function clampPositionFraction(xFrac, yFrac, btnW, btnH)
    local sc = computeEffectiveBindScale()
    local vp = getViewportSize()
    local virtW, virtH = math.max(200, vp.X), math.max(200, vp.Y)
    local effW, effH = btnW * sc, btnH * sc
    local bottomReserve = math.max(66, math.abs(computeDockBottomOffset()) + 12)
    local minX = math.clamp((effW * 0.5 + 8) / virtW, 0.04, 0.45)
    local maxX = math.clamp(1 - minX, 0.55, 0.96)
    local minY = math.clamp((effH * 0.5 + 36) / virtH, 0.08, 0.45)
    local maxY = math.clamp((virtH - effH * 0.5 - bottomReserve) / virtH, 0.45, 0.88)
    return math.clamp(xFrac, minX, maxX), math.clamp(yFrac, minY, maxY)
end

local rebuildFloatingButtons, renderSheetPage, updateDockVisuals, syncAllVisuals

syncAllVisuals = function()
    local col1, col2 = getThemePair()
    local glass = isGlassTheme()
    local isGalaxy = (S.ThemeColor == "Galaxy")
    local userOpacity = math.clamp(tonumber(S.MobileBindOpacity) or 0.88, 0.25, 1.0)
    local inactiveTrans = glass and math.clamp(1 - userOpacity * 0.65, 0.25, 0.85) or math.clamp(1 - userOpacity, 0.04, 0.72)
    local activeTrans = glass and math.clamp(inactiveTrans - 0.14, 0.10, 0.68) or math.clamp(inactiveTrans, 0.02, 0.65)

    for targetName, ref in pairs(liveButtonRefs) do
        if ref.frame and ref.frame.Parent then
            local isDis = (not isActionEntry(targetName)) and (UI.isModuleDisabled and UI.isModuleDisabled(targetName) == true)
            local on = (not isDis) and isTargetActive(targetName, ref.entry and ref.entry.hold == true)
            ref.frame.BackgroundTransparency = isDis and math.clamp(inactiveTrans + 0.14, 0.15, 0.82) or (on and activeTrans or inactiveTrans)
            ref.stroke.Color = isDis and Color3.fromRGB(92, 46, 52) or (on and PALETTE.TextSecondary or PALETTE.Border)
            ref.stroke.Thickness = on and 1.6 or 1.0
            if ref.grad then
                ref.grad.Color = on
                    and ColorSequence.new({
                        ColorSequenceKeypoint.new(0, col1:Lerp(Color3.fromRGB(16, 17, 26), 0.35)),
                        ColorSequenceKeypoint.new(1, col2:Lerp(Color3.fromRGB(10, 11, 18), 0.58))
                    })
                    or ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 20, 29)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 10, 15))
                    })
            end
            if ref.icon then
                ref.icon.ImageColor3 = isDis and Color3.fromRGB(115, 118, 130) or (on and Color3.fromRGB(255, 255, 255) or col1:Lerp(Color3.fromRGB(195, 200, 218), 0.58))
            end
            if ref.indicator then
                ref.indicator.BackgroundColor3 = isDis and Color3.fromRGB(120, 58, 62) or (on and Color3.fromRGB(72, 238, 138) or Color3.fromRGB(78, 84, 102))
            end
            if ref.title then
                ref.title.TextColor3 = isDis and PALETTE.TextMuted or (on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(218, 222, 236))
            end
            if ref.badge then
                ref.badge.Text = isDis and "DIS" or (ref.entry.hold and "HOLD" or (isActionEntry(targetName) and "ACT" or "TAP"))
                ref.badge.TextColor3 = isDis and Color3.fromRGB(185, 95, 100) or (on and Color3.fromRGB(230, 238, 255) or (ref.entry.hold and Color3.fromRGB(235, 182, 72) or PALETTE.TextMuted))
            end
            if ref.sharpH and ref.sharpV then
                ref.sharpH.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or col1
                ref.sharpV.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or col2
            end
        end
    end

    if dockBar and dockBar.Parent then
        dockBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        dockBar.BackgroundTransparency = glass and 0.28 or 0.08
        if dockBgGrad then
            dockBgGrad.Color = isGalaxy
                and ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 13, 30)),
                    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(10, 12, 22)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 18, 32))
                })
                or ColorSequence.new({
                    ColorSequenceKeypoint.new(0, col1:Lerp(PALETTE.BgWindow, 0.84)),
                    ColorSequenceKeypoint.new(1, col2:Lerp(PALETTE.BgWindow, 0.88))
                })
        end
        local dStroke = dockBar:FindFirstChildOfClass("UIStroke")
        if dStroke then
            dStroke.Color = PALETTE.Border
        end
    end

    if sheetPanel and sheetPanel.Parent then
        sheetPanel.BackgroundColor3 = PALETTE.BgWindow
        sheetPanel.BackgroundTransparency = glass and 0.34 or 0.14
        local sStroke = sheetPanel:FindFirstChildOfClass("UIStroke")
        if sStroke then sStroke.Color = PALETTE.Border end
        if shHeaderRef then
            local hdrCol = isGalaxy and getGalaxyColor() or Color3.fromRGB(255, 255, 255)
            shHeaderRef.BackgroundColor3 = hdrCol
            if fillLRef then fillLRef.BackgroundColor3 = isGalaxy and hdrCol or col1 end
            if fillRRef then
                local rightCol = (S.ThemeGradientStyle == "Solid Color" or S.ThemeGradientStyle == "Glow Accent") and col1 or col2
                fillRRef.BackgroundColor3 = isGalaxy and hdrCol or rightCol
            end
        end
        if modulesSearchWrap and modulesSearchWrap.Parent then
            local focused = modulesSearchBox and modulesSearchBox:IsFocused()
            modulesSearchWrap.BackgroundTransparency = getCardTrans(0)
            if modulesSearchIcon then modulesSearchIcon.ImageColor3 = col1 end
            if modulesSearchStroke then
                if not focused then modulesSearchStroke.Color = (searchQuery ~= "") and PALETTE.Border or PALETTE.BorderSoft end
            end
        end
    end
end

local function computeShapeDimensions(shapeName, displayName)
    local textLen = math.max(3, #displayName)
    if shapeName == "Circle" then return 64, 64, UDim.new(1, 0)
    elseif shapeName == "Square Card" then return math.clamp(textLen * 6.5 + 34, 78, 122), 56, UDim.new(0, 8)
    elseif shapeName == "Sharp Edge" then return math.clamp(textLen * 7 + 44, 98, 164), 42, UDim.new(0, 4) end
    return math.clamp(textLen * 7 + 44, 96, 162), 42, UDim.new(1, 0)
end

rebuildFloatingButtons = function()
    if UI.refreshMobileBindPins then pcall(UI.refreshMobileBindPins) end
    for _, conn in ipairs(pillConnections) do pcall(function() conn:Disconnect() end) end
    pillConnections = {}
    if not bindsLayer or not bindsLayer.Parent then return end
    bindsLayer.Visible = (S.MobileFloatingBindsEnabled == true)
    for _, ch in ipairs(bindsLayer:GetChildren()) do ch:Destroy() end
    liveButtonRefs = {}
    sanitizeBindEntries()

    local effPillScale = computeEffectiveBindScale()
    local shapeName = S.MobileBindShape or "Pill"

    for _, entry in ipairs(S.MobileBinds) do
        local actDef = ACTION_MAP[entry.target]
        local displayName = (entry.label ~= "" and entry.label) or (actDef and actDef.label) or t(entry.target)
        local btnW, btnH, cornerRad = computeShapeDimensions(shapeName, displayName)
        local xF, yF = clampPositionFraction(entry.x, entry.y, btnW, btnH)
        entry.x, entry.y = xF, yF

        local pill = Instance.new("TextButton")
        pill.Name = "MobBind_" .. entry.target
        pill.AnchorPoint = Vector2.new(0.5, 0.5)
        pill.Size = UDim2.fromOffset(btnW, btnH)
        pill.Position = UDim2.fromScale(xF, yF)
        pill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        pill.BorderSizePixel = 0; pill.AutoButtonColor = false; pill.Text = ""
        pill.ClipsDescendants = true; pill.Active = true; pill.ZIndex = 10; pill.Parent = bindsLayer
        Instance.new("UIScale", pill).Scale = effPillScale
        Instance.new("UICorner", pill).CornerRadius = cornerRad
        local grad = Instance.new("UIGradient", pill); grad.Rotation = 35
        local stroke = Instance.new("UIStroke", pill); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        if UI._attachCarbonBg and S.PanelCarbonBg ~= false then
            UI._attachCarbonBg(pill, 9, 0.36, 0.56, 0)
        end
        if UI.attachGalaxyTarget then
            UI.attachGalaxyTarget(pill, 4, 0.50)
        end

        local iconImg, indicator, titleLbl, badgeLbl, sharpH, sharpV
        local catAsset = getModuleCategoryIcon(entry.target)

        if shapeName == "Circle" then
            iconImg = Instance.new("ImageLabel"); iconImg.Size = UDim2.fromOffset(16, 16); iconImg.AnchorPoint = Vector2.new(0.5, 0); iconImg.Position = UDim2.new(0.5, 0, 0, 8)
            iconImg.BackgroundTransparency = 1; iconImg.Image = catAsset; iconImg.ScaleType = Enum.ScaleType.Fit; iconImg.ZIndex = 12; iconImg.Parent = pill

            titleLbl = Instance.new("TextLabel"); titleLbl.Size = UDim2.new(1, -10, 0, 18); titleLbl.Position = UDim2.new(0, 5, 0, 26)
            titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 9; titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
            titleLbl.Text = displayName; titleLbl.ZIndex = 12; titleLbl.Parent = pill

            indicator = Instance.new("Frame"); indicator.Size = UDim2.fromOffset(6, 6); indicator.AnchorPoint = Vector2.new(0.5, 1); indicator.Position = UDim2.new(0.5, 0, 1, -6)
            indicator.BorderSizePixel = 0; indicator.ZIndex = 12; indicator.Parent = pill; Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)
        elseif shapeName == "Square Card" then
            iconImg = Instance.new("ImageLabel"); iconImg.Size = UDim2.fromOffset(14, 14); iconImg.Position = UDim2.new(0, 8, 0, 7)
            iconImg.BackgroundTransparency = 1; iconImg.Image = catAsset; iconImg.ScaleType = Enum.ScaleType.Fit; iconImg.ZIndex = 12; iconImg.Parent = pill

            indicator = Instance.new("Frame"); indicator.Size = UDim2.fromOffset(7, 7); indicator.Position = UDim2.new(1, -14, 0, 10)
            indicator.BorderSizePixel = 0; indicator.ZIndex = 12; indicator.Parent = pill; Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

            titleLbl = Instance.new("TextLabel"); titleLbl.Size = UDim2.new(1, -12, 0, 18); titleLbl.Position = UDim2.new(0, 6, 0, 23)
            titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 9.5; titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
            titleLbl.Text = displayName; titleLbl.ZIndex = 12; titleLbl.Parent = pill

            badgeLbl = Instance.new("TextLabel"); badgeLbl.Size = UDim2.new(1, -12, 0, 11); badgeLbl.Position = UDim2.new(0, 6, 1, -14)
            badgeLbl.BackgroundTransparency = 1; badgeLbl.Font = Enum.Font.GothamBold; badgeLbl.TextSize = 8; badgeLbl.ZIndex = 12; badgeLbl.Parent = pill
        else
            iconImg = Instance.new("ImageLabel"); iconImg.Size = UDim2.fromOffset(14, 14); iconImg.Position = UDim2.new(0, 11, 0.5, -7)
            iconImg.BackgroundTransparency = 1; iconImg.Image = catAsset; iconImg.ScaleType = Enum.ScaleType.Fit; iconImg.ZIndex = 12; iconImg.Parent = pill

            titleLbl = Instance.new("TextLabel"); titleLbl.Size = UDim2.new(1, -44, 0, 18); titleLbl.Position = UDim2.new(0, 30, 0, 5)
            titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 10.5
            titleLbl.TextXAlignment = Enum.TextXAlignment.Left; titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
            titleLbl.Text = displayName; titleLbl.ZIndex = 12; titleLbl.Parent = pill

            badgeLbl = Instance.new("TextLabel"); badgeLbl.Size = UDim2.new(1, -44, 0, 12); badgeLbl.Position = UDim2.new(0, 30, 1, -16)
            badgeLbl.BackgroundTransparency = 1; badgeLbl.Font = Enum.Font.GothamBold; badgeLbl.TextSize = 8
            badgeLbl.TextXAlignment = Enum.TextXAlignment.Left; badgeLbl.ZIndex = 12; badgeLbl.Parent = pill

            indicator = Instance.new("Frame"); indicator.Size = UDim2.fromOffset(5, 16); indicator.Position = UDim2.new(1, -11, 0.5, -8)
            indicator.BorderSizePixel = 0; indicator.ZIndex = 12; indicator.Parent = pill; Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

            if shapeName == "Sharp Edge" then
                sharpH = Instance.new("Frame"); sharpH.Size = UDim2.new(0, 10, 0, 2); sharpH.AnchorPoint = Vector2.new(1, 1); sharpH.Position = UDim2.new(1, 0, 1, 0); sharpH.BorderSizePixel = 0; sharpH.ZIndex = 13; sharpH.Parent = pill
                sharpV = Instance.new("Frame"); sharpV.Size = UDim2.new(0, 2, 0, 10); sharpV.AnchorPoint = Vector2.new(1, 1); sharpV.Position = UDim2.new(1, 0, 1, 0); sharpV.BorderSizePixel = 0; sharpV.ZIndex = 13; sharpV.Parent = pill
            end
        end

        liveButtonRefs[entry.target] = {
            frame = pill, stroke = stroke, grad = grad, icon = iconImg,
            indicator = indicator, title = titleLbl, badge = badgeLbl, sharpH = sharpH, sharpV = sharpV, entry = entry
        }

        local activeInput, pressStartPos, origFracX, origFracY, movedAsDrag, holdTriggeredOnPress = nil, Vector3.zero, entry.x, entry.y, false, false
        local stateConn = nil
        local function finishPillInput(wasCancelled)
            if not activeInput then return end
            activeInput = nil
            if stateConn then pcall(function() stateConn:Disconnect() end); stateConn = nil end
            pcall(function() motion(pill, 0.10, { Size = UDim2.fromOffset(btnW, btnH) }, Enum.EasingStyle.Quad) end)
            if movedAsDrag and not wasCancelled then
                if saveMobileBinds then pcall(saveMobileBinds) end
            elseif holdTriggeredOnPress then
                holdTriggeredOnPress = false
                setTargetActive(entry.target, false, true); syncAllVisuals()
            elseif not wasCancelled then
                if entry.hold then
                    setTargetActive(entry.target, not isTargetActive(entry.target, true), true)
                else
                    triggerTargetTap(entry.target)
                end
                syncAllVisuals()
                if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
            end
        end

        pill.InputBegan:Connect(function(inp)
            if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
            if activeInput then finishPillInput(true) end
            activeInput = inp; pressStartPos = inp.Position; origFracX, origFracY = entry.x, entry.y
            movedAsDrag = false; holdTriggeredOnPress = false
            pcall(function() motion(pill, 0.08, { Size = UDim2.fromOffset(btnW * 0.94, btnH * 0.94) }, Enum.EasingStyle.Quad) end)
            stateConn = inp:GetPropertyChangedSignal("UserInputState"):Connect(function()
                if inp.UserInputState == Enum.UserInputState.Cancel then
                    finishPillInput(true)
                elseif inp.UserInputState == Enum.UserInputState.End then
                    finishPillInput(false)
                end
            end)
            table.insert(pillConnections, stateConn)
            if entry.hold and S.MobileBindLock then
                if UI.isModuleDisabled and UI.isModuleDisabled(entry.target) then
                    if notify then notify(t("'%s' is disabled in Module Manager", t(entry.target)), Color3.fromRGB(180, 180, 185)) end
                else
                    holdTriggeredOnPress = true
                    setTargetActive(entry.target, true, true)
                    syncAllVisuals()
                end
            end
        end)

        pill.Destroying:Connect(function()
            if stateConn then pcall(function() stateConn:Disconnect() end); stateConn = nil end
            if holdTriggeredOnPress then
                holdTriggeredOnPress = false
                pcall(setTargetActive, entry.target, false, true)
            end
        end)

        local moveConn = UserInputService.InputChanged:Connect(function(inp)
            if not activeInput then return end
            local isSame = (inp == activeInput) or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement)
            if not isSame then return end
            local delta = inp.Position - pressStartPos
            if not S.MobileBindLock and delta.Magnitude >= 8 then
                movedAsDrag = true
                local vp = getViewportSize()
                local cx, cy = clampPositionFraction(origFracX + delta.X / math.max(100, vp.X), origFracY + delta.Y / math.max(100, vp.Y), btnW, btnH)
                entry.x, entry.y = cx, cy
                pill.Position = UDim2.fromScale(cx, cy)
            end
        end)
        table.insert(pillConnections, moveConn)

        local endConn = UserInputService.InputEnded:Connect(function(inp)
            if not activeInput then return end
            local isMatch = (inp == activeInput) or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseButton1)
            if not isMatch then return end
            finishPillInput(inp.UserInputState == Enum.UserInputState.Cancel)
        end)
        table.insert(pillConnections, endConn)
    end
    syncAllVisuals()
end

-- ============================================================================
-- COMPACT CENTERED PILL DOCK + NexOs GALAXY/CARBON POP-UP SHEET
-- ============================================================================
local DOCK_EXPANDED_WIDTH = {
    Home = 84,
    Modules = 98,
    Style = 84,
    Themes = 92
}

local function setSheetOpen(open, tabName)
    local changedTab = tabName and activeDockTab ~= tabName
    if tabName then activeDockTab = tabName end
    sheetOpen = open
    if updateDockVisuals then updateDockVisuals() end
    local panel, scale = sheetPanel, sheetScale
    if not panel or not scale then return end
    if open then
        local entering = not panel.Visible
        if entering then scale.Scale = 0.96 end
        panel.Visible = true
        layoutDockAndSheet()
        if renderSheetPage then renderSheetPage() end
        if changedTab and pageScroll then pageScroll.CanvasPosition = Vector2.zero end
        motion(scale, 0.24, {Scale = 1}, Enum.EasingStyle.Quart)
    else
        local function hide()
            if not sheetOpen and panel == sheetPanel and panel.Parent then
                panel.Visible = false
                scale.Scale = 1
            end
        end
        local tween = motion(scale, 0.15, {Scale = 0.96}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        if tween then
            tween.Completed:Once(function(status)
                if status == Enum.PlaybackState.Completed then hide() end
            end)
        else
            hide()
        end
    end
end

updateDockVisuals = function()
    local col1, col2 = getThemePair()
    local isGalaxy = (S.ThemeColor == "Galaxy")
    local padSide, gapW, closedItemW = 6, 5, 44
    local totalW = padSide * 2
    local availableWidth = getViewportSize().X - 24 - padSide * 2 - (#dockItems - 1) * (closedItemW + gapW)

    for idx, item in ipairs(dockItems) do
        local isSel = sheetOpen and (item.id == activeDockTab)
        local expandedW = math.clamp(availableWidth, 44, (DOCK_EXPANDED_WIDTH[item.id] or 88) + 8)
        local targetW = isSel and expandedW or closedItemW
        totalW = totalW + targetW + (idx > 1 and gapW or 0)

        pcall(function()
            if item.grad then
                item.grad.Color = isGalaxy
                    and ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 26, 68)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 36, 58))
                    })
                    or ColorSequence.new({
                        ColorSequenceKeypoint.new(0, col1:Lerp(Color3.fromRGB(24, 26, 36), 0.65)),
                        ColorSequenceKeypoint.new(1, col2:Lerp(Color3.fromRGB(16, 18, 28), 0.72))
                    })
                item.grad.Enabled = isSel
            end
            motion(item.btn, 0.20, {
                Size = UDim2.fromOffset(targetW, 44),
                BackgroundColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(20, 22, 32),
                BackgroundTransparency = isSel and 0.14 or 1
            })
            item.icon.ImageColor3 = isSel and PALETTE.TextPrimary or PALETTE.TextSecondary
            motion(item.icon, 0.18, {
                Position = isSel and expandedW >= 74 and UDim2.new(0, 10, 0.5, -8) or UDim2.new(0.5, -8, 0.5, -8)
            })
            item.lbl.Visible = isSel and expandedW >= 74
            if item.lbl.Visible then motion(item.lbl, 0.15, {TextTransparency = 0}) else item.lbl.TextTransparency = 1 end
            item.stroke.Transparency = isSel and 0.25 or 1
            item.stroke.Color = PALETTE.Border
        end)
    end

    if dockBar and dockBar.Parent then
        pcall(function()
            motion(dockBar, 0.22, {
                Size = UDim2.fromOffset(totalW, 54)
            })
        end)
    end
end

local function makeSectionHeader(parent, titleText, rightText)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 20)
    row.BackgroundTransparency = 1
    row.ZIndex = 44
    row.Parent = parent

    local col1 = getThemePair()
    local accent = Instance.new("Frame")
    accent.Size = UDim2.fromOffset(3, 12)
    accent.Position = UDim2.new(0, 0, 0.5, -6)
    accent.BackgroundColor3 = col1
    accent.BorderSizePixel = 0
    accent.ZIndex = 45
    accent.Parent = row
    Instance.new("UICorner", accent).CornerRadius = UDim.new(1, 0)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -80, 1, 0)
    lbl.Position = UDim2.new(0, 9, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextColor3 = PALETTE.TextSecondary
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = string.upper(titleText)
    lbl.ZIndex = 45
    lbl.Parent = row

    if rightText and rightText ~= "" then
        local rl = Instance.new("TextLabel")
        rl.Size = UDim2.new(0, 80, 1, 0)
        rl.Position = UDim2.new(1, -80, 0, 0)
        rl.BackgroundTransparency = 1
        rl.Font = Enum.Font.GothamMedium
        rl.TextSize = 9.5
        rl.TextColor3 = PALETTE.TextMuted
        rl.TextXAlignment = Enum.TextXAlignment.Right
        rl.Text = rightText
        rl.ZIndex = 45
        rl.Parent = row
    end
    return row
end

local function makeCardBox(parent, h)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, h)
    f.BackgroundColor3 = PALETTE.BgSurface
    f.BackgroundTransparency = getCardTrans(0)
    f.BorderSizePixel = 0; f.ZIndex = 44; f.Parent = parent
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
    local st = Instance.new("UIStroke", f); st.Color = PALETTE.BorderSoft; st.Transparency = 0.20; st.Thickness = 1
    return f
end

local function addPresetPack(packEntries)
    local added = 0
    for _, entry in ipairs(packEntries) do
        if not getBindByTarget(entry.target) then
            local count = #S.MobileBinds
            table.insert(S.MobileBinds, {
                target = entry.target,
                label = entry.label or "",
                x = math.clamp(0.88 - (count % 2) * 0.13, 0.12, 0.90),
                y = math.clamp(0.32 + math.floor(count / 2) * 0.11, 0.16, 0.86),
                hold = entry.hold == true
            })
            added = added + 1
        end
    end
    if saveMobileBinds then pcall(saveMobileBinds) end
    rebuildFloatingButtons()
    if notify then
        notify(added > 0 and string.format("Added %d mobile shortcuts!", added) or "Kit shortcuts already pinned!", Color3.fromRGB(50, 195, 75))
    end
end

renderSheetPage = function()
    if not pageScroll or not pageScroll.Parent then return end
    updateSheetPageLayout()
    for _, ch in ipairs(pageScroll:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end
    local col1, col2 = getThemePair()
    local isGalaxy = (S.ThemeColor == "Galaxy")

    local titleBar = sheetPanel:FindFirstChild("SheetHeader")
    if titleBar and titleBar:FindFirstChild("Title") then
        titleBar.Title.Text = "NexOs Mobile  •  " .. t(activeDockTab)
    end

    if activeDockTab == "Home" then
        local topCard = makeCardBox(pageScroll, 42)
        local icon = Instance.new("ImageLabel"); icon.Size = UDim2.fromOffset(15, 15); icon.Position = UDim2.new(0, 10, 0.5, -7.5)
        icon.BackgroundTransparency = 1; icon.Image = S.MobileBindLock and LUCIDE.lock or LUCIDE.unlock
        icon.ImageColor3 = S.MobileBindLock and Color3.fromRGB(235, 175, 65) or col1
        icon.ZIndex = 45; icon.Parent = topCard

        local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -210, 1, 0); lbl.Position = UDim2.new(0, 31, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11; lbl.TextColor3 = PALETTE.TextPrimary
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Text = S.MobileBindLock and t("Drag Locked: ON") or t("Drag Locked: OFF"); lbl.ZIndex = 45; lbl.Parent = topCard

        local lockBtn = Instance.new("TextButton"); lockBtn.Size = UDim2.fromOffset(66, 26); lockBtn.Position = UDim2.new(1, -182, 0.5, -13)
        lockBtn.BackgroundColor3 = S.MobileBindLock and Color3.fromRGB(64, 46, 18) or PALETTE.BgElevated
        lockBtn.BorderSizePixel = 0; lockBtn.Font = Enum.Font.GothamBold; lockBtn.TextSize = 9.5; lockBtn.TextColor3 = PALETTE.TextPrimary
        lockBtn.Text = S.MobileBindLock and t("Unlock") or t("Lock"); lockBtn.ZIndex = 45; lockBtn.Parent = topCard
        Instance.new("UICorner", lockBtn).CornerRadius = UDim.new(0, 5)
        local lkSt = controlEdge(lockBtn); lkSt.Color = S.MobileBindLock and Color3.fromRGB(220, 155, 45) or PALETTE.Border
        lockBtn.MouseButton1Click:Connect(function()
            S.MobileBindLock = not S.MobileBindLock
            if lockToggleControl and lockToggleControl.Set then lockToggleControl.Set(S.MobileBindLock) end
            if saveConfig then pcall(saveConfig) end
            renderSheetPage()
        end)

        local alignBtn = Instance.new("TextButton"); alignBtn.Size = UDim2.fromOffset(52, 26); alignBtn.Position = UDim2.new(1, -112, 0.5, -13)
        alignBtn.BackgroundColor3 = PALETTE.BgElevated; alignBtn.BorderSizePixel = 0
        alignBtn.Font = Enum.Font.GothamBold; alignBtn.TextSize = 9.5; alignBtn.TextColor3 = PALETTE.TextSecondary
        alignBtn.Text = t("Align"); alignBtn.ZIndex = 45; alignBtn.Parent = topCard
        Instance.new("UICorner", alignBtn).CornerRadius = UDim.new(0, 5)
        controlEdge(alignBtn).Color = PALETTE.Border
        alignBtn.MouseButton1Click:Connect(function()
            for idx, item in ipairs(S.MobileBinds) do
                local col = (idx - 1) % 2; local r = math.floor((idx - 1) / 2)
                item.x = math.clamp(0.88 - col * 0.13, 0.12, 0.90)
                item.y = math.clamp(0.32 + r * 0.11, 0.16, 0.86)
            end
            if saveMobileBinds then pcall(saveMobileBinds) end
            rebuildFloatingButtons()
        end)

        local defBtn = Instance.new("TextButton"); defBtn.Size = UDim2.fromOffset(52, 26); defBtn.Position = UDim2.new(1, -56, 0.5, -13)
        defBtn.BackgroundColor3 = PALETTE.BgElevated; defBtn.BorderSizePixel = 0
        defBtn.Font = Enum.Font.GothamBold; defBtn.TextSize = 9.5; defBtn.TextColor3 = Color3.fromRGB(220, 110, 115)
        defBtn.Text = t("Clear"); defBtn.ZIndex = 45; defBtn.Parent = topCard
        Instance.new("UICorner", defBtn).CornerRadius = UDim.new(0, 5)
        controlEdge(defBtn).Color = Color3.fromRGB(85, 38, 42)
        defBtn.MouseButton1Click:Connect(function()
            releaseAllActiveHolds()
            S.MobileBinds = {}
            if saveMobileBinds then pcall(saveMobileBinds) end
            rebuildFloatingButtons(); renderSheetPage()
        end)

        -- Compact Experimental Warning Strip (visible on PC & Mobile; clickable on PC to view full warning)
        local isPCMode = (not isMobileDevice() and not isArceusOrDelta())
        local expBanner = Instance.new("TextButton"); expBanner.Size = UDim2.new(1, 0, 0, 24)
        expBanner.BackgroundColor3 = Color3.fromRGB(36, 26, 12); expBanner.BackgroundTransparency = math.max(0.35, getCardTrans(0))
        expBanner.BorderSizePixel = 0; expBanner.AutoButtonColor = false; expBanner.Text = ""; expBanner.ZIndex = 44; expBanner.Parent = pageScroll
        Instance.new("UICorner", expBanner).CornerRadius = UDim.new(0, 5)
        controlEdge(expBanner).Color = Color3.fromRGB(165, 115, 38)
        local expTx = Instance.new("TextLabel"); expTx.Size = UDim2.new(1, -12, 1, 0); expTx.Position = UDim2.new(0, 8, 0, 0)
        expTx.BackgroundTransparency = 1; expTx.Font = Enum.Font.GothamBold; expTx.TextSize = 9
        expTx.TextColor3 = Color3.fromRGB(245, 192, 80); expTx.TextXAlignment = Enum.TextXAlignment.Left; expTx.TextTruncate = Enum.TextTruncate.AtEnd
        expTx.Text = "⚠ " .. t("Built for Mobile (Experimental)") .. (isPCMode and ("  •  " .. t("Keyboard (Recommended)")) or "")
        expTx.ZIndex = 45; expTx.Parent = expBanner
        if isPCMode then
            expBanner.MouseButton1Click:Connect(function()
                if UI.openPCMobileEasterEggPrompt then UI.openPCMobileEasterEggPrompt(false) end
            end)
        end

        -- 3-Way Input Mode Selector (Keyboard | Modules Only | Both)
        local curMode = getCurrentMobileModeId()
        local modeCard = makeCardBox(pageScroll, 50)
        local mHdr = Instance.new("TextLabel"); mHdr.Size = UDim2.new(1, -110, 0, 16); mHdr.Position = UDim2.new(0, 10, 0, 3)
        mHdr.BackgroundTransparency = 1; mHdr.Font = Enum.Font.GothamBold; mHdr.TextSize = 9.5; mHdr.TextColor3 = PALETTE.TextSecondary
        mHdr.TextXAlignment = Enum.TextXAlignment.Left; mHdr.Text = t("Input Mode"); mHdr.ZIndex = 45; mHdr.Parent = modeCard

        local mCurLbl = Instance.new("TextLabel"); mCurLbl.Size = UDim2.new(0, 100, 0, 16); mCurLbl.Position = UDim2.new(1, -108, 0, 3)
        mCurLbl.BackgroundTransparency = 1; mCurLbl.Font = Enum.Font.GothamBold; mCurLbl.TextSize = 9
        mCurLbl.TextColor3 = col1; mCurLbl.TextXAlignment = Enum.TextXAlignment.Right
        mCurLbl.Text = t(curMode == "both" and "Both" or (curMode == "modules" and "Modules Only" or "Keyboard"))
        mCurLbl.ZIndex = 45; mCurLbl.Parent = modeCard

        local mRow = Instance.new("Frame"); mRow.Size = UDim2.new(1, -16, 0, 24); mRow.Position = UDim2.new(0, 8, 0, 21)
        mRow.BackgroundTransparency = 1; mRow.ZIndex = 45; mRow.Parent = modeCard
        local mLay = Instance.new("UIListLayout", mRow); mLay.FillDirection = Enum.FillDirection.Horizontal; mLay.Padding = UDim.new(0, 5)
        local modeDefs = {
            { id = "keyboard", key = "Keyboard", col = Color3.fromRGB(46, 204, 113) },
            { id = "modules", key = "Modules Only", col = col1 },
            { id = "both", key = "Both", col = Color3.fromRGB(52, 152, 219) }
        }
        for _, md in ipairs(modeDefs) do
            local sel = (curMode == md.id)
            local mb = Instance.new("TextButton"); mb.Size = UDim2.new(0.333, -4, 1, 0)
            mb.BackgroundColor3 = sel and md.col:Lerp(PALETTE.BgSurface, 0.72) or PALETTE.BgElevated
            mb.BackgroundTransparency = getCardTrans(sel and 0.08 or 0); mb.BorderSizePixel = 0
            mb.Font = Enum.Font.GothamBold; mb.TextSize = 8.8
            mb.TextColor3 = sel and PALETTE.TextPrimary or PALETTE.TextSecondary
            mb.Text = t(md.key); mb.TextTruncate = Enum.TextTruncate.AtEnd; mb.ZIndex = 46; mb.Parent = mRow
            Instance.new("UICorner", mb).CornerRadius = UDim.new(0, 4)
            local ms = controlEdge(mb); ms.Color = sel and md.col or PALETTE.BorderSoft; ms.Thickness = sel and 1.3 or 1
            mb.MouseButton1Click:Connect(function()
                if UI.applyMobileInputMode then
                    UI.applyMobileInputMode(md.id, true)
                else
                    S.MobileInputMode = md.id
                    if saveConfig then pcall(saveConfig) end
                    renderSheetPage()
                end
            end)
        end

        -- Enable / Disable + Quick NexOs Toggle inside Mobile Sheet
        local ctrlRow = Instance.new("Frame"); ctrlRow.Size = UDim2.new(1, 0, 0, 30); ctrlRow.BackgroundTransparency = 1; ctrlRow.ZIndex = 44; ctrlRow.Parent = pageScroll
        local ctrlLay = Instance.new("UIListLayout", ctrlRow); ctrlLay.FillDirection = Enum.FillDirection.Horizontal; ctrlLay.Padding = UDim.new(0, 5)

        local autoOpenOn = (S.MobileAutoOpenFieldUI ~= false)
        local aoBtn = Instance.new("TextButton"); aoBtn.Size = UDim2.new(0.41, -3, 1, 0)
        aoBtn.BackgroundColor3 = autoOpenOn and (isGalaxy and Color3.fromRGB(22, 28, 36) or col1:Lerp(PALETTE.BgSurface, 0.72)) or PALETTE.BgSurface
        aoBtn.BackgroundTransparency = getCardTrans(autoOpenOn and 0.08 or 0); aoBtn.BorderSizePixel = 0; aoBtn.Font = Enum.Font.GothamBold; aoBtn.TextSize = 8.8
        aoBtn.TextColor3 = autoOpenOn and Color3.fromRGB(95, 235, 155) or PALETTE.TextMuted
        aoBtn.Text = t("Edit Field") .. ": " .. (autoOpenOn and "ON" or "OFF")
        aoBtn.TextTruncate = Enum.TextTruncate.AtEnd; aoBtn.ZIndex = 45; aoBtn.Parent = ctrlRow
        Instance.new("UICorner", aoBtn).CornerRadius = UDim.new(0, 5)
        controlEdge(aoBtn).Color = autoOpenOn and Color3.fromRGB(46, 175, 105) or PALETTE.BorderSoft
        aoBtn.MouseButton1Click:Connect(function()
            S.MobileAutoOpenFieldUI = not (S.MobileAutoOpenFieldUI ~= false)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end
            renderSheetPage()
        end)

        local uiBtn = Instance.new("TextButton"); uiBtn.Size = UDim2.new(0.30, -3, 1, 0)
        uiBtn.BackgroundColor3 = State.uiVisible and (isGalaxy and Color3.fromRGB(24, 24, 40) or col1:Lerp(PALETTE.BgSurface, 0.7)) or PALETTE.BgSurface
        uiBtn.BackgroundTransparency = getCardTrans(0.06); uiBtn.BorderSizePixel = 0; uiBtn.Font = Enum.Font.GothamBold; uiBtn.TextSize = 8.8
                uiBtn.TextColor3 = Color3.fromRGB(165, 215, 255)
        uiBtn.Text = State.uiVisible and t("Hide NexOs") or t("Show NexOs")
        uiBtn.TextTruncate = Enum.TextTruncate.AtEnd; uiBtn.ZIndex = 45; uiBtn.Parent = ctrlRow
        Instance.new("UICorner", uiBtn).CornerRadius = UDim.new(0, 5)
        controlEdge(uiBtn).Color = PALETTE.BorderSoft
        uiBtn.MouseButton1Click:Connect(function()
            if State.triggerToggleMenu then State.triggerToggleMenu() end
            renderSheetPage()
        end)

        local isDockModePC = (S.ShowMobileDockOnPC == true) and (not isMobileDevice()) and (not isArceusOrDelta())
        local disBtn = Instance.new("TextButton"); disBtn.Size = UDim2.new(0.29, -4, 1, 0)
        disBtn.BackgroundColor3 = (isDockModePC and not S.MobileFloatingBindsEnabled) and Color3.fromRGB(22, 56, 36) or Color3.fromRGB(48, 22, 26)
        disBtn.BackgroundTransparency = getCardTrans(0.08); disBtn.BorderSizePixel = 0
        disBtn.Font = Enum.Font.GothamBold; disBtn.TextSize = 8.8
        disBtn.TextColor3 = (isDockModePC and not S.MobileFloatingBindsEnabled) and Color3.fromRGB(115, 240, 165) or Color3.fromRGB(245, 130, 135)
        disBtn.Text = isDockModePC and (S.MobileFloatingBindsEnabled and t("Disable") or t("Enable")) or t("Disable Mobile UI")
        disBtn.TextTruncate = Enum.TextTruncate.AtEnd; disBtn.ZIndex = 45; disBtn.Parent = ctrlRow
        Instance.new("UICorner", disBtn).CornerRadius = UDim.new(0, 5)
        controlEdge(disBtn).Color = (isDockModePC and not S.MobileFloatingBindsEnabled) and Color3.fromRGB(52, 165, 100) or Color3.fromRGB(130, 48, 56)
        disBtn.MouseButton1Click:Connect(function()
            local nextState = isDockModePC and (not S.MobileFloatingBindsEnabled) or false
            if nextState and UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds") and UI.setModuleDisabled then
                pcall(UI.setModuleDisabled, "Mobile Floating Binds", false)
            end
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(nextState, true)
            elseif mainToggleControl and mainToggleControl.SetActive then
                mainToggleControl.SetActive(nextState)
            end
            if isDockModePC then renderSheetPage() end
        end)

        -- 1-Tap Touch Packs (adds Flight / Key Actions bundles instantly!)
        local kitsRow = Instance.new("Frame"); kitsRow.Size = UDim2.new(1, 0, 0, 28); kitsRow.BackgroundTransparency = 1; kitsRow.ZIndex = 44; kitsRow.Parent = pageScroll
        local kitLay = Instance.new("UIListLayout", kitsRow); kitLay.FillDirection = Enum.FillDirection.Horizontal; kitLay.Padding = UDim.new(0, 6)
        local function makeKitBtn(label, packTbl)
            local kb = Instance.new("TextButton"); kb.Size = UDim2.new(0.5, -3, 1, 0)
            kb.BackgroundColor3 = PALETTE.BgSurface; kb.BackgroundTransparency = getCardTrans(0); kb.BorderSizePixel = 0; kb.Font = Enum.Font.GothamBold; kb.TextSize = 9.5
            kb.TextColor3 = PALETTE.TextPrimary; kb.Text = label; kb.ZIndex = 45; kb.Parent = kitsRow
            Instance.new("UICorner", kb).CornerRadius = UDim.new(0, 5)
            controlEdge(kb).Color = PALETTE.BorderSoft
            kb.MouseButton1Click:Connect(function() addPresetPack(packTbl); renderSheetPage() end)
        end
        makeKitBtn("+ Flight Kit (Fly, Up, Down)", FLIGHT_KIT)
        makeKitBtn("+ Touch Key Pack (Dash, Blink, TP)", KEYS_KIT)

        makeSectionHeader(pageScroll, t("Pinned Shortcuts"), tostring(#S.MobileBinds) .. " " .. t("active"))

        local gridWrap = Instance.new("Frame"); gridWrap.Size = UDim2.new(1, 0, 0, 0); gridWrap.AutomaticSize = Enum.AutomaticSize.Y; gridWrap.BackgroundTransparency = 1; gridWrap.ZIndex = 44; gridWrap.Parent = pageScroll
        local grid = Instance.new("UIGridLayout", gridWrap); grid.CellSize = UDim2.new(0.5, -4, 0, 46); grid.CellPadding = UDim2.new(0, 6, 0, 6)

        if #S.MobileBinds == 0 then
            local empty = makeCardBox(pageScroll, 48)
            local el = Instance.new("TextLabel"); el.Size = UDim2.fromScale(1, 1); el.BackgroundTransparency = 1; el.Font = Enum.Font.Gotham; el.TextSize = 11
            el.TextColor3 = PALETTE.TextMuted; el.Text = t("No floating binds pinned. Open Modules -> Actions tab to add."); el.ZIndex = 45; el.Parent = empty
        else
            for i, entry in ipairs(S.MobileBinds) do
                local actDef = ACTION_MAP[entry.target]
                local isDis = (not actDef) and (UI.isModuleDisabled and UI.isModuleDisabled(entry.target) == true)
                local on = (not isDis) and isTargetActive(entry.target)
                local card = Instance.new("Frame")
                card.BackgroundColor3 = on and (isGalaxy and Color3.fromRGB(19, 21, 32) or col1:Lerp(PALETTE.BgSurface, 0.78)) or PALETTE.BgSurface
                card.BackgroundTransparency = getCardTrans(on and 0.06 or (isDis and 0.14 or 0))
                card.BorderSizePixel = 0; card.ZIndex = 44; card.Parent = gridWrap
                Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
                local st = Instance.new("UIStroke", card); st.Color = isDis and Color3.fromRGB(92, 46, 52) or (on and PALETTE.TextSecondary or PALETTE.BorderSoft)

                local bar = Instance.new("Frame"); bar.Size = UDim2.fromOffset(3, 24); bar.Position = UDim2.new(0, 6, 0.5, -12)
                bar.BackgroundColor3 = isDis and Color3.fromRGB(120, 58, 62) or (on and Color3.fromRGB(72, 238, 138) or Color3.fromRGB(48, 52, 68)); bar.BorderSizePixel = 0; bar.ZIndex = 45; bar.Parent = card
                Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

                local mIcon = Instance.new("ImageLabel"); mIcon.Size = UDim2.fromOffset(14, 14); mIcon.Position = UDim2.new(0, 14, 0.5, -7)
                mIcon.BackgroundTransparency = 1; mIcon.Image = getModuleCategoryIcon(entry.target)
                mIcon.ImageColor3 = isDis and Color3.fromRGB(115, 118, 130) or (on and PALETTE.TextPrimary or col1:Lerp(PALETTE.TextSecondary, 0.5))
                mIcon.ZIndex = 45; mIcon.Parent = card

                local mTap = Instance.new("TextButton"); mTap.Size = UDim2.new(1, -64, 1, 0); mTap.Position = UDim2.new(0, 34, 0, 0)
                mTap.BackgroundTransparency = 1; mTap.Text = ""; mTap.ZIndex = 45; mTap.Parent = card
                local mName = Instance.new("TextLabel"); mName.Size = UDim2.new(1, 0, 0, 18); mName.Position = UDim2.new(0, 0, 0, 6)
                mName.BackgroundTransparency = 1; mName.Font = Enum.Font.GothamBold; mName.TextSize = 10.5
                mName.TextColor3 = isDis and PALETTE.TextMuted or (on and PALETTE.TextPrimary or PALETTE.TextSecondary); mName.TextXAlignment = Enum.TextXAlignment.Left; mName.TextTruncate = Enum.TextTruncate.AtEnd
                mName.Text = actDef and entry.target:gsub("^Action: ", "") or t(entry.target); mName.ZIndex = 46; mName.Parent = mTap
                local mSub = Instance.new("TextLabel"); mSub.Size = UDim2.new(1, 0, 0, 14); mSub.Position = UDim2.new(0, 0, 0, 23)
                mSub.BackgroundTransparency = 1; mSub.Font = Enum.Font.GothamBold; mSub.TextSize = 8.5
                mSub.TextColor3 = isDis and Color3.fromRGB(185, 95, 100) or (on and Color3.fromRGB(72, 238, 138) or PALETTE.TextMuted); mSub.TextXAlignment = Enum.TextXAlignment.Left
                local modeTxt = entry.hold and "HOLD" or (actDef and "ACTION" or "TAP")
                mSub.Text = (isDis and t("DISABLED") or (on and t("ACTIVE") or t("READY"))) .. "  •  " .. modeTxt; mSub.ZIndex = 46; mSub.Parent = mTap
                mTap.MouseButton1Click:Connect(function()
                    if entry.hold then
                        setTargetActive(entry.target, not isTargetActive(entry.target, true), true)
                    else
                        triggerTargetTap(entry.target, true)
                    end
                    syncAllVisuals(); renderSheetPage()
                end)

                local delB = Instance.new("TextButton"); delB.Size = UDim2.fromOffset(24, 24); delB.Position = UDim2.new(1, -30, 0.5, -12)
                delB.BackgroundColor3 = PALETTE.BgElevated; delB.BorderSizePixel = 0; delB.Text = ""; delB.ZIndex = 46; delB.Parent = card
                Instance.new("UICorner", delB).CornerRadius = UDim.new(0, 5)
                controlEdge(delB).Color = Color3.fromRGB(62, 34, 40)
                local ti = Instance.new("ImageLabel"); ti.Size = UDim2.fromOffset(12, 12); ti.Position = UDim2.new(0.5, -6, 0.5, -6)
                ti.BackgroundTransparency = 1; ti.Image = LUCIDE.trash2; ti.ImageColor3 = Color3.fromRGB(220, 95, 105); ti.ZIndex = 47; ti.Parent = delB
                delB.MouseButton1Click:Connect(function()
                    if entry.hold then pcall(setTargetActive, entry.target, false, true) end
                    table.remove(S.MobileBinds, i)
                    if saveMobileBinds then pcall(saveMobileBinds) end
                    rebuildFloatingButtons(); renderSheetPage()
                end)
            end
        end

    elseif activeDockTab == "Modules" then
        if modulesSearchBox then
            modulesSearchBox.PlaceholderText = t("Search module or key action to pin...")
            if modulesSearchBox.Text ~= searchQuery then modulesSearchBox.Text = searchQuery end
        end
        if modulesSearchClear then modulesSearchClear.Visible = (searchQuery ~= "") end
        if modulesSearchWrap then
            local focused = modulesSearchBox and modulesSearchBox:IsFocused()
            modulesSearchWrap.BackgroundTransparency = getCardTrans(0)
            if modulesSearchIcon then modulesSearchIcon.ImageColor3 = col1 end
            if modulesSearchStroke then
                if not focused then modulesSearchStroke.Color = (searchQuery ~= "") and PALETTE.Border or PALETTE.BorderSoft end
            end
        end
        if modulesCatBar and modulesCatBar.Parent then
            for _, ch in ipairs(modulesCatBar:GetChildren()) do
                if ch:IsA("GuiObject") then ch:Destroy() end
            end
            for _, cName in ipairs(CATEGORIES) do
                local sel = (selectedCatFilter == cName)
                local cb = Instance.new("TextButton"); cb.Size = UDim2.fromOffset(68, 25)
                cb.BackgroundColor3 = sel and (isGalaxy and Color3.fromRGB(24, 26, 38) or col1:Lerp(PALETTE.BgElevated, 0.65)) or PALETTE.BgSurface
                cb.BackgroundTransparency = getCardTrans(sel and 0.08 or 0)
                cb.BorderSizePixel = 0; cb.Font = Enum.Font.GothamBold; cb.TextSize = 9.5
                cb.TextColor3 = sel and PALETTE.TextPrimary or PALETTE.TextSecondary; cb.Text = t(cName); cb.ZIndex = 46; cb.Parent = modulesCatBar
                Instance.new("UICorner", cb).CornerRadius = UDim.new(0, 5)
                local cs = controlEdge(cb); cs.Color = sel and PALETTE.Border or PALETTE.BorderSoft
                cb.MouseButton1Click:Connect(function() selectedCatFilter = cName; renderSheetPage() end)
            end
        end

        local gridWrap = Instance.new("Frame"); gridWrap.Size = UDim2.new(1, 0, 0, 0); gridWrap.AutomaticSize = Enum.AutomaticSize.Y; gridWrap.BackgroundTransparency = 1; gridWrap.ZIndex = 44; gridWrap.Parent = pageScroll
        local grid = Instance.new("UIGridLayout", gridWrap); grid.CellSize = UDim2.new(0.5, -4, 0, 54); grid.CellPadding = UDim2.new(0, 6, 0, 6)

        local q = searchQuery:lower()
        local entriesToShow = {}

        if selectedCatFilter == "All" or selectedCatFilter == "Actions" then
            for _, act in ipairs(ACTION_LIST) do
                if q == "" or act.id:lower():find(q, 1, true) or act.label:lower():find(q, 1, true) then
                    table.insert(entriesToShow, { name = act.id, isAct = true, act = act })
                end
            end
        end

        if selectedCatFilter ~= "Actions" and UI and UI.moduleButtons then
            local modList = {}
            for modName, _ in pairs(UI.moduleButtons) do
                if modName ~= "Mobile Floating Binds" and not (UI.isModuleDisabled and UI.isModuleDisabled(modName)) then
                    local cat = (UI.moduleCategories and UI.moduleCategories[modName]) or "Misc"
                    if (selectedCatFilter == "All" or cat == selectedCatFilter) and (q == "" or modName:lower():find(q, 1, true) or t(modName):lower():find(q, 1, true)) then
                        table.insert(modList, modName)
                    end
                end
            end
            table.sort(modList, function(a, b)
                local pa, pb = getBindByTarget(a) ~= nil, getBindByTarget(b) ~= nil
                if pa ~= pb then return pa end
                return a < b
            end)
            for _, mn in ipairs(modList) do
                table.insert(entriesToShow, { name = mn, isAct = false })
            end
        end

        for _, rowItem in ipairs(entriesToShow) do
            local modName = rowItem.name
            local existing, exIdx = getBindByTarget(modName)
            local pinned = existing ~= nil
            local on = isTargetActive(modName, false)
            local modObj = (not rowItem.isAct) and getModuleObj(modName) or nil
            local canToggle = rowItem.isAct or (modObj and modObj.IsToggle ~= false)
            local hasOpts = (not rowItem.isAct) and ((UI.moduleHasOptions and UI.moduleHasOptions(modName)) or (modObj and modObj.HasOptions == true))
            local isFieldMod = (not rowItem.isAct) and ((UI.moduleHasInputFields and UI.moduleHasInputFields(modName)) == true)

            local card = Instance.new("Frame")
            card.BackgroundColor3 = pinned and (isGalaxy and Color3.fromRGB(16, 18, 28) or col1:Lerp(PALETTE.BgSurface, 0.80)) or PALETTE.BgSurface
            card.BackgroundTransparency = getCardTrans(pinned and 0.05 or 0)
            card.BorderSizePixel = 0; card.ZIndex = 44; card.Parent = gridWrap
            Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
            local cst = Instance.new("UIStroke", card)
            cst.Color = on and Color3.fromRGB(72, 238, 138) or (pinned and col1:Lerp(PALETTE.Border, 0.35) or PALETTE.BorderSoft)

            local stateBadge = Instance.new("TextButton")
            stateBadge.Size = UDim2.fromOffset(38, 18); stateBadge.Position = UDim2.new(1, -44, 0, 6)
            stateBadge.BackgroundColor3 = on and Color3.fromRGB(28, 86, 52) or (canToggle and Color3.fromRGB(30, 33, 46) or Color3.fromRGB(32, 42, 68))
            stateBadge.BorderSizePixel = 0; stateBadge.Font = Enum.Font.GothamBold; stateBadge.TextSize = 8.5
            stateBadge.TextColor3 = on and Color3.fromRGB(115, 245, 165) or (canToggle and PALETTE.TextMuted or Color3.fromRGB(150, 200, 255))
            stateBadge.Text = canToggle and (on and "ON" or "OFF") or "UI"
            stateBadge.ZIndex = 46; stateBadge.Parent = card
            Instance.new("UICorner", stateBadge).CornerRadius = UDim.new(0, 4)
            Instance.new("UIStroke", stateBadge).Color = on and Color3.fromRGB(60, 205, 120) or PALETTE.BorderSoft
            stateBadge.MouseButton1Click:Connect(function()
                triggerTargetTap(modName, canToggle)
                syncAllVisuals()
                renderSheetPage()
            end)

            local toggleBtn = Instance.new("TextButton"); toggleBtn.Size = UDim2.new(1, -54, 0, 22); toggleBtn.Position = UDim2.new(0, 7, 0, 4)
            toggleBtn.BackgroundTransparency = 1; toggleBtn.Font = Enum.Font.GothamBold; toggleBtn.TextSize = 10.5
            toggleBtn.TextColor3 = on and Color3.fromRGB(80, 240, 145) or (rowItem.isAct and col1:Lerp(Color3.fromRGB(255, 255, 255), 0.55) or PALETTE.TextPrimary)
            toggleBtn.TextXAlignment = Enum.TextXAlignment.Left; toggleBtn.TextTruncate = Enum.TextTruncate.AtEnd
            toggleBtn.Text = rowItem.isAct and modName:gsub("^Action: ", "⚡ ") or t(modName); toggleBtn.ZIndex = 45; toggleBtn.Parent = card
            toggleBtn.MouseButton1Click:Connect(function()
                local unconfiguredField = isFieldMod and (not UI.isModuleFieldConfigured or not UI.isModuleFieldConfigured(modName))
                if unconfiguredField and hasOpts and (S.MobileAutoOpenFieldUI ~= false) and UI.openModuleSettingsInUI then
                    UI.openModuleSettingsInUI(modName, true)
                elseif (not canToggle) and hasOpts and (not modObj or not modObj.SetActive) and UI.openModuleSettingsInUI then
                    UI.openModuleSettingsInUI(modName, true)
                else
                    triggerTargetTap(modName, false)
                    syncAllVisuals()
                    renderSheetPage()
                end
            end)

            if pinned then
                if hasOpts then
                    local mBtn = Instance.new("TextButton"); mBtn.Size = UDim2.new(0.28, -4, 0, 20); mBtn.Position = UDim2.new(0, 7, 1, -25)
                    mBtn.BackgroundColor3 = PALETTE.BgElevated; mBtn.BackgroundTransparency = getCardTrans(0.10); mBtn.BorderSizePixel = 0; mBtn.Font = Enum.Font.GothamBold; mBtn.TextSize = 8.5
                    mBtn.TextColor3 = existing.hold and Color3.fromRGB(235, 182, 72) or Color3.fromRGB(130, 185, 255)
                    mBtn.Text = existing.hold and "HOLD" or "TAP"; mBtn.ZIndex = 45; mBtn.Parent = card
                    Instance.new("UICorner", mBtn).CornerRadius = UDim.new(0, 4)
                    local ms = Instance.new("UIStroke", mBtn); ms.Color = existing.hold and Color3.fromRGB(145, 105, 38) or Color3.fromRGB(55, 85, 140)
                    mBtn.MouseButton1Click:Connect(function()
                        if existing.hold then pcall(setTargetActive, modName, false, true) end
                        existing.hold = not existing.hold; if saveMobileBinds then pcall(saveMobileBinds) end; rebuildFloatingButtons(); renderSheetPage()
                    end)

                    local oBtn = Instance.new("TextButton"); oBtn.Size = UDim2.new(0.36, -4, 0, 20); oBtn.Position = UDim2.new(0.29, 4, 1, -25)
                    oBtn.BackgroundColor3 = PALETTE.BgElevated; oBtn.BackgroundTransparency = getCardTrans(0.10); oBtn.BorderSizePixel = 0; oBtn.Font = Enum.Font.GothamBold; oBtn.TextSize = 8.5
                    oBtn.TextColor3 = Color3.fromRGB(150, 210, 255); oBtn.Text = isFieldMod and t("Edit Field") or t("Open Options"); oBtn.ZIndex = 45; oBtn.Parent = card
                    Instance.new("UICorner", oBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", oBtn).Color = Color3.fromRGB(52, 86, 130)
                    oBtn.MouseButton1Click:Connect(function()
                        if modName == "Player Logs" and UI.openPlayerLogsViewer then
                            UI.openPlayerLogsViewer()
                        elseif modName == "Place Checkpoints" and UI.openPlaceCheckpointsWindow then
                            UI.openPlaceCheckpointsWindow()
                        elseif modName == "ESP Preview" and VH and VH.openESPPreview then
                            VH.openESPPreview()
                        elseif UI.openModuleSettingsInUI then
                            UI.openModuleSettingsInUI(modName, true)
                        end
                    end)

                    local rBtn = Instance.new("TextButton"); rBtn.Size = UDim2.new(0.32, -5, 0, 20); rBtn.Position = UDim2.new(0.67, 0, 1, -25)
                    rBtn.BackgroundColor3 = PALETTE.BgElevated; rBtn.BackgroundTransparency = getCardTrans(0.10); rBtn.BorderSizePixel = 0; rBtn.Font = Enum.Font.GothamBold; rBtn.TextSize = 8.5
                    rBtn.TextColor3 = Color3.fromRGB(220, 105, 112); rBtn.Text = t("Remove"); rBtn.ZIndex = 45; rBtn.Parent = card
                    Instance.new("UICorner", rBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", rBtn).Color = Color3.fromRGB(85, 38, 42)
                    rBtn.MouseButton1Click:Connect(function()
                        if existing.hold then pcall(setTargetActive, modName, false, true) end
                        table.remove(S.MobileBinds, exIdx); if saveMobileBinds then pcall(saveMobileBinds) end; rebuildFloatingButtons(); renderSheetPage()
                    end)
                else
                    local mBtn = Instance.new("TextButton"); mBtn.Size = UDim2.new(0.46, 0, 0, 20); mBtn.Position = UDim2.new(0, 7, 1, -25)
                    mBtn.BackgroundColor3 = PALETTE.BgElevated; mBtn.BackgroundTransparency = getCardTrans(0.10); mBtn.BorderSizePixel = 0; mBtn.Font = Enum.Font.GothamBold; mBtn.TextSize = 9
                    mBtn.TextColor3 = existing.hold and Color3.fromRGB(235, 182, 72) or Color3.fromRGB(130, 185, 255)
                    mBtn.Text = existing.hold and "HOLD" or "TAP"; mBtn.ZIndex = 45; mBtn.Parent = card
                    Instance.new("UICorner", mBtn).CornerRadius = UDim.new(0, 4)
                    local ms = Instance.new("UIStroke", mBtn); ms.Color = existing.hold and Color3.fromRGB(145, 105, 38) or Color3.fromRGB(55, 85, 140)
                    mBtn.MouseButton1Click:Connect(function()
                        if existing.hold then pcall(setTargetActive, modName, false, true) end
                        existing.hold = not existing.hold; if saveMobileBinds then pcall(saveMobileBinds) end; rebuildFloatingButtons(); renderSheetPage()
                    end)

                    local rBtn = Instance.new("TextButton"); rBtn.Size = UDim2.new(0.46, 0, 0, 20); rBtn.Position = UDim2.new(0.54, -7, 1, -25)
                    rBtn.BackgroundColor3 = PALETTE.BgElevated; rBtn.BackgroundTransparency = getCardTrans(0.10); rBtn.BorderSizePixel = 0; rBtn.Font = Enum.Font.GothamBold; rBtn.TextSize = 9
                    rBtn.TextColor3 = Color3.fromRGB(220, 105, 112); rBtn.Text = t("Remove"); rBtn.ZIndex = 45; rBtn.Parent = card
                    Instance.new("UICorner", rBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", rBtn).Color = Color3.fromRGB(85, 38, 42)
                    rBtn.MouseButton1Click:Connect(function()
                        if existing.hold then pcall(setTargetActive, modName, false, true) end
                        table.remove(S.MobileBinds, exIdx); if saveMobileBinds then pcall(saveMobileBinds) end; rebuildFloatingButtons(); renderSheetPage()
                    end)
                end
            else
                if hasOpts then
                    local oBtn = Instance.new("TextButton"); oBtn.Size = UDim2.new(0.46, -4, 0, 20); oBtn.Position = UDim2.new(0, 7, 1, -25)
                    oBtn.BackgroundColor3 = PALETTE.BgElevated; oBtn.BackgroundTransparency = getCardTrans(0.10); oBtn.BorderSizePixel = 0; oBtn.Font = Enum.Font.GothamBold; oBtn.TextSize = 8.8
                    oBtn.TextColor3 = Color3.fromRGB(150, 210, 255); oBtn.Text = isFieldMod and t("Edit Field") or t("Open Options"); oBtn.ZIndex = 45; oBtn.Parent = card
                    Instance.new("UICorner", oBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", oBtn).Color = Color3.fromRGB(52, 86, 130)
                    oBtn.MouseButton1Click:Connect(function()
                        if modName == "Player Logs" and UI.openPlayerLogsViewer then
                            UI.openPlayerLogsViewer()
                        elseif modName == "Place Checkpoints" and UI.openPlaceCheckpointsWindow then
                            UI.openPlaceCheckpointsWindow()
                        elseif modName == "ESP Preview" and VH and VH.openESPPreview then
                            VH.openESPPreview()
                        elseif UI.openModuleSettingsInUI then
                            UI.openModuleSettingsInUI(modName, true)
                        end
                    end)

                    local pBtn = Instance.new("TextButton"); pBtn.Size = UDim2.new(0.46, -4, 0, 20); pBtn.Position = UDim2.new(0.52, -3, 1, -25)
                    pBtn.BackgroundColor3 = PALETTE.BgElevated; pBtn.BackgroundTransparency = getCardTrans(0.10); pBtn.BorderSizePixel = 0; pBtn.Font = Enum.Font.GothamBold; pBtn.TextSize = 9
                    pBtn.TextColor3 = PALETTE.TextPrimary; pBtn.Text = t("Add Button"); pBtn.ZIndex = 45; pBtn.Parent = card
                    Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", pBtn).Color = col1:Lerp(PALETTE.Border, 0.45)
                    pBtn.MouseButton1Click:Connect(function()
                        local count = #S.MobileBinds
                        local defaultHold = (rowItem.act and rowItem.act.hold) or (modName == "Scroll Zooming")
                        table.insert(S.MobileBinds, {
                            target = modName,
                            label = (rowItem.act and rowItem.act.label) or "",
                            x = math.clamp(0.88 - (count % 2) * 0.13, 0.12, 0.90),
                            y = math.clamp(0.32 + math.floor(count / 2) * 0.11, 0.16, 0.86),
                            hold = defaultHold == true
                        })
                        if saveMobileBinds then pcall(saveMobileBinds) end
                        rebuildFloatingButtons(); renderSheetPage()
                    end)
                else
                    local pBtn = Instance.new("TextButton"); pBtn.Size = UDim2.new(1, -14, 0, 20); pBtn.Position = UDim2.new(0, 7, 1, -25)
                    pBtn.BackgroundColor3 = PALETTE.BgElevated; pBtn.BackgroundTransparency = getCardTrans(0.10); pBtn.BorderSizePixel = 0; pBtn.Font = Enum.Font.GothamBold; pBtn.TextSize = 9.5
                    pBtn.TextColor3 = PALETTE.TextPrimary; pBtn.Text = t("Add Button"); pBtn.ZIndex = 45; pBtn.Parent = card
                    Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 4)
                    Instance.new("UIStroke", pBtn).Color = col1:Lerp(PALETTE.Border, 0.45)
                    pBtn.MouseButton1Click:Connect(function()
                        local count = #S.MobileBinds
                        local defaultHold = (rowItem.act and rowItem.act.hold) or (modName == "Scroll Zooming")
                        table.insert(S.MobileBinds, {
                            target = modName,
                            label = (rowItem.act and rowItem.act.label) or "",
                            x = math.clamp(0.88 - (count % 2) * 0.13, 0.12, 0.90),
                            y = math.clamp(0.32 + math.floor(count / 2) * 0.11, 0.16, 0.86),
                            hold = defaultHold == true
                        })
                        if saveMobileBinds then pcall(saveMobileBinds) end
                        rebuildFloatingButtons(); renderSheetPage()
                    end)
                end
            end
        end

    elseif activeDockTab == "Style" then
        makeSectionHeader(pageScroll, t("Button Geometry"), t(S.MobileBindShape or "Pill"))

        local shapeGrid = Instance.new("Frame"); shapeGrid.Size = UDim2.new(1, 0, 0, 102); shapeGrid.BackgroundTransparency = 1; shapeGrid.ZIndex = 44; shapeGrid.Parent = pageScroll
        local sg = Instance.new("UIGridLayout", shapeGrid); sg.CellSize = UDim2.new(0.5, -4, 0, 46); sg.CellPadding = UDim2.new(0, 6, 0, 6)
        for _, sh in ipairs(BUTTON_SHAPES) do
            local sel = ((S.MobileBindShape or "Pill") == sh)
            local b = Instance.new("TextButton")
            b.BackgroundColor3 = sel and (isGalaxy and Color3.fromRGB(22, 24, 36) or col1:Lerp(PALETTE.BgSurface, 0.72)) or PALETTE.BgSurface
            b.BackgroundTransparency = getCardTrans(sel and 0.08 or 0)
            b.BorderSizePixel = 0; b.Text = ""; b.AutoButtonColor = false; b.ZIndex = 45; b.Parent = shapeGrid
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
            Instance.new("UIStroke", b).Color = sel and col1 or PALETTE.BorderSoft

            local prev = Instance.new("Frame"); prev.BackgroundColor3 = sel and col1 or PALETTE.BgElevated; prev.BorderSizePixel = 0; prev.ZIndex = 46; prev.Parent = b
            if sh == "Circle" then
                prev.Size = UDim2.fromOffset(18, 18); prev.Position = UDim2.new(0, 12, 0.5, -9)
                Instance.new("UICorner", prev).CornerRadius = UDim.new(1, 0)
            elseif sh == "Square Card" then
                prev.Size = UDim2.fromOffset(20, 18); prev.Position = UDim2.new(0, 11, 0.5, -9)
                Instance.new("UICorner", prev).CornerRadius = UDim.new(0, 4)
            elseif sh == "Sharp Edge" then
                prev.Size = UDim2.fromOffset(22, 14); prev.Position = UDim2.new(0, 10, 0.5, -7)
                Instance.new("UICorner", prev).CornerRadius = UDim.new(0, 2)
                local lh = Instance.new("Frame"); lh.Size = UDim2.fromOffset(6, 1); lh.AnchorPoint = Vector2.new(1, 1); lh.Position = UDim2.new(1, 0, 1, 0); lh.BackgroundColor3 = Color3.fromRGB(255, 255, 255); lh.BorderSizePixel = 0; lh.ZIndex = 47; lh.Parent = prev
                local lv = Instance.new("Frame"); lv.Size = UDim2.fromOffset(1, 6); lv.AnchorPoint = Vector2.new(1, 1); lv.Position = UDim2.new(1, 0, 1, 0); lv.BackgroundColor3 = Color3.fromRGB(255, 255, 255); lv.BorderSizePixel = 0; lv.ZIndex = 47; lv.Parent = prev
            else
                prev.Size = UDim2.fromOffset(24, 13); prev.Position = UDim2.new(0, 10, 0.5, -6.5)
                Instance.new("UICorner", prev).CornerRadius = UDim.new(1, 0)
            end
            Instance.new("UIStroke", prev).Color = sel and Color3.fromRGB(255, 255, 255) or PALETTE.Border

            local slbl = Instance.new("TextLabel"); slbl.Size = UDim2.new(1, -66, 1, 0); slbl.Position = UDim2.new(0, 40, 0, 0)
            slbl.BackgroundTransparency = 1; slbl.Font = Enum.Font.GothamBold; slbl.TextSize = 10.5
            slbl.TextColor3 = sel and PALETTE.TextPrimary or PALETTE.TextSecondary; slbl.TextXAlignment = Enum.TextXAlignment.Left; slbl.Text = sh; slbl.ZIndex = 46; slbl.Parent = b

            if sel then
                local chk = Instance.new("ImageLabel"); chk.Size = UDim2.fromOffset(13, 13); chk.Position = UDim2.new(1, -21, 0.5, -6.5)
                chk.BackgroundTransparency = 1; chk.Image = LUCIDE.check; chk.ImageColor3 = col1; chk.ZIndex = 46; chk.Parent = b
            end

            b.MouseButton1Click:Connect(function()
                S.MobileBindShape = sh
                if shapeDropRef and shapeDropRef.Set then shapeDropRef.Set(sh) end
                if saveConfig then pcall(saveConfig) end
                rebuildFloatingButtons(); renderSheetPage()
            end)
        end

        makeSectionHeader(pageScroll, t("Size & Visibility"))

        local function makeStepper(labelText, valText, ratio, onMinus, onPlus)
            local c = makeCardBox(pageScroll, 48)
            local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -138, 0, 22); l.Position = UDim2.new(0, 12, 0, 5); l.BackgroundTransparency = 1
            l.Font = Enum.Font.GothamBold; l.TextSize = 10.5; l.TextColor3 = PALETTE.TextPrimary; l.TextXAlignment = Enum.TextXAlignment.Left; l.Text = labelText .. ":  " .. valText; l.ZIndex = 45; l.Parent = c

            local track = Instance.new("Frame"); track.Size = UDim2.new(1, -142, 0, 4); track.Position = UDim2.new(0, 12, 1, -12)
            track.BackgroundColor3 = PALETTE.BgElevated; track.BorderSizePixel = 0; track.ZIndex = 45; track.Parent = c; Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
            local fill = Instance.new("Frame"); fill.Size = UDim2.fromScale(math.clamp(ratio, 0.04, 1), 1); fill.BackgroundColor3 = col1; fill.BorderSizePixel = 0; fill.ZIndex = 46; fill.Parent = track; Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

            local bm = Instance.new("TextButton"); bm.Size = UDim2.fromOffset(42, 28); bm.Position = UDim2.new(1, -96, 0.5, -14); bm.BackgroundColor3 = PALETTE.BgElevated
            bm.BorderSizePixel = 0; bm.Font = Enum.Font.GothamBold; bm.TextSize = 13; bm.TextColor3 = PALETTE.TextPrimary; bm.Text = "-"; bm.ZIndex = 45; bm.Parent = c
            Instance.new("UICorner", bm).CornerRadius = UDim.new(0, 5); Instance.new("UIStroke", bm).Color = PALETTE.Border
            bm.MouseButton1Click:Connect(onMinus)

            local bp = Instance.new("TextButton"); bp.Size = UDim2.fromOffset(42, 28); bp.Position = UDim2.new(1, -48, 0.5, -14); bp.BackgroundColor3 = PALETTE.BgElevated
            bp.BorderSizePixel = 0; bp.Font = Enum.Font.GothamBold; bp.TextSize = 13; bp.TextColor3 = PALETTE.TextPrimary; bp.Text = "+"; bp.ZIndex = 45; bp.Parent = c
            Instance.new("UICorner", bp).CornerRadius = UDim.new(0, 5); Instance.new("UIStroke", bp).Color = col1:Lerp(PALETTE.Border, 0.4)
            bp.MouseButton1Click:Connect(onPlus)
        end

        local curScale = tonumber(S.MobileBindScale) or 1.0
        makeStepper(t("Bind Size Scale (%)"), math.round(curScale * 100) .. "%", (curScale - 0.65) / 1.15, function()
            S.MobileBindScale = math.clamp(math.round(((S.MobileBindScale or 1.0) - 0.1) * 10) / 10, 0.65, 1.80)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; rebuildFloatingButtons(); layoutDockAndSheet(); renderSheetPage()
        end, function()
            S.MobileBindScale = math.clamp(math.round(((S.MobileBindScale or 1.0) + 0.1) * 10) / 10, 0.65, 1.80)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; rebuildFloatingButtons(); layoutDockAndSheet(); renderSheetPage()
        end)

        local curOp = tonumber(S.MobileBindOpacity) or 0.88
        makeStepper(t("Bind Opacity (%)"), math.round(curOp * 100) .. "%", (curOp - 0.25) / 0.75, function()
            S.MobileBindOpacity = math.clamp(math.round(((S.MobileBindOpacity or 0.88) - 0.1) * 10) / 10, 0.25, 1.0)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; syncAllVisuals(); renderSheetPage()
        end, function()
            S.MobileBindOpacity = math.clamp(math.round(((S.MobileBindOpacity or 0.88) + 0.1) * 10) / 10, 0.25, 1.0)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; syncAllVisuals(); renderSheetPage()
        end)

        local curCardOp = math.clamp(tonumber(S.MobileOptionOpacity) or 0.48, 0.10, 0.90)
        makeStepper(t("Option Card Opacity (%)"), math.round(curCardOp * 100) .. "%", (curCardOp - 0.10) / 0.80, function()
            S.MobileOptionOpacity = math.clamp(math.round(((S.MobileOptionOpacity or 0.48) - 0.08) * 100) / 100, 0.10, 0.90)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; renderSheetPage()
        end, function()
            S.MobileOptionOpacity = math.clamp(math.round(((S.MobileOptionOpacity or 0.48) + 0.08) * 100) / 100, 0.10, 0.90)
            syncAllMobileOptionControls()
            if saveConfig then pcall(saveConfig) end; renderSheetPage()
        end)

    elseif activeDockTab == "Themes" then
        local transCard = makeCardBox(pageScroll, 42)
        local tLbl = Instance.new("TextLabel"); tLbl.Size = UDim2.new(1, -172, 1, 0); tLbl.Position = UDim2.new(0, 12, 0, 0); tLbl.BackgroundTransparency = 1
        tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 10.5; tLbl.TextColor3 = PALETTE.TextPrimary; tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.Text = t("UI Transparency Style"); tLbl.ZIndex = 45; tLbl.Parent = transCard

        local glassActive = isGlassTheme()
        local btnClassic = Instance.new("TextButton"); btnClassic.Size = UDim2.fromOffset(72, 26); btnClassic.Position = UDim2.new(1, -154, 0.5, -13)
        btnClassic.BackgroundColor3 = (not glassActive) and (isGalaxy and Color3.fromRGB(24, 26, 38) or col1:Lerp(PALETTE.BgElevated, 0.6)) or PALETTE.BgElevated
        btnClassic.BorderSizePixel = 0; btnClassic.Font = Enum.Font.GothamBold; btnClassic.TextSize = 9.5
        btnClassic.TextColor3 = (not glassActive) and PALETTE.TextPrimary or PALETTE.TextSecondary; btnClassic.Text = "Carbon"; btnClassic.ZIndex = 45; btnClassic.Parent = transCard
        Instance.new("UICorner", btnClassic).CornerRadius = UDim.new(0, 5)
        controlEdge(btnClassic).Color = PALETTE.BorderSoft
        btnClassic.MouseButton1Click:Connect(function()
            if UI.applyTransparencyMode then UI.applyTransparencyMode("Classic") else S.UITransparencyMode = "Classic" end
            if UI._syncTransDropdown then UI._syncTransDropdown("Classic") end
            if saveConfig then pcall(saveConfig) end
            syncAllVisuals(); renderSheetPage()
        end)

        local btnGlass = Instance.new("TextButton"); btnGlass.Size = UDim2.fromOffset(72, 26); btnGlass.Position = UDim2.new(1, -78, 0.5, -13)
        btnGlass.BackgroundColor3 = glassActive and (isGalaxy and Color3.fromRGB(24, 26, 38) or col1:Lerp(PALETTE.BgElevated, 0.6)) or PALETTE.BgElevated
        btnGlass.BorderSizePixel = 0; btnGlass.Font = Enum.Font.GothamBold; btnGlass.TextSize = 9.5
        btnGlass.TextColor3 = glassActive and PALETTE.TextPrimary or PALETTE.TextSecondary; btnGlass.Text = "Glass"; btnGlass.ZIndex = 45; btnGlass.Parent = transCard
        Instance.new("UICorner", btnGlass).CornerRadius = UDim.new(0, 5)
        controlEdge(btnGlass).Color = PALETTE.BorderSoft
        btnGlass.MouseButton1Click:Connect(function()
            if UI.applyTransparencyMode then UI.applyTransparencyMode("See-Through") else S.UITransparencyMode = "See-Through" end
            if UI._syncTransDropdown then UI._syncTransDropdown("See-Through") end
            if saveConfig then pcall(saveConfig) end
            syncAllVisuals(); renderSheetPage()
        end)

        makeSectionHeader(pageScroll, t("NexOs Theme Presets"), S.ThemeColor or "Galaxy")

        local thGrid = Instance.new("Frame"); thGrid.Size = UDim2.new(1, 0, 0, 0); thGrid.AutomaticSize = Enum.AutomaticSize.Y; thGrid.BackgroundTransparency = 1; thGrid.ZIndex = 44; thGrid.Parent = pageScroll
        local tg = Instance.new("UIGridLayout", thGrid); tg.CellSize = UDim2.new(0.333, -4, 0, 36); tg.CellPadding = UDim2.new(0, 5, 0, 5)
        for _, tName in ipairs(THEME_LIST) do
            local sel = (S.ThemeColor == tName)
            local swPair = (UI.themeGradients and UI.themeGradients[tName]) or { col1, col2 }
            local sw1 = (UI.themeColors and UI.themeColors[tName]) or swPair[1] or col1
            local sw2 = swPair[2] or sw1

            local tb = Instance.new("TextButton")
            tb.BackgroundColor3 = sel and (isGalaxy and Color3.fromRGB(20, 22, 34) or sw1:Lerp(PALETTE.BgSurface, 0.78)) or PALETTE.BgSurface
            tb.BackgroundTransparency = getCardTrans(sel and 0.08 or 0)
            tb.BorderSizePixel = 0; tb.Text = ""; tb.AutoButtonColor = false; tb.ZIndex = 45; tb.Parent = thGrid
            Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)
            controlEdge(tb).Color = PALETTE.BorderSoft

            local swatch = Instance.new("Frame"); swatch.Size = UDim2.fromOffset(16, 16); swatch.Position = UDim2.new(0, 8, 0.5, -8)
            swatch.BackgroundColor3 = (tName == "Galaxy") and Color3.fromRGB(25, 28, 46) or Color3.fromRGB(255, 255, 255); swatch.BorderSizePixel = 0; swatch.ZIndex = 46; swatch.Parent = tb
            Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)
            local sg = Instance.new("UIGradient", swatch); sg.Rotation = 35
            sg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, sw1), ColorSequenceKeypoint.new(1, sw2) })
            if tName == "Galaxy" then Instance.new("UIStroke", swatch).Color = sw1 end

            local tn = Instance.new("TextLabel"); tn.Size = UDim2.new(1, -32, 1, 0); tn.Position = UDim2.new(0, 29, 0, 0)
            tn.BackgroundTransparency = 1; tn.Font = sel and Enum.Font.GothamBold or Enum.Font.GothamMedium; tn.TextSize = 10
            tn.TextColor3 = sel and PALETTE.TextPrimary or PALETTE.TextSecondary; tn.TextXAlignment = Enum.TextXAlignment.Left; tn.TextTruncate = Enum.TextTruncate.AtEnd
            tn.Text = tName; tn.ZIndex = 46; tn.Parent = tb

            tb.MouseButton1Click:Connect(function()
                if UI.applyThemeColor then UI.applyThemeColor(tName) else S.ThemeColor = tName end
                if saveConfig then pcall(saveConfig) end
                syncAllVisuals(); updateDockVisuals(); renderSheetPage()
            end)
        end
    end
end

local function createMobileDockAndSheet()
    if dockBar and dockBar.Parent then return end
    local col1, col2 = getThemePair()
    local isGalaxy = (S.ThemeColor == "Galaxy")

    local initDockOffY = computeDockBottomOffset()
    sheetPanel = Instance.new("Frame")
    sheetPanel.Name = "MobileBindsSheet"
    sheetPanel.AnchorPoint = Vector2.new(0.5, 1)
    sheetPanel.Position = UDim2.new(0.5, 0, 1, initDockOffY - 52)
    sheetPanel.Size = UDim2.fromOffset(440, 308)
    sheetPanel.BackgroundColor3 = PALETTE.BgWindow
    sheetPanel.BackgroundTransparency = isGlassTheme() and 0.34 or 0.14
    sheetPanel.BorderSizePixel = 0; sheetPanel.ClipsDescendants = true
    sheetPanel.Visible = false; sheetPanel.ZIndex = 40; sheetPanel.Parent = overlayRoot
    Instance.new("UICorner", sheetPanel).CornerRadius = UDim.new(0, 6)
    local sStroke = Instance.new("UIStroke", sheetPanel); sStroke.Color = PALETTE.Border; sStroke.Thickness = 1
    sheetScale = Instance.new("UIScale", sheetPanel); sheetScale.Scale = 1

    if UI._attachCarbonBg and S.PanelCarbonBg ~= false then
        UI._attachCarbonBg(sheetPanel, 40, 0.10, 0.28, 30)
    end
    if UI.attachGalaxyTarget then UI.attachGalaxyTarget(sheetPanel, 20, 0.65, 41) end
    if UI.registerTransparencyTarget then UI.registerTransparencyTarget(sheetPanel, 0.14, 0.34) end

    local cornerH = Instance.new("Frame"); cornerH.Size = UDim2.new(0, 10, 0, 2); cornerH.AnchorPoint = Vector2.new(1, 1); cornerH.Position = UDim2.new(1, 0, 1, 0)
    cornerH.BackgroundColor3 = Color3.fromRGB(220, 224, 240); cornerH.BackgroundTransparency = 0.25; cornerH.BorderSizePixel = 0; cornerH.ZIndex = 48; cornerH.Parent = sheetPanel
    local cornerV = Instance.new("Frame"); cornerV.Size = UDim2.new(0, 2, 0, 10); cornerV.AnchorPoint = Vector2.new(1, 1); cornerV.Position = UDim2.new(1, 0, 1, 0)
    cornerV.BackgroundColor3 = Color3.fromRGB(220, 224, 240); cornerV.BackgroundTransparency = 0.25; cornerV.BorderSizePixel = 0; cornerV.ZIndex = 48; cornerV.Parent = sheetPanel

    local shHeader = Instance.new("Frame"); shHeader.Name = "SheetHeader"; shHeader.Size = UDim2.new(1, 0, 0, 32)
    shHeader.BackgroundColor3 = isGalaxy and getGalaxyColor() or Color3.fromRGB(255, 255, 255)
    shHeader.BorderSizePixel = 0; shHeader.ZIndex = 42; shHeader.Parent = sheetPanel
    Instance.new("UICorner", shHeader).CornerRadius = UDim.new(0, 6)
    shHeaderRef = shHeader
    UI.Design.header(shHeader, sheetPanel, true)

    local fillL = Instance.new("Frame"); fillL.Size = UDim2.fromOffset(6, 6); fillL.Position = UDim2.new(0, 0, 1, -6)
    fillL.BackgroundColor3 = isGalaxy and getGalaxyColor() or col1; fillL.BorderSizePixel = 0; fillL.ZIndex = 42; fillL.Parent = shHeader
    local fillR = Instance.new("Frame"); fillR.Size = UDim2.fromOffset(6, 6); fillR.Position = UDim2.new(1, -6, 1, -6)
    fillR.BackgroundColor3 = isGalaxy and getGalaxyColor() or col2; fillR.BorderSizePixel = 0; fillR.ZIndex = 42; fillR.Parent = shHeader
    fillLRef, fillRRef = fillL, fillR

    if UI.registerThemeHeader then
        UI.registerThemeHeader(shHeader, fillL, fillR)
    else
        local hg = Instance.new("UIGradient", shHeader); hg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, col1), ColorSequenceKeypoint.new(1, col2) })
    end

    local hdrLine = Instance.new("Frame"); hdrLine.Size = UDim2.new(1, 0, 0, 1); hdrLine.Position = UDim2.new(0, 0, 1, 0)
    hdrLine.BackgroundColor3 = PALETTE.Border; hdrLine.BorderSizePixel = 0; hdrLine.ZIndex = 43; hdrLine.Parent = shHeader

    local hIcon = Instance.new("ImageLabel"); hIcon.Size = UDim2.fromOffset(14, 14); hIcon.Position = UDim2.new(0, 11, 0.5, -7)
    hIcon.BackgroundTransparency = 1; hIcon.Image = LUCIDE.Modules; hIcon.ImageColor3 = col1; hIcon.ZIndex = 43; hIcon.Parent = shHeader

    local shTitle = Instance.new("TextLabel"); shTitle.Name = "Title"; shTitle.Size = UDim2.new(1, -130, 1, 0); shTitle.Position = UDim2.new(0, 31, 0, 0)
    shTitle.BackgroundTransparency = 1; shTitle.Font = Enum.Font.GothamBold; shTitle.TextSize = 13; shTitle.TextTruncate = Enum.TextTruncate.AtEnd; shTitle.TextColor3 = PALETTE.TextPrimary
    shTitle.TextXAlignment = Enum.TextXAlignment.Left; shTitle.Text = "NexOs Mobile  •  " .. t("Home"); shTitle.ZIndex = 43; shTitle.Parent = shHeader

    local shOffBtn = Instance.new("TextButton"); shOffBtn.Size = UDim2.fromOffset(52, 22); shOffBtn.Position = UDim2.new(1, -86, 0.5, -11)
    shOffBtn.BackgroundColor3 = Color3.fromRGB(36, 16, 20); shOffBtn.BorderSizePixel = 0; shOffBtn.Font = Enum.Font.GothamBold; shOffBtn.TextSize = 9.5
    shOffBtn.TextColor3 = Color3.fromRGB(235, 115, 120); shOffBtn.Text = t("Off"); shOffBtn.ZIndex = 43; shOffBtn.Parent = shHeader
    shOffBtnRef = shOffBtn
    Instance.new("UICorner", shOffBtn).CornerRadius = UDim.new(0, 5)
    controlEdge(shOffBtn).Color = Color3.fromRGB(130, 40, 46)
    shOffBtn.MouseButton1Click:Connect(function()
        if S.ShowMobileDockOnPC then
            S.ShowMobileDockOnPC = false
            syncAllMobileOptionControls()
        end
        if UI.setMobileFloatingBindsEnabled then
            UI.setMobileFloatingBindsEnabled(false, true)
        elseif mainToggleControl and mainToggleControl.SetActive then
            mainToggleControl.SetActive(false)
        end
    end)

    local shClose = Instance.new("TextButton"); shClose.Size = UDim2.fromOffset(34, 32); shClose.Position = UDim2.new(1, -34, 0, 0)
    shClose.BackgroundTransparency = 1; shClose.Font = Enum.Font.GothamBold; shClose.TextSize = 19; shClose.TextColor3 = PALETTE.TextSecondary
    shClose.Text = "×"; shClose.ZIndex = 43; shClose.Parent = shHeader
    shClose.Activated:Connect(function() setSheetOpen(false) end)

    do
        local panel, origin = sheetPanel, nil
        UI.bindPointer(shHeader, UserInputService, function()
            origin = panel.Position
        end, function(_, delta)
            if delta.Magnitude < 4 then return end
            sheetUserDragged = true
            panel.Position = origin + UDim2.fromOffset(delta.X, delta.Y)
            if UI.clampFrameToViewport then UI.clampFrameToViewport(panel, false, 1, 12) end
        end, function(cancelled)
            if not cancelled and panel.Parent and UI.clampFrameToViewport then
                UI.clampFrameToViewport(panel, true, 1, 0)
            end
        end)
        if UI.registerClampTarget then UI.registerClampTarget(sheetPanel) end
    end

    modulesTopStrip = Instance.new("Frame"); modulesTopStrip.Name = "ModulesTopStrip"
    modulesTopStrip.Size = UDim2.new(1, -14, 0, 62); modulesTopStrip.Position = UDim2.new(0, 7, 0, 37)
    modulesTopStrip.BackgroundTransparency = 1; modulesTopStrip.Visible = false; modulesTopStrip.ZIndex = 44; modulesTopStrip.Parent = sheetPanel

    modulesSearchWrap = Instance.new("Frame"); modulesSearchWrap.Name = "SearchTopBar"
    modulesSearchWrap.Size = UDim2.new(1, 0, 0, 28); modulesSearchWrap.Position = UDim2.new(0, 0, 0, 0)
    modulesSearchWrap.BackgroundColor3 = PALETTE.BgPanel; modulesSearchWrap.BackgroundTransparency = getCardTrans(0)
    modulesSearchWrap.BorderSizePixel = 0; modulesSearchWrap.ZIndex = 45; modulesSearchWrap.Parent = modulesTopStrip
    Instance.new("UICorner", modulesSearchWrap).CornerRadius = UDim.new(0, 6)
    modulesSearchStroke = Instance.new("UIStroke", modulesSearchWrap); modulesSearchStroke.Color = PALETTE.BorderSoft

    local searchBtn = Instance.new("TextButton"); searchBtn.Name = "SearchBtn"
    searchBtn.Size = UDim2.fromOffset(26, 28); searchBtn.Position = UDim2.new(0, 2, 0, 0)
    searchBtn.BackgroundTransparency = 1; searchBtn.Text = ""; searchBtn.ZIndex = 46; searchBtn.Parent = modulesSearchWrap
    modulesSearchIcon = Instance.new("ImageLabel"); modulesSearchIcon.Size = UDim2.fromOffset(14, 14)
    modulesSearchIcon.Position = UDim2.new(0.5, -7, 0.5, -7); modulesSearchIcon.BackgroundTransparency = 1
    modulesSearchIcon.Image = LUCIDE.search; modulesSearchIcon.ImageColor3 = col1; modulesSearchIcon.ScaleType = Enum.ScaleType.Fit
    modulesSearchIcon.ZIndex = 46; modulesSearchIcon.Parent = searchBtn

    modulesSearchBox = Instance.new("TextBox"); modulesSearchBox.Name = "SearchBox"
    modulesSearchBox.Size = UDim2.new(1, -56, 1, 0); modulesSearchBox.Position = UDim2.new(0, 28, 0, 0)
    modulesSearchBox.BackgroundTransparency = 1; modulesSearchBox.BorderSizePixel = 0
    modulesSearchBox.Font = Enum.Font.Gotham; modulesSearchBox.TextSize = 12; modulesSearchBox.TextColor3 = PALETTE.TextPrimary
    modulesSearchBox.PlaceholderColor3 = PALETTE.TextMuted; modulesSearchBox.PlaceholderText = t("Search module or key action to pin...")
    modulesSearchBox.TextXAlignment = Enum.TextXAlignment.Left
    modulesSearchBox.Text = searchQuery; modulesSearchBox.ClearTextOnFocus = false; modulesSearchBox.ZIndex = 46; modulesSearchBox.Parent = modulesSearchWrap
    modulesSearchBox.Focused:Connect(function()
        motion(modulesSearchStroke, 0.14, {Color = PALETTE.TextMuted})
        motion(modulesSearchWrap, 0.14, {BackgroundColor3 = PALETTE.BgElevated})
    end)
    modulesSearchBox.FocusLost:Connect(function()
        motion(modulesSearchStroke, 0.16, {Color = searchQuery ~= "" and PALETTE.Border or PALETTE.BorderSoft})
        motion(modulesSearchWrap, 0.16, {BackgroundColor3 = PALETTE.BgPanel})
    end)
    searchBtn.Activated:Connect(function()
        if modulesSearchBox then modulesSearchBox:CaptureFocus() end
    end)

    modulesSearchClear = Instance.new("TextButton"); modulesSearchClear.Name = "ClearSearch"
    modulesSearchClear.Size = UDim2.fromOffset(20, 20); modulesSearchClear.Position = UDim2.new(1, -24, 0.5, -10)
    modulesSearchClear.BackgroundColor3 = PALETTE.BgElevated; modulesSearchClear.BorderSizePixel = 0
    modulesSearchClear.Font = Enum.Font.GothamBold; modulesSearchClear.TextSize = 16; modulesSearchClear.TextColor3 = PALETTE.TextSecondary
    modulesSearchClear.Text = "×"; modulesSearchClear.Visible = (searchQuery ~= ""); modulesSearchClear.ZIndex = 46; modulesSearchClear.Parent = modulesSearchWrap
    Instance.new("UICorner", modulesSearchClear).CornerRadius = UDim.new(0, 4)
    modulesSearchClear.Activated:Connect(function()
        searchQuery = ""
        if modulesSearchBox then modulesSearchBox.Text = "" end
        modulesSearchClear.Visible = false
        renderSheetPage()
    end)

    modulesSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if modulesSearchBox.Text == searchQuery then return end
        searchQuery = modulesSearchBox.Text
        if modulesSearchClear then modulesSearchClear.Visible = (searchQuery ~= "") end
        local query, box = searchQuery, modulesSearchBox
        task.delay(0.1, function()
            if box.Parent and box == modulesSearchBox and query == searchQuery and activeDockTab == "Modules" and sheetOpen then
                if pageScroll then pageScroll.CanvasPosition = Vector2.zero end
                renderSheetPage()
            end
        end)
    end)

    modulesCatBar = Instance.new("ScrollingFrame"); modulesCatBar.Name = "CategoryStrip"
    modulesCatBar.Size = UDim2.new(1, 0, 0, 27); modulesCatBar.Position = UDim2.new(0, 0, 0, 33)
    modulesCatBar.BackgroundTransparency = 1; modulesCatBar.ScrollBarThickness = 0
    modulesCatBar.ScrollingDirection = Enum.ScrollingDirection.X; modulesCatBar.AutomaticCanvasSize = Enum.AutomaticSize.X
    modulesCatBar.CanvasSize = UDim2.new(0, 0, 0, 0); modulesCatBar.ZIndex = 45; modulesCatBar.Parent = modulesTopStrip
    local mcLay = Instance.new("UIListLayout", modulesCatBar); mcLay.FillDirection = Enum.FillDirection.Horizontal; mcLay.Padding = UDim.new(0, 5)

    pageScroll = Instance.new("ScrollingFrame"); pageScroll.Size = UDim2.new(1, -14, 1, -42); pageScroll.Position = UDim2.new(0, 7, 0, 37)
    pageScroll.BackgroundTransparency = 1; pageScroll.BorderSizePixel = 0
    pageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; pageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    pageScroll.ZIndex = 43; pageScroll.Parent = sheetPanel
    if UI.styleScrollBar then UI.styleScrollBar(pageScroll, 3) else pageScroll.ScrollBarThickness = 3 end
    local pl = Instance.new("UIListLayout", pageScroll); pl.Padding = UDim.new(0, 7)
    local pp = Instance.new("UIPadding", pageScroll); pp.PaddingTop = UDim.new(0, 4); pp.PaddingBottom = UDim.new(0, 6); pp.PaddingRight = UDim.new(0, 5)

    dockBar = Instance.new("Frame")
    dockBar.Name = "MobilePillDock"
    dockBar.AnchorPoint = Vector2.new(0.5, 1)
    dockBar.Position = UDim2.new(0.5, 0, 1, initDockOffY)
    dockBar.Size = UDim2.fromOffset(203, 54)
    dockBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dockBar.BackgroundTransparency = isGlassTheme() and 0.28 or 0.08
    dockBar.BorderSizePixel = 0; dockBar.ClipsDescendants = true; dockBar.ZIndex = 60; dockBar.Parent = overlayRoot
    Instance.new("UICorner", dockBar).CornerRadius = UDim.new(1, 0)
    dockBgGrad = Instance.new("UIGradient", dockBar); dockBgGrad.Rotation = 15
    local dStroke = Instance.new("UIStroke", dockBar); dStroke.Color = PALETTE.Border; dStroke.Thickness = 1

    if UI._attachCarbonBg and S.PanelCarbonBg ~= false then
        UI._attachCarbonBg(dockBar, 60, 0.32, 0.50, 0)
    end
    if UI.attachGalaxyTarget then
        UI.attachGalaxyTarget(dockBar, 14, 0.62, 61)
    end

    dockItemsHolder = Instance.new("Frame")
    dockItemsHolder.Name = "DockItems"
    dockItemsHolder.Size = UDim2.fromScale(1, 1)
    dockItemsHolder.BackgroundTransparency = 1
    dockItemsHolder.ZIndex = 62
    dockItemsHolder.Parent = dockBar

    local dockLay = Instance.new("UIListLayout", dockItemsHolder)
    dockLay.FillDirection = Enum.FillDirection.Horizontal
    dockLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
    dockLay.VerticalAlignment = Enum.VerticalAlignment.Center
    dockLay.Padding = UDim.new(0, 5)

    dockItems = {}
    local tabsDef = {
        { id = "Home", icon = LUCIDE.home },
        { id = "Modules", icon = LUCIDE.Modules },
        { id = "Style", icon = LUCIDE.sliders },
        { id = "Themes", icon = LUCIDE.palette or LUCIDE.Misc }
    }
    for _, td in ipairs(tabsDef) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(44, 44)
        b.BackgroundColor3 = Color3.fromRGB(255, 255, 255); b.BackgroundTransparency = 1
        b.BorderSizePixel = 0; b.AutoButtonColor = false; b.Text = ""; b.ClipsDescendants = true; b.ZIndex = 63; b.Parent = dockItemsHolder
        Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
        local bGrad = Instance.new("UIGradient", b); bGrad.Rotation = 15; bGrad.Enabled = false
        local bStroke = Instance.new("UIStroke", b); bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; bStroke.Color = PALETTE.Border; bStroke.Thickness = 1; bStroke.Transparency = 1

        local ic = Instance.new("ImageLabel")
        ic.Size = UDim2.fromOffset(16, 16); ic.Position = UDim2.new(0.5, -8, 0.5, -8)
        ic.BackgroundTransparency = 1; ic.Image = td.icon or LUCIDE.Modules; ic.ImageColor3 = PALETTE.TextSecondary
        ic.ScaleType = Enum.ScaleType.Fit; ic.ZIndex = 64; ic.Parent = b

        local lb = Instance.new("TextLabel")
        lb.Size = UDim2.new(1, -33, 1, 0); lb.Position = UDim2.new(0, 30, 0, 0)
        lb.BackgroundTransparency = 1; lb.Font = Enum.Font.GothamBold; lb.TextSize = 12
        lb.TextColor3 = PALETTE.TextPrimary; lb.TextXAlignment = Enum.TextXAlignment.Left; lb.TextTruncate = Enum.TextTruncate.AtEnd
        lb.Text = t(td.id); lb.Visible = false; lb.ZIndex = 64; lb.Parent = b

        table.insert(dockItems, { id = td.id, btn = b, icon = ic, lbl = lb, stroke = bStroke, grad = bGrad })
        b.Activated:Connect(function()
            if dockDragSuppressClick then dockDragSuppressClick = false; return end
            if sheetOpen and activeDockTab == td.id then
                setSheetOpen(false)
            else
                setSheetOpen(true, td.id)
            end
        end)
    end

    do
        local bar, origin = dockBar, nil
        UI.bindPointer(bar, UserInputService, function()
            origin = bar.Position
            dockDragSuppressClick = false
        end, function(_, delta)
            if delta.Magnitude < 8 then return end
            dockUserDragged = true
            dockDragSuppressClick = true
            bar.Position = origin + UDim2.fromOffset(delta.X, delta.Y)
            if UI.clampFrameToViewport then UI.clampFrameToViewport(bar, false, 1, 12) end
        end, function()
            if bar.Parent and UI.clampFrameToViewport then UI.clampFrameToViewport(bar, false, 1) end
            task.defer(function()
                if bar == dockBar then dockDragSuppressClick = false end
            end)
        end)
    end

    updateDockVisuals()
end

local function destroyOverlay()
    syncLoopRunning = false
    releaseAllActiveHolds()
    State.mobileClickTpMode = false; State.mobileClickDelMode = false
    for _, conn in ipairs(pillConnections) do pcall(function() conn:Disconnect() end) end
    pillConnections = {}
    for _, conn in ipairs(guiConnections) do pcall(function() conn:Disconnect() end) end
    guiConnections = {}; liveButtonRefs = {}; dockItems = {}
    if overlayGui and overlayGui.Parent then pcall(function() overlayGui:Destroy() end) end
    overlayGui = nil; overlayRoot = nil; rootUiScale = nil
    bindsLayer = nil; dockBar = nil; dockItemsHolder = nil
    sheetPanel = nil; pageScroll = nil; shHeaderRef = nil; fillLRef = nil; fillRRef = nil; shOffBtnRef = nil
    modulesTopStrip = nil; modulesSearchWrap = nil; modulesSearchBox = nil; modulesSearchClear = nil; modulesSearchIcon = nil; modulesSearchStroke = nil; modulesCatBar = nil
    sheetUserDragged = false; dockUserDragged = false; dockDragSuppressClick = false; lastMeasuredDockOffY = nil
end

local function ensureOverlay()
    if overlayGui and overlayGui.Parent and dockBar and dockBar.Parent and sheetPanel and sheetPanel.Parent then
        return overlayGui
    end
    destroyOverlay()

    overlayGui = Instance.new("ScreenGui")
    overlayGui.Name = "NexOs_MobileFloatingBinds"
    overlayGui.ResetOnSpawn = false; overlayGui.IgnoreGuiInset = true; overlayGui.DisplayOrder = 999990
    overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() overlayGui.ScreenInsets = Enum.ScreenInsets.None end)
    overlayGui.Parent = getGuiParent()

    overlayRoot = Instance.new("Frame"); overlayRoot.Name = "Root"; overlayRoot.Size = UDim2.fromScale(1, 1); overlayRoot.BackgroundTransparency = 1; overlayRoot.Parent = overlayGui
    rootUiScale = nil

    bindsLayer = Instance.new("Frame"); bindsLayer.Name = "BindsLayer"; bindsLayer.Size = UDim2.fromScale(1, 1); bindsLayer.BackgroundTransparency = 1; bindsLayer.Parent = overlayRoot

    local cam = Workspace.CurrentCamera
    if cam then
        table.insert(guiConnections, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            rebuildFloatingButtons()
            updateDockVisuals()
            layoutDockAndSheet()
        end))
    end
    table.insert(guiConnections, UserInputService.WindowFocusReleased:Connect(function()
        releaseAllActiveHolds()
        syncAllVisuals()
    end))

    createMobileDockAndSheet()
    layoutDockAndSheet()
    rebuildFloatingButtons()

    if not syncLoopRunning then
        syncLoopRunning = true
        local currentOverlay = overlayGui
        task.spawn(function()
            local lastDockCheck = os.clock()
            while syncLoopRunning and State.uiRunning and currentOverlay == overlayGui and currentOverlay.Parent do
                syncAllVisuals()
                if os.clock() - lastDockCheck >= 0.45 then
                    lastDockCheck = os.clock()
                    local curOff = computeDockBottomOffset()
                    if lastMeasuredDockOffY ~= curOff and not dockUserDragged then
                        layoutDockAndSheet()
                    end
                end
                task.wait(0.14)
            end
        end)
    end
    return overlayGui
end

local function setFloatingBindsEnabled(enabled, openSheetNow)
    S.MobileFloatingBindsEnabled = (enabled == true)
    local keepDockOverlay = S.MobileFloatingBindsEnabled or (S.ShowMobileDockOnPC == true)
    if not S.MobileFloatingBindsEnabled then
        releaseAllActiveHolds()
        State.mobileClickTpMode = false; State.mobileClickDelMode = false
    end
    if keepDockOverlay then
        local gui = ensureOverlay()
        if gui then gui.Enabled = true end
        rebuildFloatingButtons()
        layoutDockAndSheet()
        if openSheetNow and not suppressAutoOpenSheet then
            sheetUserDragged = false
            setSheetOpen(true, "Home")
        elseif not S.MobileFloatingBindsEnabled and sheetOpen and renderSheetPage then
            renderSheetPage()
        end
    else
        if overlayGui and overlayGui.Parent then
            setSheetOpen(false)
            overlayGui.Enabled = false
        end
    end
    if UI.refreshMobileBindPins then pcall(UI.refreshMobileBindPins) end
    if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
    if UI.relayoutCategoryWindows then pcall(UI.relayoutCategoryWindows) end
end

local function openManagerWindow(tabOverride)
    local isPC = (not isMobileDevice() and not isArceusOrDelta())
    if isPC then
        S.ShowMobileDockOnPC = true
    end
    warnIfPCExperimental(true)
    if not isPC and UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds") and UI.setModuleDisabled then
        pcall(UI.setModuleDisabled, "Mobile Floating Binds", false)
    end
    if not isPC and not S.MobileFloatingBindsEnabled and mainToggleControl and mainToggleControl.SetActive then
        suppressAutoOpenSheet = true
        mainToggleControl.SetActive(true)
        suppressAutoOpenSheet = false
    elseif not isPC and not S.MobileFloatingBindsEnabled then
        S.MobileFloatingBindsEnabled = true
        setFloatingBindsEnabled(true, false)
    end
    local gui = ensureOverlay()
    if not gui then return end
    gui.Enabled = true
    rebuildFloatingButtons()
    sheetUserDragged = false
    layoutDockAndSheet()
    syncAllMobileOptionControls()
    if saveConfig then pcall(saveConfig) end
    setSheetOpen(true, tabOverride or "Home")
end

local function resolveBindMapping(bindLabel)
    local mapped = KEYBIND_TO_MOBILE[bindLabel]
    if mapped then return mapped.target, mapped.label, mapped.hold end
    if UI.moduleButtons and UI.moduleButtons[bindLabel] then
        return bindLabel, "", (bindLabel == "Scroll Zooming")
    end
    return nil, nil, false
end

UI.isKeybindPinnedToMobile = function(bindLabel)
    local targetName = resolveBindMapping(bindLabel)
    if not targetName then return false end
    return getBindByTarget(targetName) ~= nil
end

UI.toggleKeybindOnMobile = function(bindLabel)
    warnIfPCExperimental()
    local targetName, shortLbl, defHold = resolveBindMapping(bindLabel)
    if not targetName then
        openManagerWindow()
        return
    end
    local existing, idx = getBindByTarget(targetName)
    if existing then
        table.remove(S.MobileBinds, idx)
        if notify then notify("Removed shortcut: " .. (shortLbl ~= "" and shortLbl or targetName), Color3.fromRGB(218, 170, 42)) end
    else
        local count = #S.MobileBinds
        table.insert(S.MobileBinds, {
            target = targetName,
            label = shortLbl or "",
            x = math.clamp(0.88 - (count % 2) * 0.13, 0.12, 0.90),
            y = math.clamp(0.32 + math.floor(count / 2) * 0.11, 0.16, 0.86),
            hold = defHold == true
        })
        if not S.MobileFloatingBindsEnabled then
            if mainToggleControl and mainToggleControl.SetActive then
                mainToggleControl.SetActive(true)
            else
                setFloatingBindsEnabled(true)
            end
        end
        if notify then notify("Pinned touch shortcut: " .. (shortLbl ~= "" and shortLbl or targetName), Color3.fromRGB(50, 195, 75)) end
    end
    if saveMobileBinds then pcall(saveMobileBinds) end
    rebuildFloatingButtons()
    if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
end

Utils.registerCleanup("MobileFloatingBinds", destroyOverlay)

if UI.themeToggles then
    table.insert(UI.themeToggles, function()
        syncAllVisuals(); updateDockVisuals()
        if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
    end)
end

if VH.I18n and VH.I18n.onLanguageChanged then
    VH.I18n.onLanguageChanged(function()
        if overlayGui and overlayGui.Parent then
            for _, it in ipairs(dockItems) do it.lbl.Text = t(it.id) end
            if shOffBtnRef and shOffBtnRef.Parent then shOffBtnRef.Text = t("Off") end
            if modulesSearchBox and modulesSearchBox.Parent then modulesSearchBox.PlaceholderText = t("Search module or key action to pin...") end
            rebuildFloatingButtons()
            if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
        end
    end)
end

UI.openMobileFloatingBindsManager = openManagerWindow
UI.closeMobileSheet = function() setSheetOpen(false) end
UI.isMobileMenuSheetOpen = function() return sheetOpen and overlayGui ~= nil and overlayGui.Parent ~= nil and overlayGui.Enabled == true end
UI.refreshMobileFloatingBinds = rebuildFloatingButtons
UI.refreshMobileSheetPage = function() if sheetOpen and renderSheetPage then pcall(renderSheetPage) end end

local promptStatusRow = nil
local function updatePromptStatusDisplay()
    if promptStatusRow and promptStatusRow.SetValue then
        if S.MobilePromptRememberMode == "remember" then
            local dkStr = (S.DeltaKeyboardRemembered == true) and "DK:ON" or "DK:OFF"
            local fbStr = (S.MobileFloatingBindsEnabled == true) and "BTN:ON" or "BTN:OFF"
            promptStatusRow:SetValue(t("Remembered") .. " (" .. dkStr .. " | " .. fbStr .. ")")
            if promptStatusRow.SetColor then promptStatusRow:SetColor(Color3.fromRGB(95, 225, 145)) end
        else
            promptStatusRow:SetValue(t("Ask on Start"))
            if promptStatusRow.SetColor then promptStatusRow:SetColor(Color3.fromRGB(245, 190, 75)) end
        end
    end
end
UI._syncMobilePromptStatus = updatePromptStatusDisplay

UI.setMobileFloatingBindsEnabled = function(v, fromUser)
    local enabled = (v == true)
    if fromUser ~= false then
        S.MobileBindsUserOverride = enabled
        if enabled and S.MobileInputMode == "keyboard" then
            S.MobileInputMode = (S.DeltaKeyboardRemembered == true) and "both" or "modules"
        elseif not enabled and S.MobileInputMode ~= "keyboard" then
            S.MobileInputMode = "keyboard"
        end
    end
    suppressAutoOpenSheet = (fromUser == false)
    if mainToggleControl and mainToggleControl.SetActive then
        mainToggleControl.SetActive(enabled)
    end
    suppressAutoOpenSheet = false
    if enabled and (not S.MobileFloatingBindsEnabled or (fromUser ~= false and not UI.isMobileMenuSheetOpen())) then
        S.MobileFloatingBindsEnabled = true
        setFloatingBindsEnabled(true, fromUser ~= false)
    elseif not enabled then
        S.MobileFloatingBindsEnabled = false
        setFloatingBindsEnabled(false, false)
    end
    if saveConfig then pcall(saveConfig) end
    syncAllMobileOptionControls()
end

UI.setMobileDockVisibleOnPC = function(v, interactive)
    local on = (v == true)
    S.ShowMobileDockOnPC = on
    if on then
        setFloatingBindsEnabled(S.MobileFloatingBindsEnabled == true, false)
        if interactive ~= false then
            warnIfPCExperimental(true)
            sheetUserDragged = false
            layoutDockAndSheet()
            setSheetOpen(true, "Home")
        end
    else
        setFloatingBindsEnabled(S.MobileFloatingBindsEnabled == true, false)
    end
    syncAllMobileOptionControls()
    if saveConfig then pcall(saveConfig) end
end

UI.forgetMobileSetupChoice = function(silent)
    S.MobilePromptRememberMode = "ask"
    S.DeltaKeyboardRemembered = false
    S.MobileFloatingRemembered = nil
    S.MobileBindsUserOverride = nil
    pcall(function()
        if delfile and isfile and isfile("NexOs_Cache/delta_kb_prompt.txt") then
            delfile("NexOs_Cache/delta_kb_prompt.txt")
        end
    end)
    if saveConfig then pcall(saveConfig) end
    updatePromptStatusDisplay()
    if not silent and notify then
        notify(t("Forget Saved Choice") .. " ✓", Color3.fromRGB(245, 190, 75))
    end
end

S.DisabledModules = S.DisabledModules or {}
if S.MobilePromptRememberMode == "remember" then
    if S.MobileFloatingRemembered ~= nil then
        S.MobileFloatingBindsEnabled = (S.MobileFloatingRemembered == true)
        S.MobileBindsUserOverride = S.MobileFloatingBindsEnabled
    end
elseif (isArceusOrDelta() or (S.MobileBindsAutoShow and isMobileDevice())) and S.MobileBindsUserOverride ~= false then
    S.MobileFloatingBindsEnabled = true
    S.MobileBindsAutoShow = true
end

if not isArceusOrDelta() and not isMobileDevice()
    and S.MobileBindsPCAutoHiddenDone ~= true
    and S.DisabledModules["Mobile Floating Binds"] == nil
    and S.MobileBindsUserOverride ~= true
    and S.MobileFloatingBindsEnabled ~= true
    and S.MobilePromptRememberMode ~= "remember" then
    S.DisabledModules["Mobile Floating Binds"] = true
    S.MobileBindsPCAutoHiddenDone = true
    if UI.syncPCMobileConfigVisibility then pcall(UI.syncPCMobileConfigVisibility) end
end

mainToggleControl = registerModule("Misc", "Mobile Floating Binds", 720, 50, true, S.MobileFloatingBindsEnabled == true, function(v)
    S.MobileBindsUserOverride = v
    if v and (S.MobileInputMode == nil or S.MobileInputMode == "keyboard") then
        S.MobileInputMode = (S.DeltaKeyboardRemembered == true) and "both" or "modules"
    elseif not v and S.MobileInputMode ~= "keyboard" and not suppressAutoOpenSheet then
        S.MobileInputMode = "keyboard"
    end
    setFloatingBindsEnabled(v, v == true)
    if S.MobilePromptRememberMode == "remember" then
        S.MobileFloatingRemembered = (v == true)
    end
    syncAllMobileOptionControls()
    if saveConfig then pcall(saveConfig) end
    if v and not suppressAutoOpenSheet then
        warnIfPCExperimental(true)
    end
    if notify then
        notify(t(v and "Mobile Floating Binds enabled" or "Mobile Floating Binds disabled"), v and Color3.fromRGB(50, 195, 75) or Color3.fromRGB(218, 170, 42))
    end
end, function(drawer)
    local warnInfo = UI.addInfoRowOption and UI.addInfoRowOption(drawer, "Built for Mobile (Experimental)", "PC Test OK")
    if warnInfo and warnInfo.SetColor then warnInfo:SetColor(Color3.fromRGB(245, 190, 75)) end
    if UI.addInfoRowOption then
        promptStatusRow = UI.addInfoRowOption(drawer, "Prompt Remember Mode", S.MobilePromptRememberMode == "remember" and t("Remembered") or t("Ask on Start"))
        updatePromptStatusDisplay()
    end
    local modeLabels = { "Keyboard", "Modules Only", "Both" }
    local modeIdByLabel = { ["Keyboard"] = "keyboard", ["Modules Only"] = "modules", ["Both"] = "both" }
    local curM = getCurrentMobileModeId()
    local curMIdx = (curM == "modules" and 2) or (curM == "both" and 3) or 1
    modeDropRef = addDropdownOption(drawer, "Input Mode", modeLabels, curMIdx, function(_, opt)
        local chosenId = modeIdByLabel[opt] or "keyboard"
        if UI.applyMobileInputMode then
            UI.applyMobileInputMode(chosenId, true)
        else
            S.MobileInputMode = chosenId
            if saveConfig then pcall(saveConfig) end
        end
    end)
    addButtonOption(drawer, "Open Floating Binds Menu", function() openManagerWindow() end)
    dockPcCtrl = addToggleOption(drawer, "Show Mobile Pill Dock (PC)", S.ShowMobileDockOnPC == true, function(v)
        UI.setMobileDockVisibleOnPC(v, true)
    end)
    addButtonOption(drawer, "Open Mobile Setup Prompt", function()
        if UI.openMobileSetupPrompt then
            UI.openMobileSetupPrompt()
        elseif notify then
            notify("Mobile Setup Prompt unavailable", Color3.fromRGB(218, 170, 42))
        end
    end)
    addButtonOption(drawer, "Load Delta Keyboard Now", function()
        if VH.Utils and VH.Utils.loadDeltaKeyboard then
            local ok = VH.Utils.loadDeltaKeyboard()
            if notify then notify(ok and "Delta Keyboard loaded!" or "Failed to load Delta Keyboard", ok and Color3.fromRGB(50, 195, 75) or Color3.fromRGB(218, 38, 38)) end
        end
    end)
    addButtonOption(drawer, "Remember Current Mobile Setup", function()
        S.MobilePromptRememberMode = "remember"
        S.MobileFloatingRemembered = (S.MobileFloatingBindsEnabled == true)
        if S.DeltaKeyboardRemembered == nil then S.DeltaKeyboardRemembered = false end
        pcall(function()
            if makefolder and isfolder and not isfolder("NexOs_Cache") then makefolder("NexOs_Cache") end
            if writefile then writefile("NexOs_Cache/delta_kb_prompt.txt", S.DeltaKeyboardRemembered and "yes" or "no") end
        end)
        if saveConfig then pcall(saveConfig) end
        updatePromptStatusDisplay()
        if notify then notify(t("Remember Choice") .. " ✓", Color3.fromRGB(50, 195, 75)) end
    end)
    addButtonOption(drawer, "Forget Saved Choice", function()
        UI.forgetMobileSetupChoice(false)
    end)
    shapeDropRef = addDropdownOption(drawer, "Button Shape", BUTTON_SHAPES, table.find(BUTTON_SHAPES, S.MobileBindShape or "Pill") or 1, function(_, opt)
        S.MobileBindShape = opt; rebuildFloatingButtons()
        if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
        if saveConfig then pcall(saveConfig) end
    end)
    autoEnableCtrl = addToggleOption(drawer, "Auto-Enable (Arceus X / Delta)", S.MobileBindsAutoShow == true, function(v)
        S.MobileBindsAutoShow = v
        if not v then S.MobileBindsUserOverride = S.MobileFloatingBindsEnabled end
        if saveConfig then pcall(saveConfig) end
    end)
    autoOpenCtrl = addToggleOption(drawer, "Auto-Open UI on Field Options", S.MobileAutoOpenFieldUI ~= false, function(v)
        S.MobileAutoOpenFieldUI = v
        if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
        if saveConfig then pcall(saveConfig) end
    end)
    UI._syncMobileAutoOpenFieldControl = function(val)
        if autoOpenCtrl and autoOpenCtrl.Set then autoOpenCtrl.Set(val ~= false) end
    end
    lockToggleControl = addToggleOption(drawer, "Lock Drag Positions", S.MobileBindLock == true, function(v)
        S.MobileBindLock = v; if sheetOpen and renderSheetPage then pcall(renderSheetPage) end; if saveConfig then pcall(saveConfig) end
    end)
    scaleSliderRef = addSliderOption(drawer, "Bind Size Scale (%)", 65, 180, math.round((S.MobileBindScale or 1.0) * 100), function(v)
        S.MobileBindScale = v / 100; rebuildFloatingButtons(); layoutDockAndSheet(); if sheetOpen and renderSheetPage then pcall(renderSheetPage) end; if saveConfig then pcall(saveConfig) end
    end, 100)
    opacitySliderRef = addSliderOption(drawer, "Bind Opacity (%)", 25, 100, math.round((S.MobileBindOpacity or 0.88) * 100), function(v)
        S.MobileBindOpacity = v / 100; syncAllVisuals(); if sheetOpen and renderSheetPage then pcall(renderSheetPage) end; if saveConfig then pcall(saveConfig) end
    end, 88)
    optOpacitySliderRef = addSliderOption(drawer, "Option Card Opacity (%)", 10, 90, math.round((S.MobileOptionOpacity or 0.48) * 100), function(v)
        S.MobileOptionOpacity = v / 100
        if sheetOpen and renderSheetPage then pcall(renderSheetPage) end
        if saveConfig then pcall(saveConfig) end
    end, 48)
    addButtonOption(drawer, "Reset Button Positions", function()
        for i, item in ipairs(S.MobileBinds) do
            local col = (i - 1) % 2; local rowIdx = math.floor((i - 1) / 2)
            item.x = math.clamp(0.88 - col * 0.13, 0.12, 0.90)
            item.y = math.clamp(0.32 + rowIdx * 0.11, 0.16, 0.86)
        end
        if saveMobileBinds then pcall(saveMobileBinds) end
        rebuildFloatingButtons()
        if notify then notify(t("Floating bind positions reset!"), Color3.fromRGB(80, 180, 255)) end
    end)
end, false)

if S.DisabledModules and S.DisabledModules["Mobile Floating Binds"] == true then
    if UI.updateModuleVisual then pcall(UI.updateModuleVisual, "Mobile Floating Binds") end
    if UI._syncMobileModuleHiddenToggle then pcall(UI._syncMobileModuleHiddenToggle, true) end
    if UI.refreshDisabledModulesList then pcall(UI.refreshDisabledModulesList) end
    if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
    if UI.relayoutCategoryWindows then task.defer(UI.relayoutCategoryWindows) end
end

if S.MobileFloatingBindsEnabled or (S.ShowMobileDockOnPC == true) then
    setFloatingBindsEnabled(S.MobileFloatingBindsEnabled == true, false)
end
if UI.refreshMobileBindPins then task.defer(UI.refreshMobileBindPins) end
