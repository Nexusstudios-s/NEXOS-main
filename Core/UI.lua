local VH = _G.VoidHub or {}
local UI = {}

local Services = VH.Services or {}
local State = VH.State or {}

local function tr(key, ...)
    local i18n = VH and VH.I18n
    if i18n and i18n.t then
        return i18n.t(key, ...)
    end
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, tostring(key or ""), ...)
        if ok then return formatted end
    end
    return tostring(key or "")
end

local function bindTr(inst, prop, keyOrFn)
    local i18n = VH and VH.I18n
    if inst and prop=="Text" and type(keyOrFn)=="string" then inst:SetAttribute("SearchKey",keyOrFn) end
    if i18n and i18n.bind then
        i18n.bind(inst, prop, keyOrFn)
    elseif inst then
        pcall(function()
            inst[prop] = (type(keyOrFn) == "function") and keyOrFn(i18n) or tostring(keyOrFn or "")
        end)
    end
end

UI.tabButtons = {}
UI.windows = {}
UI.moduleButtons = {}
UI.floatingWindows = {}
UI.moduleCategories = {}
UI.moduleContainers = {}
UI.moduleLabels = {}
UI.moduleButtonsRaw = {}
UI.moduleGears = {}

UI.themeColors = {
    ["Purple"] = Color3.fromRGB(141, 47, 196), ["Red"] = Color3.fromRGB(218, 38, 38),
    ["Green"] = Color3.fromRGB(46, 204, 113), ["Blue"] = Color3.fromRGB(41, 128, 185),
    ["Yellow"] = Color3.fromRGB(241, 196, 15), ["Cyan"] = Color3.fromRGB(26, 188, 156),
    ["Pink"] = Color3.fromRGB(232, 44, 154), ["Orange"] = Color3.fromRGB(230, 126, 34),
    ["Sunset"] = Color3.fromRGB(255, 90, 0), ["Emerald"] = Color3.fromRGB(10, 180, 100),
    ["Midnight"] = Color3.fromRGB(60, 40, 180), ["Gold Rush"] = Color3.fromRGB(255, 215, 0),
    ["Galaxy"] = Color3.fromRGB(128, 90, 245), ["Custom"] = Color3.fromRGB(141, 47, 196),
    ["Rainbow"] = Color3.fromRGB(141, 47, 196)
}

UI.themeGradients = {
    ["Purple"] = {Color3.fromRGB(141, 47, 196), Color3.fromRGB(75, 0, 130)},
    ["Red"] = {Color3.fromRGB(218, 38, 38), Color3.fromRGB(255, 99, 71)},
    ["Green"] = {Color3.fromRGB(46, 204, 113), Color3.fromRGB(26, 188, 156)},
    ["Blue"] = {Color3.fromRGB(41, 128, 185), Color3.fromRGB(0, 191, 255)},
    ["Yellow"] = {Color3.fromRGB(241, 196, 15), Color3.fromRGB(243, 156, 18)},
    ["Cyan"] = {Color3.fromRGB(26, 188, 156), Color3.fromRGB(52, 152, 219)},
    ["Pink"] = {Color3.fromRGB(232, 44, 154), Color3.fromRGB(155, 89, 182)},
    ["Orange"] = {Color3.fromRGB(230, 126, 34), Color3.fromRGB(211, 84, 0)},
    ["Sunset"] = {Color3.fromRGB(255, 90, 0), Color3.fromRGB(130, 0, 180)},
    ["Emerald"] = {Color3.fromRGB(10, 180, 100), Color3.fromRGB(140, 240, 80)},
    ["Midnight"] = {Color3.fromRGB(60, 40, 180), Color3.fromRGB(180, 60, 255)},
    ["Gold Rush"] = {Color3.fromRGB(255, 215, 0), Color3.fromRGB(184, 115, 51)},
    ["Galaxy"] = {Color3.fromRGB(130, 80, 255), Color3.fromRGB(0, 210, 255)},
    ["Custom"] = {Color3.fromRGB(141, 47, 196), Color3.fromRGB(75, 0, 130)},
    ["Rainbow"] = {Color3.fromRGB(141, 47, 196), Color3.fromRGB(0, 255, 255)}
}

local PALETTE = {
    BgWindow = Color3.fromRGB(8, 8, 12),
    BgPanel = Color3.fromRGB(10, 11, 16),
    BgSidebar = Color3.fromRGB(8, 10, 16),
    BgSurface = Color3.fromRGB(14, 15, 21),
    BgElevated = Color3.fromRGB(23, 26, 37),
    BgHover = Color3.fromRGB(34, 38, 53),
    BgTopBar = Color3.fromRGB(10, 10, 14),
    Border = Color3.fromRGB(51, 56, 73),
    BorderSoft = Color3.fromRGB(36, 40, 54),
    TextPrimary = Color3.fromRGB(242, 244, 250),
    TextSecondary = Color3.fromRGB(165, 170, 188),
    TextMain = Color3.fromRGB(242, 244, 250),
    TextMuted = Color3.fromRGB(175, 182, 202),
    TextDim = Color3.fromRGB(141, 149, 172)
}

local CLIENT_LOGO_URL = "https://i.imgur.com/u260sUO.png"
local CLIENT_LOGO_PATHS = {
    "NexOs/NexOs_Assets/nexos_logo.png",
    "NexOs-main/NexOs_Assets/nexos_logo.png",
    "NexOs_Assets/nexos_logo.png"
}
local CARBON_BG_URL = "https://i.imgur.com/y7SdbnI.png"
local CARBON_BG_PATHS = {
    "NexOs/NexOs_Assets/carbon_bg.png",
    "NexOs-main/NexOs_Assets/carbon_bg.png",
    "NexOs_Assets/carbon_bg.png"
}
local LUCIDE_ICONS = {
    ["Modules"] = "rbxassetid://7733970390",
    ["Settings"] = "rbxassetid://7734053495",
    ["(Chat)"] = "rbxassetid://7733993369",
    ["Binds"] = "rbxassetid://7733924046",
    ["Combat"] = "rbxassetid://7733765307",
    ["Player"] = "rbxassetid://7743875962",
    ["Movement"] = "rbxassetid://7743878264",
    ["Render"] = "rbxassetid://7733774602",
    ["World"] = "rbxassetid://7733954760",
    ["Misc"] = "rbxassetid://7743868936",
    ["home"] = "rbxassetid://7733960981",
    ["search"] = "rbxassetid://7734052925",
    ["eyeOff"] = "rbxassetid://7733774495",
    ["sliders"] = "rbxassetid://7734058803",
    ["trash2"] = "rbxassetid://7743873772",
    ["refreshCw"] = "rbxassetid://7734051052",
    ["helpCircle"] = "rbxassetid://7733956210",
    ["mapPin"] = "rbxassetid://7733992789",
    ["edit"] = "rbxassetid://7733771472",
    ["lock"] = "rbxassetid://7733992528",
    ["unlock"] = "rbxassetid://7743875263",
    ["check"] = "rbxassetid://7733715400",
    ["plus"] = "rbxassetid://7734042071",
    ["pin"] = "rbxassetid://8997386648",
    ["palette"] = "rbxassetid://7734021595",
    ["users"] = "rbxassetid://7743876054",
    ["clock"] = "rbxassetid://7733734848"
}
UI.LUCIDE_ICONS = LUCIDE_ICONS
UI.PALETTE = PALETTE

local themeHeaders, themeTexts, themeFills, themeToggles, themeGradientsList = {}, {}, {}, {}, {}
local themeLeftCornerFills, themeRightCornerFills, themeScrollBars = {}, {}, {}
local carbonBgTargets, tabPageTargets, scrollBarRefreshers = {}, {}, {}
local loadedAssetCache, loadingAssetWaiters = {}, {}
local SCROLL_BAR_IMG = "rbxasset://textures/ui/Scroll/scroll-middle.png"
local moduleStatusInfo = {
    ["god mode"] = {
        tag = "PATCHED",
        reason = "Patched in most games by server-side health/physics checks.",
        color = Color3.fromRGB(235, 75, 75),
    },
    ["no recoil"] = {
        tag = "BROKEN",
        reason = "Broken / Partial: weapon camera & recoil hooks differ per game.",
        color = Color3.fromRGB(235, 75, 75),
    },
    ["silent aim"] = {
        tag = "PARTIAL",
        reason = "Partial: requires hookmetamethod + game-specific raycast/remote support.",
        color = Color3.fromRGB(235, 165, 65),
    },
    ["instant respawn"] = {
        tag = "DEFUNCT",
        reason = "Defunct: legacy LoadCharacter/neck-reset bypass is blocked on modern servers.",
        color = Color3.fromRGB(235, 75, 75),
    },
    ["custom idle animation"] = {
        tag = "BROKEN",
        reason = "Broken / Partial: Roblox default Animate script often overrides custom idle loops.",
        color = Color3.fromRGB(235, 75, 75),
    },
}

local activeTab = "Modules"
local chatPanel = nil
local chatContent = nil
local bindsPanel = nil
local bindsContent = nil
local settingsPanel = nil
local settingsContent = nil
local tutorialPanel = nil
local tutorialBackdrop = nil
local modalBlurCount = 0
local menuBlur = nil
local screenGui = nil
local mainUIContainer = nil
local topBar = nil
local clientLogoFrame = nil
local mobileToggleBtn = nil
local hudWatermark = nil
local hudCoords = nil
local hudServerAge = nil
local hudArrayListFrame = nil
local toastContainer = nil
local activeToasts = {}
local navBar = nil
local searchBox = nil
local toggleAnimToken = 0

local cachedTopBarY = 58
local cachedTopBarH = 30
local effectiveUIScale = 1.0
local activeTweens = setmetatable({}, { __mode = "k" })

local transparencyEntries = {}
local function isClassicOpaque()
    local S = State and State.S
    return not S or (S.UITransparencyMode or "Classic") ~= "See-Through"
end

local function registerTransparencyTarget(obj, classicTrans, glassTrans)
    if not obj then return end
    table.insert(transparencyEntries, { obj = obj, classic = classicTrans, glass = glassTrans })
    obj.BackgroundTransparency = isClassicOpaque() and classicTrans or glassTrans
end
UI.isClassicOpaque = isClassicOpaque
UI.registerTransparencyTarget = registerTransparencyTarget

local function getModuleRowBaseTrans(isPatched, isHover)
    if isClassicOpaque() then
        if isPatched then return isHover and 0.28 or 0.42 end
        return isHover and 0.08 or 0.24
    end
    if isPatched then return isHover and 0.62 or 0.75 end
    return isHover and 0.30 or 0.50
end

local function isScrollSuppressed(sf)
    if mainUIContainer and sf and sf:IsDescendantOf(mainUIContainer) and State and State.uiVisible == false then
        return true
    end
    local cur = sf
    while cur and cur ~= screenGui and cur ~= nil do
        if cur:GetAttribute("SuppressScrollBar") == true then return true end
        cur = cur.Parent
    end
    return false
end

UI.refreshAllScrollBars = function()
    for i = #scrollBarRefreshers, 1, -1 do
        local fn = scrollBarRefreshers[i]
        if not fn() then
            table.remove(scrollBarRefreshers, i)
        end
    end
end

local function styleScrollBar(sf, thickness)
    if not sf then return end
    local baseThickness = thickness or 4
    sf.ScrollBarThickness = 0
    sf.TopImage = "rbxasset://textures/ui/Scroll/scroll-top.png"
    sf.MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
    sf.BottomImage = "rbxasset://textures/ui/Scroll/scroll-bottom.png"
    sf.ScrollBarImageColor3 = (State and State.currentThemeColor) or Color3.fromRGB(141, 47, 196)
    sf.ScrollBarImageTransparency = 1
    sf.ScrollingEnabled = false
    pcall(function() sf.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable end)

    local hovering = false
    local function syncScrollBarVisibility()
        if not sf or not sf.Parent then return false end
        local needScroll = (not isScrollSuppressed(sf)) and (sf.AbsoluteCanvasSize.Y > (sf.AbsoluteWindowSize.Y + 6))
        sf.ScrollingEnabled = needScroll
        sf.ScrollBarThickness = needScroll and baseThickness or 0
        sf.ScrollBarImageTransparency = needScroll and (hovering and 0.08 or 0.32) or 1
        return true
    end
    sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(syncScrollBarVisibility)
    sf:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(syncScrollBarVisibility)
    sf.MouseEnter:Connect(function()
        hovering = true
        syncScrollBarVisibility()
    end)
    sf.MouseLeave:Connect(function()
        hovering = false
        syncScrollBarVisibility()
    end)
    table.insert(themeScrollBars, sf)
    table.insert(scrollBarRefreshers, syncScrollBarVisibility)
    task.defer(syncScrollBarVisibility)
    return syncScrollBarVisibility
end
UI.styleScrollBar = styleScrollBar

-- ============================================================================
-- SMOOTH TWEEN ENGINE (CANCELS OVERLAPPING TWEENS FOR SILKY FLUIDITY)
-- ============================================================================
local function cancelTween(obj)
    if not obj then return end
    local prev = activeTweens[obj]
    if prev then
        pcall(function() prev:Cancel() end)
        activeTweens[obj] = nil
    end
end

local captureGeneration = 0
local function beginKeybindListen()
    captureGeneration = captureGeneration + 1
    if State then State.isBindingKey = true end
end

local function finishKeybindListen()
    if State then
        State.lastKeybindCaptureTick = tick()
        local generation = captureGeneration
        task.defer(function()
            if State and generation == captureGeneration then State.isBindingKey = false end
        end)
    end
end

local function playTween(obj, duration, props, style, dir)
    if not obj or not obj.Parent then return nil end
    cancelTween(obj)
    if State.S and State.S.UIAnimations == false or not Services.TweenService then
        for k, v in pairs(props) do
            pcall(function() obj[k] = v end)
        end
        return nil
    end
    local info = TweenInfo.new(
        duration or 0.22,
        style or Enum.EasingStyle.Quint,
        dir or Enum.EasingDirection.Out
    )
    local tw = Services.TweenService:Create(obj, info, props)
    activeTweens[obj] = tw
    tw.Completed:Connect(function()
        if activeTweens[obj] == tw then
            activeTweens[obj] = nil
        end
    end)
    tw:Play()
    return tw
end

-- ============================================================================
-- Shared presentation for the main UI and independently loaded companion windows.
UI.Design = { motion = playTween, settingsHeight = 560 }
do
    local Design = UI.Design
    local roles = {
        windowBg = "BgWindow", headerBg = "BgTopBar", titleBg = "BgTopBar",
        panelBg = "BgPanel", sidebarBg = "BgSidebar", surfaceBg = "BgSurface",
        panelAlt = "BgSurface", listBg = "BgPanel", categoryBg = "BgElevated",
        cardBg = "BgElevated", cardHover = "BgHover", btnBg = "BgElevated",
        btnHover = "BgHover", insetBg = "BgSidebar", inputBg = "BgSidebar",
        tabInactive = "BgPanel", tabActive = "BgElevated", border = "Border",
        borderSubtle = "BorderSoft", text = "TextMain", textMuted = "TextMuted", textDim = "TextDim"
    }

    function Design.palette(theme)
        if not theme.isModern then return end
        for key, role in pairs(roles) do
            if theme[key] ~= nil then theme[key] = PALETTE[role] end
        end
    end

    -- Animate only the trim. The user's saved window size and position stay intact.
    function Design.header(header, window, bright)
        local line = Instance.new("Frame")
        line.Name = "NexOsTrim"
        line.BorderSizePixel = 0
        line.Position = UDim2.new(0, 0, 1, -1)
        line.Size = UDim2.new(1, 0, 0, 1)
        line.ZIndex = header.ZIndex + 2
        line.BackgroundColor3 = Color3.new(1, 1, 1)
        line.Parent = header
        local gradient = Instance.new("UIGradient", line)
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.18, 0),
            NumberSequenceKeypoint.new(0.65, 0.35), NumberSequenceKeypoint.new(1, 1)
        })
        local function refresh()
            if not bright then
                local accent = State.currentThemeColor or PALETTE.TextMuted
                gradient.Color = ColorSequence.new(accent, State.currentThemeGradientColor or accent)
            end
        end
        refresh()
        if not bright then
            table.insert(themeToggles, refresh)
            line.Destroying:Connect(function()
                local i = table.find(themeToggles, refresh)
                if i then table.remove(themeToggles, i) end
            end)
        end
        local idle = bright and 0.85 or 0.54
        line.BackgroundTransparency = idle
        header.MouseEnter:Connect(function()
            playTween(line, 0.13, {BackgroundTransparency = bright and 0.45 or 0})
        end)
        header.MouseLeave:Connect(function()
            playTween(line, 0.22, {BackgroundTransparency = idle})
        end)
        local function reveal()
            if not window.Visible then return end
            cancelTween(gradient)
            gradient.Offset = Vector2.new(-1, 0)
            playTween(gradient, 0.42, {Offset = Vector2.zero}, Enum.EasingStyle.Quart)
        end
        window:GetPropertyChangedSignal("Visible"):Connect(reveal)
        reveal()
    end

    function Design.companion(window, header, theme, fit)
        if not theme.isModern then return end
        local rim = window:FindFirstChildOfClass("UIStroke")
        if rim then rim.Color = PALETTE.Border end
        local corner = window:FindFirstChildOfClass("UICorner")
        if corner then corner.CornerRadius = UDim.new(0, 5) end
        Design.header(header, window, false)
        local root = window.Parent
        if root:IsA("ScreenGui") then
            root:GetPropertyChangedSignal("Enabled"):Connect(function()
                if root.Enabled then
                    local trim = header:FindFirstChild("NexOsTrim")
                    if trim then
                        trim.BackgroundTransparency = 1
                        playTween(trim, 0.24, {BackgroundTransparency = 0.27})
                    end
                end
            end)
        end
        if not fit or window:FindFirstChildOfClass("UIScale") then return end
        local scale = Instance.new("UIScale")
        scale.Name = "ViewportFit"
        scale.Parent = window
        local function resize()
            local viewport, size = root.AbsoluteSize, window.Size
            if viewport.X <= 24 or viewport.Y <= 24 then return end
            local w, h = size.X.Offset, math.max(size.Y.Offset, tonumber(fit) or 0)
            if w <= 0 or h <= 0 then return end
            local factor = math.min(1, (viewport.X - 24) / w, (viewport.Y - 24) / h)
            scale.Scale = factor
            local pos = window.Position
            local ax, ay = window.AnchorPoint.X * w * factor, window.AnchorPoint.Y * h * factor
            local left = math.clamp(pos.X.Scale * viewport.X + pos.X.Offset - ax, 12, math.max(12, viewport.X - w * factor - 12))
            local top = math.clamp(pos.Y.Scale * viewport.Y + pos.Y.Offset - ay, 12, math.max(12, viewport.Y - h * factor - 12))
            window.Position = UDim2.new(pos.X.Scale, left + ax - pos.X.Scale * viewport.X, pos.Y.Scale, top + ay - pos.Y.Scale * viewport.Y)
        end
        root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
        window:GetPropertyChangedSignal("Size"):Connect(resize)
        resize()
    end

    function Design.tab(button, indicator, selected, theme)
        playTween(button, 0.16, {
            TextColor3 = selected and theme.text or theme.textMuted,
            BackgroundColor3 = selected and theme.tabActive or theme.tabInactive
        })
        indicator.Visible = true
        indicator.AnchorPoint = Vector2.new(0.5, 1)
        indicator.Position = UDim2.fromScale(0.5, 1)
        playTween(indicator, 0.2, {
            Size = UDim2.new(selected and 0.84 or 0, 0, 0, 2),
            BackgroundTransparency = selected and 0 or 1
        })
    end

    function Design.button(button, idle, hover)
        local over, focused, down = false, false, nil
        local function paint()
            local color = (over or focused) and hover or idle
            if down then color = color:Lerp(Color3.new(1, 1, 1), 0.16) end
            playTween(button, down and 0.07 or 0.16, {BackgroundColor3 = color})
        end
        button.MouseEnter:Connect(function() over = true; paint() end)
        button.MouseLeave:Connect(function() over = false; down = nil; paint() end)
        button.SelectionGained:Connect(function() focused = true; paint() end)
        button.SelectionLost:Connect(function() focused = false; paint() end)
        button.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                down = input
                paint()
            end
        end)
        button.InputEnded:Connect(function(input)
            if input == down then down = nil; paint() end
        end)
    end

    function Design.search(wrap, box, icon, stroke)
        local clear = Instance.new("TextButton")
        clear.Name = "ClearSearch"
        clear.Size = UDim2.new(0, 20, 1, 0)
        clear.Position = UDim2.new(1, -20, 0, 0)
        clear.BackgroundTransparency = 1
        clear.Text = "×"
        clear.TextSize = 16
        clear.Font = Enum.Font.GothamMedium
        clear.TextColor3 = PALETTE.TextSecondary
        clear.ZIndex = box.ZIndex + 1
        clear.Visible = false
        clear.Parent = wrap
        local count = Instance.new("TextLabel")
        count.Name = "MatchCount"
        count.BackgroundTransparency = 1
        count.Size = UDim2.new(0, 26, 1, 0)
        count.Position = UDim2.new(1, -45, 0, 0)
        count.Text = ""
        count.TextSize = 10
        count.Font = Enum.Font.GothamBold
        count.ZIndex = box.ZIndex + 1
        count.Parent = wrap
        local function focus(on)
            playTween(stroke, 0.16, {Color = on and State.currentThemeColor or PALETTE.Border})
            playTween(icon, 0.16, {ImageColor3 = on and State.currentThemeColor or PALETTE.TextMuted})
            playTween(wrap, 0.16, {BackgroundColor3 = on and PALETTE.BgHover or PALETTE.BgElevated})
        end
        box.Focused:Connect(function() focus(true) end)
        box.FocusLost:Connect(function() focus(false) end)
        icon.Activated:Connect(function() box:CaptureFocus() end)
        clear.Activated:Connect(function() box.Text = "" end)
        return function(total)
            local active = box.Text ~= ""
            clear.Visible = active
            count.Text = active and tostring(total) or ""
            count.TextColor3 = total == 0 and Color3.fromRGB(255, 157, 138) or PALETTE.TextSecondary
            box.Size = UDim2.new(1, active and -67 or -24, 1, 0)
        end
    end
end

-- UI CLICK & INTERACTION SOUNDS
-- ============================================================================
local SOUND_IDS = {
    click = "rbxassetid://6895079853",
    toggle_on = "rbxassetid://6895079853",
    toggle_off = "rbxassetid://6895079853",
    tab = "rbxassetid://1180994874",
    open = "rbxassetid://115593451988265",
    close = "rbxassetid://421058925",
    hover = "rbxassetid://6895079853"
}

local soundPool = {}
UI.playSound = function(kind)
    local S = State and State.S
    if S and S.UISoundEnabled == false then return end
    local soundSvc = Services.SoundService or game:GetService("SoundService")
    if not soundSvc then return end

    local baseVol = (S and type(S.UISoundVolume) == "number") and S.UISoundVolume or 0.45
    if baseVol <= 0.005 then return end

    local sid = SOUND_IDS[kind] or SOUND_IDS.click
    local vol = baseVol
    local speed = 1.0
    if kind == "toggle_on" then
        speed = 1.15
        vol = baseVol * 0.95
    elseif kind == "toggle_off" then
        speed = 0.88
        vol = baseVol * 0.85
    elseif kind == "tab" then
        speed = 1.05
        vol = baseVol * 0.85
    elseif kind == "open" then
        speed = 1.0
        vol = baseVol * 0.85
    elseif kind == "close" then
        speed = 0.85
        vol = baseVol * 0.68
    elseif kind == "hover" then
        speed = 1.35
        vol = baseVol * 0.28
    end

    pcall(function()
        local snd = soundPool[kind]
        if not snd or not snd.Parent then
            snd = Instance.new("Sound")
            snd.Name = "NexOs_SFX_" .. tostring(kind or "click")
            snd.SoundId = sid
            snd.RollOffMaxDistance = 0
            snd.Parent = soundSvc
            soundPool[kind] = snd
        elseif snd.SoundId ~= sid then
            snd.SoundId = sid
        end
        snd.Volume = math.clamp(vol, 0, 1.5)
        snd.PlaybackSpeed = speed
        snd.TimePosition = 0
        snd:Play()
    end)
end

function UI.bindDestroyAction(owner)
    local closing = false
    local sound
    pcall(function()
        sound = Instance.new("Sound")
        sound.Name = "NexOs_Destroy"
        sound.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
        sound.Parent = owner
    end)
    return function()
        if closing or not owner.Parent then return end
        closing = true
        local S = State.S
        local volume = math.clamp(tonumber(S.UISoundVolume) or 0.45, 0, 1)
        if sound and S.UISoundEnabled ~= false and volume > 0.005 then
            local ok = pcall(function()
                sound.Volume = volume * 0.75
                game:GetService("Debris"):AddItem(sound, 6)
                sound.Parent = Services.SoundService or game:GetService("SoundService")
                sound.Ended:Once(function() sound:Destroy() end)
                sound:Play()
            end)
            if ok then task.wait(0.18) end
        end
        if not owner.Parent or owner ~= screenGui then return end
        if VH.Cleanup and VH.Cleanup.cleanupAll then
            pcall(VH.Cleanup.cleanupAll)
        else
            pcall(UI.destroyUI)
        end
    end
end

-- ============================================================================
-- DEVICE & VIEWPORT RESPONSIVE SCALING HELPERS
-- ============================================================================
local function getViewportSize()
    local cam = (Services.Workspace and Services.Workspace.CurrentCamera) or Services.Camera
    local vp = cam and cam.ViewportSize
    if vp and vp.X > 10 and vp.Y > 10 then
        return vp
    end
    return Vector2.new(1280, 720)
end

local function isMobileDevice()
    local uis = Services.UserInputService
    local vp = getViewportSize()
    if uis and uis.TouchEnabled and not uis.KeyboardEnabled then
        return true
    end
    if vp.X < 920 and uis and uis.TouchEnabled then
        return true
    end
    return false
end

local function isMobileExecutor()
    local execFn = identifyexecutor or getexecutorname
    if type(execFn) == "function" then
        local ok, execName = pcall(execFn)
        if ok and type(execName) == "string" then
            local low = string.lower(execName)
            if string.find(low, "delta", 1, true)
                or string.find(low, "arceus", 1, true)
                or string.find(low, "codex", 1, true)
                or string.find(low, "hydrogen", 1, true)
                or string.find(low, "vega", 1, true) then
                return true
            end
        end
    end
    return false
end

local function isIdentifiedAsMobile()
    return isMobileDevice() or isMobileExecutor()
end

local function getTopGuiInsetY()
    local insetY = 0
    pcall(function()
        if Services.GuiService then
            local tl = Services.GuiService:GetGuiInset()
            if tl and typeof(tl) == "Vector2" then
                insetY = tl.Y
            end
        end
    end)
    if insetY < 36 then insetY = 48 end
    return insetY
end

local function computeResponsiveBaseScale()
    local vp = getViewportSize()
    if isMobileDevice() then
        return math.clamp(math.min(vp.X / 880, vp.Y / 430), 0.68, 0.96)
    else
        return math.clamp(math.min(vp.X / 1880, vp.Y / 1050), 0.76, 1.38)
    end
end

local function getUIScale()
    if effectiveUIScale and effectiveUIScale > 0 then
        return effectiveUIScale
    end
    local uiScale = screenGui and (screenGui:FindFirstChildOfClass("UIScale") or screenGui:FindFirstChild("VoidUIScale"))
    if uiScale and uiScale.Scale and uiScale.Scale > 0 then
        return uiScale.Scale
    end
    return 1
end

-- ============================================================================
-- GUI PARENTING & MODULE STATE HELPERS
-- ============================================================================
local function getGuiContainers()
    local containers = {}
    pcall(function()
        if gethui then
            local h = gethui()
            if h and not table.find(containers, h) then table.insert(containers, h) end
        end
        if get_hidden_gui then
            local hg = get_hidden_gui()
            if hg and not table.find(containers, hg) then table.insert(containers, hg) end
        end
        if Services.CoreGui and not table.find(containers, Services.CoreGui) then
            table.insert(containers, Services.CoreGui)
        end
        if Services.LP then
            local pg = Services.LP:FindFirstChild("PlayerGui")
            if pg and not table.find(containers, pg) then table.insert(containers, pg) end
        end
    end)
    return containers
end

local function getGuiParent()
    local success, core = pcall(function()
        return (gethui and gethui()) or (get_hidden_gui and get_hidden_gui()) or game:GetService("CoreGui")
    end)
    if success and core then return core end
    return Services.LP:WaitForChild("PlayerGui")
end

local HIDEABLE_MISC_MODULES = { ["Mobile Floating Binds"] = true }
UI.isHideableModule = function(name)
    if not name then return false end
    local cat = UI.moduleCategories and UI.moduleCategories[name]
    return (cat ~= "Misc") or (HIDEABLE_MISC_MODULES[name] == true)
end

UI.isModuleDisabled = function(name)
    if not name then return false end
    if UI.moduleCategories and UI.moduleCategories[name] == "Misc" and not HIDEABLE_MISC_MODULES[name] then return false end
    return (State.S.DisabledModules and State.S.DisabledModules[name] == true)
end

function UI.pausedLabelColor(name)
    if State.networkPaused and (name == "Network Chat Hub" or name == "Network User Tags") then
        return Color3.fromRGB(130, 133, 145)
    end
end

UI.updateModuleVisual = function(name)
    local container = UI.moduleContainers and UI.moduleContainers[name]
    local btn = UI.moduleButtonsRaw and UI.moduleButtonsRaw[name]
    local label = UI.moduleLabels and UI.moduleLabels[name]
    local gear = UI.moduleGears and UI.moduleGears[name]
    local itemObj = UI.moduleButtons and UI.moduleButtons[name]
    if not container or not btn or not label then return end

    local cat = UI.moduleCategories and UI.moduleCategories[name]
    local activeBar = btn:FindFirstChild("ActiveBar")
    if cat == "Misc" and not HIDEABLE_MISC_MODULES[name] then
        container.Visible = true
        local isMiscAct = (itemObj and itemObj.IsActive and itemObj.IsActive() == true)
        if activeBar then
            activeBar.Visible = true
            activeBar.BackgroundTransparency = isMiscAct and 0 or 1
            activeBar.Size = isMiscAct and UDim2.new(0, 3, 0, 12) or UDim2.new(0, 3, 0, 2)
            activeBar.Position = isMiscAct and UDim2.new(0, 4, 0.5, -6) or UDim2.new(0, 4, 0.5, -1)
        end
        label.Position = isMiscAct and UDim2.new(0, 11, 0, 0) or UDim2.new(0, 6, 0, 0)
        label.Size = isMiscAct and UDim2.new(1, gear and -39 or -15, 1, 0) or UDim2.new(1, gear and -34 or -10, 1, 0)
        return
    end

    local isDisabled = UI.isModuleDisabled(name)
    local isSelectMode = (State.S.ModuleDisableMode == true)
    local style = State.S.DisabledModuleStyle or "Greyish"

    if isDisabled then
        if style == "Invisible" and not isSelectMode then
            container.Visible = false
        else
            container.Visible = true
            btn.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
            btn.BackgroundTransparency = isClassicOpaque() and 0.35 or 0.62
            label.TextColor3 = Color3.fromRGB(95, 98, 108)
            label.Text = (isSelectMode and "[HIDDEN] " or "") .. tr(name)
            label.Position = UDim2.new(0, 6, 0, 0)
            label.Size = UDim2.new(1, -22, 1, 0)
            btn.TextColor3 = label.TextColor3
            if activeBar then
                activeBar.Visible = false
                activeBar.BackgroundTransparency = 1
            end
            if gear then gear.Visible = false end
        end
    else
        container.Visible = true
        local isAct = itemObj and itemObj.IsActive and itemObj.IsActive()
        local c = Color3.fromRGB(200, 200, 200)
        local modInfo = (moduleStatusInfo and moduleStatusInfo[name:lower()])
        local isPatched = (modInfo ~= nil)
        local baseRowCol = isClassicOpaque() and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(30, 30, 34)
        local baseRowTrans = getModuleRowBaseTrans(isPatched, false)
        if isPatched then
            c = modInfo.color or Color3.fromRGB(235, 75, 75)
            label.TextTransparency = 0.25
        elseif name == "UI Name Spoof" then
            c = isAct and Color3.fromRGB(100, 240, 100) or Color3.fromRGB(255, 180, 100)
            label.TextTransparency = 0
        elseif name:lower() == "hat drop" then
            c = isAct and Color3.fromRGB(100, 240, 100) or Color3.fromRGB(240, 200, 50)
            label.TextTransparency = 0
        elseif isAct then
            c = Color3.fromRGB(100, 240, 100)
            label.TextTransparency = 0
        else
            label.TextTransparency = 0
        end
        btn.BackgroundColor3 = baseRowCol
        btn.BackgroundTransparency = baseRowTrans
        c = UI.pausedLabelColor(name) or c
        label.TextColor3 = c
        btn.TextColor3 = c
        label.Text = (isSelectMode and "[ON] " or "") .. tr(name)
        local showBar = (isAct == true)
        if activeBar then
            activeBar.Visible = true
            activeBar.BackgroundColor3 = (isPatched and (modInfo.color or Color3.fromRGB(235, 75, 75))) or Color3.fromRGB(100, 240, 100)
            activeBar.BackgroundTransparency = showBar and 0 or 1
            activeBar.Size = showBar and UDim2.new(0, 3, 0, 12) or UDim2.new(0, 3, 0, 2)
            activeBar.Position = showBar and UDim2.new(0, 4, 0.5, -6) or UDim2.new(0, 4, 0.5, -1)
        end
        label.Position = showBar and UDim2.new(0, 11, 0, 0) or UDim2.new(0, 6, 0, 0)
        label.Size = showBar and UDim2.new(1, gear and -39 or -15, 1, 0) or UDim2.new(1, gear and -34 or -10, 1, 0)
        if gear then gear.Visible = true end
    end
end

UI.updateAllModuleVisuals = function()
    for name, _ in pairs(UI.moduleButtons) do
        pcall(function() UI.updateModuleVisual(name) end)
    end
    if UI.refreshDisabledModulesList then
        pcall(UI.refreshDisabledModulesList)
    end
    if UI.relayoutCategoryWindows then
        pcall(UI.relayoutCategoryWindows)
    end
    if UI.syncPCMobileConfigVisibility then
        pcall(UI.syncPCMobileConfigVisibility)
    end
end

UI.setModuleDisabled = function(name, disabled)
    if not name then return false end
    if UI.moduleCategories and UI.moduleCategories[name] == "Misc" and not HIDEABLE_MISC_MODULES[name] then
        UI.showToast("Cannot hide modules in the Misc tab!", Color3.fromRGB(218, 38, 38))
        return false
    end
    State.S.DisabledModules = State.S.DisabledModules or {}
    if disabled then
        State.S.DisabledModules[name] = true
        if name == "Mobile Floating Binds" then
            if State.S.ShowMobileDockOnPC then
                State.S.ShowMobileDockOnPC = false
                if UI._syncShowMobileDockToggles then pcall(UI._syncShowMobileDockToggles, false) end
            end
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(false, true)
            end
        else
            local item = UI.moduleButtons[name]
            if item and item.IsActive and item.IsActive() then
                item.SetActive(false)
            end
        end
    else
        State.S.DisabledModules[name] = nil
    end
    UI.updateModuleVisual(name)
    if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
    if UI.syncPCMobileConfigVisibility then pcall(UI.syncPCMobileConfigVisibility) end
    if UI._syncMobileModuleHiddenToggle then pcall(UI._syncMobileModuleHiddenToggle, UI.isModuleDisabled("Mobile Floating Binds")) end
    if UI.refreshMobileFloatingBinds then pcall(UI.refreshMobileFloatingBinds) end
    if UI.refreshMobileSheetPage then pcall(UI.refreshMobileSheetPage) end
    VH.Config.saveConfig()
    if UI.refreshDisabledModulesList then
        pcall(UI.refreshDisabledModulesList)
    end
    if UI.relayoutCategoryWindows then
        pcall(UI.relayoutCategoryWindows)
    end
    if name == "Mobile Floating Binds" and not disabled and not isIdentifiedAsMobile() and not State.S.PCMobileEggWarned then
        task.defer(function()
            if UI.openPCMobileEasterEggPrompt then pcall(UI.openPCMobileEasterEggPrompt, true) end
        end)
    end
    return true
end

UI.revertAllDisabled = function()
    local wasMobileHidden = UI.isModuleDisabled("Mobile Floating Binds")
    State.S.DisabledModules = {}
    UI.updateAllModuleVisuals()
    if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
    if UI.syncPCMobileConfigVisibility then pcall(UI.syncPCMobileConfigVisibility) end
    if UI._syncMobileModuleHiddenToggle then pcall(UI._syncMobileModuleHiddenToggle, false) end
    if UI.refreshMobileFloatingBinds then pcall(UI.refreshMobileFloatingBinds) end
    if UI.refreshMobileSheetPage then pcall(UI.refreshMobileSheetPage) end
    VH.Config.saveConfig()
    UI.showToast("All hidden modules restored!", Color3.fromRGB(46, 204, 113))
    if wasMobileHidden and not isIdentifiedAsMobile() and not State.S.PCMobileEggWarned then
        task.defer(function()
            if UI.openPCMobileEasterEggPrompt then pcall(UI.openPCMobileEasterEggPrompt, true) end
        end)
    end
end

-- ============================================================================
-- TOAST NOTIFICATIONS
-- ============================================================================
do
local function forgetToast(item)
    if item.timer then task.cancel(item.timer); item.timer = nil end
    cancelTween(item.progressBar)
    local index = table.find(activeToasts, item)
    if index then table.remove(activeToasts, index) end
end

local function dismissToast(item, immediate)
    if item.closed then return end
    item.closed = true
    forgetToast(item)
    local frame = item.frame
    if immediate or not frame.Parent or State.S.UIAnimations == false then
        frame:Destroy()
        return
    end
    playTween(item.label, 0.11, {TextTransparency = 1})
    playTween(item.stroke, 0.12, {Transparency = 1})
    playTween(frame, 0.18, {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
    task.delay(0.19, function() frame:Destroy() end)
end

function UI.fitSupportToasts()
    if not UI.supportHeight or not toastContainer then return end
    local room = toastContainer.AbsoluteSize.Y / getUIScale() - UI.supportHeight
    local used = 0
    for _, item in ipairs(activeToasts) do used += (item.height or 44) + 7 end
    while #activeToasts > 1 and used > room do
        local oldest = activeToasts[1]
        used -= (oldest.height or 44) + 7
        dismissToast(oldest, true)
    end
end

local function resumeToast(item)
    if item.closed or item.timer or not item.frame.Parent then return end
    item.paused = false
    item.started = os.clock()
    if State.S.UIAnimations ~= false then
        playTween(item.progressBar, item.remaining, {Size = UDim2.fromScale(0, 1)}, Enum.EasingStyle.Linear)
    end
    item.timer = task.delay(item.remaining, function()
        item.timer = nil
        dismissToast(item)
    end)
end

local function pauseToast(item)
    if item.closed or not item.timer then return end
    item.paused = true
    item.remaining = math.max(0.6, item.remaining - (os.clock() - item.started))
    task.cancel(item.timer)
    item.timer = nil
    cancelTween(item.progressBar)
end

local function restartToast(item)
    if item.timer then task.cancel(item.timer) end
    local label = item.label
    label.Text = item.message .. (item.count > 1 and ("  ×" .. item.count) or "")
    local width = math.max(80, toastContainer.AbsoluteSize.X / getUIScale() + label.Size.X.Offset)
    local bounds = game:GetService("TextService"):GetTextSize(label.ContentText, label.TextSize, (label.Font and label.Font == Enum.Font.Unknown) and Enum.Font.GothamBold or label.Font, Vector2.new(width, 1000))
    local height = math.clamp(bounds.Y + 20, 44, 108)
    item.height = height
    UI.fitSupportToasts()
    if item.closed then return end
    local duration = math.clamp(3.5 + (height - 44) / 16, 3.5, 7)
    playTween(item.frame, 0.22, {Size = UDim2.new(1, 0, 0, height)}, Enum.EasingStyle.Quart)
    cancelTween(item.progressBar)
    item.progressBar.Size = UDim2.fromScale(1, 1)
    item.remaining, item.timer = duration, nil
    if not item.paused then resumeToast(item) end
end

function UI.clearToasts()
    while #activeToasts > 0 do dismissToast(activeToasts[1], true) end
end

UI.warnNetworkPaused = function(name)
    -- Direct feedback on a blocked action, even when passive notifications are muted.
    UI.showToast(name .. " - Disabled temporarily", Color3.fromRGB(241, 196, 15), nil, true)
end

UI.showToast = function(message, color, iconOrUserId, directFeedback)
    local S = State.S
    if not S.ToastEnabled and directFeedback ~= true then return end
    if not toastContainer or not toastContainer.Parent then return end

    local i18n = VH and VH.I18n
    if i18n and i18n.translateDynamic and type(message) == "string" then
        message = i18n.translateDynamic(message)
    end

    local toastColor = color or State.currentThemeColor or Color3.fromRGB(141, 47, 196)
    local msgStr = tostring(message or "")
    UI.noticeHistory = UI.noticeHistory or {}
    local history = UI.noticeHistory
    local recent = history[#history]
    if recent and recent.message == msgStr and os.clock() - recent.at < 5 then
        recent.count += 1
        recent.at = os.clock()
        if recent.count > 4 and not directFeedback then return end
    else
        table.insert(history, {at=os.clock(), stamp=os.date("%H:%M:%S"), message=msgStr, count=1})
        if #history > 50 then table.remove(history, 1) end
    end
    local isJoinLeave = (iconOrUserId ~= nil)
        or (msgStr:find("joined the server", 1, true) ~= nil)
        or (msgStr:find("left the server", 1, true) ~= nil)

    for _, item in ipairs(activeToasts) do
        if item.frame.Parent and item.message == msgStr and item.icon == iconOrUserId and item.color == toastColor then
            item.count = item.count + 1
            restartToast(item)
            return
        end
    end
    local limit = math.clamp(math.floor(toastContainer.AbsoluteSize.Y / 115), 1, 4)
    while #activeToasts >= limit do dismissToast(activeToasts[1], true) end

    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(1, 0, 0, 0)
    toast.BackgroundColor3 = PALETTE.BgPanel
    toast.BackgroundTransparency = (S.UITransparencyMode == "See-Through") and 0.14 or 0.04
    toast.BorderSizePixel = 0
    toast.ClipsDescendants = true
    toast.Parent = toastContainer
    toast.Name = "Notification"
    toast.ZIndex = 3
    toast.LayoutOrder = activeToasts[#activeToasts] and activeToasts[#activeToasts].frame.LayoutOrder + 1 or 1
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 5); corner.Parent = toast
    local grad = Instance.new("UIGradient", toast)
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(195, 198, 215))
    grad.Rotation = 135
    local stroke = Instance.new("UIStroke"); stroke.Color = PALETTE.Border; stroke.Thickness = 1; stroke.Transparency = 1; stroke.Parent = toast

    if S.PanelCarbonBg ~= false and UI._attachCarbonBg then
        local cbg = UI._attachCarbonBg(toast, 1, 0.22, 0.45, 0)
        if cbg then cbg.ImageTransparency = 1; playTween(cbg, 0.2, {ImageTransparency = (S.UITransparencyMode == "See-Through") and 0.45 or 0.22}, Enum.EasingStyle.Quad) end
    end

    local accentRail = Instance.new("Frame")
    accentRail.Size = UDim2.new(0, 3, 1, -12)
    accentRail.Position = UDim2.new(0, 5, 0, 6)
    accentRail.BackgroundColor3 = toastColor
    accentRail.BorderSizePixel = 0
    accentRail.ZIndex = 3
    accentRail.Parent = toast
    Instance.new("UICorner", accentRail).CornerRadius = UDim.new(1, 0)

    local iconImg = nil
    if isJoinLeave then
        local hasUid = (type(iconOrUserId) == "number" and iconOrUserId > 0)
        local iconBadge = Instance.new("Frame")
        iconBadge.Size = UDim2.new(0, 26, 0, 26)
        iconBadge.Position = UDim2.new(0, 14, 0.5, -13)
        iconBadge.BackgroundColor3 = toastColor
        iconBadge.BackgroundTransparency = hasUid and 0.65 or 0.84
        iconBadge.BorderSizePixel = 0
        iconBadge.ZIndex = 3
        iconBadge.Parent = toast
        Instance.new("UICorner", iconBadge).CornerRadius = hasUid and UDim.new(1, 0) or UDim.new(0, 6)
        if hasUid then
            local bStroke = Instance.new("UIStroke", iconBadge)
            bStroke.Color = toastColor; bStroke.Thickness = 1.2
        end

        iconImg = Instance.new("ImageLabel")
        if hasUid then
            iconImg.Size = UDim2.new(1, -2, 1, -2)
            iconImg.Position = UDim2.new(0, 1, 0, 1)
            iconImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(iconOrUserId) .. "&w=100&h=100"
            iconImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
            Instance.new("UICorner", iconImg).CornerRadius = UDim.new(1, 0)
        else
            iconImg.Size = UDim2.new(0, 14, 0, 14)
            iconImg.Position = UDim2.new(0.5, -7, 0.5, -7)
            iconImg.Image = (type(iconOrUserId) == "string" and iconOrUserId) or LUCIDE_ICONS.users or ""
            iconImg.ImageColor3 = toastColor
        end
        iconImg.BackgroundTransparency = 1
        iconImg.ScaleType = Enum.ScaleType.Fit
        iconImg.ImageTransparency = 1
        iconImg.ZIndex = 4
        iconImg.Parent = iconBadge
    end

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, isJoinLeave and -83 or -52, 1, -12)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Position = isJoinLeave and UDim2.new(0, 47, 0, 3) or UDim2.new(0, 15, 0, 3)
    lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11
    lbl.TextColor3 = Color3.fromRGB(246, 248, 255); lbl.Text = msgStr; lbl.RichText = true; lbl.TextSize = 11
    lbl.TextWrapped = true; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextTransparency = 1; lbl.ZIndex = 3; lbl.Parent = toast

    local progressBg = Instance.new("Frame")
    progressBg.Size = UDim2.new(1, -12, 0, 2); progressBg.Position = UDim2.new(0, 6, 1, -4)
    progressBg.BackgroundColor3 = Color3.fromRGB(32, 34, 46); progressBg.BorderSizePixel = 0; progressBg.ZIndex = 3; progressBg.Parent = toast
    Instance.new("UICorner", progressBg).CornerRadius = UDim.new(1, 0)

    local progressBar = Instance.new("Frame")
    progressBar.Size = UDim2.new(1, 0, 1, 0)
    progressBar.BackgroundColor3 = toastColor; progressBar.BorderSizePixel = 0; progressBar.ZIndex = 4; progressBar.Parent = progressBg
    Instance.new("UICorner", progressBar).CornerRadius = UDim.new(1, 0)

    local close = Instance.new("TextButton")
    close.Name = "Dismiss"
    close.Size = UDim2.new(0, 34, 1, -6)
    close.Position = UDim2.new(1, -34, 0, 0)
    close.BackgroundTransparency = 1
    close.Text = "×"
    close.Font = Enum.Font.GothamMedium
    close.TextSize = 13
    close.TextColor3 = PALETTE.TextDim
    close.ZIndex = 5
    close.Parent = toast
    close.MouseEnter:Connect(function() playTween(close, 0.12, {TextColor3 = PALETTE.TextPrimary}) end)
    close.MouseLeave:Connect(function() playTween(close, 0.16, {TextColor3 = PALETTE.TextMuted}) end)
    playTween(lbl, 0.19, {TextTransparency = 0})
    if iconImg then playTween(iconImg, 0.18, {ImageTransparency = 0}) end
    playTween(stroke, 0.2, {Transparency = 0.58})
    local item = {
        message = msgStr, icon = iconOrUserId, color = toastColor, count = 1,
        frame = toast, label = lbl, stroke = stroke, progressBar = progressBar
    }
    table.insert(activeToasts, item)
    close.Activated:Connect(function() dismissToast(item) end)
    toast.MouseEnter:Connect(function()
        if Services.UserInputService.MouseEnabled then pauseToast(item) end
    end)
    toast.MouseLeave:Connect(function()
        if item.paused then resumeToast(item) end
    end)
    toast.Destroying:Connect(function() forgetToast(item) end)
    restartToast(item)
end
end

-- ============================================================================
-- HUD ARRAYLIST
-- ============================================================================
local lastHUDArrayListSig = ""
local lastHUDThemeColor = nil
local hudRows = {}
local function clampHudArrayListInBounds(saveIfChanged)
    if not hudArrayListFrame or not hudArrayListFrame.Parent then return end
    local s = math.max(0.5, getUIScale())
    local vp = getViewportSize()
    local virtW, virtH = vp.X / s, vp.Y / s
    local minX = 6
    local minY = (State and State.uiVisible) and (cachedTopBarY + cachedTopBarH + 4) or 8
    local frameW = hudArrayListFrame.Size.X.Offset
    local frameH = hudArrayListFrame.Size.Y.Offset
    local maxX = math.max(minX, math.floor(virtW - frameW - 6))
    local maxY = math.max(minY, math.floor(virtH - frameH - 8))
    local curPos = hudArrayListFrame.Position
    local cx = math.clamp(curPos.X.Offset, minX, maxX)
    local cy = math.clamp(curPos.Y.Offset, minY, maxY)
    if cx ~= curPos.X.Offset or cy ~= curPos.Y.Offset then
        hudArrayListFrame.Position = UDim2.new(0, cx, 0, cy)
        if State and State.S then
            State.S.HUDArrayListX = cx
            State.S.HUDArrayListY = cy
            if saveIfChanged and VH and VH.Config and VH.Config.saveConfig then
                VH.Config.saveConfig()
            end
        end
    end
end

function UI.arrayListMenuPosition(x,y,w,h,mw,mh,vw,vh)
    local gap = 6
    local maxX, maxY = math.max(gap,vw-mw-gap), math.max(gap,vh-mh-gap)
    local left = math.clamp(x,gap,maxX)
    if y+h+gap <= maxY then return left,y+h+gap end
    if y-mh-gap >= gap then return left,y-mh-gap end
    local top = math.clamp(y,gap,maxY)
    if x+w+gap <= maxX then return x+w+gap,top end
    if x-mw-gap >= gap then return x-mw-gap,top end
    return left,maxY
end

function UI.mountArrayListMenu(panel)
    local button = Instance.new("ImageButton")
    button.Name = "HideArrayList"
    button.Size = UDim2.fromOffset(24, 23)
    button.Position = UDim2.new(1, -25, 0, 0)
    button.BackgroundTransparency = 1
    button.Image = ""
    button.ZIndex = 5
    button.Parent = panel
    local glyph = Instance.new("ImageLabel")
    glyph.Size = UDim2.fromOffset(14,14)
    glyph.Position = UDim2.fromScale(0.5,0.5)
    glyph.AnchorPoint = Vector2.new(0.5,0.5)
    glyph.BackgroundTransparency = 1
    glyph.Image = LUCIDE_ICONS.eyeOff
    glyph.ImageColor3 = PALETTE.TextMuted
    glyph.Parent = button
    button.MouseEnter:Connect(function() playTween(glyph,0.12,{ImageColor3=PALETTE.TextPrimary}) end)
    button.MouseLeave:Connect(function() playTween(glyph,0.12,{ImageColor3=PALETTE.TextMuted}) end)

    local backdrop = Instance.new("TextButton")
    backdrop.Name = "ArrayListDismiss"
    backdrop.Size = UDim2.fromScale(1,1)
    backdrop.Text = ""
    backdrop.BackgroundTransparency = 1
    backdrop.ZIndex = 100
    backdrop.Visible = false
    backdrop.Parent = panel.Parent
    backdrop.Active = true
    local menu = Instance.new("Frame")
    menu.Name = "HideArrayListMenu"
    menu.BackgroundColor3 = PALETTE.BgPanel
    menu.BorderSizePixel = 0
    menu.Size = UDim2.fromOffset(190,144)
    menu.Active = true
    menu.Parent = backdrop
    Instance.new("UICorner",menu).CornerRadius = UDim.new(0,5)
    Instance.new("UIStroke",menu).Color = PALETTE.Border
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Text = "Hide ArrayList"
    title.TextSize = 12
    title.TextColor3 = PALETTE.TextPrimary
    title.Size = UDim2.new(1,-18,0,26)
    title.Position = UDim2.fromOffset(9,0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = menu
    UI.Design.header(title,menu,false)
    local function close() backdrop.Visible = false end
    local function option(text, duration, x, y, w)
        local choice = Instance.new("TextButton")
        choice.Size = UDim2.fromOffset(w,32)
        choice.Position = UDim2.fromOffset(x,y)
        choice.Text = text
        choice.TextSize = 11
        choice.TextColor3 = PALETTE.TextPrimary
        choice.BackgroundColor3 = PALETTE.BgElevated
        choice.BorderSizePixel = 0
        choice.Parent = menu
        Instance.new("UICorner",choice).CornerRadius = UDim.new(0,3)
        choice.Activated:Connect(function()
            close()
            UI.playSound("click")
            UI.hideArrayList(duration)
        end)
    end
    for i,minutes in ipairs({1,5,15}) do
        option(minutes.." min",minutes,7+(i-1)*60,32,56)
    end
    option("This session", "session", 7,68,176)
    option("Permanently", "permanent", 7,104,176)
    local function place()
        local scale = getUIScale()
        local viewport = getViewportSize()
        local x,y = UI.arrayListMenuPosition(
            panel.Position.X.Offset, panel.Position.Y.Offset, panel.Size.X.Offset, panel.Size.Y.Offset,
            menu.Size.X.Offset, menu.Size.Y.Offset, viewport.X/scale, viewport.Y/scale)
        menu.Position = UDim2.fromOffset(x,y)
    end
    button.Activated:Connect(function()
        place()
        backdrop.Visible = true
    end)
    backdrop.Activated:Connect(close)
    backdrop.MouseButton2Click:Connect(close)
    local function reposition()
        if backdrop.Visible then place() end
    end
    backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(reposition)
    panel:GetPropertyChangedSignal("Size"):Connect(reposition)
    panel:GetPropertyChangedSignal("Position"):Connect(reposition)
    panel:GetPropertyChangedSignal("Visible"):Connect(function() if not panel.Visible then close() end end)
    panel.Destroying:Connect(function() backdrop:Destroy() end)
end

do
    local function createRow(parent)
        local label = Instance.new("TextLabel")
        label.ZIndex = 3
        label.BackgroundColor3 = PALETTE.BgElevated
        label.BackgroundTransparency = 1
        label.BorderSizePixel = 0
        label.Font = Enum.Font.GothamMedium
        label.TextSize = 10
        label.TextTransparency = 1
        label.TextColor3 = PALETTE.TextPrimary
        label.TextTruncate = Enum.TextTruncate.AtEnd
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Size = UDim2.new(1, -4, 0, 16)
        label.Parent = parent
        Instance.new("UICorner", label).CornerRadius = UDim.new(0, 3)
        local rail = Instance.new("Frame")
        rail.Name = "Rail"
        rail.Size = UDim2.fromOffset(3, 0)
        rail.AnchorPoint = Vector2.new(0, 0.5)
        rail.Position = UDim2.new(0, 4, 0.5, 0)
        rail.BorderSizePixel = 0
        rail.BackgroundColor3 = State.currentThemeColor
        rail.Parent = label
        Instance.new("UICorner", rail).CornerRadius = UDim.new(1, 0)
        playTween(rail, 0.2, {Size = UDim2.fromOffset(3, 12)})
        playTween(label, 0.17, {TextTransparency = 0})
        return label
    end

    local hiddenUntil
    function UI.arrayListEnabled()
        return State.S.HUDArrayList and not hiddenUntil
    end

    local function syncSwitch()
        if UI.arrayListSwitch then UI.arrayListSwitch.Set(UI.arrayListEnabled()) end
    end

    function UI.setArrayListEnabled(enabled)
        hiddenUntil = nil
        State.S.HUDArrayList = enabled
        syncSwitch()
        UI.updateHUDArrayList()
        VH.Config.saveConfig()
    end

    function UI.hideArrayList(duration)
        local message
        if duration == "permanent" then
            UI.setArrayListEnabled(false)
            message = "ArrayList disabled."
        else
            hiddenUntil = duration == "session" and math.huge or os.clock() + duration * 60
            message = duration == "session" and "ArrayList hidden for this session." or ("ArrayList hidden for " .. duration .. " min.")
            syncSwitch()
            UI.updateHUDArrayList()
        end
        UI.showToast(message .. "\nRestore in Settings > HUD Settings > Display Active ArrayList.", State.currentThemeColor, nil, true)
    end

    UI.updateHUDArrayList = function()
        local panel = hudArrayListFrame
        if not panel or not panel.Parent then return end
        local S = State.S
        if hiddenUntil and os.clock() >= hiddenUntil then
            hiddenUntil = nil
            syncSwitch()
        end
        if not UI.arrayListEnabled() or not (State.uiVisible or S.HUDArrayListOutside) then
            panel.Visible = false
            return
        end
        local names, live = {}, {}
        for name, item in pairs(UI.moduleButtons) do
            if item.IsActive and item.IsActive() then
                table.insert(names, name)
                live[name] = true
            end
        end
        local viewport = getViewportSize()
        local scale = math.max(0.5, getUIScale())
        local maxHeight = math.max(56, math.floor(viewport.Y / scale - cachedTopBarY - cachedTopBarH - 22))
        local language = VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage() or "EN"
        table.sort(names)
        local sig = table.concat(names, "\0") .. "\0" .. language .. ":" .. maxHeight .. ":" .. viewport.X .. ":" .. scale .. ":" .. tostring(S.UIFont)
        local clear = S.HUDArrayListTransparent == true
        sig ..= ":" .. tostring(clear)
        panel.Visible = #names > 0
        local carbon = panel.ArrayListCarbon
        carbon.Visible = not clear and S.PanelCarbonBg ~= false
        local glass = S.UITransparencyMode == "See-Through"
        panel.BackgroundTransparency = clear and 1 or (carbon.Visible and (glass and 0.46 or 0.24) or (glass and 0.3 or 0.06))
        if panel.FindFirstChild then
            local sky = panel:FindFirstChild("GalaxyStarContainer")
            if sky then sky.Visible = S.ThemeColor == "Galaxy" and panel.Visible end
        end
        if sig ~= lastHUDArrayListSig then
            local textService = game:GetService("TextService")
            local widths, widest = {}, 0
            for name, row in pairs(hudRows) do
                if not live[name] then
                    hudRows[name]=nil
                    if State.S.UIAnimations~=false and row.Parent and task and task.delay then
                        playTween(row,0.12,{TextTransparency=1,BackgroundTransparency=1,Size=UDim2.new(1,-4,0,0)})
                        task.delay(0.13,function() row:Destroy() end)
                    else row:Destroy() end
                end
            end
            for _, name in ipairs(names) do
                local row = hudRows[name] or createRow(panel.Rows)
                hudRows[name] = row
                row.BackgroundTransparency = clear and 1 or 0.72
                row.Text = "    " .. tr(name)
                row.Rail.BackgroundColor3 = State.currentThemeColor
                local width = textService:GetTextSize(row.Text, row.TextSize, (row.Font and row.Font == Enum.Font.Unknown) and Enum.Font.GothamBold or row.Font, Vector2.new(4096, 50)).X
                widths[name] = width
                widest = math.max(widest, width)
            end
            table.sort(names, function(a, b)
                if widths[a] == widths[b] then return a < b end
                return widths[a] > widths[b]
            end)
            for i, name in ipairs(names) do
                local row=hudRows[name]
                if row.LayoutOrder~=i then
                    if row.LayoutOrder and row.LayoutOrder>0 and State.S.UIAnimations~=false then
                        row.TextTransparency=0.45
                        playTween(row,0.14,{TextTransparency=0})
                    end
                    row.LayoutOrder=i
                end
            end
            local width = math.min(math.clamp(widest + 25, 128, 258), math.max(1, viewport.X / scale - 12))
            panel.Size = UDim2.fromOffset(width, math.min(maxHeight, 29 + #names * 17))
            panel.Header.Text = tr("Modules") .. "   /   " .. #names
            panel.Rows.CanvasSize = UDim2.fromOffset(0, #names * 17)
            lastHUDArrayListSig = sig
            clampHudArrayListInBounds(false)
        end
        if lastHUDThemeColor ~= State.currentThemeColor then
            lastHUDThemeColor = State.currentThemeColor
            panel.Rows.ScrollBarImageColor3 = lastHUDThemeColor
            for _, row in pairs(hudRows) do row.Rail.BackgroundColor3 = lastHUDThemeColor end
        end
    end
end

-- ============================================================================
-- FONT & RESPONSIVE SCALE APPLICATION
-- ============================================================================
local function applyTextOutlineStyle(obj)
    if not obj or (not obj:IsA("TextLabel") and not obj:IsA("TextButton")) then return end
    if obj:GetAttribute("KeepOutline") then return end
    local mode = (State and State.S and State.S.UITextOutlineMode) or "Black Outline"
    pcall(function()
        if mode == "None" or mode == "None (No Outline)" then
            obj.TextStrokeTransparency = 1
        elseif mode == "Match Theme" or mode == "Match Menu Theme" then
            obj.TextStrokeColor3 = (State and State.currentThemeColor) or Color3.fromRGB(141, 47, 196)
            obj.TextStrokeTransparency = 0.40
        else
            obj.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            obj.TextStrokeTransparency = 0.25
        end
    end)
end

local outlineTargets = setmetatable({}, {__mode = "k"})
function UI.setTextFont(obj, name)
    if name == "RobotoBold" or not name then
        local ok = pcall(function()
            if not UI.robotoBold then
                UI.robotoBold = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
            end
            obj.FontFace = UI.robotoBold
        end)
        if not ok then obj.Font = Enum.Font.GothamBold end
    else
        pcall(function() obj.Font = Enum.Font[name] end)
    end
end

local function protectUIFonts(gui)
    outlineTargets = setmetatable({}, {__mode = "k"})
    local function lockFont(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            if not obj:GetAttribute("KeepFont") then
                UI.setTextFont(obj, State.S.UIFont)
            end
            if not obj:IsA("TextBox") then outlineTargets[obj] = true end
            applyTextOutlineStyle(obj)
        end
    end
    gui.DescendantRemoving:Connect(function(obj) outlineTargets[obj] = nil end)
    for _, desc in ipairs(gui:GetDescendants()) do lockFont(desc) end
    gui.DescendantAdded:Connect(lockFont)
end

UI.applyTextOutlineMode = function(mode)
    if State and State.S and mode then
        State.S.UITextOutlineMode = mode
    end
    if screenGui then
        for desc in pairs(outlineTargets) do applyTextOutlineStyle(desc) end
    end
    for _, fn in ipairs(themeToggles) do pcall(fn) end
end

UI.applyUIFont = function(fontName)
    local S = State.S
    S.UIFont = fontName or "RobotoBold"
    if not screenGui then return end
    for _, desc in ipairs(screenGui:GetDescendants()) do
        if (desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox")) and not desc:GetAttribute("KeepFont") then
            UI.setTextFont(desc, S.UIFont)
        end
    end
end

local function getVisibleHudLinesCount()
    local S = State and State.S or {}
    local n = 0
    if S.HUDWatermark then n = n + 1 end
    if S.HUDCoords then n = n + 1 end
    if S.ServerAgeHUD then n = n + 1 end
    return n
end

function UI.arrayListDefaults()
    local top = cachedTopBarY + cachedTopBarH + 10 + getVisibleHudLinesCount()*13
    return 12, math.max(140,top)
end

function UI.arrayListCarbonPercent()
    local S = State.S
    local default = S.UITransparencyMode == "See-Through" and 60 or 42
    return math.clamp(tonumber(S.HUDArrayListCarbonTransparency) or default,0,100)
end

function UI.syncArrayListCarbon()
    local value = UI.arrayListCarbonPercent()
    if hudArrayListFrame then
        local layer = hudArrayListFrame:FindFirstChild("ArrayListCarbon")
        local image = layer and layer:FindFirstChild("CarbonBg")
        if image then image.ImageTransparency = value/100 end
    end
    if UI.arrayListCarbonSlider then UI.arrayListCarbonSlider.Set(value) end
end

local function updateTopLayoutMetrics()
    if not screenGui then return end
    local s = getUIScale()
    local vp = getViewportSize()
    local virtW = vp.X / s
    local insetPhys = getTopGuiInsetY()
    local topBarPhysY = math.max(insetPhys, 46)
    cachedTopBarY = math.round(topBarPhysY / s)
    cachedTopBarH = isMobileDevice() and 30 or 25

    if topBar and topBar.Parent then
        topBar.Size = UDim2.new(1, 0, 0, cachedTopBarH)
        if State.uiVisible then
            topBar.Position = UDim2.new(0, 0, 0, cachedTopBarY)
        end
        local lz = topBar:FindFirstChild("LeftZone")
        local rz = topBar:FindFirstChild("RightZone")
        local lzW = (isMobileDevice() or virtW < 1080) and 94 or 236
        local rzW = isMobileDevice() and 188 or 224
        if lz then lz.Size = UDim2.new(0, lzW, 1, 0) end
        if rz then rz.Size = UDim2.new(0, rzW, 1, 0) end
        if navBar and navBar.Parent then
            local gapMargin = lzW + rzW + 20
            local availNavW = math.max(180, virtW - gapMargin)
            navBar.Size = UDim2.new(0, availNavW, 1, 0)
            navBar.Position = UDim2.new(0, lzW + 10, 0.5, 0)
            navBar.AnchorPoint = Vector2.new(0, 0.5)
        end
        if searchBox and searchBox.Parent then
            local targetFrame = searchBox.Parent:IsA("Frame") and searchBox.Parent or searchBox
            local sbW = isMobileDevice() and 105 or math.clamp(math.floor(virtW * 0.14), 150, 215)
            targetFrame.Size = UDim2.new(0, sbW, 0, 17)
        end
    end

    if clientLogoFrame and clientLogoFrame.Parent then
        local logoH = math.clamp(cachedTopBarY - 3, 34, 52)
        local maxLogicalW = math.max(120, math.floor(virtW * 0.30))
        local idealW = math.round(logoH * (1920 / 560))
        local finalW = math.min(idealW, maxLogicalW)
        local finalH = math.round(finalW / (1920 / 560))
        clientLogoFrame.Size = UDim2.fromOffset(finalW, finalH)
        if State.uiVisible then
            clientLogoFrame.Position = UDim2.new(0.5, 0, 0, cachedTopBarY - 1)
        end
    end

    local hudBaseY = cachedTopBarY + cachedTopBarH + 4
    local curY = hudBaseY
    local margin=State.S.HUDLeftMargin or 12
    if State.S.HUDSnap then margin=math.round(margin/8)*8 end
    margin=math.min(margin,math.max(0,virtW-165))
    if hudWatermark then
        hudWatermark.Position = UDim2.new(0, margin, 0, curY)
        if State.S.HUDWatermark then curY = curY + 13 end
    end
    if hudCoords then
        hudCoords.Position = UDim2.new(0, margin, 0, curY)
        if State.S.HUDCoords then curY = curY + 13 end
    end
    if hudServerAge then
        hudServerAge.Position = UDim2.new(0, margin, 0, curY)
    end
end

local CLASSIC_CAT_X = {
    ["Combat"] = 20, ["Player"] = 210, ["Movement"] = 400,
    ["Render"] = 590, ["World"] = 780, ["Misc"] = 970
}

function UI.panelHeight(vp, scale)
    local bottom = vp.Y
    if Services.UserInputService.TouchEnabled then
        pcall(function()
            local input=Services.UserInputService
            if input.OnScreenKeyboardVisible and input.OnScreenKeyboardSize.Y>0 then
                bottom=math.min(bottom, vp.Y-input.OnScreenKeyboardSize.Y)
            end
        end)
    end
    return math.max(120,bottom/scale)
end

local function centerPanelInViewport(p)
    if not p or not p.Parent then return end
    local s = getUIScale()
    local vp = getViewportSize()
    local virtW, virtH = vp.X / s, UI.panelHeight(vp,s)
    local hudLines = getVisibleHudLinesCount()
    local startY = cachedTopBarY + cachedTopBarH + 6 + (hudLines > 0 and (hudLines * 13 + 5) or 4)
    local pw = p.Size.X.Offset
    local ph = p.Size.Y.Offset
    local cy = math.max(startY + 2, math.floor((virtH + cachedTopBarY + cachedTopBarH - ph) * 0.5))
    if isMobileDevice() then
        pcall(function()
            local _,br=Services.GuiService:GetGuiInset()
            virtH=virtH-br.Y/s
        end)
    end
    cy = math.clamp(cy, 4, math.max(4, virtH - ph - 6))
    p.Position = UDim2.new(0.5, -math.floor(pw / 2), 0, cy)
end

UI.relayoutCategoryWindows = function()
    if not screenGui then return end
    updateTopLayoutMetrics()

    local order = { "Combat", "Player", "Movement", "Render", "World", "Misc" }
    local orderedWins = {}
    for _, name in ipairs(order) do
        if UI.windows[name] then
            table.insert(orderedWins, { name = name, data = UI.windows[name] })
        end
    end
    for name, wData in pairs(UI.windows) do
        if not table.find(order, name) then
            table.insert(orderedWins, { name = name, data = wData })
        end
    end
    if #orderedWins == 0 then return end

    local s = getUIScale()
    local vp = getViewportSize()
    local virtW = vp.X / s
    local virtH = vp.Y / s
    local hudLines = getVisibleHudLinesCount()
    local startY = cachedTopBarY + cachedTopBarH + 6 + (hudLines > 0 and (hudLines * 13 + 5) or 4)
    local bottomMargin = (State.S and State.S.MobileFloatingBindsEnabled) and 72 or (isMobileDevice() and 18 or 16)
    local availH = math.max(160, virtH - startY - bottomMargin)

    local mobile = isMobileDevice()
    if not mobile and virtW >= 1170 then
        for i, item in ipairs(orderedWins) do
            local wData = item.data
            local xPos = CLASSIC_CAT_X[item.name] or (20 + (i - 1) * 190)
            wData.MaxWindowHeight = availH
            wData.ColumnWidth = 180
            if not wData.UserDragged then
                wData.BasePosition = UDim2.new(0, xPos, 0, startY)
                wData.Frame.Position = wData.BasePosition
            elseif UI.clampFrameToViewport then
                UI.clampFrameToViewport(wData.Frame, false)
            end
            if wData.SyncHeight then wData.SyncHeight(false) end
        end
    else
        local colsPerRow = (virtW < 640) and 2 or 3
        local rows = math.ceil(#orderedWins / colsPerRow)
        local gapX = 8
        local colW = math.clamp(math.floor((virtW - 24 - gapX * (colsPerRow - 1)) / colsPerRow), 144, 180)
        local totalGridW = colsPerRow * colW + (colsPerRow - 1) * gapX
        local startX = math.max(10, math.floor((virtW - totalGridW) / 2))
        local rowGap = 8
        local maxWinH = (rows == 1) and availH or math.max(150, math.floor((availH - (rows - 1) * rowGap) / rows))
        for i, item in ipairs(orderedWins) do
            local idx0 = i - 1
            local colIdx = idx0 % colsPerRow
            local rowIdx = math.floor(idx0 / colsPerRow)
            local xPos = startX + colIdx * (colW + gapX)
            local yPos = startY + rowIdx * (maxWinH + rowGap)
            local wData = item.data
            wData.MaxWindowHeight = maxWinH
            wData.ColumnWidth = colW
            if not wData.UserDragged then
                wData.BasePosition = UDim2.new(0, xPos, 0, yPos)
                wData.Frame.Position = wData.BasePosition
            elseif UI.clampFrameToViewport then
                UI.clampFrameToViewport(wData.Frame, false)
            end
            if wData.SyncHeight then wData.SyncHeight(false) end
        end
    end

    -- Lock & clamp Settings / Chat / Binds / Tutorial panels centered inside viewport
    local usable = UI.panelHeight(vp,s)
    if isMobileDevice() then
        pcall(function()
            local tl,br=Services.GuiService:GetGuiInset()
            virtW=math.max(160,virtW-2*math.max(tl.X,br.X)/s)
            usable=math.max(120,usable-br.Y/s)
        end)
    end
    local panelDefs = {
        { panel = settingsPanel, w = 740, h = UI.Design.settingsHeight },
        { panel = chatPanel, w = mobile and 470 or 680, h = mobile and 270 or 405 },
        { panel = bindsPanel, w = 740, h = 455 },
        { panel = tutorialPanel, w = 510, h = 332 }
    }
    for _, pDef in ipairs(panelDefs) do
        local p = pDef.panel
        if p and p.Parent then
            local pw = math.clamp(math.floor(virtW * 0.88), math.min(320, math.floor(virtW - 16)), pDef.w)
            local ph = math.min(pDef.h, math.floor(usable - 12), math.max(220, math.floor(math.min(availH,usable-startY-8)*0.94)))
            p.Size = UDim2.new(0, pw, 0, ph)
            p:SetAttribute("BaseWidth", pw)
            p:SetAttribute("BaseHeight", ph)
            p:SetAttribute("SavedHeight", ph)
            centerPanelInViewport(p)
        end
    end
    for _, fWin in ipairs(UI.floatingWindows) do
        if fWin and fWin.Parent and fWin:GetAttribute("FitPageHeight") then
            UI.fitOptionsWindow(fWin)
        elseif fWin and fWin.Parent then
            local fw = math.min(fWin.Size.X.Offset, math.max(200, virtW - 24))
            local fh = math.min(fWin.Size.Y.Offset, math.max(120, availH - 8))
            local fx = math.clamp(fWin.Position.X.Offset, 8, math.max(8, virtW - fw - 8))
            local fy = math.clamp(fWin.Position.Y.Offset, startY, math.max(startY, virtH - fh - 10))
            fWin.Size = UDim2.new(0, fw, 0, fh)
            fWin.Position = UDim2.new(0, fx, 0, fy)
        end
    end
    clampHudArrayListInBounds(false)
    if UI.clampAllWindowsToViewport then
        UI.clampAllWindowsToViewport(false)
    end
end

UI.applyUIScale = function(scaleFactor)
    local S = State.S
    scaleFactor = scaleFactor or S.UIScale or 1.0
    S.UIScale = scaleFactor
    local autoPart = (S.UIAutoScale ~= false) and computeResponsiveBaseScale() or 1.0
    effectiveUIScale = math.clamp(autoPart * scaleFactor, 0.58, 1.50)
    if screenGui then
        local uiScale = screenGui:FindFirstChildOfClass("UIScale") or screenGui:FindFirstChild("VoidUIScale")
        if not uiScale then
            uiScale = Instance.new("UIScale")
            uiScale.Name = "VoidUIScale"
            uiScale.Parent = screenGui
        end
        uiScale.Scale = effectiveUIScale
    end
    UI.relayoutCategoryWindows()
    if UI._updateScaleIdentification then
        pcall(UI._updateScaleIdentification)
    end
end

UI.updateMenuBlur = function()
    if not menuBlur then return end
    local tutOpen = (tutorialPanel and tutorialPanel.Visible) == true
    local needBlur = (modalBlurCount > 0)
        or (State.uiVisible and (tutOpen or activeTab == "Settings" or activeTab == "Binds" or activeTab == "(Chat)"))
    if tutorialBackdrop and tutorialBackdrop.Parent then
        if tutOpen and State.uiVisible then
            tutorialBackdrop.Modal = true
            tutorialBackdrop.Visible = true
            playTween(tutorialBackdrop, 0.22, {BackgroundTransparency = 0.42}, Enum.EasingStyle.Quad)
        else
            tutorialBackdrop.Modal = false
            playTween(tutorialBackdrop, 0.18, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
            task.delay(0.19, function()
                if tutorialBackdrop and tutorialBackdrop.Parent and not (tutorialPanel and tutorialPanel.Visible) then
                    tutorialBackdrop.Visible = false
                end
            end)
        end
    end
    if needBlur then
        menuBlur.Enabled = true
        local targetBlur = tutOpen and 18 or 14
        playTween(menuBlur, 0.25, {Size = targetBlur}, Enum.EasingStyle.Quad)
    else
        playTween(menuBlur, 0.25, {Size = 0}, Enum.EasingStyle.Quad)
        task.delay(0.26, function()
            local stillNeed = (modalBlurCount > 0)
                or (State.uiVisible and ((tutorialPanel and tutorialPanel.Visible) or activeTab == "Settings" or activeTab == "Binds" or activeTab == "(Chat)"))
            if not stillNeed and menuBlur then
                menuBlur.Enabled = false
            end
        end)
    end
end

local function formatVal(val)
    if type(val) == "number" then
        local str = string.format("%.2f", val):gsub("%.00$", "")
        if str:find("%.") then str = str:gsub("0+$", "") end
        return str
    end
    return tostring(val)
end

-- ============================================================================
-- THEME & GALAXY ENGINE
-- ============================================================================
local function getGradientAngle(angleStr)
    if angleStr == "Horizontal (0°)" then return 0
    elseif angleStr == "Diagonal (45°)" then return 45
    elseif angleStr == "Vertical (90°)" then return 90
    elseif angleStr == "Reverse Diagonal (135°)" then return 135
    end
    return 0
end

UI.getGradientSequence = function(col1, col2, style)
    col1 = col1 or State.currentThemeColor
    col2 = col2 or State.currentThemeGradientColor or col1
    style = style or State.S.ThemeGradientStyle or "Linear Gradient"
    if style == "Solid Color" then
        return ColorSequence.new({ ColorSequenceKeypoint.new(0, col1), ColorSequenceKeypoint.new(1, col1) })
    elseif style == "Glow Accent" then
        return ColorSequence.new({ ColorSequenceKeypoint.new(0, col1), ColorSequenceKeypoint.new(0.5, col2), ColorSequenceKeypoint.new(1, col1) })
    elseif style == "Rainbow Animated" then
        local t = tick() * 0.2
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(t % 1, 0.85, 1)),
            ColorSequenceKeypoint.new(0.5, Color3.fromHSV((t + 0.33) % 1, 0.85, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV((t + 0.66) % 1, 0.85, 1))
        })
    else
        return ColorSequence.new({ ColorSequenceKeypoint.new(0, col1), ColorSequenceKeypoint.new(1, col2) })
    end
end

UI.updateSingleGradient = function(grad)
    if not grad or not grad.Parent then return end
    pcall(function()
        grad.Rotation = getGradientAngle(State.S.ThemeGradientAngle)
        grad.Color = UI.getGradientSequence(State.currentThemeColor, State.currentThemeGradientColor, State.S.ThemeGradientStyle)
    end)
end

UI.updateAllGradients = function()
    for i = #themeGradientsList, 1, -1 do
        local grad = themeGradientsList[i]
        if grad and grad.Parent then UI.updateSingleGradient(grad)
        else table.remove(themeGradientsList, i) end
    end
end

local function addHeaderGradient(obj)
    if not obj then return end
    local grad = obj:FindFirstChildOfClass("UIGradient")
    if not grad then grad = Instance.new("UIGradient"); grad.Parent = obj end
    if not table.find(themeGradientsList, grad) then table.insert(themeGradientsList, grad) end
    UI.updateSingleGradient(grad)
    return grad
end
UI.addHeaderGradient = addHeaderGradient

UI.registerThemeHeader = function(headerObj, fillL, fillR)
    if headerObj and not table.find(themeHeaders, headerObj) then
        table.insert(themeHeaders, headerObj)
        addHeaderGradient(headerObj)
    end
    if fillL and not table.find(themeLeftCornerFills, fillL) then
        table.insert(themeLeftCornerFills, fillL)
    end
    if fillR and not table.find(themeRightCornerFills, fillR) then
        table.insert(themeRightCornerFills, fillR)
    end
end

UI.parseHexColor = function(hexStr)
    if not hexStr or typeof(hexStr) ~= "string" then return nil end
    hexStr = hexStr:gsub("#", ""):gsub("%s+", "")
    if #hexStr == 6 then
        local r = tonumber(hexStr:sub(1, 2), 16)
        local g = tonumber(hexStr:sub(3, 4), 16)
        local b = tonumber(hexStr:sub(5, 6), 16)
        if r and g and b then return Color3.fromRGB(r, g, b) end
    end
    local ok, col = pcall(function() return Color3.fromHex(hexStr) end)
    if ok and col then return col end
    return nil
end

local function getGalaxyBgColor()
    local S = State.S
    local style = S.GalaxyBgStyle or "Deep Space (Black)"
    if style == "Dark Purple Nebula" then return Color3.fromRGB(20, 9, 34)
    elseif style == "Midnight Blue" then return Color3.fromRGB(8, 15, 34)
    elseif style == "Cosmic Crimson" then return Color3.fromRGB(32, 7, 18)
    elseif style == "Custom Hex" then return UI.parseHexColor(S.GalaxyCustomBgHex) or Color3.fromRGB(10, 10, 15)
    else return Color3.fromRGB(10, 11, 16) end
end
UI.getGalaxyBgColor = getGalaxyBgColor

local galaxyContainers = {}
local galaxyStars = {}
local galaxyActive = false
local customGalaxyPanels = {}

UI.attachGalaxyTarget = function(obj, count, bgTrans, zIndex)
    if not obj then return end
    for _, item in ipairs(customGalaxyPanels) do
        if item.obj == obj then
            item.count = count or item.count
            item.bgTrans = bgTrans or item.bgTrans
            item.zIndex = zIndex or item.zIndex
            return
        end
    end
    table.insert(customGalaxyPanels, { obj = obj, count = count or 16, bgTrans = bgTrans or 0.25, zIndex = zIndex or 1 })
    if State and State.S and State.S.ThemeColor == "Galaxy" then
        task.defer(function()
            if UI.applyThemeColor then pcall(UI.applyThemeColor, "Galaxy") end
        end)
    end
end

local function initGalaxyBackground()
    galaxyContainers = {}
    galaxyStars = {}
    local starColors = {
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 235, 255),
        Color3.fromRGB(195, 155, 255), Color3.fromRGB(150, 225, 255), Color3.fromRGB(255, 220, 185)
    }
    local targets = {}
    if hudArrayListFrame and hudArrayListFrame.Parent then
        table.insert(targets, {obj = hudArrayListFrame, count = 9, bgTrans = 1, zIndex = 1})
    end
    if topBar then table.insert(targets, { obj = topBar, count = 10, bgTrans = 0 }) end
    for _, headerObj in ipairs(themeHeaders) do
        if headerObj and headerObj.Parent and headerObj.Size.Y.Offset >= 20 then
            table.insert(targets, { obj = headerObj, count = 6, bgTrans = 0 })
        end
    end
    for _, pnl in ipairs({ settingsPanel, chatPanel, bindsPanel, tutorialPanel }) do
        if pnl and pnl.Parent then
            table.insert(targets, { obj = pnl, count = 18, bgTrans = 0.25 })
        end
    end
    for i = #customGalaxyPanels, 1, -1 do
        local item = customGalaxyPanels[i]
        if item.obj and item.obj.Parent then
            table.insert(targets, { obj = item.obj, count = item.count, bgTrans = item.bgTrans, zIndex = item.zIndex, isExternal = not (screenGui and item.obj:IsDescendantOf(screenGui)) })
        else
            table.remove(customGalaxyPanels, i)
        end
    end

    local bgCol = getGalaxyBgColor()
    for _, item in ipairs(targets) do
        local parentObj = item.obj
        local targetZ = item.zIndex or 1
        local c = parentObj:FindFirstChild("GalaxyStarContainer")
        if not c then
            c = Instance.new("Frame")
            c.Name = "GalaxyStarContainer"
            c.Size = UDim2.new(1, 0, 1, 0)
            c.BackgroundColor3 = bgCol
            c.BackgroundTransparency = item.bgTrans
            c.BorderSizePixel = 0
            c.ClipsDescendants = true
            c.ZIndex = targetZ
            c.Parent = parentObj
        else
            c.ZIndex = targetZ
            c.BackgroundColor3 = bgCol
            c.BackgroundTransparency = item.bgTrans
            c.Visible = true
            for _, ch in ipairs(c:GetChildren()) do
                if ch:IsA("Frame") and ch.Name == "Star" then ch:Destroy() end
            end
        end
        local parentCorner = parentObj:FindFirstChildOfClass("UICorner")
        if parentCorner and not c:FindFirstChildOfClass("UICorner") then
            local cCorner = Instance.new("UICorner"); cCorner.CornerRadius = parentCorner.CornerRadius; cCorner.Parent = c
        end
        table.insert(galaxyContainers, { frame = c, bgTrans = item.bgTrans, isExternal = item.isExternal == true })

        for _ = 1, item.count do
            local sz = math.random(1, 2)
            local star = Instance.new("Frame")
            star.Name = "Star"
            star.Size = UDim2.new(0, sz, 0, sz)
            local sx, sy = math.random(), math.random()
            star.Position = UDim2.new(sx, 0, sy, 0)
            star.BackgroundColor3 = starColors[math.random(1, #starColors)]
            star.BorderSizePixel = 0
            star.BackgroundTransparency = 0.25 + math.random() * 0.45
            local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(1, 0); sc.Parent = star
            star.Parent = c
            table.insert(galaxyStars, {
                frame = star, x = sx, y = sy,
                speed = 0.002 + math.random() * 0.006,
                drift = (math.random() - 0.5) * 0.003,
                twinkleSpeed = 2 + math.random() * 3,
                seed = math.random() * 10
            })
        end
    end
end

local function setGalaxyContainersVisible(vis, allowExternalOnly)
    local bgCol = getGalaxyBgColor()
    for _, entry in ipairs(galaxyContainers) do
        local c = entry.frame
        if c and c.Parent then
            local showThis = vis or (allowExternalOnly and entry.isExternal == true)
            if c.Parent == hudArrayListFrame then
                showThis = State.S.ThemeColor == "Galaxy" and (vis or State.S.HUDArrayListOutside)
            end
            c.Visible = showThis
            if showThis then
                c.BackgroundColor3 = bgCol
                c.BackgroundTransparency = entry.bgTrans
            end
        end
    end
end

local function startGalaxyCycle()
    if galaxyActive then return end
    galaxyActive = true
    task.spawn(function()
        initGalaxyBackground()
        local overlayVisible = (State.S.MobileFloatingBindsEnabled == true) or (State.S.ShowMobileDockOnPC == true)
        setGalaxyContainersVisible(State.uiVisible, overlayVisible)
        local wasMainVis = State.uiVisible
        local wasOverlayVis = overlayVisible
        while State.S.ThemeColor == "Galaxy" and State.uiRunning do
            local extVis = (State.S.MobileFloatingBindsEnabled == true) or (State.S.ShowMobileDockOnPC == true)
            local arrayVisible = hudArrayListFrame and hudArrayListFrame.Visible and State.S.HUDArrayListOutside
            if not State.uiVisible and not extVis and not arrayVisible then
                if wasMainVis or wasOverlayVis then
                    wasMainVis = false; wasOverlayVis = false
                    setGalaxyContainersVisible(false, false)
                end
                task.wait(0.2)
            else
                if wasMainVis ~= State.uiVisible or wasOverlayVis ~= extVis then
                    wasMainVis = State.uiVisible; wasOverlayVis = extVis
                    setGalaxyContainersVisible(State.uiVisible, extVis)
                end
                local elapsed = task.wait(State.S.UIAnimations == false and 0.25 or 0.04)
                if State.S.UIAnimations == false then continue end
                local step = math.min(elapsed / 0.04, 2.5)
                local now = tick()
                for _, s in ipairs(galaxyStars) do
                    if s.frame and s.frame.Parent then
                        s.y = s.y - s.speed * step
                        if s.y < 0 then s.y = 1; s.x = math.random() end
                        s.x = (s.x + s.drift * step) % 1
                        local alpha = 0.2 + 0.5 * math.abs(math.sin(now * s.twinkleSpeed + s.seed))
                        pcall(function()
                            s.frame.Position = UDim2.new(s.x, 0, s.y, 0)
                            s.frame.BackgroundTransparency = alpha
                        end)
                    end
                end
            end
        end
        setGalaxyContainersVisible(false)
        galaxyActive = false
    end)
end

local textAnimActive = false
local function startTextAnimationLoop()
    if textAnimActive then return end
    textAnimActive = true
    task.spawn(function()
        local wasAnimated = false
        local previousStyle
        while State.uiRunning do
            local style = State.S.TextAnimationStyle or "Static"
            if style ~= "Static" and State.uiVisible and State.S.UIAnimations ~= false then
                wasAnimated = true
                task.wait(0.04)
                local now = tick()
                local idx = 0
                for _, winData in pairs(UI.windows) do
                    idx = idx + 1
                    local label = winData.TitleLabel
                    if label then
                        local base = label:GetAttribute("BaseX") or 8
                        if previousStyle ~= style then label.Position = UDim2.fromOffset(base, 0); label.TextTransparency = 0 end
                        if style == "Jumping Gummy" then
                            label.Position = UDim2.new(0, base, 0, -math.abs(math.sin(now * 6 + idx * 0.5)) * 3.0)
                        elseif style == "Wave" then
                            label.Position = UDim2.new(0, base + math.sin(now * 4 + idx * 0.5) * 3, 0, 0)
                        elseif style == "Pulse" then
                            label.TextTransparency = 1 - (0.75 + 0.25 * math.sin(now * 6))
                        end
                    end
                end
                previousStyle = style
            else
                if wasAnimated then
                    wasAnimated = false
                    for _, winData in pairs(UI.windows) do
                        local label = winData.TitleLabel
                        if label then label.Position = UDim2.fromOffset(label:GetAttribute("BaseX") or 8, 0); label.TextTransparency = 0 end
                    end
                end
                task.wait(0.2)
            end
        end
        textAnimActive = false
    end)
end

local rainbowActive = false
local function startRainbowCycle()
    if rainbowActive then return end
    rainbowActive = true
    task.spawn(function()
        local hue = 0
        local nextOutline = 0
        while (State.S.ThemeColor == "Rainbow" or State.S.ThemeGradientStyle == "Rainbow Animated") and State.uiRunning do
            local dt = task.wait(State.S.UIAnimations == false and 0.25 or 0.04)
            if State.S.UIAnimations == false then continue end
            hue = (hue + math.min(dt, 0.1) / 0.03) % 360
            local col1 = Color3.fromHSV(hue / 360, 0.8, 0.9)
            local col2 = Color3.fromHSV(((hue + 120) % 360) / 360, 0.8, 0.9)
            State.currentThemeColor = col1
            State.currentThemeGradientColor = col2
            if hudWatermark then hudWatermark.TextColor3 = col1 end
            if State.uiVisible then
                for _, obj in ipairs(themeHeaders) do pcall(function() obj.BackgroundColor3 = Color3.fromRGB(255, 255, 255) end) end
                for _, obj in ipairs(themeTexts) do pcall(function() obj.TextColor3 = Color3.fromRGB(245, 245, 245) end) end
                for _, obj in ipairs(themeFills) do pcall(function() obj.BackgroundColor3 = col1 end) end
                for _, obj in ipairs(themeLeftCornerFills) do pcall(function() obj.BackgroundColor3 = col1 end) end
                for _, obj in ipairs(themeRightCornerFills) do pcall(function() obj.BackgroundColor3 = col2 end) end
                for _, sf in ipairs(themeScrollBars) do pcall(function() if sf and sf.Parent then sf.ScrollBarImageColor3 = col1 end end) end
                for _, updateFunc in ipairs(themeToggles) do pcall(updateFunc) end
                if State.S and (State.S.UITextOutlineMode == "Match Theme" or State.S.UITextOutlineMode == "Match Menu Theme") and os.clock() >= nextOutline then
                    nextOutline = os.clock() + 0.1
                    for label in pairs(outlineTargets) do
                        if label.Visible and not label:GetAttribute("KeepOutline") then label.TextStrokeColor3 = col1 end
                    end
                end
                UI.updateAllGradients()
            end
        end
        rainbowActive = false
    end)
end

local function updateTabButtonsVisual(animate)
    for name, btn in pairs(UI.tabButtons) do
        local ind = btn:FindFirstChild("TabAccent")
        local txtLbl = btn:FindFirstChild("TabLabel")
        local iconImg = btn:FindFirstChild("TabIcon")
        local on = (name == activeTab)
        UI.setTextFont(txtLbl or btn, State.S.UIFont)
        btn.BackgroundTransparency = 1
        local targetCol = on and Color3.fromRGB(255, 255, 255) or PALETTE.TextMuted
        if animate and State.S.UIAnimations ~= false then
            if txtLbl then playTween(txtLbl, 0.14, { TextColor3 = targetCol }, Enum.EasingStyle.Quad)
            else playTween(btn, 0.14, { TextColor3 = targetCol }, Enum.EasingStyle.Quad) end
            if iconImg then playTween(iconImg, 0.14, { ImageColor3 = on and State.currentThemeColor or PALETTE.TextMuted }, Enum.EasingStyle.Quad) end
        else
            if txtLbl then txtLbl.TextColor3 = targetCol else btn.TextColor3 = targetCol end
            if iconImg then iconImg.ImageColor3 = on and State.currentThemeColor or PALETTE.TextMuted end
        end
        if ind then
            ind.BackgroundColor3 = State.currentThemeColor
            local tint = btn:FindFirstChild("TabTint")
            if tint then
                tint.BackgroundColor3 = State.currentThemeColor
                local alpha = on and 0.965 or 1
                if animate then playTween(tint, 0.18, {BackgroundTransparency = alpha})
                else tint.BackgroundTransparency = alpha end
            end
            if on and not ind.Visible and animate then
                ind.Size = UDim2.new(0.12, 0, 0, 2)
                playTween(ind, 0.22, {Size = UDim2.new(0.85, 0, 0, 2)})
            end
            ind.Visible = on
        end
    end
end

UI.applyThemeColor = function(colorName)
    local S = State.S
    if colorName then S.ThemeColor = colorName end
    colorName = S.ThemeColor or "Galaxy"

    local col1, col2
    if colorName == "Custom" then
        col1 = UI.parseHexColor(S.CustomThemeHex) or Color3.fromRGB(141, 47, 196)
        col2 = Color3.fromRGB(math.clamp(math.round(col1.R * 255 * 0.6), 0, 255), math.clamp(math.round(col1.G * 255 * 0.6), 0, 255), math.clamp(math.round(col1.B * 255 * 0.6), 0, 255))
        UI.themeColors["Custom"] = col1
        UI.themeGradients["Custom"] = {col1, col2}
    else
        col1 = UI.themeColors[colorName] or UI.themeColors["Galaxy"] or UI.themeColors["Purple"]
        local pair = UI.themeGradients[colorName] or UI.themeGradients["Galaxy"] or UI.themeGradients["Purple"]
        col2 = pair and pair[2] or col1
    end

    State.currentThemeColor = col1
    State.currentThemeGradientColor = col2

    if colorName == "Galaxy" then
        initGalaxyBackground()
        local bgCol = getGalaxyBgColor()
        for _, entry in ipairs(galaxyContainers) do
            if entry.frame and entry.frame.Parent then
                entry.frame.BackgroundColor3 = bgCol
                entry.frame.BackgroundTransparency = entry.bgTrans
            end
        end
        for _, obj in ipairs(themeHeaders) do pcall(function() obj.BackgroundColor3 = bgCol end) end
        for _, obj in ipairs(themeLeftCornerFills) do pcall(function() obj.BackgroundColor3 = bgCol end) end
        for _, obj in ipairs(themeRightCornerFills) do pcall(function() obj.BackgroundColor3 = bgCol end) end
        setGalaxyContainersVisible(State.uiVisible, (S.MobileFloatingBindsEnabled == true) or (S.ShowMobileDockOnPC == true))
        task.spawn(startGalaxyCycle)
    else
        for _, obj in ipairs(themeHeaders) do pcall(function() obj.BackgroundColor3 = Color3.fromRGB(255, 255, 255) end) end
        local rightCol = (S.ThemeGradientStyle == "Solid Color" or S.ThemeGradientStyle == "Glow Accent") and col1 or col2
        for _, obj in ipairs(themeLeftCornerFills) do pcall(function() obj.BackgroundColor3 = col1 end) end
        for _, obj in ipairs(themeRightCornerFills) do pcall(function() obj.BackgroundColor3 = rightCol end) end
        setGalaxyContainersVisible(false)
    end

    if colorName == "Rainbow" or S.ThemeGradientStyle == "Rainbow Animated" then
        task.spawn(startRainbowCycle)
    end

    for _, obj in ipairs(themeTexts) do pcall(function() obj.TextColor3 = col1 end) end
    for _, obj in ipairs(themeFills) do pcall(function() obj.BackgroundColor3 = col1 end) end
    for _, sf in ipairs(themeScrollBars) do pcall(function() if sf and sf.Parent then sf.ScrollBarImageColor3 = col1 end end) end
    for _, updateFunc in ipairs(themeToggles) do pcall(updateFunc) end
    updateTabButtonsVisual(false)
    if hudWatermark then hudWatermark.TextColor3 = col1 end
    if UI.applyTextOutlineMode then UI.applyTextOutlineMode() end
    UI.updateAllGradients()
    UI.updateAllModuleVisuals()
    task.defer(UI.updateHUDArrayList)
    if VH.Utils and VH.Utils.updateLocalNametag then task.defer(VH.Utils.updateLocalNametag) end
end

UI.getCarbonTintColor = function()
    local S = State and State.S
    if S and S.CarbonTintEnabled == true then
        local c = UI.parseHexColor and UI.parseHexColor(S.CarbonTintHex)
        if c then return c end
        return (State and State.currentThemeColor) or Color3.fromRGB(130, 80, 255)
    end
    return Color3.fromRGB(255, 255, 255)
end

UI.applyCarbonTint = function()
    local tintCol = UI.getCarbonTintColor()
    for i = #carbonBgTargets, 1, -1 do
        local entry = carbonBgTargets[i]
        if not entry.img or not entry.img.Parent then
            table.remove(carbonBgTargets, i)
        else
            entry.img.ImageColor3 = tintCol
        end
    end
    if UI._carbonTintCallbacks then
        for _, fn in ipairs(UI._carbonTintCallbacks) do
            pcall(fn, tintCol)
        end
    end
end

UI.applyTransparencyMode = function(mode)
    local S = State and State.S
    local resolved = (mode == "See-Through") and "See-Through" or "Classic"
    if S then S.UITransparencyMode = resolved end
    local showCarbon = (not S) or (S.PanelCarbonBg ~= false)
    local tintCol = UI.getCarbonTintColor()
    for i = #transparencyEntries, 1, -1 do
        local entry = transparencyEntries[i]
        if not entry.obj or not entry.obj.Parent then
            table.remove(transparencyEntries, i)
        else
            entry.obj.BackgroundTransparency = (resolved == "Classic") and entry.classic or entry.glass
        end
    end
    for i = #tabPageTargets, 1, -1 do
        local page = tabPageTargets[i]
        if not page or not page.Parent then
            table.remove(tabPageTargets, i)
        else
            page.BackgroundTransparency = showCarbon and 1 or ((resolved == "Classic") and 0.04 or 0.55)
        end
    end
    for i = #carbonBgTargets, 1, -1 do
        local entry = carbonBgTargets[i]
        if not entry.img or not entry.img.Parent then
            table.remove(carbonBgTargets, i)
        else
            local mode = entry.img:GetAttribute("CarbonMode")
            entry.img.Visible = (mode == "Carbon" or (mode ~= "Solid" and showCarbon)) and entry.img.Image ~= ""
            entry.img.ImageTransparency = (resolved == "Classic") and entry.classic or entry.glass
            entry.img.ImageColor3 = tintCol
        end
    end
    UI.syncArrayListCarbon()
    if UI.applyCarbonTint then UI.applyCarbonTint() end
    if UI.updateAllModuleVisuals then
        UI.updateAllModuleVisuals()
    end
    for _, fn in ipairs(themeToggles) do pcall(fn) end
end

-- ============================================================================
-- DRAG & RESIZE HELPERS (AUTO-CLAMP + SNAP BACK INTO VIEWPORT)
-- ============================================================================
local registeredClampTargets = {}
local visibleClampHooked = setmetatable({}, { __mode = "k" })

local function getAncestorUIScale(frame)
    if not frame then return getUIScale() end
    local total = 1
    local cur = frame.Parent
    local sawScreenGui = false
    while cur do
        for _, ch in ipairs(cur:GetChildren()) do
            if ch:IsA("UIScale") and ch.Scale and ch.Scale > 0 then
                total = total * ch.Scale
            end
        end
        if cur:IsA("ScreenGui") then
            sawScreenGui = true
            break
        end
        cur = cur.Parent
    end
    if not sawScreenGui then return getUIScale() end
    return math.max(0.35, total)
end

local function clampFrameToViewport(frame, animate, scaleOverride, extraMarginPx)
    if not frame or not frame.Parent then return end
    local sc = math.max(0.35, scaleOverride or getAncestorUIScale(frame))
    local vp = getViewportSize()
    local virtW, virtH = vp.X / sc, vp.Y / sc
    local fw = (frame.AbsoluteSize.X > 4 and (frame.AbsoluteSize.X / sc)) or frame.Size.X.Offset
    local fh = (frame.AbsoluteSize.Y > 4 and (frame.AbsoluteSize.Y / sc)) or frame.Size.Y.Offset
    fw = math.max(40, fw)
    fh = math.max(20, fh)

    local pos = frame.Position
    local ap = frame.AnchorPoint
    local curLeft = pos.X.Scale * virtW + pos.X.Offset - ap.X * fw
    local curTop = pos.Y.Scale * virtH + pos.Y.Offset - ap.Y * fh

    local allowSlack = extraMarginPx or 0
    local minLeft = 6 - allowSlack
    local maxLeft = math.max(6, virtW - math.min(fw, math.max(60, virtW - 12)) - 6) + allowSlack
    local underTopBar = (mainUIContainer and topBar and topBar.Visible and frame:IsDescendantOf(mainUIContainer) and frame ~= topBar and frame ~= clientLogoFrame)
    local baseMinTop = underTopBar and math.max(6, (cachedTopBarY or 4) + (cachedTopBarH or 38) + 4) or 6
    local minTop = baseMinTop - allowSlack
    local visibleH = math.min(fh, math.max(36, virtH - baseMinTop - 6))
    local maxTop = math.max(baseMinTop, virtH - visibleH - 6) + allowSlack

    local clampedLeft = math.clamp(curLeft, minLeft, math.max(minLeft, maxLeft))
    local clampedTop = math.clamp(curTop, minTop, math.max(minTop, maxTop))

    local targetOffX = math.round(clampedLeft + ap.X * fw - pos.X.Scale * virtW)
    local targetOffY = math.round(clampedTop + ap.Y * fh - pos.Y.Scale * virtH)
    local targetPos = UDim2.new(pos.X.Scale, targetOffX, pos.Y.Scale, targetOffY)

    if math.abs(targetOffX - pos.X.Offset) <= 0.5 and math.abs(targetOffY - pos.Y.Offset) <= 0.5 then
        return
    end
    if animate and State and State.S and State.S.UIAnimations ~= false then
        playTween(frame, 0.18, { Position = targetPos }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    else
        frame.Position = targetPos
    end
end
UI.clampFrameToViewport = clampFrameToViewport

UI.registerClampTarget = function(frame)
    if not frame or not frame:IsA("GuiObject") then return end
    for i = #registeredClampTargets, 1, -1 do
        local f = registeredClampTargets[i]
        if not f or not f.Parent then
            table.remove(registeredClampTargets, i)
        elseif f == frame then
            return
        end
    end
    table.insert(registeredClampTargets, frame)
    if not visibleClampHooked[frame] then
        frame.Destroying:Connect(function()
            visibleClampHooked[frame]=nil
            local index=table.find(registeredClampTargets,frame)
            if index then table.remove(registeredClampTargets,index) end
        end)
        visibleClampHooked[frame] = true
        frame:GetPropertyChangedSignal("Visible"):Connect(function()
            if frame.Visible and frame.Parent and State.uiRunning then
                clampFrameToViewport(frame, false)
            end
        end)
    end
end

UI.clampAllWindowsToViewport = function(animate)
    for _, wData in pairs(UI.windows) do
        if wData.UserDragged and wData.Frame and wData.Frame.Parent then
            clampFrameToViewport(wData.Frame, animate, nil, 0)
        end
    end
    for _, fWin in ipairs(UI.floatingWindows) do
        if fWin and fWin.Parent then
            clampFrameToViewport(fWin, animate, nil, 0)
        end
    end
    if hudArrayListFrame and hudArrayListFrame.Parent then
        clampHudArrayListInBounds(false)
    end
    if mobileToggleBtn and mobileToggleBtn.Parent then
        clampFrameToViewport(mobileToggleBtn, false, nil, 0)
    end
    for i = #registeredClampTargets, 1, -1 do
        local f = registeredClampTargets[i]
        if not f or not f.Parent then
            table.remove(registeredClampTargets, i)
        elseif f ~= topBar and f ~= clientLogoFrame then
            clampFrameToViewport(f, animate, nil, 0)
        end
    end
end

local function makeDraggable(frame, handle, onDragEnd, keepInBounds)
    local enforceBounds = (keepInBounds ~= false)
    if enforceBounds and UI.registerClampTarget then
        UI.registerClampTarget(frame)
    end
    local dragging = false
    local dragStart = Vector3.zero
    local startPos = UDim2.new()
    local scaleFactor = 1
    local dragConn, endConn = nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            scaleFactor = getAncestorUIScale(frame)

            if dragConn then dragConn:Disconnect(); dragConn = nil end
            if endConn then endConn:Disconnect(); endConn = nil end

            dragConn = Services.UserInputService.InputChanged:Connect(function(moveInput)
                if dragging and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
                    local delta = moveInput.Position - dragStart
                    local nextX = startPos.X.Offset + delta.X / scaleFactor
                    local nextY = startPos.Y.Offset + delta.Y / scaleFactor
                    frame.Position = UDim2.new(startPos.X.Scale, nextX, startPos.Y.Scale, nextY)
                    if enforceBounds then
                        -- Give gentle 12px slack while dragging, then smoothly pull back into screen on drop
                        clampFrameToViewport(frame, false, scaleFactor, 12)
                    end
                end
            end)
            endConn = Services.UserInputService.InputEnded:Connect(function(endInput)
                if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                    if dragConn then dragConn:Disconnect(); dragConn = nil end
                    if endConn then endConn:Disconnect(); endConn = nil end
                    if enforceBounds then
                        clampFrameToViewport(frame, true, scaleFactor, 0)
                    end
                    if onDragEnd then onDragEnd(frame.Position) end
                end
            end)
        end
    end)
end

local function makeResizable(frame, handle)
    local resizing = false
    local resizeStart = Vector3.zero
    local startSize = UDim2.new()
    local scaleFactor = 1
    local moveConn, endConn = nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            resizeStart = input.Position
            startSize = frame.Size
            scaleFactor = getAncestorUIScale(frame)
            if moveConn then moveConn:Disconnect(); moveConn = nil end
            if endConn then endConn:Disconnect(); endConn = nil end

            moveConn = Services.UserInputService.InputChanged:Connect(function(moveInput)
                if resizing and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
                    local delta = moveInput.Position - resizeStart
                    local vp = getViewportSize()
                    local virtW, virtH = vp.X / scaleFactor, vp.Y / scaleFactor
                    local minW = frame:GetAttribute("MinResizeW") or 160
                    local minH = frame:GetAttribute("MinResizeH") or 80
                    local maxW = math.max(minW, virtW - 12)
                    local maxH = math.max(minH, virtH - 12)
                    frame.Size = UDim2.new(0, math.clamp(startSize.X.Offset + delta.X / scaleFactor, minW, maxW), 0, math.clamp(startSize.Y.Offset + delta.Y / scaleFactor, minH, maxH))
                end
            end)
            endConn = Services.UserInputService.InputEnded:Connect(function(endInput)
                if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    resizing = false
                    frame:SetAttribute("UserResized", true)
                    if moveConn then moveConn:Disconnect(); moveConn = nil end
                    if endConn then endConn:Disconnect(); endConn = nil end
                    clampFrameToViewport(frame, true, scaleFactor, 0)
                end
            end)
        end
    end)
end

local function createCornerResizeGrip(parentWin, zIdx, targetSize)
    local grip = Instance.new("TextButton")
    grip.Name = "resizeHandle"
    grip.Size = UDim2.new(0, 14, 0, 14)
    grip.Position = UDim2.new(1, -15, 1, -15)
    grip.BackgroundTransparency = 1
    grip.BorderSizePixel = 0
    grip.AutoButtonColor = false
    grip.Text = ""
    grip.ZIndex = zIdx or 16
    grip.Parent = parentWin

    local dots = {}
    local coords = {
        { 3, 3 }, { 5, 5 }, { 7, 7 },
        { 10, 4 }, { 10, 7 }, { 10, 10 },
        { 7, 10 }, { 4, 10 },
    }
    for _, pt in ipairs(coords) do
        local sq = Instance.new("Frame")
        sq.Size = UDim2.new(0, 2, 0, 2)
        sq.Position = UDim2.new(0, pt[1], 0, pt[2])
        sq.BackgroundColor3 = (State and State.currentThemeColor) or Color3.fromRGB(130, 80, 255)
        sq.BackgroundTransparency = 0.25
        sq.BorderSizePixel = 0
        sq.ZIndex = (zIdx or 16) + 1
        sq.Parent = grip
        table.insert(themeFills, sq)
        table.insert(dots, sq)
    end
    grip.MouseEnter:Connect(function()
        for _, sq in ipairs(dots) do sq.BackgroundTransparency = 0 end
    end)
    grip.MouseLeave:Connect(function()
        for _, sq in ipairs(dots) do sq.BackgroundTransparency = 0.25 end
    end)
    makeResizable(targetSize or parentWin, grip)
    return grip
end
UI.createCornerResizeGrip = createCornerResizeGrip

local function findWindowFrame(obj)
    local curr = obj
    while curr do
        if curr:IsA("Frame") and curr:GetAttribute("BaseWidth") then return curr end
        curr = curr.Parent
    end
    return nil
end

local function styleCardRow(row, parent, height)
    row.Size = UDim2.new(1, 0, 0, height)
    row.BorderSizePixel = 0
    row.Parent = parent

    local isFullPanel = (parent and parent:GetAttribute("UseCardSurface") == true)
    if isFullPanel then
        row.BackgroundColor3 = PALETTE.BgSurface
        registerTransparencyTarget(row, 0.15, 0.38)
        local divider = Instance.new("Frame")
        divider.Name = "Divider"
        divider.Size = UDim2.new(1, -16, 0, 1)
        divider.Position = UDim2.new(0, 8, 1, -1)
        divider.BorderSizePixel = 0
        divider.BackgroundColor3 = PALETTE.BorderSoft
        divider.BackgroundTransparency = 0.45
        divider.Parent = row
        row.MouseEnter:Connect(function()
            playTween(row, 0.11, {BackgroundColor3 = PALETTE.BgElevated})
        end)
        row.MouseLeave:Connect(function()
            playTween(row, 0.16, {BackgroundColor3 = PALETTE.BgSurface})
        end)
    else
        row.BackgroundTransparency = 1
    end
end

-- ============================================================================
-- OPTION WIDGET BUILDERS
-- ============================================================================
UI.addToggleOption = function(parent, name, defaultVal, callback)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local row = Instance.new("Frame")
    styleCardRow(row, parent, isCard and 30 or 20)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -46, 1, 0)
    label.Position = UDim2.new(0, isCard and 10 or 4, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = isCard and 11 or 10
    label.TextColor3 = PALETTE.TextMain
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(label, "Text", name)
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 30, 0, 16)
    btn.Position = UDim2.new(1, isCard and -38 or -34, 0.5, -8)
    btn.BackgroundColor3 = defaultVal and State.currentThemeColor or Color3.fromRGB(48, 50, 62)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Parent = row
    local btnCorner = Instance.new("UICorner"); btnCorner.CornerRadius = UDim.new(1, 0); btnCorner.Parent = btn
    local btnStroke = Instance.new("UIStroke"); btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; btnStroke.Thickness = 1; btnStroke.Color = defaultVal and State.currentThemeColor or Color3.fromRGB(70, 74, 92); btnStroke.Parent = btn

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = defaultVal and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = btn
    local knobCorner = Instance.new("UICorner"); knobCorner.CornerRadius = UDim.new(1, 0); knobCorner.Parent = knob

    local active = defaultVal
    local function updateToggle(animate)
        local targetPos = active and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
        local targetCol = active and State.currentThemeColor or Color3.fromRGB(48, 50, 62)
        local targetStrokeCol = active and State.currentThemeColor or Color3.fromRGB(70, 74, 92)
        if animate then
            playTween(knob, 0.16, {Position = targetPos}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            playTween(btn, 0.16, {BackgroundColor3 = targetCol}, Enum.EasingStyle.Quad)
            playTween(btnStroke, 0.16, {Color = targetStrokeCol}, Enum.EasingStyle.Quad)
        else
            knob.Position = targetPos; btn.BackgroundColor3 = targetCol; btnStroke.Color = targetStrokeCol
        end
    end
    table.insert(themeToggles, function() updateToggle(false) end)

    -- Use one focus target across the whole row.
    label.Size = UDim2.new(1, isCard and -56 or -44, 1, 0)
    local hit = Instance.new("TextButton")
    hit.Name = "ToggleHitArea"
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Size = UDim2.fromScale(1, 1)
    hit.ZIndex = btn.ZIndex + 1
    hit.Parent = row
    btn.Selectable = false
    hit.Activated:Connect(function()
        active = not active
        UI.playSound(active and "toggle_on" or "toggle_off")
        updateToggle(true)
        callback(active)
    end)
    return { Row = row, Set = function(val) active = val; updateToggle(false) end }
end

UI.bindPointer = function(handle, service, begin, move, finish)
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

-- Floating ScreenGui tools use screen-space deltas and one active pointer.
UI.bindOverlayDrag = function(win, handle)
    local start
    UI.bindPointer(handle, Services.UserInputService, function()
        start = win.Position
    end, function(_, delta)
        if not win.Visible then return end
        win.Position = UDim2.new(start.X.Scale, start.X.Offset + delta.X, start.Y.Scale, start.Y.Offset + delta.Y)
        UI.clampFrameToViewport(win, false, 1, 12)
    end, function(cancelled)
        if win.Parent and win.Visible then UI.clampFrameToViewport(win, not cancelled, 1, 0) end
    end)
end

UI.addSliderOption = function(parent, name, min, max, defaultVal, callback, defaultDotVal)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local row = Instance.new("Frame")
    styleCardRow(row, parent, isCard and 38 or 28)

    local padX = isCard and 10 or 4
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.7, -padX, 0, 14)
    label.Position = UDim2.new(0, padX, 0, isCard and 4 or 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = isCard and 11 or 10
    label.TextColor3 = PALETTE.TextMain
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(label, "Text", name)
    label.Parent = row

    local valLabel = Instance.new("TextLabel")
    valLabel.Size = UDim2.new(0.3, -padX, 0, 14)
    valLabel.Position = UDim2.new(0.7, 0, 0, isCard and 4 or 1)
    valLabel.BackgroundTransparency = 1
    valLabel.Font = Enum.Font.GothamBold
    valLabel.TextSize = isCard and 11 or 10
    valLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valLabel.TextXAlignment = Enum.TextXAlignment.Right
    valLabel.Text = formatVal(defaultVal)
    valLabel.Parent = row

    local slideBg = Instance.new("Frame")
    slideBg.Size = UDim2.new(1, -(padX * 2), 0, 6)
    slideBg.Position = UDim2.new(0, padX, 0, isCard and 24 or 18)
    slideBg.BackgroundColor3 = Color3.fromRGB(45, 48, 62)
    slideBg.BorderSizePixel = 0
    slideBg.Parent = row
    local bgCorner = Instance.new("UICorner"); bgCorner.CornerRadius = UDim.new(1, 0); bgCorner.Parent = slideBg

    local startPct = math.clamp((defaultVal - min) / math.max(1e-6, (max - min)), 0, 1)
    local slideFill = Instance.new("Frame")
    slideFill.Size = UDim2.new(startPct, 0, 1, 0)
    slideFill.BackgroundColor3 = State.currentThemeColor
    slideFill.BorderSizePixel = 0
    slideFill.Parent = slideBg
    table.insert(themeFills, slideFill)
    local fillCorner = Instance.new("UICorner"); fillCorner.CornerRadius = UDim.new(1, 0); fillCorner.Parent = slideFill

    local slideKnob = Instance.new("Frame")
    slideKnob.Size = UDim2.new(0, 11, 0, 11)
    slideKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    slideKnob.Position = UDim2.fromScale(1, 0.5)
    slideKnob.BackgroundColor3 = Color3.fromRGB(250, 250, 255)
    slideKnob.BorderSizePixel = 0
    slideKnob.Parent = slideFill
    local knobCorner = Instance.new("UICorner"); knobCorner.CornerRadius = UDim.new(1, 0); knobCorner.Parent = slideKnob

    local dotMarker = nil
    if defaultDotVal and defaultDotVal >= min and defaultDotVal <= max then
        local dotPct = math.clamp((defaultDotVal - min) / math.max(1e-6, (max - min)), 0, 1)
        dotMarker = Instance.new("Frame")
        dotMarker.Name = "DefaultDotMarker"
        dotMarker.Size = UDim2.new(0, 7, 0, 7)
        dotMarker.AnchorPoint = Vector2.new(0.5, 0.5)
        dotMarker.Position = UDim2.new(dotPct, 0, 0.5, 0)
        dotMarker.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
        dotMarker.BorderSizePixel = 0
        dotMarker.ZIndex = 4
        dotMarker.Parent = slideBg
        local dotCorner = Instance.new("UICorner"); dotCorner.CornerRadius = UDim.new(1, 0); dotCorner.Parent = dotMarker
    end

    local slideBtn = Instance.new("TextButton")
    slideBtn.Size = UDim2.new(1, 0, 1, 10)
    slideBtn.Position = UDim2.new(0, 0, 0, -5)
    slideBtn.BackgroundTransparency = 1
    slideBtn.Text = ""
    slideBtn.Parent = slideBg

    local lastVal = defaultVal
    local function updateSlider(input)
        local width = slideBg.AbsoluteSize.X
        if width <= 0 then return end
        local pct = math.clamp((input.Position.X - slideBg.AbsolutePosition.X) / width, 0, 1)
        local val = math.clamp(math.floor(min + (max - min) * pct + 0.5), min, max)
        slideFill.Size = UDim2.fromScale((val - min) / math.max(1e-6, max - min), 1)
        if val ~= lastVal then
            lastVal = val
            valLabel.Text = formatVal(val)
            callback(val)
        end
    end

    UI.bindPointer(slideBtn, Services.UserInputService, function(input)
        UI.playSound("click")
        playTween(slideKnob, 0.11, {Size = UDim2.fromOffset(15, 15)})
        playTween(valLabel, 0.11, {TextColor3 = State.currentThemeColor})
        updateSlider(input)
    end, updateSlider, function()
        if not row.Parent then return end
        playTween(slideKnob, 0.16, {Size = UDim2.fromOffset(11, 11)})
        playTween(valLabel, 0.16, {TextColor3 = Color3.new(1, 1, 1)})
    end)

    return {
        Row = row,
        Set = function(val)
            local pct = math.clamp((val - min) / math.max(1e-6, (max - min)), 0, 1)
            slideFill.Size = UDim2.new(pct, 0, 1, 0)
            valLabel.Text = formatVal(val)
            lastVal = val
        end,
        SetDefaultDot = function(dotVal)
            if not dotVal or dotVal < min or dotVal > max then
                if dotMarker then dotMarker:Destroy(); dotMarker = nil end
            else
                local dotPct = math.clamp((dotVal - min) / math.max(1e-6, (max - min)), 0, 1)
                if not dotMarker then
                    dotMarker = Instance.new("Frame"); dotMarker.Name = "DefaultDotMarker"; dotMarker.Size = UDim2.new(0, 7, 0, 7)
                    dotMarker.AnchorPoint = Vector2.new(0.5, 0.5); dotMarker.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
                    dotMarker.BorderSizePixel = 0; dotMarker.ZIndex = 4; dotMarker.Parent = slideBg
                    local dotCorner = Instance.new("UICorner"); dotCorner.CornerRadius = UDim.new(1, 0); dotCorner.Parent = dotMarker
                end
                dotMarker.Position = UDim2.new(dotPct, 0, 0.5, 0)
            end
        end
    }
end

-- Consume clicks on padding and empty space as well as on controls.
function UI.capturePanel(panel)
    panel.Active = true
    local surface = Instance.new("TextButton")
    surface.Name = "InputSurface"
    surface.Text = ""
    surface.Size = UDim2.fromScale(1,1)
    surface.BackgroundTransparency = 1
    surface.AutoButtonColor = false
    surface.Active = true
    surface.Selectable = false
    surface.ZIndex = 0
    surface.Parent = panel
    return surface
end

function UI.popupShield(parent, z, dismiss)
    local shield = Instance.new("TextButton")
    shield.Name = "PopupDismiss"
    shield.Text = ""
    shield.Active = true
    shield.Selectable = false
    shield.AutoButtonColor = false
    shield.BackgroundTransparency = 1
    shield.Size = UDim2.fromScale(1,1)
    shield.ZIndex = z
    shield.Parent = parent
    shield.Activated:Connect(dismiss)
    shield.MouseButton2Click:Connect(dismiss)
    return shield
end

UI.addDropdownOption = function(parent, name, optionsList, defaultValIndex, callback)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local baseH = isCard and 44 or 34
    local padX = isCard and 10 or 4
    local row = Instance.new("Frame")
    styleCardRow(row, parent, baseH)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -(padX * 2), 0, 14)
    label.Position = UDim2.new(0, padX, 0, isCard and 4 or 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = isCard and 11 or 10
    label.TextColor3 = PALETTE.TextMain
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(label, "Text", name)
    label.Parent = row

    local buttonY, buttonH = isCard and 20 or 16, isCard and 20 or 16
    local dropBtn = Instance.new("TextButton")
    dropBtn.Size = UDim2.new(1, -(padX * 2), 0, buttonH)
    dropBtn.Position = UDim2.new(0, padX, 0, buttonY)
    dropBtn.BackgroundColor3 = PALETTE.BgElevated
    dropBtn.BorderSizePixel = 0
    dropBtn.AutoButtonColor = false
    dropBtn.Font = Enum.Font.GothamBold
    dropBtn.TextSize = 10
    dropBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    dropBtn.TextTruncate = Enum.TextTruncate.AtEnd
    dropBtn.Text = optionsList[defaultValIndex] or "(none)"
    dropBtn.Parent = row
    local dropCorner = Instance.new("UICorner"); dropCorner.CornerRadius = UDim.new(0, 5); dropCorner.Parent = dropBtn
    local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Color = PALETTE.Border; stroke.Thickness = 1; stroke.Transparency = 0.35; stroke.Parent = dropBtn

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 16, 1, 0); arrow.Position = UDim2.new(1, -18, 0, 0)
    arrow.BackgroundTransparency = 1; arrow.Font = Enum.Font.GothamBold; arrow.TextSize = 9
    arrow.TextColor3 = PALETTE.TextMuted; arrow.Text = "v"; arrow.Parent = dropBtn

    dropBtn.MouseEnter:Connect(function() playTween(dropBtn, 0.12, {BackgroundColor3 = PALETTE.BgHover}, Enum.EasingStyle.Quad) end)
    dropBtn.MouseLeave:Connect(function() playTween(dropBtn, 0.12, {BackgroundColor3 = PALETTE.BgElevated}, Enum.EasingStyle.Quad) end)

    local open = false
    local listContainer
    local watches = {}
    local function dispose()
        for _, conn in ipairs(watches) do conn:Disconnect() end
        table.clear(watches)
        if listContainer then listContainer:Destroy(); listContainer = nil end
    end
    dropBtn.Destroying:Connect(dispose)
    local function toggleDropdown()
        open = not open
        playTween(arrow, 0.16, {
            Rotation = open and 180 or 0,
            TextColor3 = open and State.currentThemeColor or PALETTE.TextMuted
        })
        playTween(stroke, 0.16, {Transparency = open and 0 or 0.35})
        if open then
            local itemH = isMobileDevice() and 34 or (isCard and 24 or 21)
            local visible = math.clamp(#optionsList,1,6)
            local inset = 5
            local listH = visible * itemH + 2*inset
            local listTop = buttonY + buttonH + 5
            local popup = Instance.new("ScrollingFrame")
            listContainer = popup
            popup.Name = "DropdownOptions"
            popup.Active = true
            popup.BackgroundColor3 = PALETTE.BgPanel
            popup.BackgroundTransparency = isClassicOpaque() and 0.02 or 0.16
            popup.BorderSizePixel = 0
            popup.ClipsDescendants = true
            popup.Position = UDim2.fromOffset(padX,listTop)
            popup.Size = UDim2.new(1,-2*padX,0,listH)
            popup.ScrollingDirection = Enum.ScrollingDirection.Y
            popup.ScrollBarImageColor3 = State.currentThemeColor or PALETTE.TextMuted
            popup.VerticalScrollBarInset = Enum.ScrollBarInset.None
            popup.CanvasSize = UDim2.fromOffset(0,#optionsList*itemH + 2*inset)
            popup.ScrollingEnabled = #optionsList > visible
            popup.ScrollBarThickness = popup.ScrollingEnabled and 3 or 0
            -- Reserve space in the existing layout before showing the choices.
            row.Size = UDim2.new(1,0,0,listTop+listH+6)
            popup.Parent = row

            local ancestor = row
            local scroll
            while ancestor and ancestor ~= screenGui do
                if ancestor:IsA("GuiObject") then
                    local watched = ancestor
                    if not scroll and watched:IsA("ScrollingFrame") then scroll = watched end
                    table.insert(watches,watched:GetPropertyChangedSignal("Visible"):Connect(function()
                        if not watched.Visible and listContainer == popup then toggleDropdown() end
                    end))
                end
                ancestor = ancestor.Parent
            end
            if scroll then
                task.defer(function()
                    task.wait()
                    if listContainer ~= popup or not row.Parent or not scroll.Parent then return end
                    local scale = getAncestorUIScale(scroll)
                    local top = (row.AbsolutePosition.Y-scroll.AbsolutePosition.Y)/scale
                    local bottom = top + row.Size.Y.Offset
                    local overflow = bottom - scroll.AbsoluteWindowSize.Y/scale + 4
                    local shift = math.min(top-4, math.max(0,overflow))
                    if shift > 0 then
                        scroll.CanvasPosition += Vector2.new(0,math.ceil(shift))
                    end
                end)
            end
            local listCorner = Instance.new("UICorner"); listCorner.CornerRadius = UDim.new(0, 5); listCorner.Parent = listContainer
            local listStroke = Instance.new("UIStroke"); listStroke.Color = PALETTE.Border; listStroke.Thickness = 1; listStroke.Parent = listContainer

            for i, opt in ipairs(optionsList) do
                local btn = Instance.new("TextButton")
                btn.Position = UDim2.fromOffset(inset, inset + (i-1)*itemH)
                btn.Size = UDim2.new(1, -2*inset, 0, itemH)
                btn.TextXAlignment = Enum.TextXAlignment.Center
                Instance.new("UICorner",btn).CornerRadius = UDim.new(0,3)
                local selected = opt == dropBtn.Text
                local surface = selected and PALETTE.BgPanel:Lerp(State.currentThemeColor, 0.18) or PALETTE.BgPanel
                btn.BackgroundColor3 = surface
                btn.BackgroundTransparency = isClassicOpaque() and 0.02 or 0.12
                btn.BorderSizePixel = 0; btn.AutoButtonColor = false
                btn.Font = Enum.Font.GothamMedium; btn.TextSize = 10
                btn.TextTruncate = Enum.TextTruncate.AtEnd
                btn.TextColor3 = PALETTE.TextMain; btn.Text = opt; btn.Parent = popup
                btn.MouseEnter:Connect(function() btn.BackgroundColor3 = PALETTE.BgHover; btn.TextColor3 = Color3.fromRGB(255, 255, 255) end)
                btn.MouseLeave:Connect(function() btn.BackgroundColor3 = surface; btn.TextColor3 = PALETTE.TextMain end)
                btn.Activated:Connect(function()
                    UI.playSound("click")
                    if listContainer ~= popup then return end
                    dropBtn.Text = opt
                    toggleDropdown()
                    callback(i, opt)
                end)
            end
        else
            dispose()
            row.Size = UDim2.new(1,0,0,baseH)
        end
    end
    dropBtn.Activated:Connect(function()
        UI.playSound("click")
        toggleDropdown()
    end)
    return {
        Row = row,
        Set = function(valText) dropBtn.Text = valText end,
        SetOptions = function(newList)
            optionsList = newList
            if open then toggleDropdown(); toggleDropdown() end
        end
    }
end

do
local keybindRegistry = {}
-- The settings page and manager use different localized titles for these controls.
local sharedKeys = {
    ["Sprint Speed Boost"] = "SprintKey",
    ["Panic (Disable All)"] = "PanicKey", ["Panic Button (Disable All)"] = "PanicKey",
    ["Trigger Macro"] = "MacroKey", ["Trigger Macro Key"] = "MacroKey",
    ["Grab User ID"] = "UserIDGrabKey", ["Grab User ID (Hover)"] = "UserIDGrabKey"
}
local owner
UI.refreshMobileBindPins = function() end

local function stopCapture()
    local previous = owner
    if not previous then return end
    owner = nil
    for _, connection in ipairs(previous.connections) do connection:Disconnect() end
    table.clear(previous.connections)
    finishKeybindListen()
    previous.paint()
end
UI.cancelKeyCapture = stopCapture

local function keyCaption(key)
    if not key or key == Enum.KeyCode.Unknown then return "—" end
    return (key.Name:gsub("^Left", "L "):gsub("^Right", "R "):gsub("Control", "Ctrl"))
end

local function conflict(name, key)
    for opt in pairs(keybindRegistry) do
        if opt.Name ~= name and opt.GetKey() == key then return opt.Name end
    end
    for module, saved in pairs(State.S.ModuleBinds or {}) do
        if name ~= module and name ~= module .. " Bind" and saved == key.Name then return module end
    end
end

UI.addKeybindOption = function(parent, name, defaultKey, callback)
    local card = parent:GetAttribute("UseCardSurface") == true
    local pad, width, height = card and 10 or 4, card and 90 or 66, card and 24 or 19
    local row = Instance.new("Frame")
    styleCardRow(row, parent, card and 36 or 23)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -width - 2 * pad - 6, 1, 0)
    label.Position = UDim2.fromOffset(pad, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = card and 11 or 10
    label.TextColor3 = PALETTE.TextMain
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(label, "Text", name)
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.Name = "Keycap"
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Size = UDim2.fromOffset(width, height)
    btn.Position = UDim2.new(1, -pad, 0.5, 0)
    btn.BackgroundColor3 = PALETTE.BgElevated
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = card and 11 or 10
    btn.TextTruncate = Enum.TextTruncate.AtEnd
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local stroke = Instance.new("UIStroke", btn)
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local key = defaultKey or Enum.KeyCode.Unknown
    local opt = {Row = row, Name = name, Callback = callback, connections = {}}
    local hover = false
    function opt.paint()
        if not row.Parent then return end
        local listening = owner == opt
        local set = key ~= Enum.KeyCode.Unknown
        local accent = State.currentThemeColor
        btn.Text = listening and "…" or keyCaption(key)
        stroke.Color = listening and PALETTE.TextSecondary or (opt.hasConflict and Color3.fromRGB(244, 167, 82) or PALETTE.Border)
        stroke.Transparency = (listening or hover or opt.hasConflict) and 0.05 or 0.55
        btn.TextColor3 = (listening or set) and PALETTE.TextPrimary or PALETTE.TextMuted
        local bg = listening and PALETTE.BgElevated:Lerp(accent, 0.36) or (hover and PALETTE.BgHover or PALETTE.BgElevated)
        if btn.BackgroundColor3 ~= bg then playTween(btn, 0.14, {BackgroundColor3 = bg}) end
    end
    function opt.GetKey() return key end
    function opt.SetKey(value)
        key = value or Enum.KeyCode.Unknown
        if owner == opt then stopCapture() else opt.paint() end
    end
    opt.Set = opt.SetKey
    keybindRegistry[opt] = true
    table.insert(themeToggles, opt.paint)
    opt.paint()
    local function commit(value)
        stopCapture()
        if value == key then return end
        if value ~= Enum.KeyCode.Unknown then
            local other = conflict(name, value)
            if other then
                UI.showToast("Key [" .. value.Name .. "] already bound to: " .. tr(other), Color3.fromRGB(245, 122, 108))
                return
            end
        end
        opt.SetKey(value)
        UI.playSound(value == Enum.KeyCode.Unknown and "toggle_off" or "toggle_on")
        callback(value)
        if sharedKeys[name] then
            for peer in pairs(keybindRegistry) do
                if peer ~= opt and sharedKeys[peer.Name] == sharedKeys[name] then peer.SetKey(value) end
            end
            if UI.refreshBindsFilter then UI.refreshBindsFilter() end
        end
    end

    btn.MouseEnter:Connect(function() hover = true; opt.paint() end)
    btn.MouseLeave:Connect(function() hover = false; opt.paint() end)
    btn.MouseButton2Click:Connect(function() commit(Enum.KeyCode.Unknown) end)
    btn.Activated:Connect(function()
        if owner == opt then stopCapture(); return end
        stopCapture()
        UI.playSound("click")
        owner = opt
        beginKeybindListen()
        opt.paint()
        local function watch(signal, fn)
            table.insert(opt.connections, signal:Connect(function(...)
                if owner == opt then fn(...) end
            end))
        end
        local service = Services.UserInputService
        watch(service.WindowFocusReleased, stopCapture)
        watch(service.TextBoxFocused, stopCapture)
        local ancestor = row
        while ancestor and ancestor:IsA("GuiObject") do
            local node = ancestor
            watch(node:GetPropertyChangedSignal("Visible"), function()
                if not node.Visible then stopCapture() end
            end)
            ancestor = ancestor.Parent
        end
        watch(service.InputBegan, function(input)
            local kind = input.UserInputType
            if kind == Enum.UserInputType.Keyboard then
                if service:GetFocusedTextBox() then stopCapture(); return end
                local value = input.KeyCode
                if value == Enum.KeyCode.Escape then stopCapture()
                elseif value == Enum.KeyCode.Backspace or value == Enum.KeyCode.Delete then commit(Enum.KeyCode.Unknown)
                elseif value ~= Enum.KeyCode.Unknown then commit(value) end
            elseif kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton2 then
                local p, a, size = input.Position, btn.AbsolutePosition, btn.AbsoluteSize
                if p.X < a.X or p.Y < a.Y or p.X > a.X + size.X or p.Y > a.Y + size.Y then stopCapture() end
            end
        end)
    end)
    row.Destroying:Connect(function()
        if owner == opt then stopCapture() end
        keybindRegistry[opt] = nil
        local i = table.find(themeToggles, opt.paint)
        if i then table.remove(themeToggles, i) end
    end)
    return opt
end
end

UI.addTextboxOption = function(parent, name, placeholder, callback, initialText)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local padX = isCard and 10 or 4
    local row = Instance.new("Frame")
    styleCardRow(row, parent, isCard and 42 or 32)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -(padX * 2), 0, 14)
    label.Position = UDim2.new(0, padX, 0, isCard and 3 or 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = isCard and 11 or 10
    label.TextColor3 = PALETTE.TextMain
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(label, "Text", name)
    label.Parent = row

    local box = Instance.new("TextBox")
    box:SetAttribute("NexOs_InputField", true)
    box.Size = UDim2.new(1, -(padX * 2), 0, isCard and 19 or 15)
    box.Position = UDim2.new(0, padX, 0, isCard and 19 or 15)
    box.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
    box.BorderSizePixel = 0
    box.Font = Enum.Font.Gotham
    box.TextSize = 10
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderColor3 = Color3.fromRGB(152, 160, 184)
    bindTr(box, "PlaceholderText", placeholder)
    box.Text = initialText or ""
    box.ClearTextOnFocus = false
    box.Parent = row
    local boxCorner = Instance.new("UICorner"); boxCorner.CornerRadius = UDim.new(0, 4); boxCorner.Parent = box
    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(76, 82, 108); stroke.Thickness = 1; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = box
    local boxPad = Instance.new("UIPadding"); boxPad.PaddingLeft = UDim.new(0, 6); boxPad.PaddingRight = UDim.new(0, 6); boxPad.Parent = box

    local function resolveOwningModuleName()
        local cur = row
        while cur do
            if cur:IsA("Frame") and cur.Name:sub(1, 4) == "Mod_" then
                return cur.Name:sub(5)
            end
            cur = cur.Parent
        end
        return nil
    end

    box.Focused:Connect(function() playTween(stroke, 0.14, {Color = State.currentThemeColor}, Enum.EasingStyle.Quad) end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        if box.Text ~= "" then
            local mName = resolveOwningModuleName()
            if mName then
                State.mobileFieldConfigured = State.mobileFieldConfigured or {}
                State.mobileFieldConfigured[mName] = true
            end
        end
    end)
    box.FocusLost:Connect(function()
        local mName = resolveOwningModuleName()
        if mName then
            State.mobileFieldConfigured = State.mobileFieldConfigured or {}
            State.mobileFieldConfigured[mName] = true
        end
        pcall(callback, box.Text)
        playTween(stroke, 0.14, {Color = Color3.fromRGB(46, 204, 113)}, Enum.EasingStyle.Quad)
        task.delay(0.65, function()
            if stroke and stroke.Parent and not box:IsFocused() then
                playTween(stroke, 0.18, {Color = Color3.fromRGB(76, 82, 108)}, Enum.EasingStyle.Quad)
            end
        end)
    end)
    return { Box = box, Set = function(valText) box.Text = valText end }
end

UI.addButtonOption = function(parent, name, callback)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local padX = isCard and 0 or 4
    local touch = isMobileDevice()
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, touch and 38 or isCard and 28 or 22)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -(padX * 2), 0, touch and 34 or isCard and 26 or 19)
    btn.Position = UDim2.new(0, padX, 0.5, touch and -17 or isCard and -13 or -9)
    btn.BackgroundColor3 = Color3.fromRGB(30, 33, 45)
    registerTransparencyTarget(btn, 0.18, 0.36)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = isCard and 11 or 10
    btn.TextColor3 = Color3.fromRGB(248, 249, 255)
    bindTr(btn, "Text", name)
    btn.Parent = row
    local btnGrad = Instance.new("UIGradient")
    btnGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(210, 214, 228)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 170, 188))
    })
    btnGrad.Rotation = 90
    btnGrad.Parent = btn
    local btnCorner = Instance.new("UICorner"); btnCorner.CornerRadius = UDim.new(0, 5); btnCorner.Parent = btn
    local btnStroke = Instance.new("UIStroke"); btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; btnStroke.Color = PALETTE.Border; btnStroke.Thickness = 1; btnStroke.Transparency = 0.48; btnStroke.Parent = btn

    UI.Design.button(btn, btn.BackgroundColor3, Color3.fromRGB(44, 48, 66))
    local function rim(active)
        playTween(btnStroke, 0.12, {Transparency = active and 0.1 or 0.48})
    end
    btn.MouseEnter:Connect(function() rim(true) end)
    btn.MouseLeave:Connect(function() rim(false) end)
    btn.SelectionGained:Connect(function() rim(true) end)
    btn.SelectionLost:Connect(function() rim(false) end)
    btn.Activated:Connect(function()
        UI.playSound("click")
        callback()
    end)
    return { Row = row, Button = btn, SetText = function(str) bindTr(btn, "Text", str) end }
end

UI.addSectionHeader = function(parent, title)
    local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 22); row.BackgroundTransparency = 1; row.Parent = parent
    row.Size = UDim2.new(1, 0, 0, 28)
    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -12, 1, 0)
    text.Position = UDim2.fromOffset(6, 0)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBold
    text.TextSize = 12
    text.TextTruncate = Enum.TextTruncate.AtEnd
    text.TextColor3 = PALETTE.TextPrimary
    text.TextXAlignment = Enum.TextXAlignment.Left
    bindTr(text, "Text", title)
    text.Parent = row
end

UI.addInfoRowOption = function(parent, name, initialValue)
    local isCard = (parent and parent:GetAttribute("UseCardSurface") == true)
    local padX = isCard and 10 or 4
    local row = Instance.new("Frame")
    styleCardRow(row, parent, isCard and 26 or 17)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.55, -padX, 1, 0); label.Position = UDim2.new(0, padX, 0, 0)
    label.BackgroundTransparency = 1; label.Font = Enum.Font.GothamMedium; label.TextSize = isCard and 11 or 10
    label.TextColor3 = PALETTE.TextMuted; label.TextXAlignment = Enum.TextXAlignment.Left; bindTr(label, "Text", name); label.Parent = row

    local valLabel = Instance.new("TextLabel")
    valLabel.Size = UDim2.new(0.45, -padX, 1, 0); valLabel.Position = UDim2.new(0.55, 0, 0, 0)
    valLabel.BackgroundTransparency = 1; valLabel.Font = Enum.Font.GothamBold; valLabel.TextSize = isCard and 11 or 10
    valLabel.TextColor3 = Color3.fromRGB(255, 255, 255); valLabel.TextXAlignment = Enum.TextXAlignment.Right
    valLabel.Text = initialValue; valLabel.Parent = row
    return { Label = valLabel, SetValue = function(_, val) valLabel.Text = tostring(val) end, SetColor = function(_, color) valLabel.TextColor3 = color end }
end

UI.addCustomFrameOption = function(parent, height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, height); row.BackgroundColor3 = PALETTE.BgSurface; row.BackgroundTransparency = 1
    row.BorderSizePixel = 0; row.Parent = parent
    return row
end

UI.addScrollFeedOption = function(parent, height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, height); row.Position = UDim2.new(0, 4, 0, 0)
    row.BackgroundColor3 = Color3.fromRGB(10, 11, 16); registerTransparencyTarget(row, 0.34, 0.50); row.BorderSizePixel = 0; row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row
    local stroke = Instance.new("UIStroke"); stroke.Color = PALETTE.Border; stroke.Parent = row

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -6, 1, -6); scroll.Position = UDim2.new(0, 3, 0, 3)
    scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0); scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.Parent = row
    styleScrollBar(scroll, 4)
    local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 2); layout.Parent = scroll

    layout.SortOrder = Enum.SortOrder.LayoutOrder
    local rows, revision = {}, 0
    local feed = {Row = row}
    function feed:Replace(lines, colors, reset)
        if not row.Parent then return end
        local tail = scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y - scroll.CanvasPosition.Y <= 16
        revision += 1
        local request = revision
        for i = #rows, #lines + 1, -1 do
            rows[i]:Destroy()
            rows[i] = nil
        end
        for i, text in ipairs(lines) do
            local label = rows[i]
            if not label then
                label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, -8, 0, 16)
                label.AutomaticSize = Enum.AutomaticSize.Y
                label.BackgroundTransparency = 1
                label.Font = Enum.Font.Code
                label.TextSize = 11
                label.TextXAlignment = Enum.TextXAlignment.Left
                label.TextWrapped = true
                label.LayoutOrder = i
                label.Parent = scroll
                rows[i] = label
            end
            if label.Text ~= text then label.Text = text end
            local color = colors[i] or PALETTE.TextSecondary
            if label.TextColor3 ~= color then label.TextColor3 = color end
        end
        if reset or tail then
            task.defer(function()
                if request ~= revision or not scroll.Parent then return end
                scroll.CanvasPosition = Vector2.new(0, reset and 0 or scroll.AbsoluteCanvasSize.Y)
            end)
        end
    end
    return feed
end

-- Search, clipboard and incoming messages all use the same filtered history.
function UI.historyLines(history, query, format)
    local lines, colors = {}, {}
    local filter = query:lower():match("^%s*(.-)%s*$")
    for _, entry in ipairs(history) do
        local line, color = format(entry)
        if line and (filter == "" or line:lower():find(filter, 1, true)) then
            local count = entry.count or 1
            table.insert(lines, count > 1 and (line .. " (x" .. count .. ")") or line)
            colors[#lines] = color
        end
    end
    return lines, colors
end

function UI.historyPanel(parent, slot, history, format, clear, filterLabel, copyLabel, clearLabel)
    local search = UI.addTextboxOption(parent, filterLabel, "Search…", function() end)
    local status = UI.addInfoRowOption(parent, "Results", "")
    local feed = UI.addScrollFeedOption(parent, 174)
    local queued, reset, destroyed = false, false, false
    local function redraw()
        queued = false
        if destroyed or not State.uiRunning then return end
        local logs = history()
        local lines, colors = UI.historyLines(logs, search.Box.Text, format)
        status:SetValue(string.format("%d / %d", #lines, #logs))
        if #lines == 0 then lines[1] = #logs == 0 and "No entries yet" or "No matches" end
        feed:Replace(lines, colors, reset)
        reset = false
    end
    function feed:AddEntry()
        if queued or destroyed then return end
        queued = true
        task.delay(0.1, redraw)
    end
    function feed:Clear()
        reset = true
        self:AddEntry()
    end
    State[slot] = feed
    feed.Row.Destroying:Connect(function()
        destroyed = true
        if State[slot] == feed then State[slot] = nil end
    end)
    search.Box:GetPropertyChangedSignal("Text"):Connect(function() feed:Clear() end)
    if slot == "activeConsoleFeed" then
        UI.addButtonOption(parent, "Export filtered log", function()
            local lines = UI.historyLines(history(), search.Box.Text, format)
            if #lines == 0 then UI.showToast("No matches", PALETTE.TextMuted); return end
            local file = "NexOs-console-" .. os.date("%Y%m%d-%H%M%S") .. ".txt"
            local ok, result = pcall(writefile, file, table.concat(lines, "\n"))
            UI.showToast(ok and result ~= false and ("Saved " .. file) or "Export unavailable", PALETTE.TextPrimary)
        end)
    end
    UI.addButtonOption(parent, copyLabel, function()
        local lines = UI.historyLines(history(), search.Box.Text, format)
        if #lines == 0 then VH.Utils.notify("No entries to copy", PALETTE.TextMuted); return end
        local write = setclipboard or writeclipboard or toclipboard
        local ok, result = pcall(function() return write(table.concat(lines, "\n")) end)
        if ok and result ~= false then
            VH.Utils.notify("Copied " .. #lines .. " entries", Color3.fromRGB(50, 195, 75))
        else
            VH.Utils.notify("Clipboard unavailable", Color3.fromRGB(235, 100, 105))
        end
    end)
    UI.addButtonOption(parent, clearLabel, function()
        clear()
        feed:Clear()
    end)
    redraw()
    return feed
end

-- ============================================================================
-- CATEGORY WINDOWS (CLASSIC V4.9 LOOK + SHARP BOTTOM-RIGHT EDGE + SCROLL)
-- ============================================================================
UI.getOrCreateWindow = function(catName, defaultX, defaultY)
    if UI.windows[catName] and UI.windows[catName].Frame and UI.windows[catName].Frame.Parent then
        return UI.windows[catName]
    end

    local win = Instance.new("Frame")
    UI.capturePanel(win)
    win.Name = "CatWin_" .. catName
    win.Size = UDim2.new(0, 180, 0, 22)
    win.Position = UDim2.new(0, defaultX or 20, 0, defaultY or 95)
    win.BackgroundTransparency = 1
    win.BorderSizePixel = 0
    win.ClipsDescendants = true
    win.Parent = mainUIContainer

    local header = Instance.new("TextButton")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 22)
    header.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or Color3.fromRGB(255, 255, 255)
    header.BorderSizePixel = 0; header.AutoButtonColor = false; header.Text = ""; header.ClipsDescendants = true
    header.ZIndex = 2; header.Parent = win
    table.insert(themeHeaders, header)
    addHeaderGradient(header)
    local headerCorner = Instance.new("UICorner"); headerCorner.CornerRadius = UDim.new(0, 6); headerCorner.Parent = header

    local fillL = Instance.new("Frame")
    fillL.Name = "FillL"; fillL.Size = UDim2.new(0, 6, 0, 6); fillL.Position = UDim2.new(0, 0, 1, -6)
    fillL.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
    fillL.BorderSizePixel = 0; fillL.ZIndex = 1; fillL.Parent = header
    table.insert(themeLeftCornerFills, fillL)

    local rightFillCol = (State.S.ThemeGradientStyle == "Solid Color" or State.S.ThemeGradientStyle == "Glow Accent") and State.currentThemeColor or State.currentThemeGradientColor
    local fillR = Instance.new("Frame")
    fillR.Name = "FillR"; fillR.Size = UDim2.new(0, 6, 0, 6); fillR.Position = UDim2.new(1, -6, 1, -6)
    fillR.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or rightFillCol
    fillR.BorderSizePixel = 0; fillR.ZIndex = 1; fillR.Parent = header
    table.insert(themeRightCornerFills, fillR)

    local titleLbl = Instance.new("TextLabel")
    local catIconId = LUCIDE_ICONS[catName]
    if catIconId then
        local catIcon = Instance.new("ImageLabel")
        catIcon.Name = "CatIcon"
        catIcon.Size = UDim2.new(0, 11, 0, 11)
        catIcon.Position = UDim2.new(0, 6, 0.5, -5.5)
        catIcon.BackgroundTransparency = 1
        catIcon.Image = catIconId
        catIcon.ScaleType = Enum.ScaleType.Fit
        catIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
        catIcon.ZIndex = 5
        catIcon.Parent = header
        titleLbl.Size = UDim2.new(1, -40, 1, 0); titleLbl.Position = UDim2.new(0, 21, 0, 0)
    else
        titleLbl.Size = UDim2.new(1, -26, 1, 0); titleLbl.Position = UDim2.new(0, 8, 0, 0)
    end
    titleLbl:SetAttribute("BaseX", titleLbl.Position.X.Offset)
    titleLbl.ZIndex = 5
    titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 10
    titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255); titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    bindTr(titleLbl, "Text", catName); titleLbl.Parent = header

    local collapseBtn = Instance.new("TextLabel")
    collapseBtn.Size = UDim2.new(0, 20, 0, 22); collapseBtn.Position = UDim2.new(1, -20, 0, 0); collapseBtn.ZIndex = 5
    collapseBtn.BackgroundTransparency = 1; collapseBtn.Font = Enum.Font.GothamBold; collapseBtn.TextSize = 10
    collapseBtn.TextColor3 = Color3.new(1, 1, 1)
    collapseBtn.Text = "−"
    collapseBtn.TextSize = 10
    collapseBtn.Parent = header
    local function fold(collapsed)
        collapseBtn.Text = collapsed and "+" or "−"
        collapseBtn.TextTransparency = 0.5
        playTween(collapseBtn, 0.15, {TextTransparency = 0})
    end

    -- Asymmetric body: rounded bottom-left, sharp 90° bottom-right with white corner tips
    local bodyFrame = Instance.new("Frame")
    bodyFrame.Name = "Body"
    bodyFrame.Size = UDim2.new(1, 0, 1, -22)
    bodyFrame.Position = UDim2.new(0, 0, 0, 22)
    bodyFrame.BackgroundTransparency = 1
    bodyFrame.BorderSizePixel = 0
    bodyFrame.ClipsDescendants = true
    bodyFrame.Parent = win

    local bodyBgCol = Color3.fromRGB(14, 14, 18)
    local topPanelFill = Instance.new("Frame")
    topPanelFill.Name = "TopPanelFill"
    topPanelFill.Size = UDim2.new(1, 0, 1, -6)
    topPanelFill.Position = UDim2.new(0, 0, 0, 0)
    topPanelFill.BackgroundColor3 = bodyBgCol
    topPanelFill.BorderSizePixel = 0
    topPanelFill.ZIndex = 1
    topPanelFill.Parent = bodyFrame
    registerTransparencyTarget(topPanelFill, 0.05, 0.32)

    local bottomLeftWrap = Instance.new("Frame")
    bottomLeftWrap.Name = "BottomLeftWrap"
    bottomLeftWrap.Size = UDim2.new(0.5, 0, 0, 6)
    bottomLeftWrap.Position = UDim2.new(0, 0, 1, -6)
    bottomLeftWrap.BackgroundTransparency = 1
    bottomLeftWrap.BorderSizePixel = 0
    bottomLeftWrap.ClipsDescendants = true
    bottomLeftWrap.ZIndex = 1
    bottomLeftWrap.Parent = bodyFrame

    local bottomLeftRound = Instance.new("Frame")
    bottomLeftRound.Name = "BottomLeftRound"
    bottomLeftRound.Size = UDim2.new(1, 6, 0, 12)
    bottomLeftRound.Position = UDim2.new(0, 0, 0, -6)
    bottomLeftRound.BackgroundColor3 = bodyBgCol
    bottomLeftRound.BorderSizePixel = 0
    bottomLeftRound.ZIndex = 1
    bottomLeftRound.Parent = bottomLeftWrap
    local blCorner = Instance.new("UICorner"); blCorner.CornerRadius = UDim.new(0, 6); blCorner.Parent = bottomLeftRound
    registerTransparencyTarget(bottomLeftRound, 0.05, 0.32)

    local bottomRightSquare = Instance.new("Frame")
    bottomRightSquare.Name = "BottomRightSquare"
    bottomRightSquare.Size = UDim2.new(0.5, 0, 0, 6)
    bottomRightSquare.Position = UDim2.new(0.5, 0, 1, -6)
    bottomRightSquare.BackgroundColor3 = bodyBgCol
    bottomRightSquare.BorderSizePixel = 0
    bottomRightSquare.ZIndex = 1
    bottomRightSquare.Parent = bodyFrame
    registerTransparencyTarget(bottomRightSquare, 0.05, 0.32)

    -- Pure white sharp L-tip ONLY at bottom-right corner
    local sharpEdgeH = Instance.new("Frame")
    sharpEdgeH.Name = "SharpEdgeH"
    sharpEdgeH.Size = UDim2.new(0, 12, 0, 2)
    sharpEdgeH.AnchorPoint = Vector2.new(1, 1)
    sharpEdgeH.Position = UDim2.new(1, 0, 1, 0)
    sharpEdgeH.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sharpEdgeH.BackgroundTransparency = 0
    sharpEdgeH.BorderSizePixel = 0
    sharpEdgeH.ZIndex = 9
    sharpEdgeH.Parent = bodyFrame

    local sharpEdgeV = Instance.new("Frame")
    sharpEdgeV.Name = "SharpEdgeV"
    sharpEdgeV.Size = UDim2.new(0, 2, 0, 12)
    sharpEdgeV.AnchorPoint = Vector2.new(1, 1)
    sharpEdgeV.Position = UDim2.new(1, 0, 1, 0)
    sharpEdgeV.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sharpEdgeV.BackgroundTransparency = 0
    sharpEdgeV.BorderSizePixel = 0
    sharpEdgeV.ZIndex = 9
    sharpEdgeV.Parent = bodyFrame

    if UI._attachCarbonBg then
        local colCarbon = UI._attachCarbonBg(bodyFrame, 2, 0.04, 0.26, 0)
        if colCarbon then colCarbon.Size = UDim2.new(1, 0, 1, -4) end
    end

    -- Minimalist aesthetic corner micro-particle emitter at SharpEdge
    task.spawn(function()
        while bodyFrame and bodyFrame.Parent do
            task.wait(0.55 + math.random() * 0.65)
            if State.uiRunning and State.uiVisible and State.S.UIAnimations ~= false and win.Visible and bodyFrame.Visible then
                local p = Instance.new("Frame")
                p.Size = UDim2.new(0, 2, 0, 2)
                p.AnchorPoint = Vector2.new(0.5, 0.5)
                p.Position = UDim2.new(1, -math.random(2, 7), 1, -math.random(2, 5))
                p.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                p.BackgroundTransparency = 0.25
                p.BorderSizePixel = 0
                p.ZIndex = 10
                p.Parent = bodyFrame
                local dx = -math.random(6, 13)
                local dy = -math.random(9, 17)
                playTween(p, 0.65, {
                    Position = UDim2.new(1, dx, 1, dy),
                    BackgroundTransparency = 1
                }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
                task.delay(0.68, function()
                    if p and p.Parent then p:Destroy() end
                end)
            end
        end
    end)

    local list = Instance.new("ScrollingFrame")
    list.Name = "List"
    list.Size = UDim2.new(1, 0, 1, -4)
    list.Position = UDim2.new(0, 0, 0, 0)
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.ZIndex = 3
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.Parent = bodyFrame
    local refreshList = styleScrollBar(list, 3)

    local listPadding = Instance.new("UIPadding")
    listPadding.PaddingTop = UDim.new(0, 2); listPadding.PaddingBottom = UDim.new(0, 0)
    listPadding.PaddingLeft = UDim.new(0, 0); listPadding.PaddingRight = UDim.new(0, 0)
    listPadding.Parent = list

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.Name
    listLayout.Parent = list

    local winData = {
        Frame = win, Body = bodyFrame, Header = header, TitleLabel = titleLbl, List = list,
        Layout = listLayout, FillL = fillL, FillR = fillR,
        Collapsed = false, UserDragged = false,
        MaxWindowHeight = 900, ColumnWidth = 180
    }

    local function computeDesiredWinHeight()
        local headerH = 22
        if winData.Collapsed then return headerH end
        local listExtraH = 6 -- 2px PaddingTop + 4px bottom margin for list (1,-4), matches canvas height 1:1
        local totalH = listExtraH
        local visCount = 0
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("Frame") and child.Visible and child.Name:sub(1, 4) == "Mod_" then
                visCount = visCount + 1
                totalH = totalH + child.Size.Y.Offset
            end
        end
        if visCount > 1 then
            totalH = totalH + (visCount - 1) * listLayout.Padding.Offset
        elseif visCount == 0 then
            totalH = 0
        end
        if visCount > 0 then
            local scale = math.max(0.5, getUIScale())
            local contentPx = math.ceil((listLayout.AbsoluteContentSize.Y or 0) / scale) + listExtraH
            totalH = math.max(totalH, contentPx)
        end
        local maxH = winData.MaxWindowHeight or 900
        return math.clamp(headerH + totalH, headerH, maxH)
    end

    local function syncHeight(animate, measuredHeight)
        local targetW = winData.ColumnWidth or 180
        local targetH = measuredHeight or computeDesiredWinHeight()
        if winData.Collapsed then
            list:SetAttribute("SuppressScrollBar", true)
            refreshList()
            if animate and State.S.UIAnimations ~= false then
                local tw = playTween(win, 0.16, {Size = UDim2.new(0, targetW, 0, 22)}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                if tw then
                    tw.Completed:Connect(function()
                        if winData.Collapsed then
                            bodyFrame.Visible = false; fillL.Visible = false; fillR.Visible = false
                        end
                    end)
                end
            else
                cancelTween(win)
                bodyFrame.Visible = false; fillL.Visible = false; fillR.Visible = false
                win.Size = UDim2.new(0, targetW, 0, 22)
            end
        else
            bodyFrame.Visible = true; fillL.Visible = true; fillR.Visible = true
            if animate and State.S.UIAnimations ~= false then
                list:SetAttribute("SuppressScrollBar", true)
                refreshList()
                local tw = playTween(win, 0.20, {Size = UDim2.new(0, targetW, 0, targetH)}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                if tw then
                    tw.Completed:Connect(function()
                        if not winData.Collapsed then
                            list:SetAttribute("SuppressScrollBar", false)
                            refreshList()
                            if winData.UserDragged then clampFrameToViewport(win, true) end
                        end
                    end)
                else
                    list:SetAttribute("SuppressScrollBar", false)
                    refreshList()
                    if winData.UserDragged then clampFrameToViewport(win, false) end
                end
            else
                cancelTween(win)
                win.Size = UDim2.new(0, targetW, 0, targetH)
                list:SetAttribute("SuppressScrollBar", false)
                task.defer(refreshList)
                if winData.UserDragged then clampFrameToViewport(win, false) end
            end
        end
    end
    winData.SyncHeight = syncHeight
    winData.ComputeDesiredHeight = computeDesiredWinHeight

    local heightQueued = false
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if heightQueued or winData.Collapsed or not State.uiVisible then return end
        heightQueued = true
        task.defer(function()
            heightQueued = false
            if not win.Parent or winData.Collapsed or not State.uiVisible then return end
            local height = computeDesiredWinHeight()
            if win.Size.Y.Offset ~= height then syncHeight(false, height) end
        end)
    end)

    makeDraggable(win, header, function()
        winData.UserDragged = true
    end)

    header.MouseButton1Click:Connect(function()
        UI.playSound("click")
        winData.Collapsed = not winData.Collapsed
        fold(winData.Collapsed)
        syncHeight(true)
    end)

    winData.SetCollapsed = function(isCol)
        local targetCol = (isCol == true)
        if winData.Collapsed ~= targetCol then
            winData.Collapsed = targetCol
            fold(targetCol)
            syncHeight(true)
        end
    end

    UI.windows[catName] = winData
    if UI.relayoutCategoryWindows then task.defer(UI.relayoutCategoryWindows) end
    return winData
end

-- ============================================================================
-- FLOATING WINDOWS (FOR COMPLEX MODULES LIKE CHATHUB / VCBOOSTER / CHATEDIT)
-- ============================================================================
-- Refit paged windows after scale changes, rotation, or a change of tab.
UI.fitOptionsWindow = function(win)
    local pageHeight = win:GetAttribute("FitPageHeight")
    if not pageHeight or not win.Parent or win:GetAttribute("Folded") then return end
    local scale, vp = getUIScale(), getViewportSize()
    local top = cachedTopBarY + cachedTopBarH + 8
    local w, h = vp.X / scale, vp.Y / scale
    local width = math.min(win:GetAttribute("PreferredWidth") or 366, math.max(160, w - 16))
    local height = math.min(pageHeight + 22 + 12, math.max(80, h - top - 10))
    local pos = win.Position
    win.Size = UDim2.fromOffset(width, height)
    win.Position = UDim2.fromOffset(math.clamp(pos.X.Offset, 8, math.max(8, w - width - 8)),
        math.clamp(pos.Y.Offset, top, math.max(top, h - height - 10)))
    win:SetAttribute("BaseHeight", height)
    win:SetAttribute("BaseWidth", width)
end

UI.createFloatingWindow = function(title, width, height, defaultX, defaultY)
    local vp = getViewportSize()
    local s = getUIScale()
    local virtW, virtH = vp.X / s, vp.Y / s
    local clampedW = math.min(width, math.max(200, virtW - 24))
    local clampedH = math.min(height, math.max(150, virtH - cachedTopBarY - cachedTopBarH - 30))
    local clampedX = math.clamp(defaultX or 60, 12, math.max(12, virtW - clampedW - 12))
    local clampedY = math.clamp(defaultY or (cachedTopBarY + cachedTopBarH + 16), cachedTopBarY + cachedTopBarH + 8, math.max(cachedTopBarY + cachedTopBarH + 8, virtH - clampedH - 12))

    local win = Instance.new("Frame")
    UI.capturePanel(win)
    win.Size = UDim2.new(0, clampedW, 0, clampedH)
    win.Position = UDim2.new(0, clampedX, 0, clampedY)
    win.BackgroundColor3 = PALETTE.BgPanel; win.BorderSizePixel = 0; win.ClipsDescendants = true; win.Visible = false
    win.ZIndex = 12; win.Parent = mainUIContainer
    win:SetAttribute("CustomFixedSize", true)
    win:SetAttribute("BaseWidth", clampedW)
    win:SetAttribute("BaseHeight", clampedH)
    local winCorner = Instance.new("UICorner"); winCorner.CornerRadius = UDim.new(0, 6); winCorner.Parent = win

    local animScale = Instance.new("UIScale"); animScale.Name = "AnimScale"; animScale.Scale = 1; animScale.Parent = win

    local header = Instance.new("TextButton")
    header.Name = "Header"; header.Size = UDim2.new(1, 0, 0, 22)
    header.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or Color3.fromRGB(255, 255, 255)
    header.BorderSizePixel = 0; header.AutoButtonColor = false; header.Text = ""; header.ClipsDescendants = true
    header.ZIndex = 14; header.Parent = win
    table.insert(themeHeaders, header); addHeaderGradient(header)
    local headerCorner = Instance.new("UICorner"); headerCorner.CornerRadius = UDim.new(0, 6); headerCorner.Parent = header

    local fillL = Instance.new("Frame"); fillL.Size = UDim2.new(0, 6, 0, 6); fillL.Position = UDim2.new(0, 0, 1, -6)
    fillL.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
    fillL.BorderSizePixel = 0; fillL.ZIndex = 13; fillL.Parent = header; table.insert(themeLeftCornerFills, fillL)

    local rightFillCol = (State.S.ThemeGradientStyle == "Solid Color" or State.S.ThemeGradientStyle == "Glow Accent") and State.currentThemeColor or State.currentThemeGradientColor
    local fillR = Instance.new("Frame"); fillR.Size = UDim2.new(0, 6, 0, 6); fillR.Position = UDim2.new(1, -6, 1, -6)
    fillR.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or rightFillCol
    fillR.BorderSizePixel = 0; fillR.ZIndex = 13; fillR.Parent = header; table.insert(themeRightCornerFills, fillR)

    local titleLbl = Instance.new("TextLabel"); titleLbl.Size = UDim2.new(1, -48, 1, 0); titleLbl.Position = UDim2.new(0, 8, 0, 0); titleLbl.ZIndex = 15
    titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 10; titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left; titleLbl.Text = title; titleLbl.Parent = header

    local collapsed = false
    local baseHeight = clampedH
    local collapseBtn = Instance.new("TextButton"); collapseBtn.Size = UDim2.new(0, 22, 0, 22); collapseBtn.Position = UDim2.new(1, -44, 0, 0); collapseBtn.ZIndex = 15
    collapseBtn.BackgroundTransparency = 1; collapseBtn.AutoButtonColor = false; collapseBtn.Font = Enum.Font.GothamBold; collapseBtn.TextSize = 10
    collapseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); collapseBtn.Text = "-"; collapseBtn.Parent = header

    local closeBtn = Instance.new("TextButton"); closeBtn.Size = UDim2.new(0, 22, 0, 22); closeBtn.Position = UDim2.new(1, -22, 0, 0); closeBtn.ZIndex = 15
    closeBtn.BackgroundTransparency = 1; closeBtn.AutoButtonColor = false; closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 10
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255); closeBtn.Text = "X"; closeBtn.Parent = header

    closeBtn.MouseButton1Click:Connect(function()
        UI.playSound("close")
        win:SetAttribute("UserOpen", false)
        if State.S.UIAnimations ~= false then
            local tw = playTween(animScale, 0.15, {Scale = 0.90}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            if tw then
                tw.Completed:Connect(function()
                    if not win:GetAttribute("UserOpen") then win.Visible = false; animScale.Scale = 1 end
                end)
            else
                win.Visible = false; animScale.Scale = 1
            end
        else
            win.Visible = false; animScale.Scale = 1
        end
    end)

    if State.S.ThemeColor == "Galaxy" then initGalaxyBackground() end

    if UI._attachCarbonBg then
        UI._attachCarbonBg(win, 12, 0.02, 0.24, 22)
    end

    local content = Instance.new("ScrollingFrame")
    content.Name = "content"; content.Size = UDim2.new(1, 0, 1, -22); content.Position = UDim2.new(0, 0, 0, 22)
    content.BackgroundColor3 = PALETTE.BgPanel; content.BackgroundTransparency = 1; content.BorderSizePixel = 0
    content.ZIndex = 14
    content.CanvasSize = UDim2.new(0, 0, 0, 0); content.AutomaticCanvasSize = Enum.AutomaticSize.Y; content.Parent = win
    content:SetAttribute("UseCardSurface", true)
    styleScrollBar(content, 3)
    local listLayout = Instance.new("UIListLayout"); listLayout.Padding = UDim.new(0, 4); listLayout.Parent = content
    local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 5); pad.PaddingBottom = UDim.new(0, 5); pad.PaddingLeft = UDim.new(0, 5); pad.PaddingRight = UDim.new(0, 7); pad.Parent = content
    local stroke = Instance.new("UIStroke"); stroke.Color = PALETTE.Border; stroke.Thickness = 1.2; stroke.Parent = win

    local resizeHandle = createCornerResizeGrip(win, 16)

    collapseBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        collapsed = not collapsed
        win:SetAttribute("Folded", collapsed)
        if collapsed then
            baseHeight = win.Size.Y.Offset
            collapseBtn.Text = "+"
            local tw = playTween(win, 0.16, {Size = UDim2.new(0, win.Size.X.Offset, 0, 22)}, Enum.EasingStyle.Quad)
            if tw then
                tw.Completed:Connect(function()
                    if collapsed then content.Visible = false; fillL.Visible = false; fillR.Visible = false; resizeHandle.Visible = false end
                end)
            else
                content.Visible = false; fillL.Visible = false; fillR.Visible = false; resizeHandle.Visible = false
                win.Size = UDim2.new(0, win.Size.X.Offset, 0, 22)
            end
        else
            content.Visible = true; fillL.Visible = true; fillR.Visible = true; resizeHandle.Visible = true
            collapseBtn.Text = "-"
            if win:GetAttribute("FitPageHeight") then
                cancelTween(win)
                UI.fitOptionsWindow(win)
            else
                playTween(win, 0.2, {Size = UDim2.new(0, win.Size.X.Offset, 0, baseHeight)}, Enum.EasingStyle.Quint)
            end
        end
    end)

    makeDraggable(win, header)
    table.insert(UI.floatingWindows, win)
    return win, content
end

-- ============================================================================
-- MODULE REGISTRATION
-- ============================================================================
UI.registerModule = function(catName, name, defaultX, defaultY, isToggle, defaultState, callback, populateOptionsFunc, useSeparateWindow, winWidth, winHeight)
    local win = UI.getOrCreateWindow(catName, defaultX, defaultY)
    local oldContainer = win.List:FindFirstChild("Mod_" .. name)
    if oldContainer then pcall(function() oldContainer:Destroy() end) end

    local btnH = isMobileDevice() and 30 or 20
    local container = Instance.new("Frame")
    container.Name = "Mod_" .. name
    container.Size = UDim2.new(1, 0, 0, btnH)
    container.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.ClipsDescendants = true
    container.Parent = win.List

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, btnH)
    btn.BackgroundColor3 = isClassicOpaque() and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(30, 30, 34)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.ZIndex = 4
    btn.Parent = container
    local rowGrad = Instance.new("UIGradient")
    rowGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 195, 210))
    })
    rowGrad.Rotation = 90
    rowGrad.Parent = btn
    local function paintEdge(focused)
        playTween(rowGrad, 0.15, {Offset = Vector2.new(0, focused and 0.38 or 0)})
    end
    btn.SelectionGained:Connect(function() paintEdge(true) end)
    btn.SelectionLost:Connect(function() paintEdge(false) end)

    local modInfo = (moduleStatusInfo and moduleStatusInfo[name:lower()])
    local isPatched = (modInfo ~= nil)
    btn.BackgroundTransparency = getModuleRowBaseTrans(isPatched, false)
    local inactiveColor = UI.pausedLabelColor(name) or Color3.fromRGB(200, 200, 200)
    if isPatched then inactiveColor = modInfo.color or Color3.fromRGB(235, 75, 75)
    elseif name == "UI Name Spoof" then inactiveColor = Color3.fromRGB(255, 180, 100)
    elseif name:lower() == "hat drop" then inactiveColor = Color3.fromRGB(240, 200, 50) end

    local initOn = (isToggle and defaultState == true)
    local activeBar = Instance.new("Frame")
    activeBar.Name = "ActiveBar"
    activeBar.Size = initOn and UDim2.new(0, 3, 0, 12) or UDim2.new(0, 3, 0, 2)
    activeBar.Position = initOn and UDim2.new(0, 4, 0.5, -6) or UDim2.new(0, 4, 0.5, -1)
    activeBar.BackgroundColor3 = (isPatched and (modInfo.color or Color3.fromRGB(235, 75, 75))) or Color3.fromRGB(100, 240, 100)
    activeBar.BackgroundTransparency = initOn and 0 or 1
    activeBar.BorderSizePixel = 0
    activeBar.ZIndex = 6
    activeBar.Parent = btn
    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = activeBar

    local hasGear = type(populateOptionsFunc) == "function"
    local rightPadOff = hasGear and -34 or -10
    local rightPadOn  = hasGear and -39 or -15
    local modTextLabel = Instance.new("TextLabel")
    modTextLabel.Name = "ModTextLabel"
    modTextLabel.Size = initOn and UDim2.new(1, rightPadOn, 1, 0) or UDim2.new(1, rightPadOff, 1, 0)
    modTextLabel.Position = initOn and UDim2.new(0, 11, 0, 0) or UDim2.new(0, 6, 0, 0)
    modTextLabel.BackgroundTransparency = 1
    modTextLabel.Font = Enum.Font.Gotham
    modTextLabel.TextSize = isMobileDevice() and 11 or 9.5
    modTextLabel.TextColor3 = initOn and ((isPatched and (modInfo.color or Color3.fromRGB(235, 75, 75))) or Color3.fromRGB(100, 240, 100)) or inactiveColor
    if isPatched then modTextLabel.TextTransparency = 0.25 end
    modTextLabel.TextXAlignment = Enum.TextXAlignment.Left
    modTextLabel.TextTruncate = Enum.TextTruncate.AtEnd
    bindTr(modTextLabel, "Text", name)
    modTextLabel.ZIndex = 5
    modTextLabel.Parent = btn
    btn.TextColor3 = modTextLabel.TextColor3

    UI.moduleCategories[name] = catName
    UI.moduleContainers[name] = container
    UI.moduleLabels[name] = modTextLabel
    UI.moduleButtonsRaw[name] = btn
    local active = defaultState

    local drawer = nil
    local floatingWin = nil
    local gear = nil
    local targetDrawerH = 0
    local updateBrokenRowSize = nil

    local function isMenuOpenedNow()
        if useSeparateWindow then
            return floatingWin ~= nil and floatingWin.Visible and (floatingWin:GetAttribute("UserOpen") == true)
        end
        return drawer ~= nil and drawer.Visible
    end

    local function updateColor()
        local curInact = UI.pausedLabelColor(name) or Color3.fromRGB(200, 200, 200)
        if isPatched then
            curInact = modInfo.color or Color3.fromRGB(235, 75, 75)
            modTextLabel.TextTransparency = 0.25
        elseif name == "UI Name Spoof" then
            curInact = Color3.fromRGB(255, 180, 100)
            modTextLabel.TextTransparency = 0
        elseif name:lower() == "hat drop" then
            curInact = Color3.fromRGB(240, 200, 50)
            modTextLabel.TextTransparency = 0
        else
            modTextLabel.TextTransparency = 0
        end
        local on = (isToggle and active == true)
        local barCol = (isPatched and (modInfo.color or Color3.fromRGB(235, 75, 75))) or Color3.fromRGB(100, 240, 100)
        local c = on and barCol or curInact
        btn.TextColor3 = c
        activeBar.Visible = true
        activeBar.BackgroundColor3 = barCol
        playTween(activeBar, 0.14, {
            BackgroundTransparency = on and 0 or 1,
            Size = on and UDim2.new(0, 3, 0, 12) or UDim2.new(0, 3, 0, 2),
            Position = on and UDim2.new(0, 4, 0.5, -6) or UDim2.new(0, 4, 0.5, -1)
        }, Enum.EasingStyle.Quad)
        playTween(modTextLabel, 0.14, {
            TextColor3 = c,
            Position = on and UDim2.new(0, 11, 0, 0) or UDim2.new(0, 6, 0, 0),
            Size = on and UDim2.new(1, rightPadOn, 1, 0) or UDim2.new(1, rightPadOff, 1, 0)
        }, Enum.EasingStyle.Quad)
        if not isMenuOpenedNow() then
            playTween(btn, 0.14, {
                BackgroundColor3 = isClassicOpaque() and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(30, 30, 34),
                BackgroundTransparency = getModuleRowBaseTrans(isPatched, false)
            }, Enum.EasingStyle.Quad)
        end
        task.defer(UI.updateHUDArrayList)
    end

    local function updateBg()
        local isOpened = isMenuOpenedNow()
        if gear then
            gear.Text = isOpened and "−" or "•"
            playTween(gear, 0.16, {
                TextColor3 = isOpened and State.currentThemeColor or PALETTE.TextDim
            })
        end
        if isOpened then
            playTween(btn, 0.14, {BackgroundColor3 = Color3.fromRGB(32, 33, 42), BackgroundTransparency = 0}, Enum.EasingStyle.Quad)
            container.BackgroundColor3 = PALETTE.BgSurface
            container.BackgroundTransparency = isClassicOpaque() and 0.02 or 0.10
        else
            playTween(btn, 0.14, {
                BackgroundColor3 = isClassicOpaque() and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(30, 30, 34),
                BackgroundTransparency = getModuleRowBaseTrans(isPatched, false)
            }, Enum.EasingStyle.Quad)
            container.BackgroundTransparency = 1
        end
    end

    btn.MouseEnter:Connect(function()
        paintEdge(true)
        if not isMenuOpenedNow() then
            playTween(btn, 0.10, {
                BackgroundColor3 = PALETTE.BgHover:Lerp(State.currentThemeColor, 0.12),
                BackgroundTransparency = getModuleRowBaseTrans(isPatched, true)
            }, Enum.EasingStyle.Quad)
        end
    end)
    btn.MouseLeave:Connect(function() paintEdge(false); updateBg() end)

    local function calculateDrawerHeight()
        if not drawer then return 0 end
        if updateBrokenRowSize then pcall(updateBrokenRowSize) end
        local host = drawer:FindFirstChild("DrawerInner") or drawer
        local layout = host:FindFirstChildOfClass("UIListLayout")
        local scale = math.max(0.5, getUIScale())
        local contentH, count = 0, 0
        for _, ch in ipairs(host:GetChildren()) do
            if ch:IsA("GuiObject") and ch.Visible and ch.Name ~= "CarbonBg" then
                local chH = ch.Size.Y.Offset
                if ch.AutomaticSize == Enum.AutomaticSize.Y or ch.AutomaticSize == Enum.AutomaticSize.XY then
                    local absH = math.ceil((ch.AbsoluteSize.Y or 0) / scale)
                    if absH > chH then chH = absH end
                    for _, sub in ipairs(ch:GetChildren()) do
                        if sub:IsA("TextLabel") then
                            local tb = math.ceil((sub.TextBounds.Y or 0) / scale) + 6
                            if tb > chH then chH = tb end
                        end
                    end
                end
                if chH <= 0 then chH = 20 end
                contentH = contentH + chH
                count = count + 1
            end
        end
        if count > 1 then contentH = contentH + (count - 1) * 2 end
        local fallbackH = (count > 0) and (contentH + 12) or 18
        if layout and layout.AbsoluteContentSize.Y > 0 then
            local layoutH = math.ceil(layout.AbsoluteContentSize.Y / scale) + 12
            return math.max(18, math.max(layoutH, fallbackH))
        end
        return math.max(18, fallbackH)
    end

    local function syncDrawerSize(animate)
        if not drawer then return end
        if drawer.Visible then
            local dh = calculateDrawerHeight()
            targetDrawerH = dh
            if animate and State.S.UIAnimations ~= false then
                container.ClipsDescendants = true
                playTween(drawer, 0.18, {Size = UDim2.new(1, 0, 0, dh)}, Enum.EasingStyle.Quint)
                local tw = playTween(container, 0.18, {Size = UDim2.new(1, 0, 0, btnH + dh)}, Enum.EasingStyle.Quint)
                if tw then
                    tw.Completed:Once(function(status)
                        if status ~= Enum.PlaybackState.Completed then return end
                        if drawer and drawer.Visible then
                            local finalH = calculateDrawerHeight()
                            if math.abs(finalH - drawer.Size.Y.Offset) > 1 then
                                targetDrawerH = finalH
                                drawer.Size = UDim2.new(1, 0, 0, finalH)
                                container.Size = UDim2.new(1, 0, 0, btnH + finalH)
                            end
                            container.ClipsDescendants = false
                            if win.SyncHeight then win.SyncHeight(true) end
                        end
                    end)
                end
            else
                cancelTween(drawer)
                cancelTween(container)
                drawer.Size = UDim2.new(1, 0, 0, dh)
                container.Size = UDim2.new(1, 0, 0, btnH + dh)
                container.ClipsDescendants = false
                if win.SyncHeight then win.SyncHeight(false) end
            end
        else
            targetDrawerH = 0
            if animate and State.S.UIAnimations ~= false then
                container.ClipsDescendants = true
                playTween(drawer, 0.15, {Size = UDim2.new(1, 0, 0, 0)}, Enum.EasingStyle.Quad)
                local tw = playTween(container, 0.15, {Size = UDim2.new(1, 0, 0, btnH)}, Enum.EasingStyle.Quad)
                if tw then
                    tw.Completed:Once(function(status)
                        if status ~= Enum.PlaybackState.Completed then return end
                        if drawer and not drawer.Visible then
                            if win.SyncHeight then win.SyncHeight(true) end
                        end
                    end)
                end
            else
                cancelTween(drawer)
                cancelTween(container)
                drawer.Size = UDim2.new(1, 0, 0, 0)
                container.Size = UDim2.new(1, 0, 0, btnH)
                if win.SyncHeight then win.SyncHeight(false) end
            end
        end
    end

    local function toggleMenu()
        if not hasGear then return end
        UI.playSound("click")
        if useSeparateWindow then
            if not floatingWin then
                local w = winWidth or 210; local h = winHeight or 200
                floatingWin, drawer = UI.createFloatingWindow(tr(name) .. " Options", w, h, win.Frame.Position.X.Offset + 190, win.Frame.Position.Y.Offset)
                floatingWin:GetPropertyChangedSignal("Visible"):Connect(updateBg)
                floatingWin:GetAttributeChangedSignal("UserOpen"):Connect(updateBg)
                if isPatched then
                    local brokenRow = Instance.new("Frame"); brokenRow.Size = UDim2.new(1, 0, 0, 0); brokenRow.AutomaticSize = Enum.AutomaticSize.Y; brokenRow.BackgroundTransparency = 1; brokenRow.Parent = drawer
                    local brokenLabel = Instance.new("TextLabel"); brokenLabel.Size = UDim2.new(1, -8, 0, 0); brokenLabel.Position = UDim2.new(0, 4, 0, 2); brokenLabel.AutomaticSize = Enum.AutomaticSize.Y
                    brokenLabel.BackgroundTransparency = 1; brokenLabel.Font = Enum.Font.GothamMedium; brokenLabel.TextSize = 9; brokenLabel.TextColor3 = modInfo.color or Color3.fromRGB(255, 95, 95)
                    brokenLabel.TextXAlignment = Enum.TextXAlignment.Left; brokenLabel.TextWrapped = true
                    brokenLabel.Text = "[" .. (modInfo.tag or "PATCHED") .. "] " .. (modInfo.reason or "Patched in some games.")
                    brokenLabel.Parent = brokenRow
                end
                if populateOptionsFunc then populateOptionsFunc(drawer) end
                if name == "Fun" then
                    -- Use rendered content height once, then respect manual resizing.
                    task.defer(function()
                        if not floatingWin.Parent then return end
                        local list = drawer:FindFirstChildOfClass("UIListLayout")
                        if not list or list.AbsoluteContentSize.Y <= 0 then return end
                        local anim = floatingWin:FindFirstChild("AnimScale")
                        local scale = getUIScale()
                        local needed = math.ceil(list.AbsoluteContentSize.Y / (scale * (anim and anim.Scale or 1))) + 36
                        local bottom = getViewportSize().Y / scale - 12
                        local top = cachedTopBarY + cachedTopBarH + 8
                        local target = math.min(math.max(h, needed), math.max(150, bottom - top))
                        local pos = floatingWin.Position
                        floatingWin.Size = UDim2.fromOffset(floatingWin.Size.X.Offset, target)
                        floatingWin.Position = UDim2.fromOffset(pos.X.Offset, math.max(top, math.min(pos.Y.Offset, bottom - target)))
                        floatingWin:SetAttribute("BaseHeight", target)
                    end)
                end
            end
            local nextVis = not isMenuOpenedNow()
            floatingWin:SetAttribute("UserOpen", nextVis)
            if nextVis then
                floatingWin.Visible = true
                local asc = floatingWin:FindFirstChild("AnimScale")
                if asc and State.S.UIAnimations ~= false then
                    asc.Scale = 0.92
                    playTween(asc, 0.18, {Scale = 1.0}, Enum.EasingStyle.Quint)
                end
            else
                local asc = floatingWin:FindFirstChild("AnimScale")
                if asc and State.S.UIAnimations ~= false then
                    local tw = playTween(asc, 0.14, {Scale = 0.92}, Enum.EasingStyle.Quad)
                    if tw then
                        tw.Completed:Once(function(status)
                            if status == Enum.PlaybackState.Completed and not floatingWin:GetAttribute("UserOpen") then floatingWin.Visible = false; asc.Scale = 1 end
                        end)
                    else
                        floatingWin.Visible = false
                    end
                else
                    floatingWin.Visible = false
                end
            end
            updateBg()
        else
            if not drawer then
                drawer = Instance.new("Frame")
                drawer.Name = "drawer"; drawer.Size = UDim2.new(1, 0, 0, 0); drawer.Position = UDim2.new(0, 0, 0, btnH)
                drawer.BackgroundColor3 = PALETTE.BgPanel; registerTransparencyTarget(drawer, 0.04, 0.25); drawer.BorderSizePixel = 0
                drawer.ClipsDescendants = true; drawer.Visible = false; drawer.ZIndex = 2; drawer.Parent = container
                if UI._attachCarbonBg then UI._attachCarbonBg(drawer, 1, 0.02, 0.24, 0) end
                local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(40, 40, 48); stroke.Thickness = 1; stroke.Parent = drawer

                local drawerInner = Instance.new("Frame")
                drawerInner.Name = "DrawerInner"
                drawerInner.Size = UDim2.fromScale(1, 1)
                drawerInner.BackgroundTransparency = 1
                drawerInner.BorderSizePixel = 0
                drawerInner.ZIndex = 3
                drawerInner.Parent = drawer

                local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 2); layout.Parent = drawerInner
                local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4); pad.PaddingLeft = UDim.new(0, 4); pad.PaddingRight = UDim.new(0, 4); pad.Parent = drawerInner
                if isPatched then
                    local brokenRow = Instance.new("Frame"); brokenRow.Size = UDim2.new(1, 0, 0, 26); brokenRow.BackgroundTransparency = 1; brokenRow.Parent = drawerInner
                    local brokenLabel = Instance.new("TextLabel"); brokenLabel.Size = UDim2.new(1, -8, 1, -4); brokenLabel.Position = UDim2.new(0, 4, 0, 2)
                    brokenLabel.BackgroundTransparency = 1; brokenLabel.Font = Enum.Font.GothamMedium; brokenLabel.TextSize = 9; brokenLabel.TextColor3 = modInfo.color or Color3.fromRGB(255, 95, 95)
                    brokenLabel.TextXAlignment = Enum.TextXAlignment.Left; brokenLabel.TextYAlignment = Enum.TextYAlignment.Top; brokenLabel.TextWrapped = true
                    brokenLabel.Text = "[" .. (modInfo.tag or "PATCHED") .. "] " .. (modInfo.reason or "Broken / Patched.")
                    brokenLabel.Parent = brokenRow
                    updateBrokenRowSize = function()
                        local oldH = brokenRow.Size.Y.Offset
                        local sc = math.max(0.5, getUIScale())
                        local innerW = (drawerInner.AbsoluteSize.X > 10) and (drawerInner.AbsoluteSize.X / sc) or (win.ColumnWidth or 180)
                        local availW = math.max(76, math.floor(innerW - 20))
                        local measuredH = 26
                        local ts = Services.TextService or game:GetService("TextService")
                        if ts then
                            local okTs, sz = pcall(function()
                                return ts:GetTextSize(brokenLabel.Text, brokenLabel.TextSize, (brokenLabel.Font and brokenLabel.Font == Enum.Font.Unknown) and Enum.Font.GothamBold or brokenLabel.Font, Vector2.new(availW, 2000))
                            end)
                            if okTs and sz and sz.Y > 0 then
                                measuredH = math.ceil(sz.Y) + 8
                            end
                        end
                        if brokenLabel.TextBounds.Y > 0 then
                            local padExtra = (brokenLabel.TextFits == false) and 10 or 6
                            local tbH = math.ceil(brokenLabel.TextBounds.Y / sc) + padExtra
                            if tbH > measuredH then measuredH = tbH end
                        end
                        brokenRow.Size = UDim2.new(1, 0, 0, measuredH)
                        return measuredH ~= oldH
                    end
                    updateBrokenRowSize()
                end
                if populateOptionsFunc then populateOptionsFunc(drawerInner) end
                layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if drawer and drawer.Visible then
                        local ndh = calculateDrawerHeight()
                        if math.abs(ndh - targetDrawerH) > 1 then
                            syncDrawerSize(activeTweens[drawer] ~= nil)
                        end
                    end
                end)
                drawerInner:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    if updateBrokenRowSize and drawer and drawer.Visible then
                        local changed = updateBrokenRowSize()
                        local ndh = calculateDrawerHeight()
                        if math.abs(ndh - targetDrawerH) > 1 then
                            syncDrawerSize(activeTweens[drawer] ~= nil)
                        elseif changed and win.SyncHeight then
                            win.SyncHeight(false)
                        end
                    end
                end)
            end
            drawer.Visible = not drawer.Visible
            syncDrawerSize(true)
            if drawer.Visible then
                task.defer(function()
                    if drawer and drawer.Visible then
                        local ndh = calculateDrawerHeight()
                        if math.abs(ndh - targetDrawerH) > 1 then
                            syncDrawerSize(activeTweens[drawer] ~= nil)
                        end
                    end
                end)
            end
            updateBg()
        end
    end

    local gearClicked = false
    if hasGear then
        gear = Instance.new("TextButton")
        gear.Size = UDim2.fromOffset(isMobileDevice() and 28 or 20, btnH)
        gear.AnchorPoint = Vector2.new(1, 0.5)
        gear.Position = UDim2.new(1, 0, 0.5, 0)
        gear.BackgroundTransparency = 1
        gear.Font = Enum.Font.GothamBold
        gear.TextSize = 11
        gear.TextColor3 = PALETTE.TextDim
        gear.Text = "•"
        gear.ZIndex = 6
        gear.Parent = btn
        gear.MouseButton1Click:Connect(function()
            gearClicked = true
            task.defer(function() gearClicked = false end)
            toggleMenu()
        end)
        gear.MouseEnter:Connect(function()
            playTween(gear, 0.12, {TextColor3 = State.currentThemeColor})
        end)
        gear.MouseLeave:Connect(updateBg)
        UI.moduleGears[name] = gear
    end

    local function openMenuOnly(focusInput)
        if not hasGear then return end
        if win and win.SetCollapsed and win.Collapsed then
            win.SetCollapsed(false)
        end
        local needOpen = hasGear and not isMenuOpenedNow()
        if needOpen then
            toggleMenu()
        end
        local waitDur = needOpen and 0.22 or 0.05
        task.delay(waitDur, function()
            if not State.uiRunning or not container.Parent then return end
            if hasGear and not isMenuOpenedNow() then return end
            pcall(function()
                if win and win.List and container and container.Parent then
                    local sc = math.max(0.5, getUIScale())
                    local relY = (container.AbsolutePosition.Y - win.List.AbsolutePosition.Y) / sc + win.List.CanvasPosition.Y
                    win.List.CanvasPosition = Vector2.new(0, math.max(0, relY - 8))
                end
            end)
            if focusInput ~= false then
                pcall(function()
                    local searchRoot = floatingWin or drawer
                    local tb = searchRoot and (searchRoot:FindFirstChildWhichIsA("TextBox", true))
                    if tb and tb.Parent then
                        tb:CaptureFocus()
                    end
                end)
            end
        end)
    end

    if hasGear then btn.MouseButton2Click:Connect(toggleMenu) end
    btn.MouseButton1Click:Connect(function()
        if gearClicked then gearClicked = false; return end
        if State.S.ModuleDisableMode then
            if catName == "Misc" and not HIDEABLE_MISC_MODULES[name] then
                UI.showToast("Cannot hide modules in the Misc tab!", Color3.fromRGB(218, 38, 38))
                return
            end
            UI.playSound("click")
            local nowDisabled = not UI.isModuleDisabled(name)
            UI.setModuleDisabled(name, nowDisabled)
            UI.showToast((nowDisabled and "Hidden module: " or "Restored module: ") .. name, nowDisabled and Color3.fromRGB(241, 196, 15) or Color3.fromRGB(46, 204, 113))
            return
        end

        if UI.isModuleDisabled(name) then
            UI.showToast("'" .. name .. "' is disabled in Module Manager", Color3.fromRGB(160, 160, 165))
            return
        end

        if isToggle then
            active = not active
            UI.playSound(active and "toggle_on" or "toggle_off")
            updateColor()
            if callback then callback(active) end
            if VH and VH.Config and VH.Config.scheduleTeleportSessionSave then
                VH.Config.scheduleTeleportSessionSave()
            end
        else
            UI.playSound("click")
            if callback then callback()
            elseif hasGear then toggleMenu() end
        end
    end)

    local itemObj = {
        Button = btn,
        TextLabel = modTextLabel,
        SetActive = function(val, forceCallback)
            if not isToggle and (val == false or not State.uiRunning or UI.isModuleDisabled(name)) then return end
            if isToggle and val == true and UI.isModuleDisabled(name) then return end
            if isToggle and (active ~= val or forceCallback == true) then
                active = val
                updateColor()
                if callback then callback(val) end
                if VH and VH.Config and VH.Config.scheduleTeleportSessionSave then
                    VH.Config.scheduleTeleportSessionSave()
                end
            elseif not isToggle then
                if callback then callback() end
            end
        end,
        IsActive = function() return isToggle and active end,
        -- External state notifications have already run the setting callback.
        SyncActive = function(value)
            if not isToggle or active == value then return end
            active = value
            updateColor()
        end,
        IsToggle = (isToggle == true),
        HasOptions = hasGear,
        ToggleMenu = toggleMenu,
        OpenOptions = openMenuOnly,
        IsMenuOpen = isMenuOpenedNow,
        HasBuiltTextbox = function()
            local searchRoot = floatingWin or drawer
            return searchRoot ~= nil and (searchRoot:FindFirstChildWhichIsA("TextBox", true) ~= nil)
        end,
        HasNonEmptyTextbox = function()
            local searchRoot = floatingWin or drawer
            if not searchRoot then return false end
            for _, d in ipairs(searchRoot:GetDescendants()) do
                if d:IsA("TextBox") and tostring(d.Text or "") ~= "" then
                    return true
                end
            end
            return false
        end
    }
    UI.moduleButtons[name] = itemObj
    task.defer(function()
        UI.updateModuleVisual(name)
        if win.SyncHeight then win.SyncHeight(false) end
    end)
    return itemObj
end

-- ============================================================================
-- TAB SWITCHING WITH SMOOTH SCALE/SLIDE TRANSITIONS
-- ============================================================================
local function animatePanelIn(panel)
    if not panel then return end
    panel.Visible = true
    local pScale = panel:FindFirstChild("PanelAnimScale")
    if not pScale then
        pScale = Instance.new("UIScale"); pScale.Name = "PanelAnimScale"; pScale.Scale = 1; pScale.Parent = panel
    end
    if State.S.UIAnimations ~= false then
        pScale.Scale = 0.94
        playTween(pScale, 0.20, {Scale = 1.0}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    else
        pScale.Scale = 1.0
    end
end

local function selectTab(tabName, silent)
    if activeTab ~= tabName and not silent then
        UI.playSound("tab")
    end
    activeTab = tabName
    updateTabButtonsVisual(not silent)
    UI.updateMenuBlur()

    if settingsPanel then
        settingsPanel.Visible = false
        settingsPanel:SetAttribute("WasVisibleBeforeHide", false)
    end
    if bindsPanel then
        bindsPanel.Visible = false
        bindsPanel:SetAttribute("WasVisibleBeforeHide", false)
    end
    if chatPanel and tabName ~= "(Chat)" and tabName ~= "Chat" then
        chatPanel.Visible = false
        chatPanel:SetAttribute("WasVisibleBeforeHide", false)
    end

    if tabName == "Modules" then
        if chatPanel then
            local showChat = (State.S.ChatHideOnModules == false)
            chatPanel.Visible = showChat
            chatPanel:SetAttribute("WasVisibleBeforeHide", showChat)
        end
        local query = (searchBox and searchBox.Text or ""):lower()
        local idx = 0
        for _, wData in pairs(UI.windows) do
            idx = idx + 1
            local hasVisibleModule, changed = false, false
            for _, child in ipairs(wData.List:GetChildren()) do
                if child:IsA("Frame") and child.Name:sub(1, 4) == "Mod_" then
                    local modName = child.Name:sub(5)
                    local isDisabled = UI.isModuleDisabled(modName)
                    local isSelectMode = (State.S.ModuleDisableMode == true)
                    local style = State.S.DisabledModuleStyle or "Greyish"
                    local hiddenByDisable = (isDisabled and style == "Invisible" and not isSelectMode)
                    local matches = (query == "") or (modName:lower():find(query, 1, true) ~= nil) or (tr(modName):lower():find(query, 1, true) ~= nil)
                    local showMod = matches and not hiddenByDisable
                    if child.Visible ~= showMod then
                        child.Visible = showMod
                        changed = true
                    end
                    if showMod then hasVisibleModule = true end
                end
            end
            local shouldShow = (query == "" or hasVisibleModule)
            local wasVisible = wData.Frame.Visible
            wData.Frame.Visible = shouldShow
            if wData.SyncHeight then wData.SyncHeight(false) end
            if shouldShow and not wasVisible and (not silent) and State.S.UIAnimations ~= false then
                local basePos = wData.Frame.Position
                wData.Frame.Position = UDim2.new(basePos.X.Scale, basePos.X.Offset, basePos.Y.Scale, basePos.Y.Offset + 10)
                playTween(wData.Frame, 0.18 + math.min(0.10, idx * 0.015), {Position = basePos}, Enum.EasingStyle.Quint)
            end
        end
        for _, win in ipairs(UI.floatingWindows) do
            if win:GetAttribute("UserOpen") == true then win.Visible = true end
        end
    elseif tabName == "Settings" then
        for _, wData in pairs(UI.windows) do wData.Frame.Visible = false end
        for _, win in ipairs(UI.floatingWindows) do win.Visible = false end
        centerPanelInViewport(settingsPanel)
        animatePanelIn(settingsPanel)
        if settingsPanel then settingsPanel:SetAttribute("WasVisibleBeforeHide", true) end
    elseif tabName == "(Chat)" or tabName == "Chat" then
        for _, wData in pairs(UI.windows) do wData.Frame.Visible = false end
        for _, win in ipairs(UI.floatingWindows) do win.Visible = false end
        if chatPanel then
            centerPanelInViewport(chatPanel)
            animatePanelIn(chatPanel)
            chatPanel:SetAttribute("WasVisibleBeforeHide", true)
            if UI.refreshChatPanelUsers then pcall(UI.refreshChatPanelUsers) end
        end
    elseif tabName == "Binds" then
        for _, wData in pairs(UI.windows) do wData.Frame.Visible = false end
        for _, win in ipairs(UI.floatingWindows) do win.Visible = false end
        if UI.ensureDynamicModuleBinds then pcall(UI.ensureDynamicModuleBinds) end
        centerPanelInViewport(bindsPanel)
        animatePanelIn(bindsPanel)
        if bindsPanel then bindsPanel:SetAttribute("WasVisibleBeforeHide", true) end
        if UI.refreshBindsFilter then pcall(UI.refreshBindsFilter) end
    end
end
UI.selectTab = selectTab

UI.ResetAllToggles = function()
    toggleAnimToken = toggleAnimToken + 1
    for _, item in pairs(UI.moduleButtons) do
        if item.IsActive and item.IsActive() then item.SetActive(false) end
    end
end

local INPUT_FIELD_MODULES = {
    ["Fling Player"] = true,
    ["Head Sit"] = true,
    ["UI Name Spoof"] = true
}

UI.moduleHasInputFields = function(modName)
    if not modName then return false end
    return INPUT_FIELD_MODULES[modName] == true
end

UI.moduleHasOptions = function(modName)
    local item = modName and UI.moduleButtons and UI.moduleButtons[modName]
    return (item and item.HasOptions == true) == true
end

UI.isModuleMenuOpen = function(modName)
    local item = modName and UI.moduleButtons and UI.moduleButtons[modName]
    return (item and item.IsMenuOpen and item.IsMenuOpen() == true) and (State.uiVisible == true)
end

UI.markModuleFieldConfigured = function(modName)
    if not modName then return end
    State.mobileFieldConfigured = State.mobileFieldConfigured or {}
    State.mobileFieldConfigured[modName] = true
end

UI.isModuleFieldConfigured = function(modName)
    if not modName then return false end
    if State.mobileFieldConfigured and State.mobileFieldConfigured[modName] then return true end
    local item = UI.moduleButtons and UI.moduleButtons[modName]
    if item and item.HasNonEmptyTextbox and item.HasNonEmptyTextbox() then return true end
    local S = State.S or {}
    if modName == "Fling Player" and S.FlingTarget ~= nil then return true end
    if modName == "Annoy" and type(S.AnnoyTargetName) == "string" and S.AnnoyTargetName ~= "" then return true end
    if modName == "Head Sit" and type(S.HeadSitTargetPlayer) == "string" and S.HeadSitTargetPlayer ~= "" then return true end
    if modName == "Shoulder Sit" and type(S.ShoulderSit2TargetName) == "string" and S.ShoulderSit2TargetName ~= "" then return true end
    if modName == "Backpack Ride" and type(S.BackpackCarryTargetName) == "string" and S.BackpackCarryTargetName ~= "" then return true end
    if modName == "Sky Push" and type(S.SkyPushTargetName) == "string" and S.SkyPushTargetName ~= "" then return true end
    if modName == "UI Name Spoof" and type(S.CustomUIText) == "string" and S.CustomUIText ~= "" then return true end
    if modName == "Fire All Prompts" and type(S.FirePromptsFilter) == "string" and S.FirePromptsFilter ~= "" then return true end
    if modName == "Fire CD Detectors" and type(S.FireCDFilter) == "string" and S.FireCDFilter ~= "" then return true end
    if modName == "Fire touchinterests" and type(S.FireTouchFilter) == "string" and S.FireTouchFilter ~= "" then return true end
    return false
end

UI.openModuleSettingsInUI = function(modName, focusInput)
    if not modName then return false end
    local item = UI.moduleButtons and UI.moduleButtons[modName]
    if not item or not item.HasOptions then return false end
    UI.markModuleFieldConfigured(modName)
    if UI.closeMobileSheet then pcall(UI.closeMobileSheet) end
    if searchBox and searchBox.Text ~= "" and not modName:lower():find(searchBox.Text:lower(), 1, true) then
        searchBox.Text = ""
    end
    local wasHidden = (not State.uiVisible) or not (mainUIContainer and mainUIContainer.Visible)
    activeTab = "Modules"
    local function openTargetDrawer()
        selectTab("Modules", true)
        if item.OpenOptions then
            item.OpenOptions(focusInput ~= false)
        elseif item.ToggleMenu then
            item.ToggleMenu()
        end
        if VH.Utils and VH.Utils.notify then
            VH.Utils.notify(string.format("Opened '%s' options in UI", tr(modName)), State.currentThemeColor)
        end
    end
    if wasHidden then
        State.uiVisible = true
        UI.animateToggleUI(true, function()
            local animOn = (State and State.S and State.S.UIAnimations ~= false)
            task.delay(animOn and 0.24 or 0.03, openTargetDrawer)
        end)
    else
        openTargetDrawer()
    end
    return true
end

-- ============================================================================
-- PANEL SHELL BUILDER WITH LAYERED NEBULA BACKGROUND
-- ============================================================================
local function createPanel(title, width, height, lockPosition)
    local win = Instance.new("Frame")
    UI.capturePanel(win)
    win.Size = UDim2.new(0, width, 0, height)
    win.Position = UDim2.new(0.5, -width / 2, 0, 100)
    win.BackgroundColor3 = PALETTE.BgPanel
    registerTransparencyTarget(win, 0.01, 0.22)
    win.BorderSizePixel = 0
    win.ClipsDescendants = true
    win.Visible = false
    win.Parent = mainUIContainer
    win:SetAttribute("CustomFixedSize", true)
    win:SetAttribute("BaseWidth", width)
    win:SetAttribute("BaseHeight", height)
    local winCorner = Instance.new("UICorner"); winCorner.CornerRadius = UDim.new(0, 6); winCorner.Parent = win

    local header = Instance.new("Frame")
    header.Name = "Header"; header.Size = UDim2.new(1, 0, 0, 24)
    header.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or Color3.fromRGB(255, 255, 255)
    header.BorderSizePixel = 0; header.ClipsDescendants = true; header.ZIndex = 4; header.Parent = win
    UI.Design.header(header, win, true)
    table.insert(themeHeaders, header); addHeaderGradient(header)
    local headerCorner = Instance.new("UICorner"); headerCorner.CornerRadius = UDim.new(0, 6); headerCorner.Parent = header

    local fillL = Instance.new("Frame"); fillL.Name = "FillL"; fillL.Size = UDim2.new(0, 6, 0, 6); fillL.Position = UDim2.new(0, 0, 1, -6)
    fillL.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
    fillL.BorderSizePixel = 0; fillL.ZIndex = 3; fillL.Parent = header; table.insert(themeLeftCornerFills, fillL)

    local rightFillCol = (State.S.ThemeGradientStyle == "Solid Color" or State.S.ThemeGradientStyle == "Glow Accent") and State.currentThemeColor or State.currentThemeGradientColor
    local fillR = Instance.new("Frame"); fillR.Name = "FillR"; fillR.Size = UDim2.new(0, 6, 0, 6); fillR.Position = UDim2.new(1, -6, 1, -6)
    fillR.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or rightFillCol
    fillR.BorderSizePixel = 0; fillR.ZIndex = 3; fillR.Parent = header; table.insert(themeRightCornerFills, fillR)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -34, 1, 0); titleLbl.Position = UDim2.new(0, 10, 0, 0); titleLbl.ZIndex = 6
    titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 11
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255); titleLbl.TextXAlignment = Enum.TextXAlignment.Left; bindTr(titleLbl, "Text", title); titleLbl.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 24, 0, 24); closeBtn.Position = UDim2.new(1, -24, 0, 0); closeBtn.ZIndex = 6
    closeBtn.BackgroundTransparency = 1; closeBtn.AutoButtonColor = false; closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 11
    closeBtn.TextColor3 = Color3.fromRGB(220, 224, 240); closeBtn.Text = "X"; closeBtn.Parent = header
    closeBtn.MouseEnter:Connect(function() playTween(closeBtn, 0.10, {TextColor3 = Color3.fromRGB(255, 95, 95)}, Enum.EasingStyle.Quad) end)
    closeBtn.MouseLeave:Connect(function() playTween(closeBtn, 0.10, {TextColor3 = Color3.fromRGB(220, 224, 240)}, Enum.EasingStyle.Quad) end)
    closeBtn.MouseButton1Click:Connect(function()
        UI.playSound("close")
        win.Visible = false
        selectTab("Modules")
    end)

    local content = Instance.new("Frame")
    content.Name = "content"
    content.Size = UDim2.new(1, 0, 1, -24)
    content.Position = UDim2.new(0, 0, 0, 24)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ZIndex = 4
    content.Parent = win

    if UI._attachCarbonBg then
        UI._attachCarbonBg(win, 2, 0.02, 0.24, 24)
    end

    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(38, 38, 46); stroke.Thickness = 1.2; stroke.Parent = win
    if not lockPosition then
        createCornerResizeGrip(win, 12)
        makeDraggable(win, header)
    end
    return win, content
end

local function makeColumnScroller(parent)
    local sf = Instance.new("ScrollingFrame")
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.ZIndex = 4
    sf:SetAttribute("UseCardSurface", true)
    sf.Parent = parent
    styleScrollBar(sf, 4)
    local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 6); ll.Parent = sf
    local pd = Instance.new("UIPadding"); pd.PaddingTop = UDim.new(0, 2); pd.PaddingBottom = UDim.new(0, 6); pd.PaddingLeft = UDim.new(0, 2); pd.PaddingRight = UDim.new(0, 7); pd.Parent = sf
    return sf
end

-- ============================================================================
-- SHARED CACHED ASSET LOADER (LOGO & CARBON PANEL TEXTURE)
-- ============================================================================
local function loadCachedImageAsync(url, localPaths, onReady)
    if not url or not onReady then return end
    if loadedAssetCache[url] then
        pcall(onReady, loadedAssetCache[url])
        return
    end
    local customAssetFn = getcustomasset or getsynasset or (syn and syn.cache_replace)
    if not customAssetFn then return end

    if type(localPaths) == "table" and isfile then
        for _, p in ipairs(localPaths) do
            if isfile(p) then
                local ok, asset = pcall(customAssetFn, p)
                if ok and asset then
                    loadedAssetCache[url] = asset
                    pcall(onReady, asset)
                    return
                end
            end
        end
    end

    if loadingAssetWaiters[url] then
        table.insert(loadingAssetWaiters[url], onReady)
        return
    end
    loadingAssetWaiters[url] = { onReady }

    task.spawn(function()
        local data = nil
        local req = (syn and syn.request) or (http and http.request) or http_request or request
        if req then
            local ok, res = pcall(req, { Url = url, Method = "GET", Headers = { ["User-Agent"] = "Mozilla/5.0" } })
            if ok and res and type(res) == "table" then
                data = res.Body or res.body or res.Data or res.data
            end
        end
        if (not data or #data < 100) and game and game.HttpGet then
            local ok, res = pcall(function() return game:HttpGet(url) end)
            if ok and type(res) == "string" and #res > 100 then data = res end
        end
        local asset = nil
        if data and #data > 100 and writefile and type(localPaths) == "table" and #localPaths > 0 then
            local fallbackPath = localPaths[#localPaths]
            pcall(function()
                if makefolder and isfolder and not isfolder("NexOs_Assets") then makefolder("NexOs_Assets") end
                writefile(fallbackPath, data)
            end)
            if not isfile or isfile(fallbackPath) then
                local ok, resAsset = pcall(customAssetFn, fallbackPath)
                if ok and resAsset then asset = resAsset end
            end
        end
        local waiters = loadingAssetWaiters[url] or {}
        loadingAssetWaiters[url] = nil
        if asset then
            loadedAssetCache[url] = asset
            for _, cb in ipairs(waiters) do
                pcall(cb, asset)
            end
        end
    end)
end

local function attachCarbonBackground(parent, zIndex, classicImgTrans, glassImgTrans, topOffsetY)
    if not parent then return nil end
    local yOff = topOffsetY or 0
    local cImg = Instance.new("ImageLabel")
    cImg.Name = "CarbonBg"
    cImg.Size = UDim2.new(1, 0, 1, -yOff)
    cImg.Position = UDim2.new(0, 0, 0, yOff)
    cImg.BackgroundTransparency = 1
    cImg.BorderSizePixel = 0
    cImg.ScaleType = Enum.ScaleType.Crop
    cImg.ImageColor3 = UI.getCarbonTintColor and UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
    cImg.ImageTransparency = isClassicOpaque() and (classicImgTrans or 0.14) or (glassImgTrans or 0.34)
    cImg.Visible = false
    cImg.ZIndex = zIndex or 2
    cImg.Parent = parent
    local parentCorner = parent:FindFirstChildOfClass("UICorner")
    if parentCorner then
        local cCorner = Instance.new("UICorner")
        cCorner.CornerRadius = parentCorner.CornerRadius
        cCorner.Parent = cImg
    end
    table.insert(carbonBgTargets, { img = cImg, classic = classicImgTrans or 0.14, glass = glassImgTrans or 0.34 })

    loadCachedImageAsync(CARBON_BG_URL, CARBON_BG_PATHS, function(asset)
        if cImg and cImg.Parent then
            cImg.Image = asset
            cImg.ImageColor3 = UI.getCarbonTintColor and UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
            local showCarbon = (not State or not State.S) or (State.S.PanelCarbonBg ~= false)
            local mode = cImg:GetAttribute("CarbonMode")
            cImg.Visible = mode == "Carbon" or (mode ~= "Solid" and showCarbon)
        end
    end)
    return cImg
end
UI._attachCarbonBg = attachCarbonBackground

function UI.showSupportPrompt()
    local S = State.S
    local session = tostring(game.JobId) .. ":" .. tostring(Services.LP.UserId)
    if not State.uiRunning or S.ShowSupportPrompt == false or _G.NexOs_SupportShown == session then return end
    if not toastContainer or not toastContainer.Parent then return end

    local card = Instance.new("Frame")
    card.Name = "SupportNexOs"
    card.LayoutOrder = 2147483647
    card.ZIndex = 2
    card.Size = UDim2.new(1,0,0,0)
    card.BackgroundColor3 = PALETTE.BgPanel
    card.BackgroundTransparency = 0.04
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.Parent = toastContainer
    UI.capturePanel(card)
    Instance.new("UICorner",card).CornerRadius = UDim.new(0,5)
    if S.PanelCarbonBg ~= false then UI._attachCarbonBg(card,1,0.22,0.45,0) end
    local rail = Instance.new("Frame")
    rail.Position = UDim2.fromOffset(5,6)
    rail.Size = UDim2.new(0,3,1,-12)
    rail.BorderSizePixel = 0
    rail.BackgroundColor3 = State.currentThemeColor
    rail.ZIndex = 2
    rail.Parent = card
    local message = Instance.new("TextLabel")
    message.BackgroundTransparency = 1
    message.Position = UDim2.fromOffset(16,5)
    message.Size = UDim2.new(1,-26,1,-47)
    message.TextColor3 = PALETTE.TextPrimary
    message.TextWrapped = true
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.TextSize = 12
    message.Text = 'If you want to support the project visit "guns.lol/nexos_x"\nor share it to a friend \u{1F496}'
    message.ZIndex = 3
    message.Parent = card

    local links = {
        ["DONATE?!"] = "https://guns.lol/nexos_x",
        SHARE = "https://nexosroblox.vercel.app/",
    }
    local answered = false
    local function choose(action)
        if answered or not card.Parent then return end
        answered = true
        card:Destroy()
        if links[action] then
            local copy = setclipboard or writeclipboard or toclipboard
            local ok, result = pcall(copy, links[action])
            local copied = ok and result ~= false
            UI.showToast(copied and (action == "SHARE" and "Share link copied!" or "Donation link copied!") or ("Could not copy. Link: " .. links[action]), State.currentThemeColor, nil, true)
        elseif action == "HIDE FOREVER" then
            S.ShowSupportPrompt = false
            if UI.supportSwitch then UI.supportSwitch.Set(false) end
            if not VH.Config.saveConfig() then
                UI.showToast("Hidden for this session. Could not save your preference.", PALETTE.TextPrimary, nil, true)
            end
        end
    end
    local function action(text)
        local btn = Instance.new("TextButton")
        btn.Name = text
        btn.Text = text
        btn.TextSize = 10
        btn.TextColor3 = PALETTE.TextPrimary
        btn.TextWrapped = true
        btn.BackgroundColor3 = text == "DONATE?!" and PALETTE.BgElevated:Lerp(State.currentThemeColor,0.48) or PALETTE.BgElevated
        btn.BorderSizePixel = 0
        btn.ZIndex = 3
        btn.Parent = card
        Instance.new("UICorner",btn).CornerRadius = UDim.new(0,3)
        btn.Activated:Connect(function() choose(text) end)
        return btn
    end
    local donate, share = action("DONATE?!"), action("SHARE")
    local no, hide = action("NO"), action("HIDE FOREVER")
    _G.NexOs_SupportShown = session
    local function place(btn,x,w,y)
        btn.Position = UDim2.new(x,14-x*18,1,y)
        btn.Size = UDim2.new(w,-18*w-4,0,30)
    end
    local function fit()
        local width = toastContainer.AbsoluteSize.X / getUIScale()
        local compact = width < 276
        if compact then
            place(donate,0,0.5,-71)
            place(share,0.5,0.5,-71)
            place(no,0,0.38,-37)
            place(hide,0.38,0.62,-37)
        else
            place(donate,0,0.27,-37)
            place(share,0.27,0.22,-37)
            place(no,0.49,0.14,-37)
            place(hide,0.63,0.37,-37)
        end
        message.Size = UDim2.new(1,-26,1,compact and -81 or -47)
        UI.supportHeight = compact and (width < 220 and 166 or 140) or 106
        UI.fitSupportToasts()
        playTween(card,0.18,{Size=UDim2.new(1,0,0,UI.supportHeight)})
    end
    local resize = toastContainer:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    card.Destroying:Connect(function()
        resize:Disconnect()
        UI.supportHeight = nil
    end)
    fit()
end

local function loadClientLogoAsync(imgLabel, fallbackBadge)
    loadCachedImageAsync(CLIENT_LOGO_URL, CLIENT_LOGO_PATHS, function(asset)
        if imgLabel and imgLabel.Parent then
            imgLabel.Image = asset
            imgLabel.Visible = true
            if fallbackBadge then fallbackBadge.Visible = false end
        end
    end)
end

-- ============================================================================
-- INITIALIZE UI
-- ============================================================================
UI.InitializeUI = function()
    if UI._isInitializing then return end
    UI._isInitializing = true

    local S = (State and State.S) or (VH.State and VH.State.S) or (_G.VoidHub and _G.VoidHub.State and _G.VoidHub.State.S) or {}

    pcall(function()
        if screenGui and screenGui.Parent then pcall(UI.destroyUI) end
        if _G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent then
            pcall(function() _G.NexOs_ScreenGui:Destroy() end)
            _G.NexOs_ScreenGui = nil
        end
        for _, parent in ipairs(getGuiContainers()) do
            pcall(function()
                for _, child in ipairs(parent:GetChildren()) do
                    if child.Name == "MeteorRobloxGUI" or child.Name == "DiscordNetworkHub" or child.Name == "NexOs_MinimapGui" or child.Name == "VoidCustomNametag" or child.Name == "EulaFrame" or child.Name == "NexOs_PaperDollHUD" or child.Name == "NexOs_ESPPreviewGui" or child.Name == "MinimalVisualizerGui" or child.Name == "VoidNo3DCoverGui" or child.Name == "TranscendingViewportGui" or child.Name == "NexOs_MobileFloatingBinds" or child.Name == "NexOs_PlaceCheckpointsGui" or child.Name == "NexOs_PlayerLogsGui" or child:FindFirstChild("MainUIContainer") or child:FindFirstChild("StudioTopRibbon") then
                        pcall(function() child:Destroy() end)
                    end
                end
            end)
        end
    end)

    UI.tabButtons = {}; UI.windows = {}; UI.moduleButtons = {}; UI.floatingWindows = {}
    UI.moduleCategories = {}; UI.moduleContainers = {}; UI.moduleLabels = {}; UI.moduleButtonsRaw = {}; UI.moduleGears = {}
    UI.clearToasts()

    local targetParent = getGuiParent()
    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MeteorRobloxGUI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 999999
    pcall(function() screenGui.ScreenInsets = Enum.ScreenInsets.None end)
    screenGui.Parent = targetParent
    _G.NexOs_ScreenGui = screenGui
    protectUIFonts(screenGui)

    mainUIContainer = Instance.new("Frame")
    mainUIContainer.Name = "MainUIContainer"
    mainUIContainer.Size = UDim2.new(1, 0, 1, 0)
    mainUIContainer.BackgroundTransparency = 1
    mainUIContainer.BorderSizePixel = 0
    mainUIContainer.Visible = true
    mainUIContainer.Parent = screenGui

    UI.applyUIScale(S.UIScale or 1.0)
    task.spawn(startTextAnimationLoop)

    menuBlur = Services.Lighting:FindFirstChild("WeAreSkiddingBlur")
    if not menuBlur then
        menuBlur = Instance.new("BlurEffect"); menuBlur.Name = "WeAreSkiddingBlur"; menuBlur.Size = 0; menuBlur.Enabled = false; menuBlur.Parent = Services.Lighting
    end

    do
        hudRows, lastHUDArrayListSig, lastHUDThemeColor = {}, "", nil
        local panel = Instance.new("Frame")
        hudArrayListFrame = panel
        panel.Name = "ActiveModules"
        panel.Size = UDim2.fromOffset(128, 46)
        local defaultX,defaultY = UI.arrayListDefaults()
        if not S.HUDArrayListManualX then
            S.HUDArrayListX = defaultX
            S.HUDArrayListY = math.max(tonumber(S.HUDArrayListY) or defaultY,defaultY)
        end
        panel.Position = UDim2.fromOffset(S.HUDArrayListX or defaultX,S.HUDArrayListY or defaultY)
        panel.BackgroundColor3 = PALETTE.BgPanel
        panel.BorderSizePixel = 0
        panel.BackgroundTransparency = 0.06
        panel.Visible = false
        panel.Parent = screenGui
        Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 5)
        local carbon = Instance.new("Frame")
        carbon.Name = "ArrayListCarbon"
        carbon.BackgroundTransparency = 1
        carbon.Size = UDim2.fromScale(1,1)
        carbon.ZIndex = 0
        carbon.Visible = not S.HUDArrayListTransparent and S.PanelCarbonBg ~= false
        carbon.Parent = panel
        Instance.new("UICorner", carbon).CornerRadius = UDim.new(0,5)
        UI._attachCarbonBg(carbon,1,0.42,0.60,0)
        UI.syncArrayListCarbon()
        for i, size in ipairs({Vector2.new(11,2), Vector2.new(2,11)}) do
            local tip = Instance.new("Frame")
            tip.Name = i == 1 and "SharpEdgeH" or "SharpEdgeV"
            tip.AnchorPoint = Vector2.new(1,1)
            tip.Position = UDim2.fromScale(1,1)
            tip.Size = UDim2.fromOffset(size.X,size.Y)
            tip.BackgroundColor3 = PALETTE.TextPrimary
            tip.BorderSizePixel = 0
            tip.ZIndex = 5
            tip.Parent = panel
        end
        local icon = Instance.new("ImageLabel")
        icon.Name = "ArrayListIcon"
        icon.BackgroundTransparency = 1
        icon.Image = LUCIDE_ICONS.Modules
        icon.ImageColor3 = PALETTE.TextPrimary
        icon.Size = UDim2.fromOffset(13,13)
        icon.Position = UDim2.fromOffset(6,5)
        icon.ZIndex = 3
        icon.Parent = panel
        local header = Instance.new("TextLabel")
        header.Name = "Header"
        header.Position = UDim2.fromOffset(24,0)
        header.Size = UDim2.new(1, -50, 0, 22)
        header.ZIndex = 3
        header.Text = ""
        header.TextTruncate = Enum.TextTruncate.AtEnd
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.TextColor3 = PALETTE.TextPrimary
        header.Font = Enum.Font.GothamBold
        header.TextSize = 10
        header.Active = true
        header.BackgroundTransparency = 1
        header.Parent = panel
        UI.Design.header(header, panel, false)
        UI.mountArrayListMenu(panel)
        local rows = Instance.new("ScrollingFrame")
        rows.Name = "Rows"
        rows.ZIndex = 2
        rows.Position = UDim2.fromOffset(5, 25)
        rows.Size = UDim2.new(1, -10, 1, -29)
        rows.BackgroundTransparency = 1
        rows.BorderSizePixel = 0
        rows.ScrollingDirection = Enum.ScrollingDirection.Y
        rows.ScrollBarThickness = 2
        rows.Parent = panel
        local layout = Instance.new("UIListLayout", rows)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 1)
        local origin, factor
        UI.bindPointer(header, Services.UserInputService, function()
            origin, factor = panel.Position, math.max(0.5, getUIScale())
        end, function(_, d)
            panel.Position = origin + UDim2.fromOffset(d.X / factor, d.Y / factor)
            clampHudArrayListInBounds(false)
        end, function(cancelled)
            if cancelled or not panel.Parent then return end
            if S.HUDSnap then
                panel.Position = UDim2.fromOffset(math.round(panel.Position.X.Offset/8)*8, math.round(panel.Position.Y.Offset/8)*8)
                clampHudArrayListInBounds(false)
            end
            S.HUDArrayListManualX = true
            S.HUDArrayListX, S.HUDArrayListY = panel.Position.X.Offset, panel.Position.Y.Offset
            VH.Config.saveConfig()
        end)
        task.spawn(function()
            while State.uiRunning and panel.Parent and panel == hudArrayListFrame do
                task.wait(0.25)
                if panel == hudArrayListFrame and panel.Parent then UI.updateHUDArrayList() end
            end
        end)
    end


    -- ========================================================================
    -- CLIENT LOGO CENTERED ABOVE BLACK TOP BAR
    -- ========================================================================
    clientLogoFrame = Instance.new("Frame")
    clientLogoFrame.Name = "ClientLogoHolder"
    clientLogoFrame.AnchorPoint = Vector2.new(0.5, 1)
    clientLogoFrame.Position = UDim2.new(0.5, 0, 0, cachedTopBarY - 2)
    clientLogoFrame.Size = UDim2.fromOffset(172, 50)
    clientLogoFrame.BackgroundTransparency = 1
    clientLogoFrame.ZIndex = 18
    clientLogoFrame.Parent = mainUIContainer

    local logoImg = Instance.new("ImageLabel")
    logoImg.Name = "ClientLogoImage"
    logoImg.Size = UDim2.fromScale(1, 1)
    logoImg.BackgroundTransparency = 1
    logoImg.ScaleType = Enum.ScaleType.Fit
    logoImg.ImageTransparency = 0
    logoImg.ZIndex = 19
    logoImg.Visible = false
    logoImg.Parent = clientLogoFrame
    local aspect = Instance.new("UIAspectRatioConstraint"); aspect.AspectRatio = 1920 / 560; aspect.Parent = logoImg

    local fallbackLogo = Instance.new("TextLabel")
    fallbackLogo.Size = UDim2.fromScale(1, 1)
    fallbackLogo.BackgroundTransparency = 1
    fallbackLogo.Font = Enum.Font.GothamBlack
    fallbackLogo.TextSize = 18
    fallbackLogo.TextColor3 = Color3.fromRGB(255, 255, 255)
    fallbackLogo.TextStrokeTransparency = 0.35
    fallbackLogo.Text = "NexOs v1.0"
    fallbackLogo.ZIndex = 19
    fallbackLogo.Parent = clientLogoFrame
    loadClientLogoAsync(logoImg, fallbackLogo)

    -- ========================================================================
    -- TOP BAR (CLEAN V4.9 AESTHETIC + 3-ZONE RESPONSIVE ORGANIZATION)
    -- ========================================================================
    topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Size = UDim2.new(1, 0, 0, cachedTopBarH)
    topBar.Position = UDim2.new(0, 0, 0, cachedTopBarY)
    topBar.BackgroundColor3 = PALETTE.BgTopBar
    registerTransparencyTarget(topBar, 0.0, 0.16)
    topBar.BorderSizePixel = 0
    topBar.ZIndex = 10
    topBar.Parent = mainUIContainer

    local topStroke = Instance.new("UIStroke"); topStroke.Color = PALETTE.BorderSoft; topStroke.Thickness = 1; topStroke.Parent = topBar

    local function getExecutorName()
        local execFn = identifyexecutor or getexecutorname
        if type(execFn) == "function" then
            local ok, name = pcall(execFn)
            if ok and type(name) == "string" and name ~= "" then return name end
        end
        if syn then return "Synapse" end; if krnl then return "Krnl" end; if fluxus then return "Fluxus" end
        return "Executor"
    end
    local executorName = getExecutorName()

    -- Left Zone: Classic Brand Identity
    local leftZone = Instance.new("Frame")
    leftZone.Name = "LeftZone"
    leftZone.Size = UDim2.new(0, 270, 1, 0); leftZone.Position = UDim2.new(0, 10, 0, 0)
    leftZone.BackgroundTransparency = 1; leftZone.ZIndex = 12; leftZone.Parent = topBar

    do
        local title = Instance.new("TextLabel")
        title.Name = "Brand"
        title.Size = UDim2.fromScale(1, 1)
        title.BackgroundTransparency = 1
        title.Font = Enum.Font.GothamMedium
        title.TextSize = 10
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextColor3 = PALETTE.TextPrimary
        title.TextTruncate = Enum.TextTruncate.AtEnd
        title.ZIndex = 13
        title.Parent = leftZone
        local function syncBrand()
            title.Text = leftZone.Size.X.Offset < 180 and "NexOs v1.0"
                or ("WeAreSkidding On Roblox v1.0 (" .. executorName .. ")")
        end
        leftZone:GetPropertyChangedSignal("Size"):Connect(syncBrand)
        syncBrand()
    end

    -- Right Zone: Clean FPS/Ping text + Refresh + Hide + Destroy UI
    local rightZone = Instance.new("Frame")
    rightZone.Name = "RightZone"
    rightZone.AnchorPoint = Vector2.new(1, 0.5)
    rightZone.Position = UDim2.new(1, -10, 0.5, 0)
    rightZone.Size = UDim2.new(0, 244, 1, 0)
    rightZone.BackgroundTransparency = 1
    rightZone.ZIndex = 12
    rightZone.Parent = topBar

    local rzLayout = Instance.new("UIListLayout")
    rzLayout.FillDirection = Enum.FillDirection.Horizontal
    rzLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    rzLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    rzLayout.Padding = UDim.new(0, 7)
    rzLayout.Parent = rightZone

    local hudTextLabel = Instance.new("TextLabel")
    hudTextLabel.Size = UDim2.new(0, 114, 1, 0)
    hudTextLabel.BackgroundTransparency = 1
    hudTextLabel.Font = Enum.Font.Gotham
    hudTextLabel.TextSize = 10
    hudTextLabel:SetAttribute("KeepFont", true)
    hudTextLabel.TextColor3 = Color3.fromRGB(215, 218, 226)
    hudTextLabel.TextXAlignment = Enum.TextXAlignment.Right
    hudTextLabel.Text = "FPS: — | PING: —"
    hudTextLabel.LayoutOrder = 1
    hudTextLabel.ZIndex = 13
    hudTextLabel.Parent = rightZone
    UI.HUDLabel = hudTextLabel

    local refreshBtn = Instance.new("ImageButton")
    refreshBtn.Size = UDim2.new(0, 13, 0, 13)
    refreshBtn.BackgroundTransparency = 1
    refreshBtn.Image = LUCIDE_ICONS.refreshCw
    refreshBtn.ScaleType = Enum.ScaleType.Fit
    refreshBtn.ImageColor3 = Color3.fromRGB(205, 208, 218)
    refreshBtn.LayoutOrder = 2
    refreshBtn.ZIndex = 13
    refreshBtn.Parent = rightZone
    refreshBtn.MouseEnter:Connect(function() playTween(refreshBtn, 0.12, {ImageColor3 = State.currentThemeColor}, Enum.EasingStyle.Quad) end)
    refreshBtn.MouseLeave:Connect(function() playTween(refreshBtn, 0.12, {ImageColor3 = Color3.fromRGB(205, 208, 218)}, Enum.EasingStyle.Quad) end)

    local hideMenuBtn = Instance.new("TextButton")
    hideMenuBtn.Size = UDim2.new(0, 14, 0, 16)
    hideMenuBtn.BackgroundTransparency = 1
    hideMenuBtn.AutoButtonColor = false
    hideMenuBtn.Font = Enum.Font.GothamBold
    hideMenuBtn.TextSize = 12
    hideMenuBtn.TextColor3 = Color3.fromRGB(190, 194, 206)
    hideMenuBtn.Text = "-"
    hideMenuBtn.LayoutOrder = 3
    hideMenuBtn.ZIndex = 13
    hideMenuBtn.Parent = rightZone
    hideMenuBtn.MouseEnter:Connect(function() playTween(hideMenuBtn, 0.10, {TextColor3 = Color3.fromRGB(255, 255, 255)}, Enum.EasingStyle.Quad) end)
    hideMenuBtn.MouseLeave:Connect(function() playTween(hideMenuBtn, 0.10, {TextColor3 = Color3.fromRGB(190, 194, 206)}, Enum.EasingStyle.Quad) end)
    hideMenuBtn.MouseButton1Click:Connect(function()
        UI.playSound("close")
        State.uiVisible = false
        UI.animateToggleUI(false)
        UI.updateHUDArrayList()
        UI.updateMenuBlur()
    end)

    local destroyBtn = Instance.new("TextButton")
    destroyBtn.Name = "DestroyUIBtn"
    destroyBtn.Size = UDim2.new(0, 56, 0, 17)
    destroyBtn.BackgroundColor3 = Color3.fromRGB(122, 30, 36)
    destroyBtn.BackgroundTransparency = 0.12
    destroyBtn.BorderSizePixel = 0
    destroyBtn.AutoButtonColor = false
    destroyBtn.Font = Enum.Font.GothamBold
    destroyBtn.TextSize = 9
    destroyBtn.TextColor3 = Color3.fromRGB(255, 235, 235)
    bindTr(destroyBtn, "Text", "   Destroy")
    destroyBtn.LayoutOrder = 4
    destroyBtn.ZIndex = 13
    destroyBtn.Parent = rightZone
    local destroyIcon = Instance.new("ImageLabel")
    destroyIcon.Size = UDim2.new(0, 10, 0, 10); destroyIcon.Position = UDim2.new(0, 5, 0.5, -5)
    destroyIcon.BackgroundTransparency = 1; destroyIcon.Image = LUCIDE_ICONS.trash2
    destroyIcon.ScaleType = Enum.ScaleType.Fit; destroyIcon.ImageColor3 = Color3.fromRGB(255, 220, 220)
    destroyIcon.ZIndex = 14; destroyIcon.Parent = destroyBtn
    local dbC = Instance.new("UICorner"); dbC.CornerRadius = UDim.new(0, 4); dbC.Parent = destroyBtn
    local dbS = Instance.new("UIStroke"); dbS.Color = Color3.fromRGB(185, 55, 60); dbS.Thickness = 1; dbS.Parent = destroyBtn
    destroyBtn.MouseEnter:Connect(function() playTween(destroyBtn, 0.10, {BackgroundColor3 = Color3.fromRGB(205, 48, 52), BackgroundTransparency = 0}, Enum.EasingStyle.Quad) end)
    destroyBtn.MouseLeave:Connect(function() playTween(destroyBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(130, 34, 38), BackgroundTransparency = 0.15}, Enum.EasingStyle.Quad) end)
    local destroyWithSound = UI.bindDestroyAction(screenGui)
    destroyBtn.Activated:Connect(destroyWithSound)

    local isReloadingActive = false
    local function triggerReload()
        if isReloadingActive or _G.NexOs_IsReloading or _G.NexOs_Loading then return end
        UI.playSound("click")
        isReloadingActive = true
        _G.NexOs_IsReloading = true
        pcall(function()
            for _, parent in ipairs(getGuiContainers()) do
                local old = parent:FindFirstChild("NexOs_ReloadWarning")
                if old then pcall(function() old:Destroy() end) end
            end
            local reloadGui = Instance.new("ScreenGui"); reloadGui.Name = "NexOs_ReloadWarning"; reloadGui.ResetOnSpawn = false
            reloadGui.IgnoreGuiInset = true; reloadGui.DisplayOrder = 2147483647; reloadGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
            pcall(function() reloadGui.ScreenInsets = Enum.ScreenInsets.None end)
            local rl = Instance.new("TextLabel"); rl.Name = "ReloadWarningText"; rl.Size = UDim2.new(1, 0, 0, 50)
            rl.Position = UDim2.new(0.5, 0, 0.5, 0); rl.AnchorPoint = Vector2.new(0.5, 0.5); rl.BackgroundTransparency = 1
            rl.Text = "NexOs v1.0 Currently reloading... (0%)"; rl.TextColor3 = Color3.fromRGB(255, 255, 255)
            rl.Font = Enum.Font.GothamBold; rl.TextSize = 18; rl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); rl.TextStrokeTransparency = 0.3
            rl.Parent = reloadGui; reloadGui.Parent = getGuiParent()
        end)
        task.spawn(function()
            local useLocalDev = (_G.NexOs_LocalDevBuild == true) and isfile and readfile and isfile("NexOs/init.lua")
            if VH and VH.Config and VH.Config.saveTeleportSession then
                pcall(VH.Config.saveTeleportSession, "reload", true)
            end
            _G.NexOs_FromAutoReinject = true
            pcall(function() if VH.Cleanup and VH.Cleanup.cleanupAll then VH.Cleanup.cleanupAll() end end)
            task.wait(0.1)
            local success, err = pcall(function()
                if useLocalDev then
                    local code = readfile("NexOs/init.lua")
                    local fn, parseErr = loadstring(code, "NexOs/init.lua")
                    if not fn then error(parseErr) end
                    fn()
                else
                    loadstring(game:HttpGet("https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/refs/heads/main/github_loader.lua"))()
                end
            end)
            if not success then
                warn("[NexOs Reload]: Failed to reload: " .. tostring(err))
                _G.NexOs_IsReloading = nil
                _G.NexOs_FromAutoReinject = nil
                isReloadingActive = false
            end
        end)
    end
    refreshBtn.Activated:Connect(triggerReload)

    -- Center Nav Zone (Clean text tabs + compact utility controls)
    navBar = Instance.new("ScrollingFrame")
    navBar.Name = "CenterNavBar"
    navBar.AnchorPoint = Vector2.new(0, 0.5)
    navBar.Position = UDim2.new(0, 282, 0.5, 0)
    navBar.Size = UDim2.new(1, -482, 1, 0)
    navBar.BackgroundTransparency = 1
    navBar.BorderSizePixel = 0
    navBar.ScrollBarThickness = 0
    navBar.ScrollingDirection = Enum.ScrollingDirection.X
    navBar.AutomaticCanvasSize = Enum.AutomaticSize.X
    navBar.CanvasSize = UDim2.new(0, 0, 0, 0)
    navBar.ZIndex = 12
    navBar.Parent = topBar

    local navLayout = Instance.new("UIListLayout")
    navLayout.FillDirection = Enum.FillDirection.Horizontal
    navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    navLayout.SortOrder = Enum.SortOrder.LayoutOrder
    navLayout.Padding = UDim.new(0, 6)
    navLayout.Parent = navBar
    local function alignTabs()
        local overflow = navLayout.AbsoluteContentSize.X > navBar.AbsoluteSize.X
        navLayout.HorizontalAlignment = overflow and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center
        if not overflow then navBar.CanvasPosition = Vector2.zero end
    end
    navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(alignTabs)
    navBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(alignTabs)

    local tabs = {"Modules", "Settings", "(Chat)", "Binds"}
    for idx, tabName in ipairs(tabs) do
        local on = (tabName == activeTab)
        local tabW = (tabName == "Modules" or tabName == "Settings") and 72 or 62
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, tabW, 1, 0)
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Text = ""
        btn.LayoutOrder = idx
        btn.ZIndex = 13
        btn.Parent = navBar

        local tabIcon = Instance.new("ImageLabel")
        tabIcon.Name = "TabIcon"
        tabIcon.Size = UDim2.new(0, 11, 0, 11)
        tabIcon.Position = UDim2.new(0, 4, 0.5, -5.5)
        tabIcon.BackgroundTransparency = 1
        tabIcon.Image = LUCIDE_ICONS[tabName] or LUCIDE_ICONS["Modules"]
        tabIcon.ScaleType = Enum.ScaleType.Fit
        tabIcon.ImageColor3 = on and State.currentThemeColor or PALETTE.TextMuted
        tabIcon.ZIndex = 14
        tabIcon.Parent = btn

        local tabLbl = Instance.new("TextLabel")
        tabLbl.Name = "TabLabel"
        tabLbl.Size = UDim2.new(1, -18, 1, 0)
        tabLbl.Position = UDim2.new(0, 18, 0, 0)
        tabLbl.BackgroundTransparency = 1
        tabLbl.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
        tabLbl.TextTruncate = Enum.TextTruncate.AtEnd
        tabLbl.TextSize = 10.5
        tabLbl.TextColor3 = on and Color3.fromRGB(255, 255, 255) or PALETTE.TextMuted
        tabLbl.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(tabLbl, "Text", tabName)
        tabLbl.ZIndex = 14
        tabLbl.Parent = btn

        local tabAccent = Instance.new("Frame")
        tabAccent.Name = "TabAccent"
        tabAccent.Size = UDim2.new(0.85, 0, 0, 2)
        tabAccent.AnchorPoint = Vector2.new(0.5, 1)
        tabAccent.Position = UDim2.new(0.5, 0, 1, -2)
        tabAccent.BackgroundColor3 = State.currentThemeColor
        tabAccent.BorderSizePixel = 0
        tabAccent.Visible = on
        tabAccent.ZIndex = 14
        tabAccent.Parent = btn
        local fade = Instance.new("UIGradient")
        fade.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 0),
            NumberSequenceKeypoint.new(0.72, 0), NumberSequenceKeypoint.new(1, 1)
        })
        fade.Parent = tabAccent
        local tint = Instance.new("Frame")
        tint.Name = "TabTint"
        tint.Size = UDim2.new(1, 0, 1, -6)
        tint.Position = UDim2.fromOffset(0, 3)
        tint.BorderSizePixel = 0
        tint.BackgroundColor3 = State.currentThemeColor
        tint.BackgroundTransparency = on and 0.965 or 1
        tint.ZIndex = 13
        tint.Parent = btn
        Instance.new("UICorner", tint).CornerRadius = UDim.new(0, 7)

        btn.MouseEnter:Connect(function()
            if activeTab ~= tabName then
                playTween(tabLbl, 0.12, {TextColor3 = Color3.fromRGB(255, 255, 255)}, Enum.EasingStyle.Quad)
                playTween(tabIcon, 0.12, {ImageColor3 = Color3.fromRGB(255, 255, 255)}, Enum.EasingStyle.Quad)
            end
        end)
        btn.MouseLeave:Connect(function()
            if activeTab ~= tabName then
                playTween(tabLbl, 0.12, {TextColor3 = PALETTE.TextMuted}, Enum.EasingStyle.Quad)
                playTween(tabIcon, 0.12, {ImageColor3 = PALETTE.TextMuted}, Enum.EasingStyle.Quad)
            end
        end)
        btn.Activated:Connect(function() selectTab(tabName) end)
        UI.tabButtons[tabName] = btn
    end

    local sep = Instance.new("Frame")
    sep.Size = UDim2.new(0, 1, 0, 12)
    sep.BackgroundColor3 = Color3.fromRGB(48, 50, 60)
    sep.BorderSizePixel = 0
    sep.LayoutOrder = 5
    sep.ZIndex = 13
    sep.Parent = navBar

    local searchWrap = Instance.new("Frame")
    searchWrap.Name = "SearchWrap"
    searchWrap.Size = UDim2.new(0, 175, 0, 17)
    searchWrap.BackgroundColor3 = PALETTE.BgElevated
    searchWrap.BorderSizePixel = 0
    searchWrap.ClipsDescendants = true
    searchWrap.LayoutOrder = 6
    searchWrap.ZIndex = 13
    searchWrap.Parent = navBar
    local searchCorner = Instance.new("UICorner"); searchCorner.CornerRadius = UDim.new(0, 4); searchCorner.Parent = searchWrap
    local searchStroke = Instance.new("UIStroke"); searchStroke.Color = PALETTE.Border; searchStroke.Thickness = 1; searchStroke.Parent = searchWrap

    local searchIcon = Instance.new("ImageButton")
    searchIcon.Size = UDim2.new(0, 11, 0, 11)
    searchIcon.AnchorPoint = Vector2.new(0, 0.5)
    searchIcon.Position = UDim2.new(0, 6, 0.5, 0)
    searchIcon.BackgroundTransparency = 1
    searchIcon.AutoButtonColor = false
    searchIcon.Image = LUCIDE_ICONS.search
    searchIcon.ScaleType = Enum.ScaleType.Fit
    searchIcon.ImageColor3 = PALETTE.TextMuted
    searchIcon.ZIndex = 14
    searchIcon.Parent = searchWrap

    searchBox = Instance.new("TextBox")
    searchBox.Name = "SearchBox"
    searchBox.Size = UDim2.new(1, -24, 1, 0)
    searchBox.Position = UDim2.new(0, 21, 0, 0)
    searchBox.BackgroundTransparency = 1
    searchBox.BorderSizePixel = 0
    searchBox.Font = Enum.Font.Gotham
    searchBox.TextSize = 9.5
    searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    searchBox.PlaceholderColor3 = Color3.fromRGB(165, 168, 178)
    bindTr(searchBox, "PlaceholderText", "Search modules...")
    searchBox.Text = ""
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ClearTextOnFocus = false
    searchBox.ZIndex = 14
    searchBox.Parent = searchWrap

    local showMatches = UI.Design.search(searchWrap, searchBox, searchIcon, searchStroke)

    local animToggleBtn = Instance.new("TextButton")
    animToggleBtn.Size = UDim2.new(0, 82, 0, 17)
    animToggleBtn.BackgroundColor3 = (State.S.UIAnimations ~= false) and State.currentThemeColor or Color3.fromRGB(32, 33, 38)
    animToggleBtn.BorderSizePixel = 0; animToggleBtn.AutoButtonColor = false
    animToggleBtn.Font = Enum.Font.Gotham; animToggleBtn.TextSize = 9
    animToggleBtn.TextColor3 = (State.S.UIAnimations ~= false) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(205, 208, 218)
    animToggleBtn.Text = (State.S.UIAnimations ~= false) and "   Anims: ON" or "   Anims: OFF"
    animToggleBtn.LayoutOrder = 7; animToggleBtn.ZIndex = 13; animToggleBtn.Parent = navBar
    local animIcon = Instance.new("ImageLabel")
    animIcon.Size = UDim2.new(0, 10, 0, 10); animIcon.Position = UDim2.new(0, 5, 0.5, -5)
    animIcon.BackgroundTransparency = 1; animIcon.Image = LUCIDE_ICONS.sliders
    animIcon.ScaleType = Enum.ScaleType.Fit; animIcon.ImageColor3 = Color3.fromRGB(240, 240, 248)
    animIcon.ZIndex = 14; animIcon.Parent = animToggleBtn
    local animCorner = Instance.new("UICorner"); animCorner.CornerRadius = UDim.new(0, 4); animCorner.Parent = animToggleBtn
    local animStroke = Instance.new("UIStroke")
    animStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    animStroke.Thickness = 1.2
    animStroke.Transparency = 0
    animStroke.Parent = animToggleBtn

    local function updateAnimToggleBtn()
        local on = (State.S.UIAnimations ~= false)
        animToggleBtn.Text = on and tr("   Anims: ON") or tr("   Anims: OFF")
        animToggleBtn.BackgroundColor3 = on and State.currentThemeColor or Color3.fromRGB(32, 33, 38)
        animToggleBtn.TextColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(205, 208, 218)
        animStroke.Color = on and State.currentThemeColor:Lerp(Color3.fromRGB(255, 255, 255), 0.35) or Color3.fromRGB(115, 122, 148)
    end
    updateAnimToggleBtn()
    table.insert(themeToggles, updateAnimToggleBtn)
    if VH.I18n and VH.I18n.onLanguageChanged then VH.I18n.onLanguageChanged(updateAnimToggleBtn) end
    UI.updateAnimToggleBtn = updateAnimToggleBtn
    animToggleBtn.Activated:Connect(function()
        UI.playSound("click")
        State.S.UIAnimations = not (State.S.UIAnimations ~= false)
        updateAnimToggleBtn()
        if State.uiVisible then
            selectTab(activeTab, true)
        end
        VH.Config.saveConfig()
        UI.showToast(State.S.UIAnimations and "UI Animations: Enabled" or "UI Animations: Disabled", State.currentThemeColor)
    end)

    local mobileBarBtn = Instance.new("TextButton")
    mobileBarBtn.Size = UDim2.new(0, 74, 0, 17)
    mobileBarBtn.BackgroundColor3 = State.S.MobileFloatingBindsEnabled and State.currentThemeColor or Color3.fromRGB(32, 33, 38)
    mobileBarBtn.BorderSizePixel = 0; mobileBarBtn.AutoButtonColor = false
    mobileBarBtn.Font = Enum.Font.GothamBold; mobileBarBtn.TextSize = 9
    mobileBarBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mobileBarBtn.Text = State.S.MobileFloatingBindsEnabled and "📱 Mobile" or "Mobile"
    mobileBarBtn.LayoutOrder = 8; mobileBarBtn.ZIndex = 13; mobileBarBtn.Parent = navBar
    Instance.new("UICorner", mobileBarBtn).CornerRadius = UDim.new(0, 4)
    local mbStroke = Instance.new("UIStroke", mobileBarBtn)
    mbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; mbStroke.Thickness = 1

    local function updateMobileBarBtn()
        local isHiddenMod = UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds")
        local dockOnPC = (State.S.ShowMobileDockOnPC == true)
        mobileBarBtn.Visible = (not isHiddenMod) or dockOnPC
        local on = (State.S.MobileFloatingBindsEnabled == true) or dockOnPC
        mobileBarBtn.Text = on and ("📱 " .. tr("Mobile") .. ": ON") or tr("Mobile")
        mobileBarBtn.BackgroundColor3 = on and State.currentThemeColor or Color3.fromRGB(32, 33, 38)
        mobileBarBtn.TextColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(205, 208, 218)
        mbStroke.Color = on and State.currentThemeColor:Lerp(Color3.fromRGB(255, 255, 255), 0.35) or Color3.fromRGB(58, 62, 78)
    end
    updateMobileBarBtn()
    table.insert(themeToggles, updateMobileBarBtn)
    if VH.I18n and VH.I18n.onLanguageChanged then VH.I18n.onLanguageChanged(updateMobileBarBtn) end
    UI.updateMobileBarBtn = updateMobileBarBtn

    mobileBarBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        local isActiveOverlay = (State.S.MobileFloatingBindsEnabled == true) or (State.S.ShowMobileDockOnPC == true)
        if not isActiveOverlay then
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(true, true)
            elseif UI.openMobileFloatingBindsManager then
                UI.openMobileFloatingBindsManager()
            end
            updateMobileBarBtn()
            return
        end
        if UI.isMobileMenuSheetOpen and UI.isMobileMenuSheetOpen() then
            if UI.closeMobileSheet then UI.closeMobileSheet() end
        elseif UI.openMobileFloatingBindsManager then
            UI.openMobileFloatingBindsManager()
        end
        updateMobileBarBtn()
    end)
    mobileBarBtn.MouseButton2Click:Connect(function()
        UI.playSound("click")
        if UI.setMobileFloatingBindsEnabled then
            UI.setMobileFloatingBindsEnabled(not State.S.MobileFloatingBindsEnabled, true)
        end
        updateMobileBarBtn()
    end)

    local guideBtn = Instance.new("TextButton")
    guideBtn.Size = UDim2.new(0, 22, 0, 17)
    guideBtn.BackgroundColor3 = Color3.fromRGB(32, 33, 38)
    guideBtn.BorderSizePixel = 0
    guideBtn.AutoButtonColor = false
    guideBtn.Font = Enum.Font.GothamBold
    guideBtn.TextSize = 10
    guideBtn.TextColor3 = Color3.fromRGB(190, 195, 215)
    guideBtn.Text = "?"
    guideBtn.LayoutOrder = 9
    guideBtn.ZIndex = 13
    guideBtn.Parent = navBar

    local disableModeBtn = Instance.new("TextButton")
    disableModeBtn.Size = UDim2.new(0, 108, 0, 17)
    disableModeBtn.BackgroundColor3 = Color3.fromRGB(32, 33, 38)
    disableModeBtn.BorderSizePixel = 0; disableModeBtn.AutoButtonColor = false
    disableModeBtn.Font = Enum.Font.Gotham; disableModeBtn.TextSize = 9
    disableModeBtn.TextColor3 = Color3.fromRGB(205, 208, 218); disableModeBtn.Text = "   Disable Mode: OFF"
    disableModeBtn.LayoutOrder = 10; disableModeBtn.ZIndex = 13; disableModeBtn.Parent = navBar
    local disIcon = Instance.new("ImageLabel")
    disIcon.Size = UDim2.new(0, 10, 0, 10); disIcon.Position = UDim2.new(0, 5, 0.5, -5)
    disIcon.BackgroundTransparency = 1; disIcon.Image = LUCIDE_ICONS.eyeOff
    disIcon.ScaleType = Enum.ScaleType.Fit; disIcon.ImageColor3 = Color3.fromRGB(205, 208, 218)
    disIcon.ZIndex = 14; disIcon.Parent = disableModeBtn
    local disCorner = Instance.new("UICorner"); disCorner.CornerRadius = UDim.new(0, 4); disCorner.Parent = disableModeBtn
    local disStroke = Instance.new("UIStroke"); disStroke.Color = Color3.fromRGB(45, 45, 52); disStroke.Thickness = 1; disStroke.Parent = disableModeBtn

    local function updateDisableModeBtn()
        local on = (State.S.ModuleDisableMode == true)
        disableModeBtn.Text = on and tr("   Hide Mode: ON") or tr("   Disable Mode: OFF")
        disableModeBtn.BackgroundColor3 = on and Color3.fromRGB(180, 80, 30) or Color3.fromRGB(32, 33, 38)
        disableModeBtn.TextColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(205, 208, 218)
        disIcon.ImageColor3 = disableModeBtn.TextColor3
        disStroke.Color = on and Color3.fromRGB(220, 105, 42) or Color3.fromRGB(45, 45, 52)
    end
    if VH.I18n and VH.I18n.onLanguageChanged then VH.I18n.onLanguageChanged(updateDisableModeBtn) end
    disableModeBtn.Activated:Connect(function()
        UI.playSound("click")
        State.S.ModuleDisableMode = not State.S.ModuleDisableMode
        updateDisableModeBtn()
        UI.updateAllModuleVisuals()
        if State.S.ModuleDisableMode then
            if not State.S.DisableModeWarningShown then
                State.S.DisableModeWarningShown = true
                VH.Config.saveConfig()
                UI.showToast("Hide Mode ON: Click any non-Misc module to hide it! Re-enable in Settings -> Module Manager.", Color3.fromRGB(241, 196, 15))
            else
                UI.showToast("Hide Mode Enabled (Click modules to hide/unhide)", Color3.fromRGB(241, 196, 15))
            end
        else
            UI.showToast("Hide Mode Disabled", State.currentThemeColor)
        end
    end)
    UI.updateDisableModeBtn = updateDisableModeBtn
    updateDisableModeBtn()
    local gc = Instance.new("UICorner"); gc.CornerRadius = UDim.new(0, 4); gc.Parent = guideBtn
    local gs = Instance.new("UIStroke"); gs.Color = Color3.fromRGB(45, 45, 52); gs.Thickness = 1; gs.Parent = guideBtn
    guideBtn.MouseEnter:Connect(function() playTween(gs, 0.12, {Color = State.currentThemeColor}, Enum.EasingStyle.Quad) end)
    guideBtn.MouseLeave:Connect(function() playTween(gs, 0.12, {Color = Color3.fromRGB(45, 45, 52)}, Enum.EasingStyle.Quad) end)

    -- Mobile / Touch floating reopen button (visible when UI hidden & ShowMobileToggle == true)
    mobileToggleBtn = Instance.new("TextButton")
    mobileToggleBtn.Name = "MobileUIToggle"
    mobileToggleBtn.Size = UDim2.new(0, 74, 0, 26)
    mobileToggleBtn.Position = UDim2.new(0.5, -37, 0, cachedTopBarY + 4)
    mobileToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    mobileToggleBtn.BackgroundTransparency = 0.1
    mobileToggleBtn.BorderSizePixel = 0
    mobileToggleBtn.Font = Enum.Font.GothamBold
    mobileToggleBtn.TextSize = 11
    mobileToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mobileToggleBtn.Text = "NexOs"
    mobileToggleBtn.Visible = false
    mobileToggleBtn.ZIndex = 50
    mobileToggleBtn.Parent = screenGui
    local mtC = Instance.new("UICorner"); mtC.CornerRadius = UDim.new(1, 0); mtC.Parent = mobileToggleBtn
    local mtS = Instance.new("UIStroke"); mtS.Color = PALETTE.Border; mtS.Thickness = 1.2; mtS.Parent = mobileToggleBtn
    makeDraggable(mobileToggleBtn, mobileToggleBtn)
    mobileToggleBtn.MouseButton1Click:Connect(function()
        UI.playSound("open")
        State.uiVisible = true
        UI.animateToggleUI(true)
        UI.updateHUDArrayList()
        UI.updateMenuBlur()
    end)

    -- ========================================================================
    -- TOASTS & NETWORK USERS HUD & WATERMARK
    -- ========================================================================
    toastContainer = Instance.new("Frame")
    toastContainer.Name = "Notifications"
    toastContainer.ZIndex = 30
    toastContainer.AnchorPoint = Vector2.new(1, 1)
    toastContainer.Size = UDim2.new(1, -28, 1, isMobileDevice() and -156 or -84)
    toastContainer.Position = UDim2.new(1, -14, 1, isMobileDevice() and -86 or -16)
    Instance.new("UISizeConstraint", toastContainer).MaxSize = Vector2.new(300, 460)
    toastContainer.BackgroundTransparency = 1; toastContainer.BorderSizePixel = 0; toastContainer.Parent = screenGui
    local toastLayout = Instance.new("UIListLayout"); toastLayout.SortOrder = Enum.SortOrder.LayoutOrder; toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom; toastLayout.Padding = UDim.new(0, 7); toastLayout.Parent = toastContainer

    local networkUsersHUD = Instance.new("Frame")
    networkUsersHUD.Name = "NetworkUsersHUD"
    networkUsersHUD.Size = UDim2.new(0, 185, 0, 0)
    networkUsersHUD.Position = UDim2.new(0, 12, 1, -12)
    networkUsersHUD.AnchorPoint = Vector2.new(0, 1)
    networkUsersHUD.BackgroundColor3 = Color3.fromRGB(15, 15, 19); networkUsersHUD.BackgroundTransparency = 0.35
    networkUsersHUD.BorderSizePixel = 0; networkUsersHUD.Active = true; networkUsersHUD.ZIndex = 10
    networkUsersHUD.AutomaticSize = Enum.AutomaticSize.Y
    networkUsersHUD.Visible = S.NetworkTags and S.ShowNetworkUsersHUD
    networkUsersHUD.Parent = screenGui
    local netCorner = Instance.new("UICorner"); netCorner.CornerRadius = UDim.new(0, 5); netCorner.Parent = networkUsersHUD
    local netStroke = Instance.new("UIStroke"); netStroke.Color = Color3.fromRGB(40, 40, 48); netStroke.Thickness = 1; netStroke.Parent = networkUsersHUD
    local netPadding = Instance.new("UIPadding"); netPadding.PaddingTop = UDim.new(0, 4); netPadding.PaddingBottom = UDim.new(0, 4); netPadding.PaddingLeft = UDim.new(0, 6); netPadding.PaddingRight = UDim.new(0, 6); netPadding.Parent = networkUsersHUD
    local netLayout = Instance.new("UIListLayout"); netLayout.Padding = UDim.new(0, 2); netLayout.Parent = networkUsersHUD

    local netHeader = Instance.new("TextLabel")
    netHeader.Size = UDim2.new(1, 0, 0, 14); netHeader.BackgroundTransparency = 1; netHeader.Font = Enum.Font.GothamBold
    netHeader.TextSize = 10; netHeader.TextColor3 = PALETTE.TextMuted; netHeader.TextXAlignment = Enum.TextXAlignment.Left
    netHeader.Text = "Network Users (0)"; netHeader.Parent = networkUsersHUD
    netHeader.LayoutOrder = -1
    netHeader.ZIndex = 11
    netLayout.SortOrder = Enum.SortOrder.LayoutOrder
    UI.networkUsersHUD = networkUsersHUD; UI.netHeader = netHeader

    local hudBaseY = cachedTopBarY + cachedTopBarH + 4
    do
        local function hudLine(name, text, visible, y, brand)
            local label = Instance.new("TextLabel")
            label.Name = name
            label.Size = UDim2.fromOffset(250, 13)
            label.Position = UDim2.fromOffset(12, y)
            label.BackgroundTransparency = 1
            label.Font = brand and Enum.Font.GothamBold or Enum.Font.Code
            label:SetAttribute("KeepFont", not brand)
            label.TextTruncate = Enum.TextTruncate.AtEnd
            label.TextSize = brand and 10 or 9
            label.TextStrokeColor3 = PALETTE.BgWindow
            label.TextStrokeTransparency = brand and 0.42 or 0.56
            label.TextColor3 = brand and State.currentThemeColor or Color3.fromRGB(220, 224, 234)
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Text = text
            label.Visible = visible
            label.Parent = screenGui
            label:GetPropertyChangedSignal("Visible"):Connect(function()
                if label.Visible then
                    label.TextTransparency = 0.55
                    playTween(label, 0.14, {TextTransparency = 0})
                end
            end)
            return label
        end
        hudWatermark = hudLine("Watermark", S.WatermarkLabel or "NexOs v1.0", S.HUDWatermark, hudBaseY, true)
        hudCoords = hudLine("Coordinates", "XYZ: —", S.HUDCoords, hudBaseY + 13)
        hudServerAge = hudLine("ServerAge", "Server Age: —", S.ServerAgeHUD, hudBaseY + 26)
    end

    -- ============================================================================
    -- PANELS: SETTINGS, (CHAT), BINDS (LOCKED POSITION SO NEVER LOST OFF-SCREEN)
    -- ========================================================================
    settingsPanel, settingsContent = createPanel("Settings", 740, UI.Design.settingsHeight, true)
    chatPanel, chatContent = createPanel("Network Chat & Server Users", State.networkPaused and 390 or 680, State.networkPaused and 180 or 405, true)
    chatPanel:SetAttribute("MinResizeW", isMobileDevice() and 320 or 360); chatPanel:SetAttribute("MinResizeH", isMobileDevice() and 200 or 260)
    bindsPanel, bindsContent = createPanel("Keybind Manager", 740, 455, true)

    -- ------------------------------------------------------------------------
    -- (CHAT) TAB: 2-COLUMN BALANCED DESIGN
    -- ------------------------------------------------------------------------
    local chatGrid = Instance.new("Frame")
    chatGrid.Size = UDim2.new(1, -16, 1, -14)
    chatGrid.Position = UDim2.new(0, 8, 0, 7)
    chatGrid.BackgroundTransparency = 1
    chatGrid.ZIndex = 4
    chatGrid.Parent = chatContent

    if State.networkPaused then
        local notice = makeColumnScroller(chatGrid)
        notice.Size = UDim2.fromScale(1, 1)
        UI.addSectionHeader(notice, "Network services")
        for _, name in ipairs({"Network Chat Hub", "Network User Tags"}) do
            UI.addButtonOption(notice, name .. "  /  Paused", function()
                UI.warnNetworkPaused(name)
            end)
        end
    else
    local chatLeftCard = Instance.new("Frame")
    chatLeftCard.Size = UDim2.new(0.48, -4, 1, 0)
    chatLeftCard.Position = UDim2.new(0, 0, 0, 0)
    chatLeftCard.BackgroundColor3 = PALETTE.BgSidebar
    registerTransparencyTarget(chatLeftCard, 0.36, 0.52)
    chatLeftCard.BorderSizePixel = 0
    chatLeftCard.ZIndex = 4
    chatLeftCard.Parent = chatGrid
    local clc = Instance.new("UICorner"); clc.CornerRadius = UDim.new(0, 7); clc.Parent = chatLeftCard
    local cls = Instance.new("UIStroke"); cls.Color = PALETTE.BorderSoft; cls.Thickness = 1; cls.Parent = chatLeftCard

    local chatLeftScroll = makeColumnScroller(chatLeftCard)
    chatLeftScroll.Size = UDim2.new(1, -12, 1, -12)
    chatLeftScroll.Position = UDim2.new(0, 6, 0, 6)

    UI.addSectionHeader(chatLeftScroll, "Network Chat Hub")
    local chatStatusRow = UI.addInfoRowOption(chatLeftScroll, "Chat Window", (_G.ChatHub_Loaded and "Connected" or "Standby"))
    UI.addToggleOption(chatLeftScroll, "Hide Chat When Viewing Modules", S.ChatHideOnModules ~= false, function(v)
        S.ChatHideOnModules = v; VH.Config.saveConfig()
    end)

    local function launchFastChatHub(forceReload)
        if VH.launchNetworkChatHub then
            pcall(VH.launchNetworkChatHub, forceReload)
            chatStatusRow:SetValue(forceReload and "Reloaded" or "Launched")
            return
        end
        task.spawn(function()
            local loaded = false
            local primaryUrl = "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/CompatibleScripts/Chathub.lua?t=" .. tostring(os.time())
            local okHttp, remoteCode = pcall(function()
                return game:HttpGet(primaryUrl)
            end)
            if okHttp and type(remoteCode) == "string" and #remoteCode > 100 then
                pcall(function() if writefile then writefile("chatroom_cache.lua", remoteCode) end end)
                pcall(function() if _G.ChatHub_Cleanup then _G.ChatHub_Cleanup() end end)
                local fn = loadstring(remoteCode, "Chathub.lua")
                if fn then task.spawn(fn); loaded = true end
            end
            if not loaded and isfile and readfile and loadstring then
                for _, path in ipairs({"CompatibleScripts/Chathub.lua", "NexOs/CompatibleScripts/Chathub.lua", "Chathub.lua", "NexOs/Chathub.lua", "chatroom_cache.lua"}) do
                    if isfile(path) then
                        local code = readfile(path)
                        if code and #code > 100 then
                            local fn = loadstring(code, path)
                            if fn then task.spawn(fn); loaded = true; break end
                        end
                    end
                end
            end
            chatStatusRow:SetValue(loaded and "Connected" or "Standby")
        end)
    end

    UI.addToggleOption(chatLeftScroll, "Enable Network Chat Hub", S.NetworkChat, function(v)
        S.NetworkChat = v; VH.Config.saveConfig()
        if v then task.spawn(launchFastChatHub)
        else
            if _G.ChatHub_Cleanup then pcall(_G.ChatHub_Cleanup) end
            local oldChat = game:GetService("CoreGui"):FindFirstChild("DiscordNetworkHub") or game:GetService("CoreGui"):FindFirstChild("ChatRoom")
            if oldChat then oldChat:Destroy() end
            chatStatusRow:SetValue("Disabled")
        end
    end)
    UI.addButtonOption(chatLeftScroll, "Launch / Reload External Chat", function()
        launchFastChatHub(true)
        UI.showToast("Network Chat reloading latest!", State.currentThemeColor)
    end)

    UI.addSectionHeader(chatLeftScroll, "Quick In-Game Broadcast")
    UI.addTextboxOption(chatLeftScroll, "Send Chat / Macro Message", "Type message & press Enter...", function(txt)
        if not txt or txt == "" then return end
        pcall(function()
            local tcs = Services.TextChatService or game:GetService("TextChatService")
            if tcs and tcs.ChatVersion == Enum.ChatVersion.TextChatService then
                local ch = tcs.TextChannels:FindFirstChild("RBXGeneral")
                if ch then ch:SendAsync(txt) end
            else
                local sayMsg = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
                sayMsg = sayMsg and sayMsg:FindFirstChild("SayMessageRequest")
                if sayMsg then sayMsg:FireServer(txt, "All") end
            end
        end)
    end)

    local chatRightCard = Instance.new("Frame")
    chatRightCard.Size = UDim2.new(0.52, -4, 1, 0)
    chatRightCard.Position = UDim2.new(0.48, 4, 0, 0)
    chatRightCard.BackgroundColor3 = PALETTE.BgSidebar
    registerTransparencyTarget(chatRightCard, 0.36, 0.52)
    chatRightCard.BorderSizePixel = 0
    chatRightCard.ZIndex = 4
    chatRightCard.Parent = chatGrid
    local crc = Instance.new("UICorner"); crc.CornerRadius = UDim.new(0, 7); crc.Parent = chatRightCard
    local crs = Instance.new("UIStroke"); crs.Color = PALETTE.BorderSoft; crs.Thickness = 1; crs.Parent = chatRightCard

    local chatRightTop = Instance.new("Frame")
    chatRightTop.Size = UDim2.new(1, -12, 0, 160); chatRightTop.Position = UDim2.new(0, 6, 0, 6)
    chatRightTop.BackgroundTransparency = 1; chatRightTop.ZIndex = 4; chatRightTop.Parent = chatRightCard
    chatRightTop:SetAttribute("UseCardSurface", true)
    local crtL = Instance.new("UIListLayout"); crtL.Padding = UDim.new(0, 4); crtL.Parent = chatRightTop

    UI.addSectionHeader(chatRightTop, "Network Users in Server")
    local chatNetMasterToggle = UI.addToggleOption(chatRightTop, "Network User Tags (Module)", S.NetworkTags, function(v)
        local mod = UI.moduleButtons and UI.moduleButtons["Network User Tags"]
        if mod and mod.SetActive then
            mod.SetActive(v)
        else
            S.NetworkTags = v
            if UI.networkUsersHUD then UI.networkUsersHUD.Visible = v and S.ShowNetworkUsersHUD end
            if not v and VH.clearNetworkTags then VH.clearNetworkTags() end
            VH.Config.saveConfig()
        end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
    end)
    local chatHudToggle = UI.addToggleOption(chatRightTop, "Show Network Users HUD", S.ShowNetworkUsersHUD, function(v)
        S.ShowNetworkUsersHUD = v
        if UI.networkUsersHUD then UI.networkUsersHUD.Visible = S.NetworkTags and v end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
        VH.Config.saveConfig()
    end)
    local chatHeadToggle = UI.addToggleOption(chatRightTop, "Show Player Head Tags", S.ShowNetworkHeadTags, function(v)
        S.ShowNetworkHeadTags = v
        if not v then
            for username, bill in pairs(State.networkTagsPool) do
                pcall(function() bill:Destroy() end)
                State.networkTagsPool[username] = nil
            end
        elseif VH.forceRefreshNetworkUsers then
            pcall(VH.forceRefreshNetworkUsers)
        end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
        VH.Config.saveConfig()
    end)
    UI.addButtonOption(chatRightTop, "Force Refresh Network Users", function()
        if VH.forceRefreshNetworkUsers then
            pcall(VH.forceRefreshNetworkUsers)
        elseif VH.runNetworkTagsSync then
            pcall(VH.runNetworkTagsSync)
        end
        if UI.refreshChatPanelUsers then pcall(UI.refreshChatPanelUsers) end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
        UI.showToast("Network users refreshed!", State.currentThemeColor)
    end)

    UI.syncNetworkModuleControls = function()
        pcall(function()
            if chatNetMasterToggle and chatNetMasterToggle.Set then chatNetMasterToggle.Set(S.NetworkTags) end
            if chatHudToggle and chatHudToggle.Set then chatHudToggle.Set(S.ShowNetworkUsersHUD) end
            if chatHeadToggle and chatHeadToggle.Set then chatHeadToggle.Set(S.ShowNetworkHeadTags) end
            if UI._netDrawerHudToggle and UI._netDrawerHudToggle.Set then UI._netDrawerHudToggle.Set(S.ShowNetworkUsersHUD) end
            if UI._netDrawerHeadToggle and UI._netDrawerHeadToggle.Set then UI._netDrawerHeadToggle.Set(S.ShowNetworkHeadTags) end
        end)
    end

    local netListFrame = Instance.new("Frame")
    netListFrame.Size = UDim2.new(1, -12, 1, -180); netListFrame.Position = UDim2.new(0, 6, 0, 174)
    netListFrame.BackgroundColor3 = PALETTE.BgPanel; registerTransparencyTarget(netListFrame, 0.28, 0.46); netListFrame.BorderSizePixel = 0; netListFrame.ZIndex = 4; netListFrame.Parent = chatRightCard
    local netListCorner = Instance.new("UICorner"); netListCorner.CornerRadius = UDim.new(0, 6); netListCorner.Parent = netListFrame
    local netListStroke = Instance.new("UIStroke"); netListStroke.Color = PALETTE.BorderSoft; netListStroke.Parent = netListFrame

    local netListScroll = Instance.new("ScrollingFrame")
    netListScroll.Size = UDim2.new(1, -8, 1, -8); netListScroll.Position = UDim2.new(0, 4, 0, 4)
    netListScroll.BackgroundTransparency = 1; netListScroll.BorderSizePixel = 0
    netListScroll.CanvasSize = UDim2.new(0, 0, 0, 0); netListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; netListScroll.ZIndex = 4; netListScroll.Parent = netListFrame
    styleScrollBar(netListScroll, 3)
    local netListPad = Instance.new("UIPadding"); netListPad.PaddingRight = UDim.new(0, 6); netListPad.Parent = netListScroll
    local netListLayout = Instance.new("UIListLayout"); netListLayout.Padding = UDim.new(0, 4); netListLayout.Parent = netListScroll

    local lastChatPanelUsersSignature = ""
    local function refreshChatPanelUsers()
        local activeMap = State.activeNetworkUsersInServer or {}
        local pool = State.networkTagsPool or {}
        local merged = {}
        for uname, udata in pairs(activeMap) do
            merged[uname] = type(udata) == "table" and udata or {}
        end
        for uname, _ in pairs(pool) do
            if not merged[uname] then merged[uname] = {} end
        end

        local names = {}
        for uname, _ in pairs(merged) do table.insert(names, uname) end
        table.sort(names)

        local sigParts = {}
        for _, uname in ipairs(names) do
            local d = merged[uname]
            table.insert(sigParts, uname .. ":" .. tostring(d.executor or "") .. ":" .. tostring(d.is_admin == true))
        end
        local sig = tostring(S.NetworkTags ~= false) .. "|" .. table.concat(sigParts, ",")
        if sig == lastChatPanelUsersSignature and #netListScroll:GetChildren() > 1 then return end
        lastChatPanelUsersSignature = sig
        for _, ch in ipairs(netListScroll:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
        end
        if not S.NetworkTags then
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 26); lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 10; lbl.TextColor3 = PALETTE.TextDim; lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.Text = "Network User Tags module is disabled."; lbl.Parent = netListScroll
        elseif #names == 0 then
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 26); lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 10; lbl.TextColor3 = PALETTE.TextDim; lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.Text = "No other NexOs users detected in this server yet."; lbl.Parent = netListScroll
        else
            for _, uname in ipairs(names) do
                local d = merged[uname] or {}
                local p = Services.Players:FindFirstChild(uname)
                local disp = p and p.DisplayName or uname
                local execName = tostring(d.executor or "NexOs")
                local isAdm = (d.is_admin == true) or (d.is_sub_admin == true)
                local card = Instance.new("Frame")
                card.Size = UDim2.new(1, 0, 0, 26); card.BackgroundColor3 = PALETTE.BgSurface; card.BorderSizePixel = 0; card.Parent = netListScroll
                local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 5); cc.Parent = card
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -12, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0); lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 10; lbl.TextColor3 = PALETTE.TextMain
                lbl.RichText = true
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.TextTruncate = Enum.TextTruncate.AtEnd
                local prefix = isAdm and "👑 " or "<font color='#2ECC71'>●</font> "
                local nameDisplay = (disp ~= uname) and string.format("%s (@%s)", disp, uname) or ("@" .. uname)
                lbl.Text = string.format("%s%s  <font color='#9ba3af'>[%s]</font>", prefix, nameDisplay, execName)
                lbl.Parent = card
            end
        end
    end
    UI.refreshChatPanelUsers = refreshChatPanelUsers
    refreshChatPanelUsers()
    end

    -- ------------------------------------------------------------------------
    -- BINDS TAB: TOOLBAR + FILTER + 2-COLUMN COMPACT KEYBIND GRID
    -- ------------------------------------------------------------------------
    local bindsToolbar = Instance.new("Frame")
    bindsToolbar.Size = UDim2.new(1, -16, 0, 70)
    bindsToolbar.Position = UDim2.new(0, 8, 0, 8)
    bindsToolbar.BackgroundColor3 = PALETTE.BgSidebar
    registerTransparencyTarget(bindsToolbar, 0.36, 0.52)
    bindsToolbar.BorderSizePixel = 0
    bindsToolbar.ZIndex = 5
    bindsToolbar.Parent = bindsContent
    local btc = Instance.new("UICorner"); btc.CornerRadius = UDim.new(0, 6); btc.Parent = bindsToolbar
    local bts = Instance.new("UIStroke"); bts.Color = PALETTE.BorderSoft; bts.Parent = bindsToolbar

    local bindsSearch = Instance.new("TextBox")
    bindsSearch.Size = UDim2.fromOffset(314, 26)
    bindsSearch.Position = UDim2.fromOffset(7, 5)
    bindsSearch.BackgroundColor3 = PALETTE.BgPanel
    bindsSearch.BorderSizePixel = 0; bindsSearch.Font = Enum.Font.Gotham; bindsSearch.TextSize = 10
    bindsSearch.TextColor3 = Color3.fromRGB(255, 255, 255); bindsSearch.PlaceholderColor3 = PALETTE.TextDim
    bindTr(bindsSearch, "PlaceholderText", "Search binds..."); bindsSearch.Text = ""; bindsSearch.ClearTextOnFocus = false
    bindsSearch.ZIndex = 6; bindsSearch.Parent = bindsToolbar
    bindsSearch.TextSize = 10
    do
        local outline = Instance.new("UIStroke", bindsSearch)
        outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        outline.Color = PALETTE.Border
        bindsSearch.Focused:Connect(function() playTween(outline, 0.14, {Color = State.currentThemeColor}) end)
        bindsSearch.FocusLost:Connect(function() playTween(outline, 0.14, {Color = PALETTE.Border}) end)
    end
    local bsc = Instance.new("UICorner"); bsc.CornerRadius = UDim.new(0, 5); bsc.Parent = bindsSearch
    local bsp = Instance.new("UIPadding"); bsp.PaddingLeft = UDim.new(0, 7); bsp.PaddingRight = UDim.new(0, 7); bsp.Parent = bindsSearch

    local bindsFilterMode = "All"
    local bindsFilterBtns = {}
    local filterContainer = Instance.new("Frame")
    filterContainer.Size = UDim2.new(1, -16, 0, 32)
    filterContainer.Position = UDim2.fromOffset(7, 35)
    filterContainer.BackgroundTransparency = 1
    filterContainer.ZIndex = 6
    filterContainer.Parent = bindsToolbar
    local fcLayout = Instance.new("UIGridLayout")
    fcLayout.CellPadding = UDim2.fromOffset(4, 4)
    fcLayout.SortOrder = Enum.SortOrder.LayoutOrder
    fcLayout.Parent = filterContainer

    local bindItems = {}
    local bindsGridScroll
    local bindCount = Instance.new("TextLabel")
    bindCount.Size = UDim2.fromOffset(136, 24)
    bindCount.Position = UDim2.fromOffset(342, 5)
    bindCount.BackgroundTransparency = 1
    bindCount.Font = Enum.Font.GothamMedium
    bindCount.TextSize = 11
    bindCount.TextColor3 = PALETTE.TextMuted
    bindCount.ZIndex = 6
    bindCount.Parent = bindsToolbar
    local function refreshBindsFilter()
        local shown, keys = 0, {}
        for _, item in ipairs(bindItems) do
            local key = item.Opt.GetKey()
            if key and key ~= Enum.KeyCode.Unknown then keys[key] = (keys[key] or 0) + 1 end
        end
        local q = (bindsSearch.Text or ""):lower():match("^%s*(.-)%s*$")
        for _, item in ipairs(bindItems) do
            local matchesText = (q == "") or (item.Name:lower():find(q, 1, true) ~= nil) or (tr(item.Name):lower():find(q, 1, true) ~= nil)
            local key = item.Opt.GetKey()
            local isBound = key and key ~= Enum.KeyCode.Unknown
            local duplicate = isBound and keys[key] > 1 or false
            if item.Opt.hasConflict ~= duplicate then
                item.Opt.hasConflict = duplicate
                if item.Opt.paint then item.Opt.paint() end
            end
            if isBound then
                local caption = key.Name:gsub("^Left", "L "):gsub("^Right", "R "):gsub("Control", "Ctrl")
                matchesText = matchesText or key.Name:lower():find(q, 1, true) ~= nil or caption:lower():find(q, 1, true) ~= nil
            end
            local matchesCat = (bindsFilterMode == "All")
                or (bindsFilterMode == "Bound" and isBound)
                or (bindsFilterMode == "Conflicts" and isBound and keys[key] > 1)
                or (bindsFilterMode == item.Group)
            if item.Opt and item.Opt.Row then
                item.Opt.Row.Visible = matchesText and matchesCat
                if item.Opt.Row.Visible then shown = shown + 1 end
            end
        end
        bindCount.Text = tostring(shown) .. " / " .. #bindItems
    end
    UI.refreshBindsFilter = refreshBindsFilter

    for order, fName in ipairs({"All", "Bound", "Conflicts", "System", "Movement", "Combat", "Modules"}) do
        local fb = Instance.new("TextButton")
        fb.LayoutOrder = order
        fb.TextTruncate = Enum.TextTruncate.AtEnd
        fb.BackgroundColor3 = (fName == bindsFilterMode) and PALETTE.BgHover:Lerp(State.currentThemeColor, 0.16) or PALETTE.BgElevated
        fb.BorderSizePixel = 0; fb.AutoButtonColor = false; fb.Font = Enum.Font.GothamBold; fb.TextSize = 11
        fb.TextColor3 = Color3.fromRGB(255, 255, 255); bindTr(fb, "Text", fName); fb.ZIndex = 6; fb.Parent = filterContainer
        local fbc = Instance.new("UICorner"); fbc.CornerRadius = UDim.new(0, 4); fbc.Parent = fb
        bindsFilterBtns[fName] = fb
        fb.Activated:Connect(function()
            UI.playSound("click")
            bindsFilterMode = fName
            if bindsGridScroll then bindsGridScroll.CanvasPosition = Vector2.zero end
            for k, b in pairs(bindsFilterBtns) do
                playTween(b, 0.15, {BackgroundColor3 = (k == fName) and PALETTE.BgHover:Lerp(State.currentThemeColor, 0.16) or PALETTE.BgElevated})
            end
            refreshBindsFilter()
        end)
    end
    table.insert(themeToggles, function()
        for k, b in pairs(bindsFilterBtns) do
            b.BackgroundColor3 = (k == bindsFilterMode) and PALETTE.BgHover:Lerp(State.currentThemeColor, 0.16) or PALETTE.BgElevated
        end
    end)

    local saveBindsBtn = Instance.new("TextButton")
    saveBindsBtn.Size = UDim2.fromOffset(101, 26); saveBindsBtn.Position = UDim2.new(1, -218, 0, 5)
    saveBindsBtn.BackgroundColor3 = PALETTE.BgHover; saveBindsBtn.BorderSizePixel = 0; saveBindsBtn.AutoButtonColor = false
    saveBindsBtn.Font = Enum.Font.GothamBold; saveBindsBtn.TextSize = 10; saveBindsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    bindTr(saveBindsBtn, "Text", "Save Binds"); saveBindsBtn.ZIndex = 6; saveBindsBtn.Parent = bindsToolbar
    local sbc = Instance.new("UICorner"); sbc.CornerRadius = UDim.new(0, 4); sbc.Parent = saveBindsBtn
    saveBindsBtn.Activated:Connect(function()
        UI.playSound("toggle_on")
        VH.Config.saveConfig()
        UI.showToast("All keybinds saved!", Color3.fromRGB(50, 195, 75))
    end)

    local clearBindsBtn = Instance.new("TextButton")
    clearBindsBtn.Size = UDim2.fromOffset(101, 26); clearBindsBtn.Position = UDim2.new(1, -111, 0, 5)
    clearBindsBtn.BackgroundColor3 = Color3.fromRGB(53, 29, 34); clearBindsBtn.BorderSizePixel = 0; clearBindsBtn.AutoButtonColor = false
    clearBindsBtn.Font = Enum.Font.GothamBold; clearBindsBtn.TextSize = 10; clearBindsBtn.TextColor3 = Color3.fromRGB(255, 161, 158)
    bindTr(clearBindsBtn, "Text", "Clear Mod Binds"); clearBindsBtn.ZIndex = 6; clearBindsBtn.Parent = bindsToolbar
    local cbc = Instance.new("UICorner"); cbc.CornerRadius = UDim.new(0, 4); cbc.Parent = clearBindsBtn
    clearBindsBtn.Activated:Connect(function()
        UI.playSound("toggle_off")
        S.ModuleBinds = {}
        for _, item in ipairs(bindItems) do
            if item.Dynamic and item.Opt and item.Opt.SetKey then
                item.Opt.SetKey(Enum.KeyCode.Unknown)
            end
        end
        VH.Config.saveConfig()
        refreshBindsFilter()
        UI.showToast("Cleared all dynamic module binds!", Color3.fromRGB(241, 196, 15))
    end)

    local bindsTip = Instance.new("TextLabel")
    bindsTip.Size = UDim2.new(1, -172, 0, 16); bindsTip.Position = UDim2.new(0, 10, 0, 84)
    bindsTip.TextTruncate = Enum.TextTruncate.AtEnd
    bindsTip.BackgroundTransparency = 1; bindsTip.Font = Enum.Font.Gotham; bindsTip.TextSize = 10
    bindsTip.TextColor3 = PALETTE.TextDim; bindsTip.TextXAlignment = Enum.TextXAlignment.Left
    bindTr(bindsTip, "Text", "Left-click a key button to bind  •  Right-click or press Backspace/Delete to clear  •  Esc to cancel")
    bindsTip.ZIndex = 5; bindsTip.Parent = bindsContent

    local pcMobileConfigTargets = {}
    local function canShowMobileConfigControls()
        if isIdentifiedAsMobile() then return true end
        if UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds") then return false end
        return not (State.S and State.S.DisabledModules and State.S.DisabledModules["Mobile Floating Binds"] == true)
    end
    local function registerPCMobileConfigTarget(ctrl)
        local obj = (type(ctrl) == "table" and ctrl.Row) or ctrl
        if obj then
            table.insert(pcMobileConfigTargets, obj)
            pcall(function() obj.Visible = canShowMobileConfigControls() end)
        end
        return ctrl
    end
    UI.syncPCMobileConfigVisibility = function()
        local vis = canShowMobileConfigControls()
        for _, obj in ipairs(pcMobileConfigTargets) do
            if obj and obj.Parent then
                pcall(function() obj.Visible = vis end)
            end
        end
    end

    local openMobShortcutsBtn = Instance.new("TextButton")
    openMobShortcutsBtn.Size = UDim2.new(0, 148, 0, 18)
    openMobShortcutsBtn.Position = UDim2.new(1, -156, 0, 83)
    openMobShortcutsBtn.BackgroundColor3 = PALETTE.BgElevated
    openMobShortcutsBtn.BorderSizePixel = 0
    openMobShortcutsBtn.AutoButtonColor = false
    openMobShortcutsBtn.Font = Enum.Font.GothamBold
    openMobShortcutsBtn.TextSize = 9.5
    openMobShortcutsBtn.TextColor3 = Color3.fromRGB(240, 244, 255)
    bindTr(openMobShortcutsBtn, "Text", "Mobile Floating Binds")
    openMobShortcutsBtn.ZIndex = 6
    openMobShortcutsBtn.Parent = bindsContent
    registerPCMobileConfigTarget(openMobShortcutsBtn)
    Instance.new("UICorner", openMobShortcutsBtn).CornerRadius = UDim.new(0, 4)
    local omsStroke = Instance.new("UIStroke", openMobShortcutsBtn); omsStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; omsStroke.Color = PALETTE.Border; omsStroke.Thickness = 1
    openMobShortcutsBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        local mb = UI.moduleButtons and UI.moduleButtons["Mobile Floating Binds"]
        if mb and mb.IsActive and not mb.IsActive() and mb.SetActive then
            mb.SetActive(true)
        end
        if UI.openMobileFloatingBindsManager then
            UI.openMobileFloatingBindsManager()
        end
    end)

    bindsGridScroll = Instance.new("ScrollingFrame")
    bindsGridScroll.Size = UDim2.new(1, -16, 1, -114)
    bindsGridScroll.Position = UDim2.fromOffset(8, 108)
    bindsGridScroll.BackgroundTransparency = 1; bindsGridScroll.BorderSizePixel = 0
    bindsGridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    bindsGridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; bindsGridScroll.ZIndex = 4
    bindsGridScroll:SetAttribute("UseCardSurface", true)
    bindsGridScroll.Parent = bindsContent
    styleScrollBar(bindsGridScroll, 4)
    local bgsPad = Instance.new("UIPadding"); bgsPad.PaddingRight = UDim.new(0, 8); bgsPad.Parent = bindsGridScroll

    local bindsGrid = Instance.new("UIGridLayout")
    bindsGrid.CellSize = isMobileDevice() and UDim2.new(1, -3, 0, 42) or UDim2.new(0.5, -5, 0, 31)
    bindsGrid.CellPadding = UDim2.new(0, 8, 0, 2)
    bindsGrid.SortOrder = Enum.SortOrder.LayoutOrder
    bindsGrid.Parent = bindsGridScroll

    do
        local function fitBindings()
            local w = bindsPanel.Size.X.Offset
            local compact = w < 600
            local touch = isMobileDevice()
            local h = bindsPanel.Size.Y.Offset < 280 and 24 or (touch and 32 or 26)
            local cols = compact and 4 or 7
            local filterH = compact and 2*h+4 or h
            local toolbarH = h+filterH+16
            local buttonW = compact and 76 or 101
            local available = w-16-2*buttonW-28
            local counter = available >= 235 and 81 or 0
            local top = toolbarH + 16
            bindsToolbar.Size = UDim2.new(1, -16, 0, toolbarH)
            bindsSearch.Size = UDim2.fromOffset(math.max(55, available-counter), h)
            bindCount.Visible = counter > 0
            bindCount.Size = UDim2.fromOffset(counter, h)
            bindCount.Position = UDim2.fromOffset(7+available-counter, 5)
            for i, control in ipairs({saveBindsBtn, clearBindsBtn}) do
                control.Size = UDim2.fromOffset(buttonW,h)
                control.Position = UDim2.new(1, -7-buttonW-(2-i)*(buttonW+5), 0, 5)
                control.TextSize = compact and 9 or 10
                control.TextWrapped = true
            end
            filterContainer.Position = UDim2.fromOffset(7,h+10)
            filterContainer.Size = UDim2.new(1,-14,0,filterH)
            fcLayout.FillDirectionMaxCells = cols
            fcLayout.CellSize = UDim2.new(1/cols,-4,0,h)
            for _, filter in pairs(bindsFilterBtns) do filter.TextSize = w < 370 and 9 or 11 end
            bindsTip.Visible = not compact
            bindsTip.Position = UDim2.fromOffset(10,top)
            openMobShortcutsBtn.Position = UDim2.new(1,-156,0,top)
            openMobShortcutsBtn.Size = UDim2.fromOffset(148,touch and 26 or 18)
            top += touch and 32 or 23
            bindsGridScroll.Size = UDim2.new(1,-16,1,-top-6)
            bindsGridScroll.Position = UDim2.fromOffset(8,top)
            bindsGrid.CellSize = UDim2.new(compact and 1 or 0.5,-5,0,touch and 42 or 31)
        end
        bindsPanel:GetPropertyChangedSignal("Size"):Connect(fitBindings)
        fitBindings()
    end

    local function registerBindItem(group, label, defKey, cb, dynamic)
        local opt = UI.addKeybindOption(bindsGridScroll, label, defKey, function(k)
            cb(k)
            refreshBindsFilter()
        end)
        opt.Row.LayoutOrder = #bindItems + 1
        table.insert(bindItems, { Group = group, Name = label, Opt = opt, Dynamic = dynamic })
    end

    registerBindItem("System", "Menu Toggle Key", S.UIToggleKey or Enum.KeyCode.RightControl, function(k)
        S.UIToggleKey = k
        if UI.syncMenuToggleBindDisplay then pcall(UI.syncMenuToggleBindDisplay, "Binds") end
        VH.Config.saveConfig()
    end)
    registerBindItem("System", "Panic (Disable All)", S.PanicKey or Enum.KeyCode.End, function(k) S.PanicKey = k; VH.Config.saveConfig() end)
    registerBindItem("System", "Trigger Macro", S.MacroKey or Enum.KeyCode.H, function(k) S.MacroKey = k; VH.Config.saveConfig() end)
    registerBindItem("System", "Grab User ID", S.UserIDGrabKey or Enum.KeyCode.K, function(k) S.UserIDGrabKey = k; VH.Config.saveConfig() end)

    registerBindItem("Movement", "Sprint Speed Boost", S.SprintKey or Enum.KeyCode.LeftShift, function(k)
        S.SprintKey, S.SprintKeyConfigured = k, true
        if VH.Utils.endSprintHold then VH.Utils.endSprintHold() end
        VH.Config.saveConfig()
    end)
    registerBindItem("Movement", "Fly Mode", S.FlyKey or Enum.KeyCode.Unknown, function(k) S.FlyKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Fly Bypass", S.FlyBypassKey or Enum.KeyCode.Unknown, function(k) S.FlyBypassKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "NoClip", S.NoClipKey or Enum.KeyCode.Unknown, function(k) S.NoClipKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Infinite Jump", S.InfJumpKey or Enum.KeyCode.Unknown, function(k) S.InfJumpKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Auto Bunnyhop", S.BHopKey or Enum.KeyCode.Unknown, function(k) S.BHopKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Ghost Mode", S.GhostKey or Enum.KeyCode.Unknown, function(k) S.GhostKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Blink Teleport", S.BlinkKey or Enum.KeyCode.Unknown, function(k) S.BlinkKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Jump Power", S.JumpStrengthKey or Enum.KeyCode.Unknown, function(k) S.JumpStrengthKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Wall Walk", S.WallWalkKey or Enum.KeyCode.Unknown, function(k) S.WallWalkKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Dash Keybind", S.DashKey or Enum.KeyCode.X, function(k) S.DashKey = k; VH.Config.saveConfig() end)
    registerBindItem("Movement", "Rewind Toggle Key", S.RewindKey or Enum.KeyCode.Unknown, function(k) S.RewindKey = k; VH.Config.saveConfig() end)

    registerBindItem("Combat", "Walk Fling", S.WalkFlingKey or Enum.KeyCode.Unknown, function(k) S.WalkFlingKey = k; VH.Config.saveConfig() end)
    registerBindItem("Combat", "Grab Player", S.GrabPlayerKey or Enum.KeyCode.G, function(k) S.GrabPlayerKey = k; VH.Config.saveConfig() end)
    registerBindItem("Combat", "Aimbot Hold", S.AimbotHoldKey or Enum.KeyCode.Unknown, function(k) S.AimbotHoldKey = k; VH.Config.saveConfig() end)
    registerBindItem("Combat", "Auto Clicker", S.AutoClickerKey or Enum.KeyCode.Unknown, function(k) S.AutoClickerKey = k; VH.Config.saveConfig() end)
    registerBindItem("Combat", "Tool Kill Aura", S.KillAuraKey or Enum.KeyCode.Unknown, function(k) S.KillAuraKey = k; VH.Config.saveConfig() end)
    registerBindItem("Combat", "Triggerbot", S.TriggerbotKey or Enum.KeyCode.Unknown, function(k) S.TriggerbotKey = k; VH.Config.saveConfig() end)

    registerBindItem("Modules", "Viewport ESP", S.ViewportESPKey or Enum.KeyCode.P, function(k) S.ViewportESPKey = k; VH.Config.saveConfig() end)
    registerBindItem("Modules", "Minimap", S.MinimapKey or Enum.KeyCode.Unknown, function(k) S.MinimapKey = k; VH.Config.saveConfig() end)
    registerBindItem("Modules", "Click Teleport", S.ClickTeleportKey or Enum.KeyCode.Unknown, function(k) S.ClickTeleportKey = k; VH.Config.saveConfig() end)
    registerBindItem("Modules", "Click Delete", S.ClickDeleteKey or Enum.KeyCode.Unknown, function(k) S.ClickDeleteKey = k; VH.Config.saveConfig() end)
    registerBindItem("Modules", "Freecam / Spectate", S.FreecamKey or Enum.KeyCode.Unknown, function(k) S.FreecamKey = k; VH.Config.saveConfig() end)
    registerBindItem("Modules", "FE Emotes Hub", S.EmoteHubKey or Enum.KeyCode.Comma, function(k)
        S.EmoteHubKey = k
        if UI.syncFunBindButtons then pcall(UI.syncFunBindButtons) end
        VH.Config.saveConfig()
    end)
    registerBindItem("Modules", "AnimPicker Menu", S.AnimPickerKey or Enum.KeyCode.Comma, function(k)
        S.AnimPickerKey = k
        if UI.syncFunBindButtons then pcall(UI.syncFunBindButtons) end
        VH.Config.saveConfig()
    end)

    UI.syncCustomBindDisplay = function(bindLabel, keyEnum)
        for _, item in ipairs(bindItems) do
            if item.Name == bindLabel and item.Opt and item.Opt.SetKey then
                item.Opt.SetKey(keyEnum)
            end
        end
        refreshBindsFilter()
    end
    UI._bindsRegistryMenuToggle = function(k)
        for _, item in ipairs(bindItems) do
            if item.Name == "Menu Toggle Key" and item.Opt and item.Opt.SetKey then
                item.Opt.SetKey(k)
            end
        end
        refreshBindsFilter()
    end

    S.ModuleBinds = S.ModuleBinds or {}
    local addedDynamicBinds = {["Sprint Speed Boost"] = true}
    local function ensureDynamicModuleBinds()
        local sortedModNames = {}
        for modName, _ in pairs(UI.moduleButtons) do
            if not addedDynamicBinds[modName] then
                table.insert(sortedModNames, modName)
            end
        end
        table.sort(sortedModNames)
        for _, modName in ipairs(sortedModNames) do
            addedDynamicBinds[modName] = true
            local curBind = Enum.KeyCode.Unknown
            local saved = S.ModuleBinds[modName]
            if type(saved) == "string" then
                local ok, key = pcall(function() return Enum.KeyCode[saved] end)
                if ok and key then curBind = key end
            end
            registerBindItem("Modules", modName, curBind, function(k)
                if k == Enum.KeyCode.Unknown then S.ModuleBinds[modName] = nil
                else S.ModuleBinds[modName] = k.Name end
                VH.Config.saveConfig()
            end, true)
        end
        refreshBindsFilter()
    end
    UI.ensureDynamicModuleBinds = ensureDynamicModuleBinds
    ensureDynamicModuleBinds()
    bindsSearch:GetPropertyChangedSignal("Text"):Connect(function()
        bindsGridScroll.CanvasPosition = Vector2.zero
        refreshBindsFilter()
    end)

    -- ------------------------------------------------------------------------
    -- SETTINGS TAB: SIDEBAR + 2-COLUMN STRUCTURED PAGES (ZERO WASTED SPACE)
    -- ------------------------------------------------------------------------
    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 148, 1, -12); sidebar.Position = UDim2.new(0, 6, 0, 6)
    sidebar.BackgroundColor3 = PALETTE.BgSidebar; registerTransparencyTarget(sidebar, 0.34, 0.52); sidebar.BorderSizePixel = 0; sidebar.ZIndex = 4
    sidebar.Parent = settingsContent
    local sbCorner = Instance.new("UICorner"); sbCorner.CornerRadius = UDim.new(0, 6); sbCorner.Parent = sidebar
    local sbStroke = Instance.new("UIStroke"); sbStroke.Color = PALETTE.BorderSoft; sbStroke.Thickness = 1; sbStroke.Parent = sidebar

    local sbList = Instance.new("ScrollingFrame")
    sbList.CanvasSize = UDim2.fromOffset(0, 0)
    sbList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sbList.ScrollingDirection = Enum.ScrollingDirection.Y
    sbList.ScrollBarThickness = 2
    sbList.ScrollBarImageColor3 = PALETTE.Border
    sbList.BorderSizePixel = 0
    sbList.Size = UDim2.new(1, 0, 1, -76); sbList.BackgroundTransparency = 1; sbList.Parent = sidebar
    local sidebarLayout = Instance.new("UIListLayout"); sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder; sidebarLayout.Padding = UDim.new(0, 5); sidebarLayout.Parent = sbList
    local sidebarPadding = Instance.new("UIPadding"); sidebarPadding.PaddingTop = UDim.new(0, 10); sidebarPadding.PaddingLeft = UDim.new(0, 8); sidebarPadding.PaddingRight = UDim.new(0, 8); sidebarPadding.Parent = sbList

    local sbFooter = Instance.new("Frame")
    sbFooter.Size = UDim2.new(1, -16, 0, 62); sbFooter.Position = UDim2.new(0, 8, 1, -70)
    sbFooter.BackgroundColor3 = PALETTE.BgSurface; sbFooter.BorderSizePixel = 0; sbFooter.Parent = sidebar
    local sbfc = Instance.new("UICorner"); sbfc.CornerRadius = UDim.new(0, 6); sbfc.Parent = sbFooter
    local sbfs = Instance.new("UIStroke"); sbfs.Color = PALETTE.BorderSoft; sbfs.Parent = sbFooter

    local sbSave = Instance.new("TextButton")
    sbSave.Size = UDim2.new(1, -10, 0, 24); sbSave.Position = UDim2.new(0, 5, 0, 5)
    sbSave.BackgroundColor3 = Color3.fromRGB(36, 128, 75); sbSave.BorderSizePixel = 0; sbSave.AutoButtonColor = false
    sbSave.Font = Enum.Font.GothamBold; sbSave.TextSize = 10; sbSave.TextColor3 = Color3.fromRGB(255, 255, 255)
    bindTr(sbSave, "Text", "Save All Config"); sbSave.Parent = sbFooter
    local sbsc = Instance.new("UICorner"); sbsc.CornerRadius = UDim.new(0, 4); sbsc.Parent = sbSave
    sbSave.Activated:Connect(function()
        UI.playSound("toggle_on"); VH.Config.saveConfig(); UI.showToast("Configuration saved!", Color3.fromRGB(50, 195, 75))
    end)

    local sbInfo = Instance.new("TextLabel")
    sbInfo.Size = UDim2.new(1, -10, 0, 22); sbInfo.Position = UDim2.new(0, 5, 0, 34)
    sbInfo.BackgroundTransparency = 1; sbInfo.Font = Enum.Font.GothamMedium; sbInfo.TextSize = 9
    sbInfo.TextColor3 = PALETTE.TextDim; sbInfo.Text = "NexOs v1.0  •  " .. executorName
    sbInfo.TextTruncate = Enum.TextTruncate.AtEnd; sbInfo.Parent = sbFooter

    local mainContent = Instance.new("Frame")
    mainContent.Size = UDim2.new(1, -162, 1, -12); mainContent.Position = UDim2.new(0, 158, 0, 6)
    mainContent.BackgroundTransparency = 1; mainContent.ClipsDescendants = true; mainContent.ZIndex = 4; mainContent.Parent = settingsContent

    local pageTitle = Instance.new("TextLabel")
    pageTitle.Position = UDim2.fromOffset(170, 7)
    pageTitle.Size = UDim2.new(1, -184, 0, 30)
    pageTitle.BackgroundTransparency = 1
    pageTitle.Font = Enum.Font.GothamBold
    pageTitle.TextSize = 16
    pageTitle.TextXAlignment = Enum.TextXAlignment.Left
    pageTitle.TextColor3 = PALETTE.TextPrimary
    pageTitle.TextTruncate = Enum.TextTruncate.AtEnd
    pageTitle.ZIndex = 5
    pageTitle.Parent = settingsContent
    mainContent.Position = UDim2.fromOffset(158, 37)
    mainContent.Size = UDim2.new(1, -162, 1, -43)
    local function createTabPage()
        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundColor3 = PALETTE.BgPanel
        page.BackgroundTransparency = (S.PanelCarbonBg ~= false) and 1 or (isClassicOpaque() and 0.04 or 0.55)
        page.BorderSizePixel = 0
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.None
        page.ScrollingDirection = Enum.ScrollingDirection.Y
        page.Visible = false
        page.ZIndex = 4
        page.Parent = mainContent
        local pageCorner = Instance.new("UICorner"); pageCorner.CornerRadius = UDim.new(0, 6); pageCorner.Parent = page
        page:SetAttribute("UseCardSurface", true)
        table.insert(tabPageTargets, page)
        styleScrollBar(page, 4)
        local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 5); ll.Parent = page
        local pd = Instance.new("UIPadding"); pd.PaddingTop = UDim.new(0, 8); pd.PaddingBottom = UDim.new(0, 8); pd.PaddingLeft = UDim.new(0, 9); pd.PaddingRight = UDim.new(0, 12); pd.Parent = page
        -- AbsoluteContentSize is in screen pixels. CanvasSize uses unscaled offsets.
        local function fitCanvas()
            if not page.Visible or not page.Parent then return end
            local height = math.ceil(ll.AbsoluteContentSize.Y / getAncestorUIScale(page))
            page.CanvasSize = UDim2.fromOffset(0, height + pd.PaddingTop.Offset + pd.PaddingBottom.Offset + 6)
        end
        ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitCanvas)
        page:GetPropertyChangedSignal("Visible"):Connect(fitCanvas)
        page:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCanvas)
        return page
    end

    local function createTwoColRow(parent)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 0)
        row.BackgroundTransparency = 1; row.Parent = parent

        local left = Instance.new("Frame")
        left.Size = UDim2.new(0.5, -4, 0, 0); left.AutomaticSize = Enum.AutomaticSize.Y
        left.BackgroundTransparency = 1; left.Parent = row
        left:SetAttribute("UseCardSurface", true)
        local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 5); ll.Parent = left

        local right = Instance.new("Frame")
        right.Size = UDim2.new(0.5, -4, 0, 0); right.AutomaticSize = Enum.AutomaticSize.Y
        right.Position = UDim2.new(0.5, 4, 0, 0)
        right.BackgroundTransparency = 1; right.Parent = row
        right:SetAttribute("UseCardSurface", true)
        local rl = Instance.new("UIListLayout"); rl.Padding = UDim.new(0, 5); rl.Parent = right

        local stack = Instance.new("UIListLayout")
        stack.SortOrder = Enum.SortOrder.LayoutOrder
        stack.Padding = UDim.new(0, 8)
        right.LayoutOrder = 2
        local function fitRow()
            if not row.Parent then return end
            local scale = getAncestorUIScale(row)
            local leftH = math.ceil(ll.AbsoluteContentSize.Y / scale)
            local rightH = math.ceil(rl.AbsoluteContentSize.Y / scale)
            local height = stack.Parent and (leftH + stack.Padding.Offset + rightH) or math.max(leftH, rightH)
            row.Size = UDim2.new(1, 0, 0, height)
        end
        ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitRow)
        rl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitRow)
        parent:GetPropertyChangedSignal("Visible"):Connect(fitRow)
        local function columns()
            local single = settingsPanel.Size.X.Offset < 645
            stack.Parent = single and row or nil
            left.Size = UDim2.new(single and 1 or 0.5, single and 0 or -4, 0, 0)
            right.Size = left.Size
            left.Position = UDim2.fromOffset(0, 0)
            right.Position = single and UDim2.fromOffset(0, 0) or UDim2.new(0.5, 4, 0, 0)
            fitRow()
        end
        settingsPanel:GetPropertyChangedSignal("Size"):Connect(columns)
        columns()
        return left, right
    end

    local pageProfiles = createTabPage()
    local pageUI = createTabPage()
    local pageHUD = createTabPage()
    local pageInput = createTabPage()
    local pageConfig = createTabPage()
    local pageModules = createTabPage()

    local currentSelectedSettingsTabName = nil
    local tabPages = {
        ["Profiles"] = pageProfiles, ["UI Customization"] = pageUI,
        ["HUD Settings"] = pageHUD, ["Input & Macros"] = pageInput,
        ["System & Config"] = pageConfig, ["Module Manager"] = pageModules
    }

    local findSetting=Instance.new("TextBox")
    findSetting.Name="FindSetting"
    findSetting.BackgroundColor3=PALETTE.BgElevated
    findSetting.TextColor3=PALETTE.TextPrimary
    findSetting.PlaceholderColor3=PALETTE.TextMuted
    findSetting.BorderSizePixel=0
    findSetting.TextSize=11
    findSetting.Text=""
    findSetting.ClearTextOnFocus=false
    findSetting.ClipsDescendants=true
    findSetting.TextXAlignment=Enum.TextXAlignment.Left
    findSetting.TextTruncate=Enum.TextTruncate.AtEnd
    local inset=Instance.new("UIPadding",findSetting)
    inset.PaddingLeft=UDim.new(0,7)
    inset.PaddingRight=UDim.new(0,7)
    findSetting.Focused:Connect(function() findSetting.TextTruncate=Enum.TextTruncate.None end)
    findSetting.FocusLost:Connect(function() findSetting.TextTruncate=Enum.TextTruncate.AtEnd end)
    bindTr(findSetting,"PlaceholderText","Search settings")
    findSetting.ZIndex=7
    findSetting.Parent=settingsContent
    Instance.new("UICorner",findSetting).CornerRadius=UDim.new(0,4)
    local function selectSettingsTab(tabName)
        if findSetting.Text~="" then findSetting.Text="" end
        local changed = currentSelectedSettingsTabName ~= tabName
        currentSelectedSettingsTabName = tabName
        pageTitle.Text = tr(tabName)
        for name, page in pairs(tabPages) do
            if name == tabName then
                page.Visible = true
                if changed and State.S.UIAnimations ~= false then
                    page.Position = UDim2.new(0, 9, 0, 0)
                    playTween(page, 0.20, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
                elseif changed then
                    page.Position = UDim2.new(0, 0, 0, 0)
                end
            else
                page.Visible = false
            end
        end
        for _, btn in ipairs(sbList:GetChildren()) do
            if btn:IsA("TextButton") then
                local on = ((btn:GetAttribute("TabId") or btn.Text) == tabName)
                local rail = btn:FindFirstChild("Selection")
                if rail then
                    rail.BackgroundColor3 = State.currentThemeColor
                    if changed then
                        playTween(rail, 0.2, {Size = UDim2.fromOffset(3, on and 18 or 0)})
                    end
                end
                playTween(btn, 0.16, {
                    BackgroundColor3 = on and PALETTE.BgHover or PALETTE.BgSidebar,
                    TextColor3 = on and Color3.fromRGB(255, 255, 255) or PALETTE.TextMuted
                }, Enum.EasingStyle.Quad)
            end
        end
        if changed and tabName == "Module Manager" and UI.refreshDisabledModulesList then
            pcall(UI.refreshDisabledModulesList)
        end
    end

    do
        local results=Instance.new("ScrollingFrame")
        results.Name="SettingMatches"
        results.ClipsDescendants=true
        results.Size=UDim2.fromScale(1,1)
        results.BackgroundColor3=PALETTE.BgPanel
        results.BorderSizePixel=0
        results.ZIndex=8
        results.Visible=false
        results.ScrollBarThickness=3
        results.CanvasSize=UDim2.fromOffset(0,0)
        results.AutomaticCanvasSize=Enum.AutomaticSize.Y
        results.Parent=mainContent
        local layout=Instance.new("UIListLayout",results)
        layout.Padding=UDim.new(0,3)
        layout.SortOrder=Enum.SortOrder.Name
        findSetting:GetPropertyChangedSignal("Text"):Connect(function()
            local q=findSetting.Text:match("^%s*(.-)%s*$"):lower()
            for _,b in ipairs(results:GetChildren()) do if b:IsA("TextButton") then b:Destroy() end end
            results.Visible=q~=""
            for name,page in pairs(tabPages) do
                page.Visible = q=="" and name==currentSelectedSettingsTabName
            end
            results.CanvasPosition=Vector2.zero
            if q=="" then return end
            local count=0
            for name,page in pairs(tabPages) do
                for _,node in ipairs(page:GetDescendants()) do
                    local key=node:GetAttribute("SearchKey")
                    if key and (key.." "..tr(key).." "..tr(name)):lower():find(q,1,true) then
                        local parent=node
                        while parent and parent~=page and (not parent:IsA("GuiObject") or parent.Visible) do parent=parent.Parent end
                        if parent==page then
                            count+=1
                            local b=Instance.new("TextButton")
                            b.Name=name..key
                            b.Text=""
                            b.ClipsDescendants=true
                            b.BackgroundColor3=PALETTE.BgSurface
                            b.BorderSizePixel=0
                            b.Size=UDim2.new(1,-6,0,44)
                            b.ZIndex=9
                            for i, value in ipairs({tr(name),tr(key)}) do
                                local line=Instance.new("TextLabel")
                                line.BackgroundTransparency=1
                                line.Position=UDim2.fromOffset(9,i==1 and 3 or 19)
                                line.Size=UDim2.new(1,-18,0,i==1 and 15 or 21)
                                line.TextXAlignment=Enum.TextXAlignment.Left
                                line.TextTruncate=Enum.TextTruncate.AtEnd
                                line.TextSize=i==1 and 10 or 12
                                line.TextColor3=i==1 and PALETTE.TextMuted or PALETTE.TextPrimary
                                line.Text=value
                                line.ZIndex=10
                                line.Parent=b
                            end
                            b.Parent=results
                            b.Activated:Connect(function()
                                findSetting:ReleaseFocus()
                                findSetting.Text=""
                                selectSettingsTab(name)
                                task.defer(function()
                                    if page.Visible and node.Parent then
                                        local y=(node.AbsolutePosition.Y-page.AbsolutePosition.Y)/getAncestorUIScale(page)
                                        page.CanvasPosition=Vector2.new(0,math.max(0,page.CanvasPosition.Y+y-24))
                                    end
                                end)
                            end)
                        end
                    end
                end
            end
            if count==0 then
                local none=Instance.new("TextButton")
                none.Size=UDim2.new(1,0,0,36)
                none.BackgroundTransparency=1
                none.TextColor3=PALETTE.TextMuted
                none.Text=tr("No matches")
                none.TextSize=12
                none.ZIndex=9
                none.Parent=results
            end
        end)
    end
    local function createSidebarButton(tabName, index)
        local btn = Instance.new("TextButton")
        btn:SetAttribute("TabId", tabName)
        btn.LayoutOrder = index
        btn.Size = UDim2.new(1, 0, 0, isMobileDevice() and 40 or 34)
        btn.TextTruncate = Enum.TextTruncate.AtEnd
        btn.TextXAlignment = Enum.TextXAlignment.Left
        local pad = Instance.new("UIPadding", btn)
        pad.PaddingLeft = UDim.new(0, 14)
        local rail = Instance.new("Frame")
        rail.Name = "Selection"
        rail.AnchorPoint = Vector2.new(0, 0.5)
        rail.Position = UDim2.new(0, -10, 0.5, 0)
        rail.Size = UDim2.fromOffset(3, 0)
        rail.BorderSizePixel = 0
        rail.Parent = btn
        Instance.new("UICorner", rail).CornerRadius = UDim.new(1, 0)
        btn.BackgroundColor3 = PALETTE.BgSidebar
        btn.BorderSizePixel = 0; btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
        btn.TextColor3 = PALETTE.TextMuted; bindTr(btn, "Text", tabName); btn.Parent = sbList
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 5); c.Parent = btn
        btn.MouseEnter:Connect(function() if currentSelectedSettingsTabName ~= tabName then playTween(btn, 0.12, {BackgroundColor3 = PALETTE.BgElevated, TextColor3 = Color3.fromRGB(255, 255, 255)}, Enum.EasingStyle.Quad) end end)
        btn.MouseLeave:Connect(function() if currentSelectedSettingsTabName ~= tabName then playTween(btn, 0.12, {BackgroundColor3 = PALETTE.BgSidebar, TextColor3 = PALETTE.TextMuted}, Enum.EasingStyle.Quad) end end)
        btn.Activated:Connect(function() UI.playSound("click"); selectSettingsTab(tabName) end)
        return btn
    end

    for index, tName in ipairs({"Profiles", "UI Customization", "HUD Settings", "Input & Macros", "System & Config", "Module Manager"}) do
        createSidebarButton(tName, index)
    end
    table.insert(themeToggles, function() selectSettingsTab(currentSelectedSettingsTabName) end)
    selectSettingsTab("UI Customization")

    -- PAGE 1: PROFILES (3 Rich Cards Side-by-Side + Overview)
    UI.addSectionHeader(pageProfiles, "Quick Configuration Profiles")
    local profileCardsGrid = Instance.new("Frame")
    profileCardsGrid.Size = UDim2.new(1, 0, 0, 146); profileCardsGrid.BackgroundTransparency = 1; profileCardsGrid.Parent = pageProfiles
    local pcgLayout = Instance.new("UIGridLayout"); pcgLayout.CellSize = UDim2.new(0.333, -5, 0, 142); pcgLayout.CellPadding = UDim2.new(0, 7, 0, 6); pcgLayout.Parent = profileCardsGrid

    do
        local function fitSettings()
            local w = settingsPanel.Size.X.Offset
            local small = w < 510
            local rail = small and math.clamp(math.floor(w * 0.28), 94, 130) or 148
            sidebar.Size = UDim2.new(0,rail,1,-12)
            local available = math.max(1,w-rail-30)
            local stacked = available < 340
            local searchWidth = stacked and available or math.min(196,math.floor(available*0.5))
            local contentY = stacked and 65 or 38
            mainContent.Position = UDim2.fromOffset(rail+10,contentY)
            mainContent.Size = UDim2.new(1,-rail-14,1,-contentY-6)
            pageTitle.Position = UDim2.fromOffset(rail+20,stacked and 3 or 6)
            pageTitle.Size = UDim2.fromOffset(stacked and available or available-searchWidth-10,stacked and 24 or 28)
            pageTitle.TextSize = small and 13 or 16
            findSetting.Size=UDim2.fromOffset(searchWidth,24)
            findSetting.Position=UDim2.new(1,-searchWidth-10,0,stacked and 31 or 8)
            sbInfo.Visible = not small
            sbFooter.Size = UDim2.new(1,-16,0,small and 42 or 62)
            sbFooter.Position = UDim2.new(0,8,1,small and -50 or -70)
            sbSave.Size = UDim2.new(1,-10,0,small and 32 or 24)
            sbSave.TextWrapped = true
            sbList.Size = UDim2.new(1,0,1,small and -56 or -76)
            for _,tab in ipairs(sbList:GetChildren()) do
                if tab:IsA("TextButton") then
                    tab.TextSize = small and 10 or 11
                    tab.TextWrapped = small
                    tab.TextTruncate = small and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd
                end
            end
            local stacked = w < 680
            pcgLayout.CellSize = stacked and UDim2.new(1,0,0,145) or UDim2.new(1/3,-5,0,168)
            profileCardsGrid.Size = UDim2.new(1,0,0,stacked and 449 or 172)
        end
        settingsPanel:GetPropertyChangedSignal("Size"):Connect(fitSettings)
        fitSettings()
    end

    local function makeProfileCard(title, badgeCol, descText, btnText, applyFn)
        local card = Instance.new("Frame")
        card.BackgroundColor3 = PALETTE.BgSurface; card.BackgroundTransparency = 0.22; card.BorderSizePixel = 0; card.Parent = profileCardsGrid
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 4); cc.Parent = card
        local cs = Instance.new("UIStroke"); cs.Color = PALETTE.BorderSoft; cs.Thickness = 1; cs.Parent = card

        local strip = Instance.new("Frame"); strip.Size = UDim2.new(1, 0, 0, 2); strip.BackgroundColor3 = badgeCol; strip.BorderSizePixel = 0; strip.Parent = card
        strip.Size = UDim2.new(1, -16, 0, 2)
        strip.Position = UDim2.fromOffset(8, 0)
        local fade = Instance.new("UIGradient", strip)
        fade.Transparency = NumberSequence.new(0, 1)
        card.MouseEnter:Connect(function()
            playTween(card, 0.14, {BackgroundColor3 = PALETTE.BgElevated})
            playTween(cs, 0.14, {Color = PALETTE.Border:Lerp(badgeCol, 0.55)})
        end)
        card.MouseLeave:Connect(function()
            playTween(card, 0.18, {BackgroundColor3 = PALETTE.BgSurface})
            playTween(cs, 0.18, {Color = PALETTE.BorderSoft})
        end)

        local ttl = Instance.new("TextLabel"); ttl.Size = UDim2.new(1, -14, 0, 18); ttl.Position = UDim2.new(0, 8, 0, 8)
        ttl.BackgroundTransparency = 1; ttl.Font = Enum.Font.GothamBold; ttl.TextSize = 12; ttl.TextTruncate = Enum.TextTruncate.AtEnd; ttl.TextColor3 = Color3.fromRGB(255, 255, 255)
        ttl.TextXAlignment = Enum.TextXAlignment.Left; bindTr(ttl, "Text", title); ttl.Parent = card

        local dsc = Instance.new("TextLabel"); dsc.Size = UDim2.new(1, -14, 1, -72); dsc.Position = UDim2.new(0, 8, 0, 28)
        dsc.BackgroundTransparency = 1; dsc.Font = Enum.Font.Gotham; dsc.TextSize = 11; dsc.TextTruncate = Enum.TextTruncate.AtEnd; dsc.TextColor3 = PALETTE.TextMuted
        dsc.TextXAlignment = Enum.TextXAlignment.Left; dsc.TextYAlignment = Enum.TextYAlignment.Top; dsc.TextWrapped = true
        bindTr(dsc, "Text", descText); dsc.Parent = card

        local btn = Instance.new("TextButton"); btn.Size = UDim2.new(1, -14, 0, 31); btn.Position = UDim2.new(0, 7, 1, -38)
        btn.BackgroundColor3 = badgeCol; btn.BackgroundTransparency = 0.2; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.TextColor3 = Color3.fromRGB(255, 255, 255); bindTr(btn, "Text", btnText); btn.Parent = card
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = btn
        UI.Design.button(btn, badgeCol, badgeCol:Lerp(Color3.new(1, 1, 1), 0.12))
        btn.Activated:Connect(function() UI.playSound("toggle_on"); applyFn() end)
    end

    makeProfileCard("Legit Closet", Color3.fromRGB(46, 204, 113), "Subtle combat & visual assist.\n• WalkSpeed (22) & Jump (55)\n• Smooth Aimbot (FOV 40, Smooth 15)\n• Player Names & Low-Opacity Box ESP", "Apply Closet Profile", function()
        UI:ResetAllToggles()
        S.WalkSpeed = 22; S.JumpPower = 55; S.ForceWalkSpeed = true; S.ESPBoxes = true; S.ESPTransparency = 0.9; S.AimbotActive = true; S.AimbotFOV = 40; S.AimbotSmooth = 15; S.ESPNames = true
        for _, m in ipairs({"WalkSpeed", "ESP Box Outlines", "Aimbot", "Show Player Names"}) do
            if UI.moduleButtons[m] then UI.moduleButtons[m].SetActive(true) end
        end
        VH.Config.saveConfig(); VH.Utils.notify("Closet Legit profile applied!", Color3.fromRGB(46, 204, 113))
    end)

    makeProfileCard("Blatant Flight", Color3.fromRGB(241, 196, 15), "High mobility & full awareness.\n• Fly Mode + NoClip + InfJump\n• WalkSpeed (65) & Jump (80)\n• Full ESP (Boxes, Health, Names)", "Apply Blatant Profile", function()
        UI:ResetAllToggles()
        S.Fly = true; S.NoClip = true; S.InfJump = true; S.WalkSpeed = 65; S.JumpPower = 80; S.ForceWalkSpeed = true; S.ForceJumpPower = true; S.ESPBoxes = true; S.ESPHealth = true; S.ESPNames = true; S.ESPDistances = true
        for _, m in ipairs({"Fly Mode", "Noclip", "Infinite Jump", "WalkSpeed", "Jump Power", "ESP Box Outlines", "Show Player Names", "Show Health Text"}) do
            if UI.moduleButtons[m] then UI.moduleButtons[m].SetActive(true) end
        end
        VH.Config.saveConfig(); VH.Utils.notify("Blatant profile applied!", Color3.fromRGB(241, 196, 15))
    end)

    makeProfileCard("Rage Combat", Color3.fromRGB(218, 38, 38), "Maximum aggressive utilities.\n• Fly + NoClip + Anti-Void\n• Tool Kill Aura + Instant Aimbot (FOV 600)\n• Instant Prompts", "Apply Rage Profile", function()
        UI:ResetAllToggles()
        S.Fly = true; S.NoClip = true; S.KillAura = true; S.AimbotActive = true; S.AimbotFOV = 600; S.AimbotSmooth = 1; S.InstantPrompts = true; S.AntiVoid = true
        for _, m in ipairs({"Fly Mode", "Noclip", "Tool Kill Aura", "Aimbot", "Instant Prompts", "Anti Void"}) do
            if UI.moduleButtons[m] then UI.moduleButtons[m].SetActive(true) end
        end
        VH.Config.saveConfig(); VH.Utils.notify("Rage profile applied!", Color3.fromRGB(218, 38, 38))
    end)

    UI.addSectionHeader(pageProfiles, "Quick Reset & Safety")
    local pLeft, pRight = createTwoColRow(pageProfiles)
    UI.addButtonOption(pLeft, "Disable All Active Modules", function()
        UI:ResetAllToggles(); VH.Config.saveConfig(); UI.showToast("All modules disabled!", Color3.fromRGB(241, 196, 15))
    end)
    UI.addButtonOption(pRight, "Save Current Layout & Profile", function()
        VH.Config.saveConfig(); UI.showToast("Profile state saved!", Color3.fromRGB(46, 204, 113))
    end)

    -- PAGE 2: UI CUSTOMIZATION (2-COLUMN LAYOUT)
    local uiLeft, uiRight = createTwoColRow(pageUI)
    UI.addSectionHeader(uiLeft, "Theme & Galaxy Style")
    do
        local langOptions = {}
        local codeByDisplay = {}
        local displayByCode = {}
        local curCode = (VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage()) or S.UILanguage or "EN"
        local defIdx = 1
        local langs = (VH.I18n and VH.I18n.Languages) or {
            { code = "EN", native = "English" }, { code = "PT", native = "Português" },
            { code = "ES", native = "Español" }, { code = "RU", native = "Русский" },
            { code = "IT", native = "Italiano" }, { code = "JA", native = "日本語" },
            { code = "KO", native = "한국어" }, { code = "ZH", native = "中文" },
            { code = "FR", native = "Français" }, { code = "DE", native = "Deutsch" }
        }
        for i, info in ipairs(langs) do
            local labelStr = string.format("[%s] %s", info.code, info.native)
            table.insert(langOptions, labelStr)
            codeByDisplay[labelStr] = info.code
            displayByCode[info.code] = labelStr
            if info.code == curCode then defIdx = i end
        end
        local langDrop = UI.addDropdownOption(uiLeft, "Interface Language", langOptions, defIdx, function(_, opt)
            local chosen = codeByDisplay[opt]
            if chosen and VH.I18n and VH.I18n.setLanguage then
                S.LanguageChosen = true
                VH.I18n.setLanguage(chosen, true)
                UI.updateHUDArrayList()
            end
        end)
        local langExpRow = UI.addInfoRowOption(uiLeft, "Translations Status", "⚠ EXPERIMENTAL")
        if langExpRow and langExpRow.SetColor then langExpRow:SetColor(Color3.fromRGB(245, 190, 75)) end
        if VH.I18n and VH.I18n.onLanguageChanged then
            VH.I18n.onLanguageChanged(function()
                if langExpRow and langExpRow.SetValue then
                    langExpRow:SetValue("⚠ " .. tr("EXPERIMENTAL"))
                end
            end)
        end
        UI._syncLanguageDropdown = function(code)
            if langDrop and langDrop.Set and displayByCode[code] then
                langDrop.Set(displayByCode[code])
            end
        end
        if VH.I18n and VH.I18n.onLanguageChanged then
            VH.I18n.onLanguageChanged(function(code)
                if UI._syncLanguageDropdown then UI._syncLanguageDropdown(code) end
            end)
        end
    end
    local allThemes = {"Apple Glass", "Galaxy", "Purple", "Red", "Green", "Blue", "Yellow", "Cyan", "Pink", "Orange", "Sunset", "Emerald", "Midnight", "Gold Rush", "Rainbow", "Custom"}
    UI.addDropdownOption(uiLeft, "Active Theme", allThemes, table.find(allThemes, S.ThemeColor or "Galaxy") or 1, function(_, opt)
        UI.applyThemeColor(opt); VH.Config.saveConfig()
    end)
    local galaxyBgStyles = {"Deep Space (Black)", "Dark Purple Nebula", "Midnight Blue", "Cosmic Crimson", "Custom Hex"}
    UI.addDropdownOption(uiLeft, "Galaxy Starfield BG", galaxyBgStyles, table.find(galaxyBgStyles, S.GalaxyBgStyle or "Deep Space (Black)") or 1, function(_, opt)
        S.GalaxyBgStyle = opt
        if S.ThemeColor == "Galaxy" then UI.applyThemeColor("Galaxy") end
        VH.Config.saveConfig()
    end)
    UI.addTextboxOption(uiLeft, "Galaxy Custom Hex BG", S.GalaxyCustomBgHex or "#080810", function(hexText)
        if UI.parseHexColor(hexText) then
            S.GalaxyCustomBgHex = hexText; S.GalaxyBgStyle = "Custom Hex"
            if S.ThemeColor == "Galaxy" then UI.applyThemeColor("Galaxy") end
            VH.Config.saveConfig()
        end
    end)
    local gradientStyles = {"Linear Gradient", "Glow Accent", "Solid Color", "Rainbow Animated"}
    UI.addDropdownOption(uiLeft, "Gradient Style", gradientStyles, table.find(gradientStyles, S.ThemeGradientStyle or "Linear Gradient") or 1, function(_, opt)
        S.ThemeGradientStyle = opt; UI.applyThemeColor(S.ThemeColor); VH.Config.saveConfig()
    end)
    local gradientAngles = {"Horizontal (0°)", "Diagonal (45°)", "Vertical (90°)", "Reverse Diagonal (135°)"}
    UI.addDropdownOption(uiLeft, "Gradient Angle", gradientAngles, table.find(gradientAngles, S.ThemeGradientAngle or "Horizontal (0°)") or 1, function(_, opt)
        S.ThemeGradientAngle = opt; UI.applyThemeColor(S.ThemeColor); VH.Config.saveConfig()
    end)
    UI.addButtonOption(uiLeft, "Activate Custom Color Mode", function()
        UI.applyThemeColor("Custom"); VH.Config.saveConfig(); VH.Utils.notify("Custom Theme Color active!", Color3.fromRGB(50, 195, 75))
    end)
    UI.addTextboxOption(uiLeft, "Custom Hex (#RRGGBB)", S.CustomThemeHex or "#8D2FC4", function(hexText)
        if UI.parseHexColor(hexText) then
            S.CustomThemeHex = hexText
            if S.ThemeColor == "Custom" then UI.applyThemeColor("Custom") end
            VH.Config.saveConfig()
        else
            VH.Utils.notify("Invalid Hex! Example: #FF007F", Color3.fromRGB(218, 38, 38))
        end
    end)

    UI.addSectionHeader(uiRight, "Scaling, Sounds & Animations")
    do
        local autoOpt = UI.addToggleOption(uiRight, "Auto-Scale UI (PC & Mobile)", S.UIAutoScale ~= false, function(v)
            S.UIAutoScale = v; UI.applyUIScale(S.UIScale or 1.0); VH.Config.saveConfig()
        end)
        local scaleSlider = UI.addSliderOption(uiRight, "UI Scale Multiplier (%)", 70, 150, math.round((S.UIScale or 1.0) * 100), function(v)
            UI.applyUIScale(v / 100); VH.Config.saveConfig()
        end)
        UI._syncScaleControls = function()
            if autoOpt and autoOpt.Set then autoOpt.Set(S.UIAutoScale ~= false) end
            if scaleSlider and scaleSlider.Set then scaleSlider.Set(math.round((S.UIScale or 1.0) * 100)) end
        end
    end
    UI.addToggleOption(uiRight, "Enable UI Animations", S.UIAnimations ~= false, function(v)
        S.UIAnimations = v; if UI.updateAnimToggleBtn then UI.updateAnimToggleBtn() end; VH.Config.saveConfig()
    end)
    UI.addToggleOption(uiRight, "UI Click Sound Effects", S.UISoundEnabled ~= false, function(v)
        S.UISoundEnabled = v; VH.Config.saveConfig()
    end)
    UI.addSliderOption(uiRight, "UI Sound Volume (%)", 0, 100, math.round((S.UISoundVolume or 0.45) * 100), function(v)
        S.UISoundVolume = v / 100; VH.Config.saveConfig()
    end)
    local textAnimStyles = {"Static", "Jumping Gummy", "Wave", "Pulse"}
    UI.addDropdownOption(uiRight, "Header Text Animation", textAnimStyles, table.find(textAnimStyles, S.TextAnimationStyle or "Static") or 1, function(_, opt)
        S.TextAnimationStyle = opt; VH.Config.saveConfig()
    end)
    local fontsList = {"Gotham", "GothamBold", "SourceSans", "SourceSansBold", "Roboto", "RobotoBold", "Ubuntu", "Arcade", "Code", "FredokaOne"}
    UI.addDropdownOption(uiRight, "Interface Font", fontsList, table.find(fontsList, S.UIFont or "RobotoBold") or 1, function(_, opt)
        S.UIFontChosen = true; UI.applyUIFont(opt); VH.Config.saveConfig()
    end)
    UI.addToggleOption(uiRight, "Show Toast Notifications", S.ToastEnabled, function(v) S.ToastEnabled = v; if not v then UI.clearToasts() end; VH.Config.saveConfig() end)
    UI.addToggleOption(uiRight, "Carbon Low-Poly Panel BG", S.PanelCarbonBg ~= false, function(v)
        S.PanelCarbonBg = v
        UI.applyTransparencyMode(S.UITransparencyMode or "Classic")
        VH.Config.saveConfig()
    end)
    UI.addToggleOption(uiRight, "Recolor Carbon (EXPERIMENTAL)", S.CarbonTintEnabled == true, function(v)
        S.CarbonTintEnabled = v
        UI.applyCarbonTint()
        VH.Config.saveConfig()
    end)
    UI.addTextboxOption(uiRight, "Carbon Tint Hex [EXPERIMENTAL]", S.CarbonTintHex or "#FFFFFF", function(hexText)
        if UI.parseHexColor(hexText) then
            S.CarbonTintHex = hexText
            S.CarbonTintEnabled = true
            UI.applyCarbonTint()
            VH.Config.saveConfig()
            UI.showToast("Carbon tint updated!", State.currentThemeColor)
        else
            UI.showToast("Invalid Carbon Hex! Example: #7B4DFF", Color3.fromRGB(218, 38, 38))
        end
    end)
    local outlineModes = {"Black Outline", "None (No Outline)", "Match Menu Theme"}
    local curOutlineMode = S.UITextOutlineMode or "Black Outline"
    local curOutlineIdx = 1
    if curOutlineMode == "None" or curOutlineMode == "None (No Outline)" then curOutlineIdx = 2
    elseif curOutlineMode == "Match Theme" or curOutlineMode == "Match Menu Theme" then curOutlineIdx = 3 end
    UI.addDropdownOption(uiRight, "Text Outline Style", outlineModes, curOutlineIdx, function(_, opt)
        local mapped = "Black Outline"
        if opt == "None (No Outline)" then mapped = "None"
        elseif opt == "Match Menu Theme" then mapped = "Match Theme" end
        UI.applyTextOutlineMode(mapped)
        VH.Config.saveConfig()
    end)
    local transModes = {"Classic (Opaque)", "See-Through"}
    local curTransIdx = ((S.UITransparencyMode or "Classic") == "See-Through") and 2 or 1
    local transDropdown = UI.addDropdownOption(uiRight, "UI Transparency Style", transModes, curTransIdx, function(_, opt)
        local mode = (opt == "See-Through") and "See-Through" or "Classic"
        S.UIStyleChosen = true
        UI.applyTransparencyMode(mode)
        VH.Config.saveConfig()
    end)
    UI._syncTransDropdown = function(mode)
        if transDropdown and transDropdown.Set then
            transDropdown.Set(mode == "See-Through" and "See-Through" or "Classic (Opaque)")
        end
    end
    UI.addButtonOption(uiRight, "Reset Visual Theme to Galaxy", function()
        S.ThemeColor = "Galaxy"; S.ThemeGradientStyle = "Linear Gradient"; S.ThemeGradientAngle = "Horizontal (0°)"
        S.CustomThemeHex = "#8D2FC4"; S.GalaxyBgStyle = "Deep Space (Black)"; S.GalaxyCustomBgHex = "#080810"; S.TextAnimationStyle = "Static"
        S.CarbonTintEnabled = false; S.CarbonTintHex = "#FFFFFF"
        UI.applyThemeColor("Galaxy"); UI.applyCarbonTint(); VH.Config.saveConfig(); VH.Utils.notify("Theme reset to Galaxy!", Color3.fromRGB(50, 195, 75))
    end)

    -- PAGE 3: HUD SETTINGS (2-COLUMN: TOGGLES + CONTROLS)
    local hudLeft, hudRight = createTwoColRow(pageHUD)
    UI.addTextboxOption(hudLeft, "Watermark text", "NexOs v1.0", function(text)
        text = text:match("^%s*(.-)%s*$")
        S.WatermarkLabel = text ~= "" and text or "NexOs v1.0"
        hudWatermark.Text = S.WatermarkLabel
        VH.Config.saveConfig()
    end, S.WatermarkLabel or "NexOs v1.0")
    UI.addSectionHeader(hudRight,"HUD position")
    local function placeHUD()
        if hudArrayListFrame then
            local x,y=S.HUDArrayListX or 12,S.HUDArrayListY or 140
            if S.HUDSnap then x,y=math.round(x/8)*8,math.round(y/8)*8 end
            hudArrayListFrame.Position=UDim2.fromOffset(x,y)
            clampHudArrayListInBounds(true)
        end
        UI.relayoutCategoryWindows()
        VH.Config.saveConfig()
    end
    for _,axis in ipairs({"X","Y"}) do
        local key="HUDArrayList"..axis
        UI.addTextboxOption(hudRight,"ArrayList "..axis,"px",function(text)
            if tonumber(text) then
                S.HUDArrayListManualX = true
                S[key]=math.clamp(math.round(tonumber(text)),0,10000)
                placeHUD()
            end
        end,tostring(S[key] or (axis=="X" and 12 or 140)))
    end
    UI.addSliderOption(hudRight,"HUD left margin",0,180,S.HUDLeftMargin or 12,function(v)
        S.HUDLeftMargin=v
        placeHUD()
    end)
    UI.addToggleOption(hudRight, "Snap HUD to grid", S.HUDSnap == true, function(v)
        S.HUDSnap = v
        placeHUD()
    end)
    do
        local historyFeed=UI.addScrollFeedOption(hudRight,100)
        UI.addButtonOption(hudRight,"Refresh notification history",function()
            local lines,colors={},{}
            for _,entry in ipairs(UI.noticeHistory or {}) do
                table.insert(lines,entry.stamp.."  "..entry.message..(entry.count>1 and " (x"..entry.count..")" or ""))
                table.insert(colors,PALETTE.TextPrimary)
            end
            if #lines==0 then lines[1]=tr("No entries yet") end
            historyFeed:Replace(lines,colors,true)
        end)
    end
    UI.addButtonOption(hudRight, "Copy notification history", function()
        local lines = {}
        for _, entry in ipairs(UI.noticeHistory or {}) do
            table.insert(lines, entry.stamp .. "  " .. entry.message .. (entry.count > 1 and " (x" .. entry.count .. ")" or ""))
        end
        if #lines == 0 then UI.showToast("No entries yet", PALETTE.TextMuted); return end
        local ok = pcall(setclipboard or writeclipboard, table.concat(lines, "\n"))
        UI.showToast(ok and "History copied" or "Clipboard unavailable", State.currentThemeColor)
    end)
    UI.addSectionHeader(hudLeft, "HUD Visibility Toggles")
    UI.addToggleOption(hudLeft, "Display Client Watermark", S.HUDWatermark, function(v)
        S.HUDWatermark = v; hudWatermark.Visible = v; UI.relayoutCategoryWindows(); VH.Config.saveConfig()
    end)
    UI.addToggleOption(hudLeft, "Display Player Coordinates", S.HUDCoords, function(v)
        S.HUDCoords = v; hudCoords.Visible = v; UI.relayoutCategoryWindows(); VH.Config.saveConfig()
    end)
    UI.addToggleOption(hudLeft, "Display Server Age HUD", S.ServerAgeHUD, function(v)
        S.ServerAgeHUD = v; hudServerAge.Visible = v; UI.relayoutCategoryWindows(); VH.Config.saveConfig()
    end)
    UI.arrayListSwitch = UI.addToggleOption(hudLeft, "Display Active ArrayList", UI.arrayListEnabled(), UI.setArrayListEnabled)
    UI.addToggleOption(hudLeft, "Transparent ArrayList", S.HUDArrayListTransparent, function(v)
        S.HUDArrayListTransparent = v
        UI.updateHUDArrayList()
        VH.Config.saveConfig()
    end)
    UI.arrayListCarbonSlider = UI.addSliderOption(hudLeft, "ArrayList Carbon transparency (%)", 0, 100, UI.arrayListCarbonPercent(), function(v)
        S.HUDArrayListCarbonTransparency = v
        UI.syncArrayListCarbon()
        VH.Config.saveConfig()
    end, 42)
    UI.addToggleOption(hudLeft, "ArrayList Outside Main UI", S.HUDArrayListOutside, function(v) S.HUDArrayListOutside = v; UI.updateHUDArrayList(); VH.Config.saveConfig() end)
    local mobileDockToggleRefs = {}
    UI._syncShowMobileDockToggles = function(val)
        for _, ctrl in ipairs(mobileDockToggleRefs) do
            if ctrl and ctrl.Set then pcall(ctrl.Set, val == true) end
        end
    end
    local function addShowMobileDockToggle(parent)
        local ctrl = UI.addToggleOption(parent, "Show Mobile Pill Dock (PC)", S.ShowMobileDockOnPC == true, function(v)
            S.ShowMobileDockOnPC = v
            UI._syncShowMobileDockToggles(v)
            if UI.setMobileDockVisibleOnPC then
                UI.setMobileDockVisibleOnPC(v, true)
            elseif v and UI.openMobileFloatingBindsManager then
                UI.openMobileFloatingBindsManager()
            end
            if UI.updateMobileBarBtn then pcall(UI.updateMobileBarBtn) end
            VH.Config.saveConfig()
        end)
        table.insert(mobileDockToggleRefs, ctrl)
        registerPCMobileConfigTarget(ctrl)
        return ctrl
    end

    registerPCMobileConfigTarget(UI.addToggleOption(hudLeft, "Show Mobile Floating Toggle", S.ShowMobileToggle ~= false, function(v) S.ShowMobileToggle = v; VH.Config.saveConfig() end))
    addShowMobileDockToggle(hudLeft)
    registerPCMobileConfigTarget(UI.addButtonOption(hudRight, "Manage Mobile Floating Binds", function()
        if UI.openMobileFloatingBindsManager then
            UI.openMobileFloatingBindsManager()
        else
            UI.showToast("Enable Mobile Floating Binds in Misc first!", Color3.fromRGB(241, 196, 15))
        end
    end))

    UI.addSectionHeader(hudRight, "HUD Layout & Quick Actions")
    do
        local screenRow = UI.addInfoRowOption(hudRight, "Detected Screen", "--")
        local effScaleRow = UI.addInfoRowOption(hudRight, "Effective UI Scale", "--")
        UI._updateScaleIdentification = function()
            local vp = getViewportSize()
            local devType = isMobileDevice() and "Mobile" or "PC"
            if screenRow and screenRow.SetValue then
                screenRow:SetValue(string.format("%dx%d (%s)", math.round(vp.X), math.round(vp.Y), devType))
            end
            if effScaleRow and effScaleRow.SetValue then
                local multPct = math.round((State.S.UIScale or 1.0) * 100)
                local modeTxt = (State.S.UIAutoScale ~= false) and "Auto" or "Manual"
                effScaleRow:SetValue(string.format("%.0f%% (%s %d%%)", getUIScale() * 100, modeTxt, multPct))
            end
        end
        UI._updateScaleIdentification()
    end
    UI.addButtonOption(hudRight, "Re-center Category Columns", function()
        for _, wData in pairs(UI.windows) do wData.UserDragged = false end
        UI.relayoutCategoryWindows()
        UI.showToast("Category columns re-aligned!", State.currentThemeColor)
    end)
    UI.addButtonOption(hudRight, "Reset ArrayList Position", function()
        S.HUDArrayListManualX = false
        S.HUDArrayListX,S.HUDArrayListY = UI.arrayListDefaults()
        hudArrayListFrame.Position = UDim2.fromOffset(S.HUDArrayListX,S.HUDArrayListY)
        clampHudArrayListInBounds(false)
        S.HUDArrayListX = hudArrayListFrame.Position.X.Offset
        S.HUDArrayListY = hudArrayListFrame.Position.Y.Offset
        VH.Config.saveConfig()
        UI.showToast("ArrayList position reset!", State.currentThemeColor)
    end)

    -- PAGE 4: INPUT & MACROS (2-COLUMN)
    local inLeft, inRight = createTwoColRow(pageInput)
    UI.addSectionHeader(inLeft, "Target Locker & Friends")
    UI.addTextboxOption(inLeft, "Specify Target / Friend", "Username", function(txt) if txt == "" then return end; VH.Utils.notify("Target lock set to: " .. txt, Color3.fromRGB(50, 195, 75)) end)
    UI.addButtonOption(inLeft, "Clear Friends Cache", function() VH.Utils.notify("Friends lists reset", Color3.fromRGB(218, 38, 38)) end)

    UI.addSectionHeader(inRight, "Macros & Global Bindings")
    UI.addTextboxOption(inRight, "Macro Chat Text", S.MacroText or "WeAreSkidding On Top!", function(txt) S.MacroText = txt; VH.Config.saveConfig(); VH.Utils.notify("Macro text saved!", Color3.fromRGB(50, 195, 75)) end)
    do
        local menuKeyBindOpt = UI.addKeybindOption(inRight, "Menu Toggle Key", S.UIToggleKey or Enum.KeyCode.RightControl, function(k)
            S.UIToggleKey = k
            if UI.syncMenuToggleBindDisplay then pcall(UI.syncMenuToggleBindDisplay, "Settings") end
            VH.Config.saveConfig()
        end)
        UI.syncMenuToggleBindDisplay = function(src)
            local k = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey or Enum.KeyCode.RightControl
            if src ~= "Settings" and menuKeyBindOpt and menuKeyBindOpt.SetKey then menuKeyBindOpt.SetKey(k) end
            if src ~= "Binds" and UI._bindsRegistryMenuToggle then pcall(UI._bindsRegistryMenuToggle, k) end
            if src ~= "Tutorial" and UI._tutSyncMenuKey then pcall(UI._tutSyncMenuKey, k) end
        end
    end
    UI.addKeybindOption(inRight, "Trigger Macro Key", S.MacroKey or Enum.KeyCode.H, function(k) S.MacroKey = k; VH.Config.saveConfig() end)
    UI.addKeybindOption(inRight, "Panic Button (Disable All)", S.PanicKey or Enum.KeyCode.End, function(k) S.PanicKey = k; VH.Config.saveConfig() end)
    UI.addKeybindOption(inRight, "Grab User ID (Hover)", S.UserIDGrabKey or Enum.KeyCode.K, function(k) S.UserIDGrabKey = k; VH.Config.saveConfig() end)

    -- PAGE 5: SYSTEM & CONFIG (2-COLUMN)
    local cfgLeft, cfgRight = createTwoColRow(pageConfig)
    UI.addSectionHeader(cfgLeft, "Executor Capabilities")
    local capsList = {
        {"setclipboard", setclipboard}, {"getgenv", getgenv}, {"Drawing.new", Drawing and Drawing.new},
        {"firetouchinterest", firetouchinterest}, {"fireclickdetector", fireclickdetector}, {"fireproximityprompt", fireproximityprompt},
        {"getcustomasset", getcustomasset or getsynasset}, {"replicatesignal", replicatesignal}, {"sethiddenproperty", sethiddenproperty}
    }
    local supportedFuncs = 0
    for _, cap in ipairs(capsList) do if cap[2] then supportedFuncs = supportedFuncs + 1 end end
    UI.addInfoRowOption(cfgLeft, "Executor", executorName)
    UI.addInfoRowOption(cfgLeft, "Supported APIs", supportedFuncs .. " / " .. #capsList)
    for _, cap in ipairs(capsList) do
        local r = UI.addInfoRowOption(cfgLeft, cap[1], cap[2] and "YES" or "NO")
        r:SetColor(cap[2] and Color3.fromRGB(80, 235, 130) or Color3.fromRGB(235, 85, 85))
    end

    UI.addSectionHeader(cfgRight, "Saves, Teleport & Guide")
    UI.addButtonOption(cfgRight, "View v1.0 Changelog", function()
        if UI.openChangelogV10 then UI.openChangelogV10() end
    end)
    UI.addToggleOption(cfgRight, "Persist Toggles Across Teleports", S.SaveConfigBetweenTeleports == true, function(v)
        S.SaveConfigBetweenTeleports = v; VH.Config.saveConfig()
    end)
    UI.addToggleOption(cfgRight, "Temp Save Session on Teleport", S.SaveTempSessionOnTeleport ~= false, function(v)
        S.SaveTempSessionOnTeleport = v; VH.Config.saveConfig()
    end)
    UI.supportSwitch = UI.addToggleOption(cfgRight, "Show support message on startup", S.ShowSupportPrompt ~= false, function(v)
        S.ShowSupportPrompt = v
        local card = toastContainer and toastContainer:FindFirstChild("SupportNexOs")
        if not v and card then card:Destroy() end
        if not VH.Config.saveConfig() then UI.showToast("Could not save your preference.", PALETTE.TextPrimary, nil, true) end
    end)
    UI.addToggleOption(cfgRight, "Show Experimental Guide on Start", S.ShowTutorialOnStart == true, function(v)
        S.ShowTutorialOnStart = v; VH.Config.saveConfig()
    end)
    UI.addButtonOption(cfgRight, "Open Experimental Tutorial Guide", function()
        if UI.openTutorial then UI.openTutorial() end
    end)
    registerPCMobileConfigTarget(UI.addButtonOption(cfgRight, "Open Mobile Setup Prompt", function()
        if UI.openMobileSetupPrompt then UI.openMobileSetupPrompt() end
    end))
    addShowMobileDockToggle(cfgRight)
    registerPCMobileConfigTarget(UI.addButtonOption(cfgRight, "Open Mobile Menu", function()
        if UI.openMobileFloatingBindsManager then UI.openMobileFloatingBindsManager() end
    end))
    registerPCMobileConfigTarget(UI.addButtonOption(cfgRight, "Forget Saved Choice", function()
        if UI.forgetMobileSetupChoice then UI.forgetMobileSetupChoice(false) end
    end))
    UI.addButtonOption(cfgRight, "Save Current Settings", function() VH.Config.saveConfig(); VH.Utils.notify("Configuration saved!", Color3.fromRGB(50, 195, 75)) end)
    UI.addButtonOption(cfgRight, "Load Stored Settings", function() VH.Config.loadConfig(false); VH.Utils.notify("Configuration loaded!", Color3.fromRGB(50, 195, 75)) end)
    UI.addButtonOption(cfgRight, "Reset All Settings to Default", function()
        UI:ResetAllToggles()
        S.WalkSpeed = 16; S.JumpPower = 50; S.ThemeColor = "Galaxy"; S.UIAutoScale = true; S.UIScale = 1.0
        UI.applyThemeColor("Galaxy"); UI.applyUIScale(1.0); VH.Config.saveConfig()
        VH.Utils.notify("Settings reset to V5 defaults!", Color3.fromRGB(241, 196, 15))
    end)
    UI.addButtonOption(cfgRight, "Destruct Client GUI Completely", destroyWithSound)

    -- PAGE 6: MODULE MANAGER
    UI.addSectionHeader(pageModules, "Module Visibility & Exclusion")
    local mmLeft, mmRight = createTwoColRow(pageModules)
    UI.addToggleOption(mmLeft, "Enable Hide Selection Mode", S.ModuleDisableMode, function(v)
        S.ModuleDisableMode = v
        if UI.updateDisableModeBtn then UI.updateDisableModeBtn() end
        UI.updateAllModuleVisuals()
    end)
    local styleBtn = nil
    styleBtn = UI.addButtonOption(mmRight, "Hidden Style", function()
        S.DisabledModuleStyle = (S.DisabledModuleStyle == "Invisible") and "Greyish" or "Invisible"
        VH.Config.saveConfig(); UI.updateAllModuleVisuals()
        if VH.I18n and VH.I18n.refreshAll then VH.I18n.refreshAll() end
    end)
    if styleBtn and styleBtn.Button then
        bindTr(styleBtn.Button, "Text", function()
            return tr("Hidden Style") .. ": " .. tr(S.DisabledModuleStyle or "Invisible")
        end)
    end
    UI.addButtonOption(pageModules, "Restore All Hidden Modules", function() UI.revertAllDisabled() end)
    do
        local hideMobCtrl = UI.addToggleOption(pageModules, "Hide Mobile Floating Binds (PC)", UI.isModuleDisabled("Mobile Floating Binds"), function(v)
            UI.setModuleDisabled("Mobile Floating Binds", v)
        end)
        UI._syncMobileModuleHiddenToggle = function(val)
            if hideMobCtrl and hideMobCtrl.Set then hideMobCtrl.Set(val == true) end
        end
        addShowMobileDockToggle(pageModules)
    end
    UI.addSectionHeader(pageModules, "Currently Hidden Modules")

    local disabledListContainer = Instance.new("Frame")
    disabledListContainer.Name = "DisabledListContainer"; disabledListContainer.Size = UDim2.new(1, 0, 0, 0)
    disabledListContainer.AutomaticSize = Enum.AutomaticSize.Y; disabledListContainer.BackgroundTransparency = 1; disabledListContainer.Parent = pageModules
    local dGrid = Instance.new("UIGridLayout"); dGrid.CellSize = UDim2.new(0.5, -4, 0, 28); dGrid.CellPadding = UDim2.new(0, 6, 0, 6); dGrid.Parent = disabledListContainer

    local function refreshDisabledList()
        for _, ch in ipairs(disabledListContainer:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
        end
        local sortedList = {}
        if S.DisabledModules then
            for modName, disabled in pairs(S.DisabledModules) do
                if disabled and (not UI.moduleCategories or UI.moduleCategories[modName] ~= "Misc" or HIDEABLE_MISC_MODULES[modName]) then
                    table.insert(sortedList, modName)
                end
            end
        end
        table.sort(sortedList)
        if #sortedList == 0 then
            local emptyLabel = Instance.new("TextLabel")
            emptyLabel.Size = UDim2.new(1, 0, 0, 24); emptyLabel.BackgroundTransparency = 1; emptyLabel.Font = Enum.Font.Gotham
            emptyLabel.TextSize = 10; emptyLabel.TextColor3 = PALETTE.TextDim; bindTr(emptyLabel, "Text", "No modules are currently hidden.")
            emptyLabel.Parent = disabledListContainer
        else
            for _, modName in ipairs(sortedList) do
                local cat = (UI.moduleCategories and UI.moduleCategories[modName]) or "Module"
                local row = Instance.new("Frame"); row.BackgroundColor3 = PALETTE.BgSurface; row.BorderSizePixel = 0; row.Parent = disabledListContainer
                local rC = Instance.new("UICorner"); rC.CornerRadius = UDim.new(0, 5); rC.Parent = row
                local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -72, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
                lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 10; lbl.TextColor3 = PALETTE.TextMain
                lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextTruncate = Enum.TextTruncate.AtEnd
                bindTr(lbl, "Text", function() return "[" .. tr(cat) .. "] " .. tr(modName) end); lbl.Parent = row
                local revBtn = Instance.new("TextButton"); revBtn.Size = UDim2.new(0, 60, 0, 20); revBtn.Position = UDim2.new(1, -65, 0.5, -10)
                revBtn.BackgroundColor3 = State.currentThemeColor; revBtn.BackgroundTransparency = 0.2; revBtn.BorderSizePixel = 0
                revBtn.Font = Enum.Font.GothamBold; revBtn.TextSize = 9; revBtn.TextColor3 = Color3.fromRGB(255, 255, 255); bindTr(revBtn, "Text", "Restore"); revBtn.Parent = row
                local revC = Instance.new("UICorner"); revC.CornerRadius = UDim.new(0, 4); revC.Parent = revBtn
                revBtn.Activated:Connect(function()
                    UI.playSound("toggle_on"); UI.setModuleDisabled(modName, false); refreshDisabledList()
                end)
            end
        end
    end
    UI.refreshDisabledModulesList = refreshDisabledList
    refreshDisabledList()
    UI.syncPCMobileConfigVisibility()

    -- ========================================================================
    -- EXPERIMENTAL TUTORIAL MODAL (BINDS, HIDE MODULES, ARRAYLIST, WATERMARK)
    -- ========================================================================
    tutorialBackdrop = Instance.new("TextButton")
    tutorialBackdrop.Name = "TutorialBlurBackdrop"
    tutorialBackdrop.Size = UDim2.new(1, 0, 1, 0)
    tutorialBackdrop.BackgroundColor3 = Color3.fromRGB(5, 6, 12)
    tutorialBackdrop.BackgroundTransparency = 1
    tutorialBackdrop.BorderSizePixel = 0
    tutorialBackdrop.AutoButtonColor = false
    tutorialBackdrop.Text = ""
    tutorialBackdrop.Visible = false
    tutorialBackdrop.ZIndex = 39
    tutorialBackdrop.Parent = mainUIContainer

    do
        local function initTutorialPanel()
            tutorialPanel = Instance.new("Frame")
    tutorialPanel.Name = "TutorialPanel"
    tutorialPanel.Size = UDim2.new(0, 510, 0, 332)
    tutorialPanel.Position = UDim2.new(0.5, -255, 0.5, -166)
    tutorialPanel.BackgroundColor3 = Color3.fromRGB(14, 14, 19)
    tutorialPanel.BackgroundTransparency = 0.06
    tutorialPanel.BorderSizePixel = 0
    tutorialPanel.ClipsDescendants = true
    tutorialPanel.Visible = false
    tutorialPanel.ZIndex = 40
    tutorialPanel.Parent = mainUIContainer
    local tutCorner = Instance.new("UICorner"); tutCorner.CornerRadius = UDim.new(0, 6); tutCorner.Parent = tutorialPanel
    local tutStroke = Instance.new("UIStroke"); tutStroke.Color = Color3.fromRGB(48, 48, 58); tutStroke.Thickness = 1; tutStroke.Parent = tutorialPanel
    attachCarbonBackground(tutorialPanel, 41, 0.16, 0.34, 26)

    local tutHeader = Instance.new("Frame")
    tutHeader.Size = UDim2.new(1, 0, 0, 26); tutHeader.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    tutHeader.BorderSizePixel = 0; tutHeader.ZIndex = 42; tutHeader.Parent = tutorialPanel
    local thc = Instance.new("UICorner"); thc.CornerRadius = UDim.new(0, 6); thc.Parent = tutHeader

    local tutTitle = Instance.new("TextLabel")
    tutTitle.Size = UDim2.new(1, -140, 1, 0); tutTitle.Position = UDim2.new(0, 10, 0, 0)
    tutTitle.BackgroundTransparency = 1; tutTitle.Font = Enum.Font.GothamBold; tutTitle.TextSize = 11
    tutTitle.TextColor3 = Color3.fromRGB(255, 255, 255); tutTitle.TextXAlignment = Enum.TextXAlignment.Left
    tutTitle.Text = "NexOs v1.0  •  Quick Guide (Setup)"; tutTitle.ZIndex = 43; tutTitle.Parent = tutHeader

    local tutLang = (VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage()) or S.UILanguage or S.TutorialLanguage or "EN"

    local langBtn = Instance.new("TextButton")
    langBtn.Size = UDim2.new(0, 56, 0, 18); langBtn.Position = UDim2.new(1, -86, 0.5, -9)
    langBtn.BackgroundColor3 = PALETTE.BgElevated; langBtn.BorderSizePixel = 0; langBtn.Font = Enum.Font.GothamBold
    langBtn.TextSize = 9.5; langBtn.TextColor3 = Color3.fromRGB(220, 225, 245); langBtn.Text = tutLang .. " ▾"
    langBtn.ZIndex = 45; langBtn.Parent = tutHeader
    local lbc = Instance.new("UICorner"); lbc.CornerRadius = UDim.new(0, 4); lbc.Parent = langBtn
    local lbStroke = Instance.new("UIStroke"); lbStroke.Color = State.currentThemeColor; lbStroke.Thickness = 1; lbStroke.Transparency = 0.35; lbStroke.Parent = langBtn

    local tutLangPopup = Instance.new("Frame")
    tutLangPopup.Name = "BlackboxLanguageSelector"
    tutLangPopup.Size = UDim2.new(0, 166, 0, 224)
    tutLangPopup.Position = UDim2.new(1, -172, 0, 29)
    tutLangPopup.BackgroundColor3 = Color3.fromRGB(14, 15, 22)
    tutLangPopup.BackgroundTransparency = 0.02
    tutLangPopup.BorderSizePixel = 0
    tutLangPopup.Visible = false
    tutLangPopup.ZIndex = 58
    tutLangPopup.Parent = tutorialPanel
    UI.capturePanel(tutLangPopup)
    do
        local outside = UI.popupShield(tutorialPanel,57,function()
            tutLangPopup.Visible = false
        end)
        outside.Visible = false
        tutLangPopup:GetPropertyChangedSignal("Visible"):Connect(function()
            outside.Visible = tutLangPopup.Visible
            langBtn.Text = tutLang .. (tutLangPopup.Visible and " ▴" or " ▾")
        end)
        tutorialPanel:GetPropertyChangedSignal("Visible"):Connect(function()
            if not tutorialPanel.Visible then tutLangPopup.Visible = false end
        end)
    end
    Instance.new("UICorner", tutLangPopup).CornerRadius = UDim.new(0, 6)
    local tlpStroke = Instance.new("UIStroke", tutLangPopup); tlpStroke.Color = State.currentThemeColor; tlpStroke.Thickness = 1.2

    local tlpWarn = Instance.new("TextLabel")
    tlpWarn.Size = UDim2.new(1, -8, 0, 18); tlpWarn.Position = UDim2.new(0, 4, 0, 3)
    tlpWarn.BackgroundColor3 = Color3.fromRGB(55, 36, 12); tlpWarn.BackgroundTransparency = 0.25; tlpWarn.BorderSizePixel = 0
    tlpWarn.Font = Enum.Font.GothamBold; tlpWarn.TextSize = 8.5; tlpWarn.TextColor3 = Color3.fromRGB(255, 195, 85)
    bindTr(tlpWarn, "Text", function() return "⚠ " .. tr("EXPERIMENTAL") end)
    tlpWarn.ZIndex = 59; tlpWarn.Parent = tutLangPopup
    Instance.new("UICorner", tlpWarn).CornerRadius = UDim.new(0, 4)

    local tlpScroll = Instance.new("ScrollingFrame")
    tlpScroll.Size = UDim2.new(1, -6, 1, -26); tlpScroll.Position = UDim2.new(0, 3, 0, 23)
    tlpScroll.BackgroundTransparency = 1; tlpScroll.BorderSizePixel = 0
    tlpScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; tlpScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    tlpScroll.ScrollBarThickness = 3; tlpScroll.ZIndex = 59; tlpScroll.Parent = tutLangPopup
    local tlpLayout = Instance.new("UIListLayout", tlpScroll); tlpLayout.Padding = UDim.new(0, 2)

    local tutCloseBtn = Instance.new("TextButton")
    tutCloseBtn.Size = UDim2.new(0, 24, 0, 24); tutCloseBtn.Position = UDim2.new(1, -26, 0.5, -12)
    tutCloseBtn.BackgroundTransparency = 1; tutCloseBtn.Font = Enum.Font.GothamBold; tutCloseBtn.TextSize = 11
    tutCloseBtn.TextColor3 = PALETTE.TextMuted; tutCloseBtn.Text = "X"; tutCloseBtn.ZIndex = 43; tutCloseBtn.Parent = tutHeader

    local tutBody = Instance.new("Frame")
    tutBody.Size = UDim2.new(1, -20, 1, -78); tutBody.Position = UDim2.new(0, 10, 0, 34)
    tutBody.BackgroundColor3 = PALETTE.BgSurface; tutBody.BackgroundTransparency = 0.42; tutBody.BorderSizePixel = 0; tutBody.ZIndex = 42; tutBody.Parent = tutorialPanel
    local tbc = Instance.new("UICorner"); tbc.CornerRadius = UDim.new(0, 5); tbc.Parent = tutBody
    local tbs = Instance.new("UIStroke"); tbs.Color = Color3.fromRGB(40, 42, 52); tbs.Parent = tutBody

    local stepBadge = Instance.new("TextLabel")
    stepBadge.Size = UDim2.new(1, -20, 0, 16); stepBadge.Position = UDim2.new(0, 10, 0, 8)
    stepBadge.BackgroundTransparency = 1; stepBadge.Font = Enum.Font.GothamBold; stepBadge.TextSize = 9
    stepBadge.TextColor3 = State.currentThemeColor; stepBadge.TextXAlignment = Enum.TextXAlignment.Left
    stepBadge.ZIndex = 43; stepBadge.Parent = tutBody

    local stepHeading = Instance.new("TextLabel")
    stepHeading.Size = UDim2.new(1, -20, 0, 20); stepHeading.Position = UDim2.new(0, 10, 0, 24)
    stepHeading.BackgroundTransparency = 1; stepHeading.Font = Enum.Font.GothamBold; stepHeading.TextSize = 13
    stepHeading.TextColor3 = Color3.fromRGB(255, 255, 255); stepHeading.TextXAlignment = Enum.TextXAlignment.Left
    stepHeading.ZIndex = 43; stepHeading.Parent = tutBody

    local stepDesc = Instance.new("TextLabel")
    stepDesc.Size = UDim2.new(1, -20, 1, -96); stepDesc.Position = UDim2.new(0, 10, 0, 48)
    stepDesc.BackgroundTransparency = 1; stepDesc.Font = Enum.Font.Gotham; stepDesc.TextSize = 10
    stepDesc.TextColor3 = PALETTE.TextMain; stepDesc.TextXAlignment = Enum.TextXAlignment.Left; stepDesc.TextYAlignment = Enum.TextYAlignment.Top
    stepDesc.TextWrapped = true; stepDesc.RichText = true; stepDesc.ZIndex = 43; stepDesc.Parent = tutBody

    local stepActionBtn = Instance.new("TextButton")
    stepActionBtn.Size = UDim2.new(0, 200, 0, 24); stepActionBtn.Position = UDim2.new(0, 10, 1, -32)
    stepActionBtn.BackgroundColor3 = State.currentThemeColor; stepActionBtn.BorderSizePixel = 0; stepActionBtn.AutoButtonColor = false
    stepActionBtn.Font = Enum.Font.GothamBold; stepActionBtn.TextSize = 10; stepActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    stepActionBtn.ZIndex = 43; stepActionBtn.Parent = tutBody
    local sac = Instance.new("UICorner"); sac.CornerRadius = UDim.new(0, 4); sac.Parent = stepActionBtn

    local menuKeyConfirmed = false
    local tutKeyRow = Instance.new("Frame")
    tutKeyRow.Size = UDim2.new(1, -20, 0, 28); tutKeyRow.Position = UDim2.new(0, 10, 1, -36)
    tutKeyRow.BackgroundTransparency = 1; tutKeyRow.Visible = false; tutKeyRow.ZIndex = 43; tutKeyRow.Parent = tutBody

    local tutScaleRow = Instance.new("Frame")
    tutScaleRow.Size = UDim2.new(1, -20, 0, 28); tutScaleRow.Position = UDim2.new(0, 10, 1, -36)
    tutScaleRow.BackgroundTransparency = 1; tutScaleRow.Visible = false; tutScaleRow.ZIndex = 43; tutScaleRow.Parent = tutBody

    local tutFooter = Instance.new("Frame")
    tutFooter.Size = UDim2.new(1, -20, 0, 32); tutFooter.Position = UDim2.new(0, 10, 1, -36)
    tutFooter.BackgroundTransparency = 1; tutFooter.ZIndex = 42; tutFooter.Parent = tutorialPanel

    local prevStepBtn = Instance.new("TextButton")
    prevStepBtn.Size = UDim2.new(0, 78, 0, 24); prevStepBtn.Position = UDim2.new(0, 0, 0.5, -12)
    prevStepBtn.BackgroundColor3 = PALETTE.BgElevated; prevStepBtn.BorderSizePixel = 0
    prevStepBtn.Font = Enum.Font.GothamBold; prevStepBtn.TextSize = 10; prevStepBtn.TextColor3 = PALETTE.TextMain
    prevStepBtn.Text = "< Back"; prevStepBtn.ZIndex = 43; prevStepBtn.Parent = tutFooter
    local psc = Instance.new("UICorner"); psc.CornerRadius = UDim.new(0, 4); psc.Parent = prevStepBtn

    local skipTutBtn = Instance.new("TextButton")
    skipTutBtn.Size = UDim2.new(0, 140, 0, 24); skipTutBtn.Position = UDim2.new(0.5, -70, 0.5, -12)
    skipTutBtn.BackgroundTransparency = 1; skipTutBtn.Font = Enum.Font.GothamMedium; skipTutBtn.TextSize = 9.5
    skipTutBtn.TextColor3 = PALETTE.TextDim; skipTutBtn.Text = "Don't show again"; skipTutBtn.ZIndex = 43; skipTutBtn.Parent = tutFooter

    local nextStepBtn = Instance.new("TextButton")
    nextStepBtn.Size = UDim2.new(0, 112, 0, 24); nextStepBtn.Position = UDim2.new(1, -112, 0.5, -12)
    nextStepBtn.BackgroundColor3 = State.currentThemeColor; nextStepBtn.BorderSizePixel = 0
    nextStepBtn.Font = Enum.Font.GothamBold; nextStepBtn.TextSize = 10; nextStepBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    nextStepBtn.Text = "Next >"; nextStepBtn.ZIndex = 43; nextStepBtn.Parent = tutFooter
    local nsc = Instance.new("UICorner"); nsc.CornerRadius = UDim.new(0, 4); nsc.Parent = nextStepBtn

    local renderTutStep
    local currentTutStep = 1
    local TUT_STEPS
    local cancelTutKeyListen = nil

    do
        local keyPickBtn = Instance.new("TextButton")
        keyPickBtn.Size = UDim2.new(0.49, 0, 1, 0); keyPickBtn.Position = UDim2.new(0, 0, 0, 0)
        keyPickBtn.BackgroundColor3 = PALETTE.BgElevated; keyPickBtn.BorderSizePixel = 0; keyPickBtn.AutoButtonColor = false
        keyPickBtn.Font = Enum.Font.GothamBold; keyPickBtn.TextSize = 10; keyPickBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        keyPickBtn.ZIndex = 44; keyPickBtn.Parent = tutKeyRow
        Instance.new("UICorner", keyPickBtn).CornerRadius = UDim.new(0, 4)
        local kpStroke = Instance.new("UIStroke", keyPickBtn); kpStroke.Color = Color3.fromRGB(74, 80, 108); kpStroke.Thickness = 1; kpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local keyConfirmBtn = Instance.new("TextButton")
        keyConfirmBtn.Size = UDim2.new(0.49, 0, 1, 0); keyConfirmBtn.Position = UDim2.new(0.51, 0, 0, 0)
        keyConfirmBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113); keyConfirmBtn.BorderSizePixel = 0; keyConfirmBtn.AutoButtonColor = false
        keyConfirmBtn.Font = Enum.Font.GothamBold; keyConfirmBtn.TextSize = 10; keyConfirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        keyConfirmBtn.ZIndex = 44; keyConfirmBtn.Parent = tutKeyRow
        Instance.new("UICorner", keyConfirmBtn).CornerRadius = UDim.new(0, 4)
        local kcStroke = Instance.new("UIStroke", keyConfirmBtn); kcStroke.Color = Color3.fromRGB(70, 225, 138); kcStroke.Thickness = 1.2; kcStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local function refreshTutKeyUi()
            local k = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey or Enum.KeyCode.RightControl
            keyPickBtn.Text = tr("Menu Toggle Key") .. ": [" .. k.Name .. "]"
            if menuKeyConfirmed then
                keyConfirmBtn.Text = "✓ [" .. k.Name .. "]"
            else
                local chrome = (VH.I18n and VH.I18n.getTutorialChrome and VH.I18n.getTutorialChrome())
                keyConfirmBtn.Text = (chrome and chrome.lock) or "Double-Check & Confirm"
            end
            keyConfirmBtn.BackgroundColor3 = menuKeyConfirmed and Color3.fromRGB(36, 150, 86) or Color3.fromRGB(46, 204, 113)
            kcStroke.Color = menuKeyConfirmed and Color3.fromRGB(115, 245, 165) or Color3.fromRGB(70, 225, 138)
        end
        UI._tutRefreshKey = refreshTutKeyUi
        UI._tutSyncMenuKey = function() refreshTutKeyUi() end

        local tutKeyListening = false
        local tutKeyConn = nil
        cancelTutKeyListen = function()
            tutKeyListening = false
            if tutKeyConn then tutKeyConn:Disconnect(); tutKeyConn = nil end
            kpStroke.Color = Color3.fromRGB(74, 80, 108)
            finishKeybindListen()
            refreshTutKeyUi()
        end
        keyPickBtn.MouseButton1Click:Connect(function()
            if tutKeyListening then return end
            tutKeyListening = true
            beginKeybindListen()
            UI.playSound("click")
            keyPickBtn.Text = (tutLang == "PT") and "Pressione qualquer tecla..." or "Press any key..."
            kpStroke.Color = Color3.fromRGB(241, 196, 15)
            tutKeyConn = Services.UserInputService.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.Keyboard then
                    local chosen = inp.KeyCode
                    if chosen == Enum.KeyCode.Unknown then return end
                    tutKeyListening = false
                    if tutKeyConn then tutKeyConn:Disconnect(); tutKeyConn = nil end
                    finishKeybindListen()
                    if chosen == Enum.KeyCode.Escape then
                        kpStroke.Color = Color3.fromRGB(74, 80, 108)
                        refreshTutKeyUi()
                        return
                    elseif chosen == Enum.KeyCode.Backspace or chosen == Enum.KeyCode.Delete then
                        chosen = Enum.KeyCode.RightControl
                    end
                    S.UIToggleKey = chosen
                    menuKeyConfirmed = false
                    if UI.syncMenuToggleBindDisplay then pcall(UI.syncMenuToggleBindDisplay, "Tutorial") end
                    VH.Config.saveConfig()
                    kpStroke.Color = Color3.fromRGB(74, 80, 108)
                    refreshTutKeyUi()
                    if renderTutStep then renderTutStep() end
                end
            end)
        end)
        keyPickBtn.MouseButton2Click:Connect(function()
            UI.playSound("click")
            S.UIToggleKey = Enum.KeyCode.RightControl
            menuKeyConfirmed = false
            if UI.syncMenuToggleBindDisplay then pcall(UI.syncMenuToggleBindDisplay, "Tutorial") end
            VH.Config.saveConfig()
            refreshTutKeyUi()
            if renderTutStep then renderTutStep() end
        end)
        keyConfirmBtn.MouseButton1Click:Connect(function()
            UI.playSound("toggle_on")
            menuKeyConfirmed = true
            if not S.UIToggleKey or S.UIToggleKey == Enum.KeyCode.Unknown then
                S.UIToggleKey = Enum.KeyCode.RightControl
            end
            if UI.syncMenuToggleBindDisplay then pcall(UI.syncMenuToggleBindDisplay, "Tutorial") end
            VH.Config.saveConfig()
            refreshTutKeyUi()
            if renderTutStep then renderTutStep() end
        end)

        -- Tutorial UI Scaling quick bar
        local function makeTutScaleBtn(txt, wFrac, xFrac, col, fn)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(wFrac, -3, 1, 0); b.Position = UDim2.new(xFrac, 0, 0, 0)
            b.BackgroundColor3 = col or PALETTE.BgElevated; b.BorderSizePixel = 0; b.AutoButtonColor = false
            b.Font = Enum.Font.GothamBold; b.TextSize = 9.5; b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Text = txt; b.ZIndex = 44; b.Parent = tutScaleRow
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
            local st = Instance.new("UIStroke", b); st.Color = Color3.fromRGB(68, 74, 96); st.Thickness = 1; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            b.MouseButton1Click:Connect(function() UI.playSound("click"); fn(b) end)
            return b
        end
        local autoBtn = makeTutScaleBtn("Auto: ON", 0.24, 0, nil, function(b)
            S.UIAutoScale = not (S.UIAutoScale ~= false)
            b.Text = (S.UIAutoScale ~= false) and "Auto: ON" or "Auto: OFF"
            b.BackgroundColor3 = (S.UIAutoScale ~= false) and Color3.fromRGB(46, 204, 113) or PALETTE.BgElevated
            UI.applyUIScale(S.UIScale or 1.0)
            if UI._syncScaleControls then UI._syncScaleControls() end
            VH.Config.saveConfig()
            if renderTutStep then renderTutStep() end
        end)
        UI._tutRefreshScale = function()
            autoBtn.Text = (S.UIAutoScale ~= false) and "Auto: ON" or "Auto: OFF"
            autoBtn.BackgroundColor3 = (S.UIAutoScale ~= false) and Color3.fromRGB(46, 204, 113) or PALETTE.BgElevated
        end
        local function setTutScale(newMult)
            local clamped = math.clamp(math.round(newMult * 100) / 100, 0.70, 1.50)
            UI.applyUIScale(clamped)
            if UI._syncScaleControls then UI._syncScaleControls() end
            VH.Config.saveConfig()
            if renderTutStep then renderTutStep() end
        end
        makeTutScaleBtn("-10%", 0.19, 0.24, nil, function() setTutScale((S.UIScale or 1.0) - 0.10) end)
        makeTutScaleBtn("100%", 0.19, 0.43, nil, function() setTutScale(1.0) end)
        makeTutScaleBtn("120%", 0.19, 0.62, nil, function() setTutScale(1.20) end)
        makeTutScaleBtn("+10%", 0.19, 0.81, nil, function() setTutScale((S.UIScale or 1.0) + 0.10) end)
    end

    TUT_STEPS = {
        {
            customMode = "menuKey",
            PT = {
                title = "Escolher Tecla do Menu (Confirme 2x)",
                desc = function()
                    local k = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey.Name or "RightControl"
                    local msg = "Defina a tecla para abrir/fechar o NexOs. O padrão é <b>Right CTRL</b> (RightControl).\n• Clique em <b>Tecla Menu</b> para escolher outra (ou botão direito para resetar).\n• <b>Importante:</b> clique no botão verde <b>Confirmar</b> abaixo para prosseguir!\nStatus: " .. (menuKeyConfirmed and "<font color='#2ECC71'><b>Confirmado [" .. k .. "]</b></font>" or "<font color='#F1C40F'><b>Aguardando dupla confirmação [" .. k .. "]</b></font>")
                    return msg
                end
            },
            EN = {
                title = "Choose Menu Toggle Key (Double-Check)",
                desc = function()
                    local k = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey.Name or "RightControl"
                    local msg = "Choose the key used to open/close NexOs. Default is <b>Right CTRL</b> (RightControl).\n• Click <b>Menu Key</b> to bind a custom key (right-click resets to RightControl).\n• <b>Required:</b> click the green <b>Double-Check & Confirm</b> button below to continue!\nStatus: " .. (menuKeyConfirmed and "<font color='#2ECC71'><b>Confirmed [" .. k .. "]</b></font>" or "<font color='#F1C40F'><b>Waiting confirmation [" .. k .. "]</b></font>")
                    return msg
                end
            }
        },
        {
            customMode = "uiScale",
            PT = {
                title = "Ajuste de Tela e UI Scale",
                desc = function()
                    local vp = getViewportSize()
                    local multPct = math.round((S.UIScale or 1.0) * 100)
                    return string.format("Resolução detectada: <b>%dx%d (%s)</b>\nEscala Efetiva: <b>%.0f%%</b> (Multiplicador: <b>%d%%</b>  •  Auto: <b>%s</b>)\nAjuste abaixo até que todas as janelas fiquem legíveis na sua tela.", math.round(vp.X), math.round(vp.Y), isMobileDevice() and "Mobile" or "PC", getUIScale() * 100, multPct, (S.UIAutoScale ~= false) and "ON" or "OFF")
                end
            },
            EN = {
                title = "Screen Fit & UI Scaling",
                desc = function()
                    local vp = getViewportSize()
                    local multPct = math.round((S.UIScale or 1.0) * 100)
                    return string.format("Detected screen: <b>%dx%d (%s)</b>\nEffective UI Scale: <b>%.0f%%</b> (Multiplier: <b>%d%%</b>  •  Auto-Scale: <b>%s</b>)\nUse the quick buttons below so every window fits cleanly and stays readable.", math.round(vp.X), math.round(vp.Y), isMobileDevice() and "Mobile" or "PC", getUIScale() * 100, multPct, (S.UIAutoScale ~= false) and "ON" or "OFF")
                end
            }
        },
        {
            PT = {
                title = "Como Configurar Binds (Atalhos)",
                desc = "1. Clique na aba <b>Binds</b> na barra superior.\n2. Clique no botão <b>[none]</b> ao lado de qualquer módulo ou função.\n3. Pressione qualquer tecla do teclado para vincular.\n• Botão direito ou Backspace/Delete remove a bind. Esc cancela.",
                action = "Abrir Aba Binds Agora"
            },
            EN = {
                title = "How to Set Keybinds",
                desc = "1. Click the <b>Binds</b> tab in the top bar.\n2. Click <b>[none]</b> next to any module or system action.\n3. Press any keyboard key to bind it.\n• Right-click or Backspace/Delete clears a bind; Esc cancels.",
                action = "Open Binds Tab Now"
            },
            onAction = function()
                tutorialPanel.Visible = false
                selectTab("Binds")
                UI.updateMenuBlur()
            end
        },
        {
            PT = {
                title = "Como Esconder / Ocultar Módulos",
                desc = "1. Clique em <b>Hide Mode: OFF</b> na barra do topo (ficará laranja).\n2. Clique em qualquer módulo (exceto Misc) para escondê-lo da lista.\n3. Para restaurar depois, vá em <b>Settings → Module Manager</b> e clique em <b>Restore</b> ou troque entre Invisível e Cinza.",
                action = "Abrir Module Manager"
            },
            EN = {
                title = "How to Hide Modules",
                desc = "1. Click <b>Hide Mode: OFF</b> in the top bar (turns orange).\n2. Click any non-Misc module to hide/disable it from the menu.\n3. Restore hidden modules anytime in <b>Settings → Module Manager</b>.",
                action = "Open Module Manager"
            },
            onAction = function()
                tutorialPanel.Visible = false
                selectTab("Settings")
                selectSettingsTab("Module Manager")
                UI.updateMenuBlur()
            end
        },
        {
            PT = {
                title = "Como Desabilitar a ArrayList",
                desc = "A <b>ArrayList</b> lista seus módulos ativos na tela.\n• Para desligar: vá em <b>Settings → HUD Settings</b> e desative <b>Display Active ArrayList</b>.\n• Você também pode deixar ela visível só quando o menu estiver aberto desligando <b>ArrayList Outside Main UI</b>.",
                action = function() return "Alternar ArrayList (" .. (UI.arrayListEnabled() and "ON" or "OFF") .. ")" end
            },
            EN = {
                title = "How to Disable the ArrayList",
                desc = "The <b>ArrayList</b> shows active modules on your HUD.\n• Go to <b>Settings → HUD Settings</b> and toggle <b>Display Active ArrayList</b> off.\n• Or keep it only inside the menu by disabling <b>ArrayList Outside Main UI</b>.",
                action = function() return "Toggle ArrayList (" .. (UI.arrayListEnabled() and "ON" or "OFF") .. ")" end
            },
            onAction = function()
                UI.setArrayListEnabled(not UI.arrayListEnabled())
                UI.showToast("ArrayList: " .. (UI.arrayListEnabled() and "ON" or "OFF"), State.currentThemeColor)
            end
        },
        {
            PT = {
                title = "Client Watermark (Marca d'água HUD)",
                desc = "A <b>Client Watermark</b> exibe <b>NexOs v1.0</b> no canto superior esquerdo da tela.\n• Você pode ativar ou desativar em <b>Settings → HUD Settings → Display Client Watermark</b>.\n• Use o botão abaixo para testar instantaneamente!",
                action = function() return "Alternar Watermark (" .. (S.HUDWatermark and "ON" or "OFF") .. ")" end
            },
            EN = {
                title = "Client Watermark",
                desc = "The <b>Client Watermark</b> displays <b>NexOs v1.0</b> on your top-left HUD.\n• Toggle it anytime in <b>Settings → HUD Settings → Display Client Watermark</b>.\n• Use the button below to test it right now!",
                action = function() return "Toggle Watermark (" .. (S.HUDWatermark and "ON" or "OFF") .. ")" end
            },
            onAction = function()
                S.HUDWatermark = not S.HUDWatermark
                if hudWatermark then hudWatermark.Visible = S.HUDWatermark end
                VH.Config.saveConfig()
                UI.showToast("Watermark: " .. (S.HUDWatermark and "ON" or "OFF"), State.currentThemeColor)
            end
        }
    }

    renderTutStep = function()
        tutLang = (VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage()) or S.UILanguage or tutLang or "EN"
        langBtn.Text = tutLang .. (tutLangPopup.Visible and " ▴" or " ▾")
        local mode = nil
        local titleStr, bodyStr, actionStr = "", "", nil
        if VH.I18n and VH.I18n.getTutorialStepCopy then
            local stepCopy, stepMode = VH.I18n.getTutorialStepCopy(currentTutStep)
            mode = stepMode
            titleStr = stepCopy.title or ""
            bodyStr = stepCopy.body or ""
            actionStr = stepCopy.action
        end
        local st = TUT_STEPS[currentTutStep]
        if st then mode = st.customMode or mode end
        if st and (titleStr == "" or bodyStr == "") then
            local fallbackCopy = (tutLang == "PT" and st.PT) or st.EN or st.PT
            if fallbackCopy then
                if titleStr == "" then titleStr = fallbackCopy.title or "" end
                if bodyStr == "" then
                    bodyStr = (type(fallbackCopy.desc) == "function") and fallbackCopy.desc() or (fallbackCopy.desc or "")
                end
                if actionStr == nil and fallbackCopy.action ~= nil then
                    actionStr = (type(fallbackCopy.action) == "function") and fallbackCopy.action() or fallbackCopy.action
                end
            end
        end

        if mode == "menuKey" then
            local k = (S.UIToggleKey and S.UIToggleKey ~= Enum.KeyCode.Unknown) and S.UIToggleKey.Name or "RightControl"
            bodyStr = bodyStr .. "\n[" .. k .. "] " .. (menuKeyConfirmed and "✓" or "!")
        elseif mode == "uiScale" then
            local vp = getViewportSize()
            local multPct = math.round((S.UIScale or 1.0) * 100)
            bodyStr = bodyStr .. string.format("\n%dx%d (%s)  •  %.0f%% (%d%%)", math.round(vp.X), math.round(vp.Y), isMobileDevice() and "Mobile" or "PC", getUIScale() * 100, multPct)
        end

        local chrome = (VH.I18n and VH.I18n.getTutorialChrome and VH.I18n.getTutorialChrome()) or {
            guide = "NexOs v1.0  •  Quick Guide (Setup)", stepFmt = "STEP %d / %d  •  SETUP & GUIDE",
            back = "< Back", next = "Next >", finish = "Finish", skip = "Don't show again", lock = "Confirm Key First"
        }

        stepBadge.Text = string.format(chrome.stepFmt, currentTutStep, #TUT_STEPS)
        stepBadge.TextColor3 = State.currentThemeColor
        stepHeading.Text = titleStr
        stepDesc.Text = bodyStr

        tutKeyRow.Visible = (mode == "menuKey")
        tutScaleRow.Visible = (mode == "uiScale")
        stepActionBtn.Visible = (mode == nil and actionStr ~= nil)
        if mode == "menuKey" and UI._tutRefreshKey then UI._tutRefreshKey() end
        if mode == "uiScale" and UI._tutRefreshScale then UI._tutRefreshScale() end
        if stepActionBtn.Visible then
            stepActionBtn.Text = tostring(actionStr)
            stepActionBtn.BackgroundColor3 = State.currentThemeColor
        end

        local lockedNext = (mode == "menuKey" and not menuKeyConfirmed)
        nextStepBtn.BackgroundColor3 = lockedNext and Color3.fromRGB(58, 62, 78) or State.currentThemeColor
        nextStepBtn.TextColor3 = lockedNext and Color3.fromRGB(165, 170, 185) or Color3.fromRGB(255, 255, 255)
        prevStepBtn.Visible = (currentTutStep > 1)
        tutTitle.Text = chrome.guide
        prevStepBtn.Text = chrome.back
        skipTutBtn.Text = chrome.skip
        nextStepBtn.Text = lockedNext and chrome.lock or ((currentTutStep == #TUT_STEPS) and chrome.finish or chrome.next)
    end

    do
        local langs = (VH.I18n and VH.I18n.Languages) or {
            { code = "EN", native = "English" }, { code = "PT", native = "Português" },
            { code = "ES", native = "Español" }, { code = "RU", native = "Русский" },
            { code = "IT", native = "Italiano" }, { code = "JA", native = "日本語" },
            { code = "KO", native = "한국어" }, { code = "ZH", native = "中文" },
            { code = "FR", native = "Français" }, { code = "DE", native = "Deutsch" }
        }
        local langRowBtns = {}
        local function refreshPopupHighlight()
            local cur = (VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage()) or tutLang
            for code, b in pairs(langRowBtns) do
                local active = (code == cur)
                b.BackgroundColor3 = active and State.currentThemeColor or Color3.fromRGB(22, 24, 34)
                b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or PALETTE.TextMain
            end
        end
        for _, info in ipairs(langs) do
            local optBtn = Instance.new("TextButton")
            optBtn.Size = UDim2.new(1, 0, 0, 20)
            optBtn.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
            optBtn.BorderSizePixel = 0; optBtn.AutoButtonColor = false
            optBtn.Font = Enum.Font.GothamBold; optBtn.TextSize = 9.5
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optBtn.Text = string.format(" [%s] %s", info.code, info.native)
            optBtn.ZIndex = 60; optBtn.Parent = tlpScroll
            Instance.new("UICorner", optBtn).CornerRadius = UDim.new(0, 4)
            langRowBtns[info.code] = optBtn
            optBtn.MouseButton1Click:Connect(function()
                UI.playSound("click")
                tutLang = info.code
                S.LanguageChosen = true
                if VH.I18n and VH.I18n.setLanguage then
                    VH.I18n.setLanguage(info.code, true)
                else
                    S.TutorialLanguage = info.code
                    S.UILanguage = info.code
                    VH.Config.saveConfig()
                end
                tutLangPopup.Visible = false
                refreshPopupHighlight()
                renderTutStep()
                UI.updateHUDArrayList()
            end)
        end
        langBtn.MouseButton1Click:Connect(function()
            UI.playSound("click")
            tutLangPopup.Visible = not tutLangPopup.Visible
            refreshPopupHighlight()
            langBtn.Text = tutLang .. (tutLangPopup.Visible and " ▴" or " ▾")
        end)
        if VH.I18n and VH.I18n.onLanguageChanged then
            VH.I18n.onLanguageChanged(function(code)
                tutLang = code
                refreshPopupHighlight()
                if tutorialPanel and tutorialPanel.Visible then
                    renderTutStep()
                end
            end)
        end
    end

    stepActionBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        local st = TUT_STEPS[currentTutStep]
        if st and st.onAction then st.onAction() end
        renderTutStep()
    end)

    prevStepBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        if currentTutStep > 1 then
            currentTutStep = currentTutStep - 1
            renderTutStep()
        end
    end)

    nextStepBtn.MouseButton1Click:Connect(function()
        local st = TUT_STEPS[currentTutStep]
        if st and st.customMode == "menuKey" and not menuKeyConfirmed then
            UI.playSound("toggle_off")
            UI.showToast((tutLang == "PT") and "Confirme a tecla do menu primeiro!" or "Please double-check & confirm your menu key first!", Color3.fromRGB(241, 196, 15))
            return
        end
        UI.playSound("click")
        if currentTutStep < #TUT_STEPS then
            currentTutStep = currentTutStep + 1
            renderTutStep()
        else
            S.TutorialCompleted = true
            VH.Config.saveConfig()
            tutorialPanel.Visible = false
            UI.updateMenuBlur()
        end
    end)

    skipTutBtn.MouseButton1Click:Connect(function()
        if currentTutStep == 1 and not menuKeyConfirmed then
            UI.playSound("toggle_off")
            UI.showToast("Please confirm your Menu Key first!", Color3.fromRGB(241, 196, 15))
            return
        end
        UI.playSound("close")
        S.TutorialCompleted = true
        S.ShowTutorialOnStart = false
        VH.Config.saveConfig()
        tutorialPanel.Visible = false
        UI.updateMenuBlur()
    end)

    tutCloseBtn.MouseButton1Click:Connect(function()
        if cancelTutKeyListen then cancelTutKeyListen() end
        UI.playSound("close")
        S.TutorialCompleted = true
        VH.Config.saveConfig()
        tutorialPanel.Visible = false
        UI.updateMenuBlur()
    end)

    UI.openTutorial = function()
        State.uiVisible = true
        if mainUIContainer then mainUIContainer.Visible = true end
        currentTutStep = 1
        menuKeyConfirmed = (S.TutorialCompleted == true)
        renderTutStep()
        centerPanelInViewport(tutorialPanel)
        animatePanelIn(tutorialPanel)
        UI.updateMenuBlur()
    end

    guideBtn.MouseButton1Click:Connect(function()
        UI.playSound("click")
        if tutorialPanel.Visible then
            tutorialPanel.Visible = false
            UI.updateMenuBlur()
        else
            UI.openTutorial()
        end
    end)
        end
        initTutorialPanel()
    end

    -- ========================================================================
    -- SEARCH FILTERING
    -- ========================================================================
    local function filterModules(query)
        query = query:lower():match("^%s*(.-)%s*$")
        local total = 0
        for _, wData in pairs(UI.windows) do
            local hasVisibleModule, changed = false, false
            for _, child in ipairs(wData.List:GetChildren()) do
                if child:IsA("Frame") and child.Name:sub(1, 4) == "Mod_" then
                    local modName = child.Name:sub(5)
                    local isDisabled = UI.isModuleDisabled(modName)
                    local isSelectMode = (State.S.ModuleDisableMode == true)
                    local style = State.S.DisabledModuleStyle or "Greyish"
                    local hiddenByDisable = (isDisabled and style == "Invisible" and not isSelectMode)
                    local matches = (query == "") or (modName:lower():find(query, 1, true) ~= nil) or (tr(modName):lower():find(query, 1, true) ~= nil)
                    local showMod = matches and not hiddenByDisable
                    if child.Visible ~= showMod then
                        child.Visible = showMod
                        changed = true
                    end
                    if showMod then hasVisibleModule = true; total = total + 1 end
                end
            end
            wData.Frame.Visible = (activeTab == "Modules") and (query == "" or hasVisibleModule)
            if changed then
                if wData.List:IsA("ScrollingFrame") then wData.List.CanvasPosition = Vector2.zero end
                if hasVisibleModule and wData.SyncHeight then wData.SyncHeight(false) end
            end
        end
        showMatches(total)
    end
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if searchBox.Text ~= "" and activeTab ~= "Modules" then selectTab("Modules") end
        filterModules(searchBox.Text)
    end)

    -- Listen to Viewport changes for live PC/Mobile auto-scaling!
    local camConn = nil
    local function hookCameraViewport()
        if camConn then
            camConn:Disconnect()
            local index=table.find(State.S.Connections,camConn)
            if index then table.remove(State.S.Connections,index) end
            camConn=nil
        end
        local cam = (Services.Workspace and Services.Workspace.CurrentCamera) or Services.Camera
        if cam then
            camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                if State.uiRunning then
                    UI.applyUIScale(State.S.UIScale or 1.0)
                end
            end)
            table.insert(State.S.Connections, camConn)
        end
    end
    hookCameraViewport()
    if Services.UserInputService.TouchEnabled then
        for _,prop in ipairs({"OnScreenKeyboardVisible","OnScreenKeyboardSize"}) do
            pcall(function()
                table.insert(S.Connections,Services.UserInputService:GetPropertyChangedSignal(prop):Connect(function()
                    if State.uiRunning then UI.relayoutCategoryWindows() end
                end))
            end)
        end
    end
    table.insert(State.S.Connections, Services.Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        hookCameraViewport()
        if State.uiRunning then UI.applyUIScale(State.S.UIScale or 1.0) end
    end))

    selectTab("Modules")
    UI.applyThemeColor(S.ThemeColor or "Galaxy")
    if UI.updateAnimToggleBtn then UI.updateAnimToggleBtn() end
    UI.applyTransparencyMode(S.UITransparencyMode or "Classic")
    UI.applyCarbonTint()
    UI.applyTextOutlineMode(S.UITextOutlineMode or "Black Outline")
    UI.applyUIFont(S.UIFont or "RobotoBold")
    UI.applyUIScale(S.UIScale or 1.0)

    UI.hudWatermark = hudWatermark
    UI.hudCoords = hudCoords
    UI.hudServerAge = hudServerAge
    UI.hudArrayListFrame = hudArrayListFrame
    UI.themeToggles = themeToggles
    UI.themeHeaders = themeHeaders
    UI.themeFills = themeFills
    UI.themeTexts = themeTexts

    local function runWelcomeToasts()
        task.spawn(function()
            task.wait(1.0)
            local visited = false
            if isfile and readfile then visited = isfile("utility_hub_visited.txt") end
            if not visited then
                if writefile then pcall(function() writefile("utility_hub_visited.txt", "true") end) end
                UI.showToast("Welcome to NexOs v1.0!", State.currentThemeColor)
                task.wait(2.0)
                UI.showToast("Toggle UI with [Right Control]", State.currentThemeColor)
                task.wait(2.0)
                UI.showToast("Click '?' in the top bar for the Quick Guide!", State.currentThemeColor)
            end
        end)
    end

    local function showThemedTransparencySelector(onDone)
        modalBlurCount = modalBlurCount + 1
        UI.updateMenuBlur()

        local vp = getViewportSize()
        local sc = math.max(0.5, getUIScale())
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local mw, mh = math.min(520, math.max(320, math.floor(virtW - 24))), math.min(366, math.max(260, math.floor(virtH - 28)))

        local modalShield = Instance.new("TextButton")
        modalShield.Name = "StyleChooserCursorUnlock"
        modalShield.Size = UDim2.new(1, 0, 1, 0)
        modalShield.BackgroundColor3 = Color3.fromRGB(4, 5, 10)
        modalShield.BackgroundTransparency = 0.52
        modalShield.BorderSizePixel = 0
        modalShield.AutoButtonColor = false
        modalShield.Text = ""
        modalShield.Modal = true
        modalShield.ZIndex = 69
        modalShield.Parent = screenGui

        local cursorConn = nil
        pcall(function() Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
        cursorConn = Services.RunService.RenderStepped:Connect(function()
            if Services.UserInputService and Services.UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end
        end)

        local modal = Instance.new("Frame")
        UI.capturePanel(modal)
        modal.Name = "UIStyleThemedChooser"
        modal.Size = UDim2.new(0, mw, 0, mh)
        modal.Position = UDim2.new(0, math.max(12, math.floor(virtW / 2 - mw / 2)), 0, math.max(16, math.floor(virtH / 2 - mh / 2)))
        modal.BackgroundColor3 = PALETTE.BgPanel
        modal.BackgroundTransparency = 0.02
        modal.BorderSizePixel = 0
        modal.ClipsDescendants = true
        modal.ZIndex = 70
        modal.Parent = screenGui
        local mCorner = Instance.new("UICorner"); mCorner.CornerRadius = UDim.new(0, 10); mCorner.Parent = modal
        local mStroke = Instance.new("UIStroke"); mStroke.Color = Color3.fromRGB(46, 50, 64); mStroke.Thickness = 1; mStroke.Parent = modal
        attachCarbonBackground(modal, 71, 0.14, 0.28, 36)

        local mScale = Instance.new("UIScale"); mScale.Scale = 0.90; mScale.Parent = modal
        playTween(mScale, 0.22, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

        local mHeader = Instance.new("Frame")
        mHeader.Size = UDim2.new(1, 0, 0, 36); mHeader.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
        mHeader.BorderSizePixel = 0; mHeader.ZIndex = 72; mHeader.Parent = modal
        local mhCorner = Instance.new("UICorner"); mhCorner.CornerRadius = UDim.new(0, 10); mhCorner.Parent = mHeader
        addHeaderGradient(mHeader)
        local mhHide = Instance.new("Frame")
        mhHide.Size = UDim2.new(1, 0, 0, 10); mhHide.Position = UDim2.new(0, 0, 1, -10)
        mhHide.BackgroundColor3 = mHeader.BackgroundColor3; mhHide.BorderSizePixel = 0; mhHide.ZIndex = 72; mhHide.Parent = mHeader
        addHeaderGradient(mhHide)

        local mhIcon = Instance.new("ImageLabel")
        mhIcon.Size = UDim2.new(0, 15, 0, 15); mhIcon.Position = UDim2.new(0, 12, 0.5, -7.5)
        mhIcon.BackgroundTransparency = 1; mhIcon.Image = LUCIDE_ICONS.sliders; mhIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
        mhIcon.ScaleType = Enum.ScaleType.Fit; mhIcon.ZIndex = 73; mhIcon.Parent = mHeader

        local mTitle = Instance.new("TextLabel")
        mTitle.Size = UDim2.new(1, -44, 1, 0); mTitle.Position = UDim2.new(0, 34, 0, 0)
        mTitle.BackgroundTransparency = 1; mTitle.Font = Enum.Font.GothamBold; mTitle.TextSize = 12
        mTitle.TextColor3 = Color3.fromRGB(255, 255, 255); mTitle.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(mTitle, "Text", "NexOs v1.0  •  UI Style & Transparency"); mTitle.ZIndex = 73; mTitle.Parent = mHeader

        local mSub = Instance.new("TextLabel")
        mSub.Size = UDim2.new(1, -32, 0, 26); mSub.Position = UDim2.new(0, 16, 0, 44)
        mSub.BackgroundTransparency = 1; mSub.Font = Enum.Font.GothamMedium; mSub.TextSize = 11
        mSub.TextColor3 = PALETTE.TextMuted; mSub.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(mSub, "Text", "Choose your preferred panel style (changeable anytime in Settings -> UI):")
        mSub.ZIndex = 72; mSub.Parent = modal

        local cardsRow = Instance.new("Frame")
        cardsRow.Size = UDim2.new(1, -32, 0, 214); cardsRow.Position = UDim2.new(0, 16, 0, 76)
        cardsRow.BackgroundTransparency = 1; cardsRow.ZIndex = 72; cardsRow.Parent = modal

        local selectedMode = (S.UITransparencyMode == "See-Through") and "See-Through" or "Classic"

        local function buildPreviewCard(modeKey, xScale, titleText, tagText, descText, isGlassCard)
            local card = Instance.new("TextButton")
            card.Size = UDim2.new(0.485, 0, 1, 0); card.Position = UDim2.new(xScale, 0, 0, 0)
            card.BackgroundColor3 = Color3.fromRGB(16, 17, 24); card.BackgroundTransparency = 0.08
            card.BorderSizePixel = 0; card.AutoButtonColor = false; card.Text = ""
            card.ClipsDescendants = true; card.ZIndex = 73; card.Parent = cardsRow
            local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = card
            local cs = Instance.new("UIStroke"); cs.Thickness = 1.6; cs.Parent = card

            local badge = Instance.new("TextLabel")
            badge.Size = UDim2.new(0, 66, 0, 16); badge.Position = UDim2.new(1, -74, 0, 8)
            badge.BackgroundColor3 = Color3.fromRGB(46, 204, 113); badge.BorderSizePixel = 0
            badge.Font = Enum.Font.GothamBold; badge.TextSize = 8.5; badge.TextColor3 = Color3.fromRGB(255, 255, 255)
            bindTr(badge, "Text", "SELECTED"); badge.ZIndex = 76; badge.Parent = card
            Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

            local mock = Instance.new("Frame")
            mock.Size = UDim2.new(1, -18, 0, 102); mock.Position = UDim2.new(0, 9, 0, 10)
            mock.BackgroundColor3 = isGlassCard and Color3.fromRGB(28, 36, 56) or Color3.fromRGB(8, 9, 13)
            mock.BorderSizePixel = 0; mock.ClipsDescendants = true; mock.ZIndex = 74; mock.Parent = card
            Instance.new("UICorner", mock).CornerRadius = UDim.new(0, 6)
            if isGlassCard then
                local mg = Instance.new("UIGradient", mock)
                mg.Color = ColorSequence.new(Color3.fromRGB(65, 95, 145), Color3.fromRGB(25, 32, 52))
                mg.Rotation = 135
            end
            local miniPanel = Instance.new("Frame")
            miniPanel.Size = UDim2.new(0.82, 0, 0.78, 0); miniPanel.Position = UDim2.new(0.09, 0, 0.11, 0)
            miniPanel.BackgroundColor3 = Color3.fromRGB(13, 14, 21)
            miniPanel.BackgroundTransparency = isGlassCard and 0.44 or 0.04
            miniPanel.BorderSizePixel = 0; miniPanel.ZIndex = 75; miniPanel.Parent = mock
            Instance.new("UICorner", miniPanel).CornerRadius = UDim.new(0, 5)
            local ms = Instance.new("UIStroke", miniPanel); ms.Color = Color3.fromRGB(58, 64, 86); ms.Thickness = 1; ms.Transparency = 0.25
            if not isGlassCard then attachCarbonBackground(miniPanel, 75, 0.14, 0.14, 14) end
            local miniTop = Instance.new("Frame")
            miniTop.Size = UDim2.new(1, 0, 0, 14); miniTop.BackgroundColor3 = Color3.fromRGB(32, 36, 52)
            miniTop.BorderSizePixel = 0; miniTop.ZIndex = 76; miniTop.Parent = miniPanel
            Instance.new("UICorner", miniTop).CornerRadius = UDim.new(0, 4)
            local miniRow = Instance.new("Frame")
            miniRow.Size = UDim2.new(1, -12, 0, 18); miniRow.Position = UDim2.new(0, 6, 0, 24)
            miniRow.BackgroundColor3 = Color3.fromRGB(28, 31, 44); miniRow.BackgroundTransparency = isGlassCard and 0.48 or 0.12
            miniRow.BorderSizePixel = 0; miniRow.ZIndex = 76; miniRow.Parent = miniPanel
            Instance.new("UICorner", miniRow).CornerRadius = UDim.new(0, 3)
            local miniDot = Instance.new("Frame")
            miniDot.Size = UDim2.new(0, 14, 0, 8); miniDot.Position = UDim2.new(1, -18, 0.5, -4)
            miniDot.BackgroundColor3 = Color3.fromRGB(46, 204, 113); miniDot.BorderSizePixel = 0; miniDot.ZIndex = 77; miniDot.Parent = miniRow
            Instance.new("UICorner", miniDot).CornerRadius = UDim.new(1, 0)

            local cTitle = Instance.new("TextLabel")
            cTitle.Size = UDim2.new(1, -18, 0, 20); cTitle.Position = UDim2.new(0, 9, 0, 120)
            cTitle.BackgroundTransparency = 1; cTitle.Font = Enum.Font.GothamBold; cTitle.TextSize = 12.5
            cTitle.TextColor3 = Color3.fromRGB(246, 248, 255); cTitle.TextXAlignment = Enum.TextXAlignment.Left
            bindTr(cTitle, "Text", titleText); cTitle.ZIndex = 74; cTitle.Parent = card

            local cTag = Instance.new("TextLabel")
            cTag.Size = UDim2.new(1, -18, 0, 14); cTag.Position = UDim2.new(0, 9, 0, 140)
            cTag.BackgroundTransparency = 1; cTag.Font = Enum.Font.GothamBold; cTag.TextSize = 9.5
            cTag.TextColor3 = Color3.fromRGB(46, 204, 113); cTag.TextXAlignment = Enum.TextXAlignment.Left
            bindTr(cTag, "Text", tagText); cTag.ZIndex = 74; cTag.Parent = card

            local cDesc = Instance.new("TextLabel")
            cDesc.Size = UDim2.new(1, -18, 0, 44); cDesc.Position = UDim2.new(0, 9, 0, 158)
            cDesc.BackgroundTransparency = 1; cDesc.Font = Enum.Font.Gotham; cDesc.TextSize = 10
            cDesc.TextColor3 = PALETTE.TextMuted; cDesc.TextXAlignment = Enum.TextXAlignment.Left; cDesc.TextYAlignment = Enum.TextYAlignment.Top
            cDesc.TextWrapped = true; bindTr(cDesc, "Text", descText); cDesc.ZIndex = 74; cDesc.Parent = card

            return { card = card, stroke = cs, badge = badge, mode = modeKey }
        end

        local cardClassic = buildPreviewCard("Classic", 0, "Classic Dark", "CARBON OPAQUE", "Crisp carbon low-poly texture with maximum readability and dark contrast.", false)
        local cardGlass = buildPreviewCard("See-Through", 0.515, "See-Through", "TRANSLUCENT GLASS", "Translucent glass panels showing the game behind your hub menus.", true)

        local function syncCardVisuals()
            for _, item in ipairs({ cardClassic, cardGlass }) do
                local active = (selectedMode == item.mode)
                item.stroke.Color = active and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(46, 48, 62)
                item.stroke.Thickness = active and 2 or 1
                item.badge.Visible = active
                item.card.BackgroundColor3 = active and Color3.fromRGB(22, 24, 34) or Color3.fromRGB(15, 16, 23)
            end
        end
        syncCardVisuals()

        for _, item in ipairs({ cardClassic, cardGlass }) do
            item.card.MouseButton1Click:Connect(function()
                UI.playSound("click")
                selectedMode = item.mode
                UI.applyTransparencyMode(selectedMode)
                if UI._syncTransDropdown then UI._syncTransDropdown(selectedMode) end
                syncCardVisuals()
            end)
        end

        local confirmBtn = Instance.new("TextButton")
        confirmBtn.Size = UDim2.new(1, -32, 0, 38); confirmBtn.Position = UDim2.new(0, 16, 1, -52)
        confirmBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113); confirmBtn.BorderSizePixel = 0; confirmBtn.AutoButtonColor = false
        confirmBtn.Font = Enum.Font.GothamBold; confirmBtn.TextSize = 12; confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        bindTr(confirmBtn, "Text", "Confirm Style & Continue  >")
        confirmBtn.ZIndex = 73; confirmBtn.Parent = modal
        Instance.new("UICorner", confirmBtn).CornerRadius = UDim.new(0, 6)
        confirmBtn.MouseEnter:Connect(function() confirmBtn.BackgroundColor3 = Color3.fromRGB(58, 220, 125) end)
        confirmBtn.MouseLeave:Connect(function() confirmBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113) end)

        confirmBtn.MouseButton1Click:Connect(function()
            UI.playSound("click")
            S.UIStyleChosen = true
            UI.applyTransparencyMode(selectedMode)
            if UI._syncTransDropdown then UI._syncTransDropdown(selectedMode) end
            VH.Config.saveConfig()
            modalBlurCount = math.max(0, modalBlurCount - 1)
            if cursorConn then cursorConn:Disconnect(); cursorConn = nil end
            if modalShield and modalShield.Parent then modalShield:Destroy() end
            modal:Destroy()
            UI.updateMenuBlur()
            if onDone then onDone() end
        end)

        makeDraggable(modal, mHeader)
    end

    local function finishStartup()
        State.uiVisible = true
        mainUIContainer.Visible = true
        hudWatermark.Visible = S.HUDWatermark
        hudCoords.Visible = S.HUDCoords
        hudServerAge.Visible = S.ServerAgeHUD
        if UI.networkUsersHUD then
            UI.networkUsersHUD.Visible = (S.NetworkTags == true) and (S.ShowNetworkUsersHUD == true)
        end
        UI.updateHUDArrayList()
        if VH.runNetworkTagsSync then pcall(VH.runNetworkTagsSync) end
        runWelcomeToasts()
        if S.TutorialCompleted ~= true or S.ShowTutorialOnStart == true then
            task.delay(0.35, function()
                if State.uiRunning and State.uiVisible and UI.openTutorial then
                    UI.openTutorial()
                end
                if not State.uiRunning then return end
                if tutorialPanel and tutorialPanel.Visible then
                    local watcher
                    watcher = tutorialPanel:GetPropertyChangedSignal("Visible"):Connect(function()
                        if not tutorialPanel.Visible then
                            watcher:Disconnect()
                            UI.showSupportPrompt()
                        end
                    end)
                else
                    UI.showSupportPrompt()
                end
            end)
        else
            UI.updateMenuBlur()
            UI.showSupportPrompt()
        end
    end

    local showMobileSetupPrompt, runMobileSetupStep
    local activeMobileSetupModal = nil

    showMobileSetupPrompt = function(opts)
        opts = opts or {}
        local onDone = opts.onDone
        local forceOpen = (opts.forceOpen == true)
        if activeMobileSetupModal and activeMobileSetupModal.Parent then
            if onDone then pcall(onDone) end
            return
        end

        modalBlurCount = modalBlurCount + 1
        UI.updateMenuBlur()

        local vp = getViewportSize()
        local sc = math.max(0.5, getUIScale())
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local mw = math.min(516, math.max(304, math.floor(virtW - 22)))
        local mh = math.min(448, math.max(304, math.floor(virtH - 22)))

        local mobShield = Instance.new("TextButton")
        mobShield.Name = "MobileSetupShield"
        mobShield.Size = UDim2.new(1, 0, 1, 0)
        mobShield.BackgroundColor3 = Color3.fromRGB(4, 5, 10)
        mobShield.BackgroundTransparency = 0.54
        mobShield.BorderSizePixel = 0; mobShield.AutoButtonColor = false; mobShield.Text = ""; mobShield.Modal = true
        mobShield.ZIndex = 69; mobShield.Parent = screenGui

        local cursorConn = nil
        pcall(function() Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
        cursorConn = Services.RunService.RenderStepped:Connect(function()
            if Services.UserInputService and Services.UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end
        end)

        local mobFrame = Instance.new("Frame")
        UI.capturePanel(mobFrame)
        mobFrame.Name = "MobileCompatibilitySetupModal"
        mobFrame.Size = UDim2.new(0, mw, 0, mh)
        mobFrame.Position = UDim2.new(0, math.max(11, math.floor(virtW / 2 - mw / 2)), 0, math.max(12, math.floor(virtH / 2 - mh / 2)))
        mobFrame.BackgroundColor3 = getGalaxyBgColor(); mobFrame.BorderSizePixel = 0; mobFrame.ClipsDescendants = true
        mobFrame.ZIndex = 70; mobFrame.Parent = screenGui
        activeMobileSetupModal = mobFrame
        Instance.new("UICorner", mobFrame).CornerRadius = UDim.new(0, 10)
        local mfStroke = Instance.new("UIStroke", mobFrame); mfStroke.Color = Color3.fromRGB(68, 72, 98); mfStroke.Thickness = 1.2
        attachCarbonBackground(mobFrame, 71, 0.22, 0.34, 36)

        do
            local starHolder = Instance.new("Frame")
            starHolder.Size = UDim2.fromScale(1, 1); starHolder.BackgroundTransparency = 1; starHolder.ZIndex = 71; starHolder.Parent = mobFrame
            local starCols = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 220, 255), Color3.fromRGB(190, 155, 255) }
            for i = 1, 16 do
                local st = Instance.new("Frame")
                st.Size = UDim2.new(0, (i % 3 == 0) and 2 or 1, 0, (i % 3 == 0) and 2 or 1)
                st.Position = UDim2.new(math.random(), 0, math.random(), 0)
                st.BackgroundColor3 = starCols[(i % #starCols) + 1]
                st.BackgroundTransparency = 0.32; st.BorderSizePixel = 0
                Instance.new("UICorner", st).CornerRadius = UDim.new(1, 0)
                st.Parent = starHolder
            end
        end

        local mHeader = Instance.new("Frame")
        mHeader.Size = UDim2.new(1, 0, 0, 36); mHeader.BackgroundColor3 = getGalaxyBgColor()
        mHeader.BorderSizePixel = 0; mHeader.ZIndex = 72; mHeader.Parent = mobFrame
        Instance.new("UICorner", mHeader).CornerRadius = UDim.new(0, 10)
        local mGrad = Instance.new("UIGradient", mHeader)
        mGrad.Color = ColorSequence.new(Color3.fromRGB(130, 80, 255), Color3.fromRGB(0, 210, 255))
        mGrad.Transparency = NumberSequence.new(0.24)
        local mHide = Instance.new("Frame")
        mHide.Size = UDim2.new(1, 0, 0, 9); mHide.Position = UDim2.new(0, 0, 1, -9)
        mHide.BackgroundColor3 = Color3.fromRGB(12, 13, 22); mHide.BorderSizePixel = 0; mHide.ZIndex = 72; mHide.Parent = mHeader

        local mTitle = Instance.new("TextLabel")
        mTitle.Size = UDim2.new(1, -46, 1, 0); mTitle.Position = UDim2.new(0, 14, 0, 0)
        mTitle.BackgroundTransparency = 1; mTitle.Font = Enum.Font.GothamBold; mTitle.TextSize = 12
        mTitle.TextColor3 = Color3.fromRGB(255, 255, 255); mTitle.TextXAlignment = Enum.TextXAlignment.Left
        mTitle.TextTruncate = Enum.TextTruncate.AtEnd
        bindTr(mTitle, "Text", "NexOs v1.0  •  Mobile Compatibility & Setup")
        mTitle.ZIndex = 73; mTitle.Parent = mHeader

        local function closeMobileModal(triggerDone)
            if cursorConn then cursorConn:Disconnect(); cursorConn = nil end
            activeMobileSetupModal = nil
            modalBlurCount = math.max(0, modalBlurCount - 1)
            if mobShield and mobShield.Parent then mobShield:Destroy() end
            if mobFrame and mobFrame.Parent then mobFrame:Destroy() end
            UI.updateMenuBlur()
            if triggerDone and onDone then pcall(onDone) end
        end

        if forceOpen then
            local xBtn = Instance.new("TextButton")
            xBtn.Size = UDim2.new(0, 26, 0, 26); xBtn.Position = UDim2.new(1, -30, 0.5, -13)
            xBtn.BackgroundTransparency = 1; xBtn.Font = Enum.Font.GothamBold; xBtn.TextSize = 12
            xBtn.TextColor3 = Color3.fromRGB(235, 238, 250); xBtn.Text = "X"
            xBtn.ZIndex = 74; xBtn.Parent = mHeader
            xBtn.MouseButton1Click:Connect(function()
                UI.playSound("click")
                closeMobileModal(false)
            end)
        end

        -- Read initial selection defaults cleanly
        local legacyDelta = nil
        pcall(function()
            if readfile and isfile and isfile("NexOs_Cache/delta_kb_prompt.txt") then
                legacyDelta = string.lower(tostring(readfile("NexOs_Cache/delta_kb_prompt.txt") or ""))
            end
        end)
        local wantDeltaKb
        if S.MobilePromptRememberMode == "remember" then
            wantDeltaKb = (S.DeltaKeyboardRemembered == true)
        elseif legacyDelta == "yes" then
            wantDeltaKb = true
        elseif legacyDelta == "no" then
            wantDeltaKb = false
        else
            wantDeltaKb = isIdentifiedAsMobile()
        end

        local wantFloatingBinds
        if S.MobilePromptRememberMode == "remember" and S.MobileFloatingRemembered ~= nil then
            wantFloatingBinds = (S.MobileFloatingRemembered == true)
        elseif S.MobileFloatingBindsEnabled ~= nil and S.MobileBindsUserOverride ~= nil then
            wantFloatingBinds = (S.MobileFloatingBindsEnabled == true)
        else
            wantFloatingBinds = (S.MobileFloatingBindsEnabled == true) or isIdentifiedAsMobile()
        end
        local selectedInputMode = S.MobileInputMode
        if selectedInputMode ~= "keyboard" and selectedInputMode ~= "modules" and selectedInputMode ~= "both" then
            if wantDeltaKb and wantFloatingBinds then selectedInputMode = "both"
            elseif wantFloatingBinds then selectedInputMode = "modules"
            else selectedInputMode = "keyboard" end
        end
        local openMenuAfterConfirm = wantFloatingBinds

        -- Screen 1 Container
        local step1Frame = Instance.new("Frame")
        step1Frame.Size = UDim2.new(1, 0, 1, -38); step1Frame.Position = UDim2.new(0, 0, 0, 38)
        step1Frame.BackgroundTransparency = 1; step1Frame.ZIndex = 72; step1Frame.Parent = mobFrame

        local bodyScroll = Instance.new("ScrollingFrame")
        bodyScroll.Size = UDim2.new(1, -24, 1, -96); bodyScroll.Position = UDim2.new(0, 12, 0, 4)
        bodyScroll.BackgroundTransparency = 1; bodyScroll.BorderSizePixel = 0
        bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; bodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        bodyScroll.ScrollBarThickness = 3; bodyScroll.ZIndex = 72; bodyScroll.Parent = step1Frame
        local bLayout = Instance.new("UIListLayout", bodyScroll); bLayout.Padding = UDim.new(0, 7)

        local introLbl = Instance.new("TextLabel")
        introLbl.Size = UDim2.new(1, 0, 0, 0); introLbl.AutomaticSize = Enum.AutomaticSize.Y
        introLbl.BackgroundTransparency = 1; introLbl.Font = Enum.Font.GothamMedium; introLbl.TextSize = 10.5
        introLbl.TextColor3 = Color3.fromRGB(228, 232, 246); introLbl.TextWrapped = true; introLbl.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(introLbl, "Text", function()
            return isIdentifiedAsMobile()
                and string.format("📱 %s  •  %s", tr("You were identified as a Mobile player. Select which helpers you want enabled:"), executorName)
                or string.format("💻 PC Mode (%s)  •  %s", executorName, tr("Select control mode (Keyboard, Modules Only, or Both):"))
        end)
        introLbl.ZIndex = 73; introLbl.Parent = bodyScroll

        local expBanner = Instance.new("Frame")
        expBanner.Size = UDim2.new(1, 0, 0, 0); expBanner.AutomaticSize = Enum.AutomaticSize.Y
        expBanner.BackgroundColor3 = Color3.fromRGB(58, 38, 12); expBanner.BackgroundTransparency = 0.22
        expBanner.BorderSizePixel = 0; expBanner.ZIndex = 73; expBanner.Parent = bodyScroll
        Instance.new("UICorner", expBanner).CornerRadius = UDim.new(0, 6)
        local ebStroke = Instance.new("UIStroke", expBanner); ebStroke.Color = Color3.fromRGB(245, 175, 65); ebStroke.Thickness = 1; ebStroke.Transparency = 0.35
        local ebPad = Instance.new("UIPadding", expBanner); ebPad.PaddingTop = UDim.new(0, 6); ebPad.PaddingBottom = UDim.new(0, 6); ebPad.PaddingLeft = UDim.new(0, 8); ebPad.PaddingRight = UDim.new(0, 8)
        local expTxt = Instance.new("TextLabel")
        expTxt.Size = UDim2.new(1, 0, 0, 0); expTxt.AutomaticSize = Enum.AutomaticSize.Y
        expTxt.BackgroundTransparency = 1; expTxt.Font = Enum.Font.GothamBold; expTxt.TextSize = 9.8
        expTxt.TextColor3 = Color3.fromRGB(255, 205, 110); expTxt.TextWrapped = true; expTxt.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(expTxt, "Text", isIdentifiedAsMobile()
            and "⚠ EXPERIMENTAL: Mobile tools (Delta Keyboard / Floating Binds) and UI Translations are experimental."
            or "⚠ WARNING (PC): Mobile Floating Binds is made for Mobile & EXPERIMENTAL — it CAN BREAK on PC. Keyboard is strongly recommended on PC!")
        expTxt.ZIndex = 74; expTxt.Parent = expBanner

        -- 3-Way Input Mode Selector (Keyboard | Modules Only | Both)
        local modeRow = Instance.new("Frame")
        modeRow.Size = UDim2.new(1, 0, 0, 32); modeRow.BackgroundTransparency = 1; modeRow.ZIndex = 73; modeRow.Parent = bodyScroll
        local mrLay = Instance.new("UIListLayout", modeRow); mrLay.FillDirection = Enum.FillDirection.Horizontal; mrLay.Padding = UDim.new(0, 6)

        local modeBtns = {}
        local syncDeltaCardFn, syncFloatingCardFn, syncOpenAfterFn
        local function applyPromptModeSelection(modeId)
            selectedInputMode = modeId
            if modeId == "keyboard" then
                wantDeltaKb = true
                wantFloatingBinds = false
            elseif modeId == "modules" then
                wantDeltaKb = false
                wantFloatingBinds = true
            else
                wantDeltaKb = true
                wantFloatingBinds = true
            end
            openMenuAfterConfirm = wantFloatingBinds
            for _, mb in ipairs(modeBtns) do
                local active = (mb.id == selectedInputMode)
                mb.btn.BackgroundColor3 = active and (mb.id == "keyboard" and Color3.fromRGB(34, 96, 60) or State.currentThemeColor:Lerp(Color3.fromRGB(16, 18, 28), 0.45)) or Color3.fromRGB(16, 18, 28)
                mb.stroke.Color = active and (mb.id == "keyboard" and Color3.fromRGB(46, 204, 113) or State.currentThemeColor) or Color3.fromRGB(52, 56, 74)
                mb.btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or PALETTE.TextMuted
            end
            if syncDeltaCardFn then syncDeltaCardFn(wantDeltaKb) end
            if syncFloatingCardFn then syncFloatingCardFn(wantFloatingBinds) end
            if syncOpenAfterFn then syncOpenAfterFn() end
        end

        local modeDefs = {
            { id = "keyboard", key = isIdentifiedAsMobile() and "Keyboard" or "Keyboard (Recommended)" },
            { id = "modules",  key = "Modules Only" },
            { id = "both",     key = "Both" }
        }
        for _, md in ipairs(modeDefs) do
            local mb = Instance.new("TextButton")
            mb.Size = UDim2.new(0.333, -4, 1, 0); mb.BorderSizePixel = 0; mb.AutoButtonColor = false
            mb.Font = Enum.Font.GothamBold; mb.TextSize = 9.5; mb.TextWrapped = true
            bindTr(mb, "Text", md.key); mb.ZIndex = 74; mb.Parent = modeRow
            Instance.new("UICorner", mb).CornerRadius = UDim.new(0, 6)
            local ms = Instance.new("UIStroke", mb); ms.Thickness = 1.3
            table.insert(modeBtns, { id = md.id, btn = mb, stroke = ms })
            mb.MouseButton1Click:Connect(function()
                UI.playSound("click")
                applyPromptModeSelection(md.id)
            end)
        end

        local function buildToggleOptionCard(titleKey, descKey, initState, onChanged)
            local card = Instance.new("TextButton")
            card.Size = UDim2.new(1, 0, 0, 56); card.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
            card.BackgroundTransparency = 0.14; card.BorderSizePixel = 0; card.AutoButtonColor = false; card.Text = ""
            card.ZIndex = 73; card.Parent = bodyScroll
            Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
            local st = Instance.new("UIStroke", card); st.Thickness = 1.2

            local tLbl = Instance.new("TextLabel")
            tLbl.Size = UDim2.new(1, -76, 0, 20); tLbl.Position = UDim2.new(0, 10, 0, 6)
            tLbl.BackgroundTransparency = 1; tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 11
            tLbl.TextColor3 = Color3.fromRGB(246, 248, 255); tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.TextTruncate = Enum.TextTruncate.AtEnd
            bindTr(tLbl, "Text", titleKey); tLbl.ZIndex = 74; tLbl.Parent = card

            local dLbl = Instance.new("TextLabel")
            dLbl.Size = UDim2.new(1, -76, 0, 24); dLbl.Position = UDim2.new(0, 10, 0, 26)
            dLbl.BackgroundTransparency = 1; dLbl.Font = Enum.Font.Gotham; dLbl.TextSize = 9.5
            dLbl.TextColor3 = PALETTE.TextMuted; dLbl.TextXAlignment = Enum.TextXAlignment.Left; dLbl.TextYAlignment = Enum.TextYAlignment.Top
            dLbl.TextWrapped = true; bindTr(dLbl, "Text", descKey); dLbl.ZIndex = 74; dLbl.Parent = card

            local pill = Instance.new("Frame")
            pill.Size = UDim2.new(0, 52, 0, 24); pill.Position = UDim2.new(1, -62, 0.5, -12)
            pill.BorderSizePixel = 0; pill.ZIndex = 74; pill.Parent = card
            Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
            local pillTxt = Instance.new("TextLabel")
            pillTxt.Size = UDim2.fromScale(1, 1); pillTxt.BackgroundTransparency = 1; pillTxt.Font = Enum.Font.GothamBold; pillTxt.TextSize = 10
            pillTxt.TextColor3 = Color3.fromRGB(255, 255, 255); pillTxt.ZIndex = 75; pillTxt.Parent = pill

            local val = initState
            local function syncCard(newVal)
                if newVal ~= nil then val = (newVal == true) end
                st.Color = val and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(54, 58, 76)
                card.BackgroundColor3 = val and Color3.fromRGB(20, 28, 36) or Color3.fromRGB(16, 18, 28)
                pill.BackgroundColor3 = val and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(46, 50, 66)
                pillTxt.Text = val and "ON ✓" or "OFF"
            end
            syncCard()
            card.MouseButton1Click:Connect(function()
                UI.playSound("click")
                val = not val
                syncCard()
                onChanged(val)
            end)
            return syncCard
        end

        local function syncModeFromToggles()
            if wantDeltaKb and wantFloatingBinds then selectedInputMode = "both"
            elseif wantFloatingBinds then selectedInputMode = "modules"
            else selectedInputMode = "keyboard" end
            for _, mb in ipairs(modeBtns) do
                local active = (mb.id == selectedInputMode)
                mb.btn.BackgroundColor3 = active and (mb.id == "keyboard" and Color3.fromRGB(34, 96, 60) or State.currentThemeColor:Lerp(Color3.fromRGB(16, 18, 28), 0.45)) or Color3.fromRGB(16, 18, 28)
                mb.stroke.Color = active and (mb.id == "keyboard" and Color3.fromRGB(46, 204, 113) or State.currentThemeColor) or Color3.fromRGB(52, 56, 74)
                mb.btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or PALETTE.TextMuted
            end
        end

        syncDeltaCardFn = buildToggleOptionCard("Delta Keyboard (Virtual Touch Keyboard)", "External virtual keyboard helpful for games/modules requiring keyboard keys.", wantDeltaKb, function(v)
            wantDeltaKb = v
            syncModeFromToggles()
        end)
        syncFloatingCardFn = buildToggleOptionCard("Mobile Floating Binds (NexOs Touch Buttons)", "Native draggable touch shortcuts & bottom Galaxy dock for quick module toggles.", wantFloatingBinds, function(v)
            wantFloatingBinds = v
            syncModeFromToggles()
        end)

        -- Checkbox row: Open Mobile Menu after confirming
        local openAfterRow = Instance.new("TextButton")
        openAfterRow.Size = UDim2.new(1, 0, 0, 26); openAfterRow.BackgroundColor3 = Color3.fromRGB(16, 18, 28); openAfterRow.BackgroundTransparency = 0.2
        openAfterRow.BorderSizePixel = 0; openAfterRow.AutoButtonColor = false; openAfterRow.Text = ""; openAfterRow.ZIndex = 73; openAfterRow.Parent = bodyScroll
        Instance.new("UICorner", openAfterRow).CornerRadius = UDim.new(0, 6)
        local oarBox = Instance.new("Frame"); oarBox.Size = UDim2.new(0, 15, 0, 15); oarBox.Position = UDim2.new(0, 8, 0.5, -7); oarBox.BorderSizePixel = 0; oarBox.ZIndex = 74; oarBox.Parent = openAfterRow
        Instance.new("UICorner", oarBox).CornerRadius = UDim.new(0, 4)
        local oarMark = Instance.new("TextLabel"); oarMark.Size = UDim2.fromScale(1, 1); oarMark.BackgroundTransparency = 1; oarMark.Font = Enum.Font.GothamBold; oarMark.TextSize = 11; oarMark.TextColor3 = Color3.fromRGB(255, 255, 255); oarMark.Text = "✓"; oarMark.ZIndex = 75; oarMark.Parent = oarBox
        local oarTxt = Instance.new("TextLabel"); oarTxt.Size = UDim2.new(1, -34, 1, 0); oarTxt.Position = UDim2.new(0, 30, 0, 0); oarTxt.BackgroundTransparency = 1; oarTxt.Font = Enum.Font.GothamMedium; oarTxt.TextSize = 10; oarTxt.TextColor3 = Color3.fromRGB(220, 224, 240); oarTxt.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(oarTxt, "Text", "Open Mobile Menu after confirming"); oarTxt.ZIndex = 74; oarTxt.Parent = openAfterRow
        local function syncOpenAfter()
            oarBox.BackgroundColor3 = openMenuAfterConfirm and State.currentThemeColor or Color3.fromRGB(36, 40, 56)
            oarMark.Visible = openMenuAfterConfirm
        end
        syncOpenAfterFn = syncOpenAfter
        syncOpenAfter()
        syncModeFromToggles()
        openAfterRow.MouseButton1Click:Connect(function()
            UI.playSound("click"); openMenuAfterConfirm = not openMenuAfterConfirm; syncOpenAfter()
        end)

        local editHintBox = Instance.new("Frame")
        editHintBox.Size = UDim2.new(1, 0, 0, 0); editHintBox.AutomaticSize = Enum.AutomaticSize.Y
        editHintBox.BackgroundColor3 = Color3.fromRGB(22, 26, 42); editHintBox.BackgroundTransparency = 0.2; editHintBox.BorderSizePixel = 0
        editHintBox.ZIndex = 73; editHintBox.Parent = bodyScroll
        Instance.new("UICorner", editHintBox).CornerRadius = UDim.new(0, 6)
        local ehPad = Instance.new("UIPadding", editHintBox); ehPad.PaddingTop = UDim.new(0, 5); ehPad.PaddingBottom = UDim.new(0, 5); ehPad.PaddingLeft = UDim.new(0, 8); ehPad.PaddingRight = UDim.new(0, 8)
        local editHintLbl = Instance.new("TextLabel")
        editHintLbl.Size = UDim2.new(1, 0, 0, 0); editHintLbl.AutomaticSize = Enum.AutomaticSize.Y
        editHintLbl.BackgroundTransparency = 1; editHintLbl.Font = Enum.Font.Gotham; editHintLbl.TextSize = 9.5
        editHintLbl.TextColor3 = Color3.fromRGB(160, 210, 255); editHintLbl.TextWrapped = true; editHintLbl.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(editHintLbl, "Text", "Edit / Remember / Forget anytime later in Misc -> Mobile Floating Binds or Settings -> System & Config.")
        editHintLbl.ZIndex = 74; editHintLbl.Parent = editHintBox

        -- Step 1 Footer Buttons
        local footerFrame = Instance.new("Frame")
        footerFrame.Size = UDim2.new(1, -24, 0, 78); footerFrame.Position = UDim2.new(0, 12, 1, -86)
        footerFrame.BackgroundTransparency = 1; footerFrame.ZIndex = 72; footerFrame.Parent = step1Frame

        local function makeActionBtn(txtKey, pos, size, bgCol, onClick)
            local b = Instance.new("TextButton")
            b.Size = size; b.Position = pos; b.BackgroundColor3 = bgCol; b.BorderSizePixel = 0; b.AutoButtonColor = false
            b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.TextWrapped = true
            bindTr(b, "Text", txtKey); b.ZIndex = 73; b.Parent = footerFrame
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
            b.MouseButton1Click:Connect(function() UI.playSound("click"); onClick() end)
            return b
        end

        -- Screen 2 Container (Double-Check Confirmation)
        local step2Frame = Instance.new("Frame")
        step2Frame.Size = UDim2.new(1, -24, 1, -48); step2Frame.Position = UDim2.new(0, 12, 0, 42)
        step2Frame.BackgroundTransparency = 1; step2Frame.Visible = false; step2Frame.ZIndex = 72; step2Frame.Parent = mobFrame

        local dcTitle = Instance.new("TextLabel")
        dcTitle.Size = UDim2.new(1, 0, 0, 22); dcTitle.BackgroundTransparency = 1; dcTitle.Font = Enum.Font.GothamBold; dcTitle.TextSize = 12.5
        dcTitle.TextColor3 = Color3.fromRGB(255, 210, 95); dcTitle.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(dcTitle, "Text", "Double-Check Confirmation"); dcTitle.ZIndex = 73; dcTitle.Parent = step2Frame

        local dcSub = Instance.new("TextLabel")
        dcSub.Size = UDim2.new(1, 0, 0, 26); dcSub.Position = UDim2.new(0, 0, 0, 24)
        dcSub.BackgroundTransparency = 1; dcSub.Font = Enum.Font.GothamMedium; dcSub.TextSize = 10
        dcSub.TextColor3 = PALETTE.TextMuted; dcSub.TextXAlignment = Enum.TextXAlignment.Left; dcSub.TextWrapped = true
        bindTr(dcSub, "Text", "Please review & confirm your choice so it is intentionally applied:"); dcSub.ZIndex = 73; dcSub.Parent = step2Frame

        local dcSummaryCard = Instance.new("Frame")
        dcSummaryCard.Size = UDim2.new(1, 0, 1, -104); dcSummaryCard.Position = UDim2.new(0, 0, 0, 54)
        dcSummaryCard.BackgroundColor3 = Color3.fromRGB(16, 18, 28); dcSummaryCard.BackgroundTransparency = 0.12; dcSummaryCard.BorderSizePixel = 0
        dcSummaryCard.ZIndex = 73; dcSummaryCard.Parent = step2Frame
        Instance.new("UICorner", dcSummaryCard).CornerRadius = UDim.new(0, 8)
        local dcStroke = Instance.new("UIStroke", dcSummaryCard); dcStroke.Color = Color3.fromRGB(72, 78, 108); dcStroke.Thickness = 1.2
        local dcSummaryLbl = Instance.new("TextLabel")
        dcSummaryLbl.Size = UDim2.new(1, -20, 1, -16); dcSummaryLbl.Position = UDim2.new(0, 10, 0, 8)
        dcSummaryLbl.BackgroundTransparency = 1; dcSummaryLbl.Font = Enum.Font.GothamMedium; dcSummaryLbl.TextSize = 11
        dcSummaryLbl.TextColor3 = Color3.fromRGB(240, 244, 255); dcSummaryLbl.TextXAlignment = Enum.TextXAlignment.Left; dcSummaryLbl.TextYAlignment = Enum.TextYAlignment.Top
        dcSummaryLbl.TextWrapped = true; dcSummaryLbl.RichText = true; dcSummaryLbl.ZIndex = 74; dcSummaryLbl.Parent = dcSummaryCard

        local dcBackBtn = Instance.new("TextButton")
        dcBackBtn.Size = UDim2.new(0.48, 0, 0, 36); dcBackBtn.Position = UDim2.new(0, 0, 1, -38)
        dcBackBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 58); dcBackBtn.BorderSizePixel = 0; dcBackBtn.AutoButtonColor = false
        dcBackBtn.Font = Enum.Font.GothamBold; dcBackBtn.TextSize = 11; dcBackBtn.TextColor3 = Color3.fromRGB(235, 238, 250)
        bindTr(dcBackBtn, "Text", "Back & Edit"); dcBackBtn.ZIndex = 73; dcBackBtn.Parent = step2Frame
        Instance.new("UICorner", dcBackBtn).CornerRadius = UDim.new(0, 7)

        local dcConfirmBtn = Instance.new("TextButton")
        dcConfirmBtn.Size = UDim2.new(0.49, 0, 0, 36); dcConfirmBtn.Position = UDim2.new(0.51, 0, 1, -38)
        dcConfirmBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113); dcConfirmBtn.BorderSizePixel = 0; dcConfirmBtn.AutoButtonColor = false
        dcConfirmBtn.Font = Enum.Font.GothamBold; dcConfirmBtn.TextSize = 11; dcConfirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        bindTr(dcConfirmBtn, "Text", "Confirm Choice  ✓"); dcConfirmBtn.ZIndex = 73; dcConfirmBtn.Parent = step2Frame
        Instance.new("UICorner", dcConfirmBtn).CornerRadius = UDim.new(0, 7)

        local pendingMode = "remember"
        local function openDoubleCheck(mode)
            pendingMode = mode
            local modeTitle = (mode == "remember" and tr("Remember Choice"))
                or (mode == "once" and tr("Use Once (Ask Next)"))
                or (mode == "ignore" and tr("Ignore"))
                or tr("Forget Saved Choice")
            local dkStr = (mode == "forget" or mode == "ignore") and "<font color='#AAAAAA'>SKIP</font>"
                or (wantDeltaKb and "<font color='#2ECC71'><b>ON ✓</b></font>" or "<font color='#E74C3C'><b>OFF</b></font>")
            local fbStr = (mode == "forget") and "<font color='#F39C12'>RESET (Ask on Start)</font>"
                or (mode == "ignore" and "<font color='#AAAAAA'>UNCHANGED</font>")
                or (wantFloatingBinds and "<font color='#2ECC71'><b>ON ✓</b></font>" or "<font color='#E74C3C'><b>OFF</b></font>")
            local menuStr = (openMenuAfterConfirm and mode ~= "forget" and mode ~= "ignore") and "<font color='#5DADE2'><b>YES</b></font>" or "NO"
            local editStr = tr("Edit / Remember / Forget anytime later in Misc -> Mobile Floating Binds or Settings -> System & Config.")

            local modeLabel = (selectedInputMode == "both" and tr("Both"))
                or (selectedInputMode == "modules" and tr("Modules Only"))
                or tr("Keyboard")
            dcSummaryLbl.Text = string.format(
                "• <b>Action:</b> <font color='#FFD25A'>%s</font>\n• <b>%s:</b> <font color='#C9A8FF'>%s</font>\n• <b>Delta Keyboard:</b> %s\n• <b>Mobile Floating Binds:</b> %s\n• <b>%s:</b> %s\n\n<font color='#9ECFFF'>%s</font>",
                modeTitle, tr("Input Mode"), modeLabel, dkStr, fbStr, tr("Open Mobile Menu"), menuStr, editStr
            )
            step1Frame.Visible = false
            step2Frame.Visible = true
        end

        dcBackBtn.MouseButton1Click:Connect(function()
            UI.playSound("click")
            step2Frame.Visible = false
            step1Frame.Visible = true
        end)

        dcConfirmBtn.MouseButton1Click:Connect(function()
            UI.playSound("toggle_on")
            if pendingMode == "forget" then
                if UI.forgetMobileSetupChoice then
                    UI.forgetMobileSetupChoice(false)
                else
                    S.MobilePromptRememberMode = "ask"
                    S.DeltaKeyboardRemembered = false
                    S.MobileFloatingRemembered = nil
                    VH.Config.saveConfig()
                end
                closeMobileModal(true)
                return
            elseif pendingMode == "ignore" then
                S.MobilePromptRememberMode = "ask"
                VH.Config.saveConfig()
                if UI._syncMobilePromptStatus then pcall(UI._syncMobilePromptStatus) end
                if VH.Utils and VH.Utils.notify then
                    VH.Utils.notify(tr("Ignore") .. " — " .. tr("Edit / Remember / Forget anytime later in Misc -> Mobile Floating Binds or Settings -> System & Config."), Color3.fromRGB(218, 170, 42))
                end
                closeMobileModal(true)
                return
            end

            if pendingMode == "remember" then
                S.MobilePromptRememberMode = "remember"
                S.DeltaKeyboardRemembered = (wantDeltaKb == true)
                S.MobileFloatingRemembered = (wantFloatingBinds == true)
                pcall(function()
                    if makefolder and isfolder and not isfolder("NexOs_Cache") then makefolder("NexOs_Cache") end
                    if writefile then writefile("NexOs_Cache/delta_kb_prompt.txt", wantDeltaKb and "yes" or "no") end
                end)
            else
                S.MobilePromptRememberMode = "ask"
                S.DeltaKeyboardRemembered = false
                S.MobileFloatingRemembered = nil
                pcall(function()
                    if delfile and isfile and isfile("NexOs_Cache/delta_kb_prompt.txt") then delfile("NexOs_Cache/delta_kb_prompt.txt") end
                end)
            end

            S.MobileInputMode = selectedInputMode
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(wantFloatingBinds == true, true)
            else
                S.MobileFloatingBindsEnabled = (wantFloatingBinds == true)
                S.MobileBindsUserOverride = S.MobileFloatingBindsEnabled
            end
            VH.Config.saveConfig()
            if UI._syncMobileAllControls then pcall(UI._syncMobileAllControls) end
            if UI._syncMobilePromptStatus then pcall(UI._syncMobilePromptStatus) end

            if wantDeltaKb and (isIdentifiedAsMobile() or selectedInputMode == "both") and VH.Utils and VH.Utils.loadDeltaKeyboard then
                task.spawn(VH.Utils.loadDeltaKeyboard)
            end

            local shouldOpenMenu = (openMenuAfterConfirm == true)
            closeMobileModal(true)
            if shouldOpenMenu and wantFloatingBinds and UI.openMobileFloatingBindsManager then
                task.delay(0.15, function()
                    if State.uiRunning and UI.isMobileMenuSheetOpen and not UI.isMobileMenuSheetOpen() then
                        pcall(UI.openMobileFloatingBindsManager)
                    end
                end)
            end
        end)

        makeActionBtn("Remember Choice", UDim2.new(0, 0, 0, 0), UDim2.new(0.49, 0, 0, 36), Color3.fromRGB(46, 204, 113), function()
            openDoubleCheck("remember")
        end)
        makeActionBtn("Use Once (Ask Next)", UDim2.new(0.51, 0, 0, 0), UDim2.new(0.49, 0, 0, 36), State.currentThemeColor, function()
            openDoubleCheck("once")
        end)
        makeActionBtn("Ignore", UDim2.new(0, 0, 0, 42), UDim2.new(0.32, 0, 0, 34), Color3.fromRGB(44, 48, 66), function()
            openDoubleCheck("ignore")
        end)
        makeActionBtn("Forget Saved Choice", UDim2.new(0.335, 0, 0, 42), UDim2.new(0.34, 0, 0, 34), Color3.fromRGB(130, 52, 42), function()
            openDoubleCheck("forget")
        end)
        makeActionBtn("Open Mobile Menu", UDim2.new(0.69, 0, 0, 42), UDim2.new(0.31, 0, 0, 34), Color3.fromRGB(30, 82, 112), function()
            if not S.MobileFloatingBindsEnabled and UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(true, true)
            end
            closeMobileModal(forceOpen == false)
            if UI.openMobileFloatingBindsManager then
                task.delay(0.12, function()
                    if State.uiRunning then pcall(UI.openMobileFloatingBindsManager) end
                end)
            end
        end)

        makeDraggable(mobFrame, mHeader)
    end

    UI.openMobileSetupPrompt = function()
        showMobileSetupPrompt({ forceOpen = true })
    end

    UI.applyMobileInputMode = function(modeId, interactive)
        local mode = (modeId == "modules" or modeId == "both" or modeId == "keyboard") and modeId or "keyboard"
        S.MobileInputMode = mode
        if mode == "keyboard" then
            S.DeltaKeyboardRemembered = true
            S.MobileFloatingRemembered = false
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(false, interactive ~= false)
            else
                S.MobileFloatingBindsEnabled = false
            end
            if interactive ~= false and isIdentifiedAsMobile() and VH.Utils and VH.Utils.loadDeltaKeyboard then
                task.spawn(VH.Utils.loadDeltaKeyboard)
            end
            if interactive ~= false and UI.showToast then
                UI.showToast(tr("Input Mode") .. ": " .. tr("Keyboard"), Color3.fromRGB(46, 204, 113))
            end
        elseif mode == "modules" then
            S.DeltaKeyboardRemembered = false
            S.MobileFloatingRemembered = true
            if UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds") then UI.setModuleDisabled("Mobile Floating Binds", false) end
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(true, interactive ~= false)
            else
                S.MobileFloatingBindsEnabled = true
            end
            if interactive ~= false and UI.showToast then
                UI.showToast(tr("Input Mode") .. ": " .. tr("Modules Only"), State.currentThemeColor)
            end
        else
            S.DeltaKeyboardRemembered = true
            S.MobileFloatingRemembered = true
            if UI.isModuleDisabled and UI.isModuleDisabled("Mobile Floating Binds") then UI.setModuleDisabled("Mobile Floating Binds", false) end
            if UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(true, interactive ~= false)
            else
                S.MobileFloatingBindsEnabled = true
            end
            if interactive ~= false and VH.Utils and VH.Utils.loadDeltaKeyboard then
                task.spawn(VH.Utils.loadDeltaKeyboard)
            end
            if interactive ~= false and UI.showToast then
                UI.showToast(tr("Input Mode") .. ": " .. tr("Both"), Color3.fromRGB(52, 152, 219))
            end
        end
        VH.Config.saveConfig()
        if UI._syncMobileAllControls then pcall(UI._syncMobileAllControls) end
        if UI._syncMobilePromptStatus then pcall(UI._syncMobilePromptStatus) end
        if UI.refreshMobileSheetPage then pcall(UI.refreshMobileSheetPage) end
    end

    local activePCWarningModal = nil
    UI.openPCMobileEasterEggPrompt = function(fromDiscovery)
        if not screenGui or not screenGui.Parent then return end
        if activePCWarningModal and activePCWarningModal.Parent then return end
        S.PCMobileEggWarned = true
        VH.Config.saveConfig()

        local vp = getViewportSize()
        local sc = getUIScale()
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local mw = math.min(500, math.max(310, math.floor(virtW - 24)))
        local mh = math.min(264, math.max(230, math.floor(virtH - 32)))

        modalBlurCount = modalBlurCount + 1
        UI.updateMenuBlur()

        local shield = Instance.new("TextButton")
        shield.Size = UDim2.fromScale(1, 1); shield.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        shield.BackgroundTransparency = 0.50; shield.BorderSizePixel = 0; shield.AutoButtonColor = false
        shield.Text = ""; shield.Modal = true; shield.ZIndex = 72; shield.Parent = screenGui

        local frame = Instance.new("Frame")
        UI.capturePanel(frame)
        frame.Name = "PCMobileWarningModal"; frame.Size = UDim2.new(0, mw, 0, mh)
        frame.Position = UDim2.new(0, math.max(12, math.floor(virtW / 2 - mw / 2)), 0, math.max(14, math.floor(virtH / 2 - mh / 2)))
        frame.BackgroundColor3 = PALETTE.BgPanel; frame.BackgroundTransparency = 0.04
        frame.BorderSizePixel = 0; frame.ClipsDescendants = true; frame.ZIndex = 73; frame.Parent = screenGui
        activePCWarningModal = frame
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)
        local fst = Instance.new("UIStroke", frame); fst.Color = Color3.fromRGB(235, 160, 50); fst.Thickness = 1.4
        attachCarbonBackground(frame, 74, 0.14, 0.28, 36)

        local hdr = Instance.new("Frame")
        hdr.Size = UDim2.new(1, 0, 0, 36); hdr.BackgroundColor3 = Color3.fromRGB(36, 24, 14)
        hdr.BorderSizePixel = 0; hdr.ZIndex = 75; hdr.Parent = frame
        Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 9)

        local hLbl = Instance.new("TextLabel")
        hLbl.Size = UDim2.new(1, -46, 1, 0); hLbl.Position = UDim2.new(0, 12, 0, 0)
        hLbl.BackgroundTransparency = 1; hLbl.Font = Enum.Font.GothamBold; hLbl.TextSize = 11.5
        hLbl.TextColor3 = Color3.fromRGB(255, 205, 95); hLbl.TextXAlignment = Enum.TextXAlignment.Left; hLbl.TextTruncate = Enum.TextTruncate.AtEnd
        bindTr(hLbl, "Text", "NexOs v1.0  •  Mobile Mode (PC Warning)"); hLbl.ZIndex = 76; hLbl.Parent = hdr

        local function closeWarn()
            activePCWarningModal = nil
            modalBlurCount = math.max(0, modalBlurCount - 1)
            if shield and shield.Parent then shield:Destroy() end
            if frame and frame.Parent then frame:Destroy() end
            UI.updateMenuBlur()
        end

        local cls = Instance.new("TextButton")
        cls.Size = UDim2.fromOffset(26, 26); cls.Position = UDim2.new(1, -30, 0.5, -13)
        cls.BackgroundTransparency = 1; cls.Font = Enum.Font.GothamBold; cls.TextSize = 12
        cls.TextColor3 = Color3.fromRGB(235, 238, 250); cls.Text = "X"; cls.ZIndex = 76; cls.Parent = hdr
        cls.MouseButton1Click:Connect(function() UI.playSound("click"); closeWarn() end)

        local warnCard = Instance.new("Frame")
        warnCard.Size = UDim2.new(1, -24, 0, 114); warnCard.Position = UDim2.new(0, 12, 0, 44)
        warnCard.BackgroundColor3 = Color3.fromRGB(48, 28, 14); warnCard.BackgroundTransparency = 0.18
        warnCard.BorderSizePixel = 0; warnCard.ZIndex = 75; warnCard.Parent = frame
        Instance.new("UICorner", warnCard).CornerRadius = UDim.new(0, 7)
        Instance.new("UIStroke", warnCard).Color = Color3.fromRGB(220, 140, 45)
        local wp = Instance.new("UIPadding", warnCard); wp.PaddingTop = UDim.new(0, 8); wp.PaddingBottom = UDim.new(0, 8); wp.PaddingLeft = UDim.new(0, 10); wp.PaddingRight = UDim.new(0, 10)

        local wTxt = Instance.new("TextLabel")
        wTxt.Size = UDim2.fromScale(1, 1); wTxt.BackgroundTransparency = 1
        wTxt.Font = Enum.Font.GothamMedium; wTxt.TextSize = 10.2; wTxt.TextColor3 = Color3.fromRGB(255, 224, 150)
        wTxt.TextWrapped = true; wTxt.TextXAlignment = Enum.TextXAlignment.Left; wTxt.TextYAlignment = Enum.TextYAlignment.Top
        bindTr(wTxt, "Text", "You uncovered Mobile Floating Binds on PC! Remember:\n• Built specifically for Mobile touchscreens (EXPERIMENTAL).\n• Layouts or inputs CAN BREAK on PC — Keyboard mode is strongly recommended.\n\nChoose whether you prefer Keyboard, Modules Only, or Both:")
        wTxt.ZIndex = 76; wTxt.Parent = warnCard

        local selTitle = Instance.new("TextLabel")
        selTitle.Size = UDim2.new(1, -24, 0, 18); selTitle.Position = UDim2.new(0, 12, 0, 166)
        selTitle.BackgroundTransparency = 1; selTitle.Font = Enum.Font.GothamBold; selTitle.TextSize = 10.5
        selTitle.TextColor3 = PALETTE.TextMuted; selTitle.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(selTitle, "Text", "Input Mode"); selTitle.ZIndex = 75; selTitle.Parent = frame

        local btnRow = Instance.new("Frame")
        btnRow.Size = UDim2.new(1, -24, 0, 44); btnRow.Position = UDim2.new(0, 12, 1, -56)
        btnRow.BackgroundTransparency = 1; btnRow.ZIndex = 75; btnRow.Parent = frame
        local brl = Instance.new("UIListLayout", btnRow); brl.FillDirection = Enum.FillDirection.Horizontal; brl.Padding = UDim.new(0, 6)

        local function makeChoiceRow(keyTitle, accentCol, modeId)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(0.333, -4, 1, 0); b.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
            b.BorderSizePixel = 0; b.AutoButtonColor = false; b.Font = Enum.Font.GothamBold; b.TextSize = 9.8; b.TextWrapped = true
            b.TextColor3 = Color3.fromRGB(246, 248, 255); bindTr(b, "Text", keyTitle); b.ZIndex = 76; b.Parent = btnRow
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
            local bs = Instance.new("UIStroke", b); bs.Color = accentCol; bs.Thickness = 1.4
            b.MouseButton1Click:Connect(function()
                UI.playSound("toggle_on")
                closeWarn()
                if UI.applyMobileInputMode then UI.applyMobileInputMode(modeId, true) end
            end)
        end
        makeChoiceRow("Keyboard (Recommended)", Color3.fromRGB(46, 204, 113), "keyboard")
        makeChoiceRow("Modules Only", State.currentThemeColor, "modules")
        makeChoiceRow("Both", Color3.fromRGB(52, 152, 219), "both")
        makeDraggable(frame, hdr)
    end

    local activeChangelogModal = nil
    UI.openChangelogV10 = function()
        if not screenGui or not screenGui.Parent then return end
        if activeChangelogModal and activeChangelogModal.Parent then
            activeChangelogModal:Destroy(); activeChangelogModal = nil; return
        end
        local vp = getViewportSize()
        local sc = getUIScale()
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local cw = math.min(470, math.max(300, math.floor(virtW - 28)))
        local ch = math.min(285, math.max(210, math.floor(virtH - 44)))

        local win = Instance.new("Frame")
        UI.capturePanel(win)
        win.Name = "NexOs_Changelog_v10"; win.Size = UDim2.new(0, cw, 0, ch)
        win.Position = UDim2.new(0, math.max(12, math.floor(virtW / 2 - cw / 2)), 0, math.max(14, math.floor(virtH / 2 - ch / 2)))
        win.BackgroundColor3 = PALETTE.BgPanel; win.BackgroundTransparency = 0.04
        win.BorderSizePixel = 0; win.ClipsDescendants = true; win.ZIndex = 65; win.Parent = screenGui
        activeChangelogModal = win
        local outside = UI.popupShield(screenGui,64,function()
            if win.Parent then win:Destroy() end
        end)
        win.Destroying:Connect(function()
            outside:Destroy()
            if activeChangelogModal == win then activeChangelogModal = nil end
        end)
        Instance.new("UICorner", win).CornerRadius = UDim.new(0, 8)
        local wst = Instance.new("UIStroke", win); wst.Color = State.currentThemeColor; wst.Thickness = 1.3
        attachCarbonBackground(win, 66, 0.14, 0.28, 32)

        local hdr = Instance.new("Frame"); hdr.Size = UDim2.new(1, 0, 0, 32)
        hdr.BackgroundColor3 = (S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
        hdr.BorderSizePixel = 0; hdr.ZIndex = 67; hdr.Parent = win
        Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 8)
        addHeaderGradient(hdr)

        local ttl = Instance.new("TextLabel"); ttl.Size = UDim2.new(1, -40, 1, 0); ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.BackgroundTransparency = 1; ttl.Font = Enum.Font.GothamBold; ttl.TextSize = 11.5; ttl.TextColor3 = Color3.fromRGB(255, 255, 255)
        ttl.TextXAlignment = Enum.TextXAlignment.Left; bindTr(ttl, "Text", "NexOs v1.0 Changelog"); ttl.ZIndex = 68; ttl.Parent = hdr

        local cls = Instance.new("TextButton"); cls.Size = UDim2.fromOffset(26, 26); cls.Position = UDim2.new(1, -29, 0.5, -13)
        cls.BackgroundTransparency = 1; cls.Font = Enum.Font.GothamBold; cls.TextSize = 12; cls.TextColor3 = Color3.fromRGB(235, 238, 250)
        cls.Text = "X"; cls.ZIndex = 68; cls.Parent = hdr
        cls.MouseButton1Click:Connect(function() UI.playSound("click"); win:Destroy(); activeChangelogModal = nil end)

        local scroller = Instance.new("ScrollingFrame"); scroller.Size = UDim2.new(1, -20, 1, -44); scroller.Position = UDim2.new(0, 10, 0, 38)
        scroller.BackgroundTransparency = 1; scroller.BorderSizePixel = 0; scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroller.ZIndex = 67; scroller.Parent = win; styleScrollBar(scroller, 3)

        local body = Instance.new("TextLabel"); body.Size = UDim2.new(1, -6, 0, 0); body.AutomaticSize = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1; body.Font = Enum.Font.Gotham; body.TextSize = 10.5; body.TextColor3 = Color3.fromRGB(228, 232, 246)
        body.TextXAlignment = Enum.TextXAlignment.Left; body.TextYAlignment = Enum.TextYAlignment.Top; body.TextWrapped = true
        bindTr(body, "Text", function()
            return (VH.I18n and VH.I18n.getChangelogV10 and VH.I18n.getChangelogV10()) or "NexOs v1.0"
        end)
        body.ZIndex = 68; body.Parent = scroller
        makeDraggable(win, hdr)
    end

    runMobileSetupStep = function(onDone)
        if S.MobilePromptRememberMode == "remember" then
            if S.DeltaKeyboardRemembered == true and VH.Utils and VH.Utils.loadDeltaKeyboard then
                task.spawn(VH.Utils.loadDeltaKeyboard)
            end
            if S.MobileFloatingRemembered ~= nil and UI.setMobileFloatingBindsEnabled then
                UI.setMobileFloatingBindsEnabled(S.MobileFloatingRemembered == true, false)
            end
            if onDone then onDone() end
            return
        end
        if isIdentifiedAsMobile() then
            showMobileSetupPrompt({ onDone = onDone, forceOpen = false })
        else
            if onDone then onDone() end
        end
    end

    local function runTransparencyStep()
        if S.UIStyleChosen ~= true then
            showThemedTransparencySelector(function() runMobileSetupStep(finishStartup) end)
        else
            runMobileSetupStep(finishStartup)
        end
    end

    local function runEulaStep()
        if S.EulaAccepted == true then
            runTransparencyStep()
            return
        end

        modalBlurCount = modalBlurCount + 1
        UI.updateMenuBlur()

        local vp = getViewportSize()
        local sc = math.max(0.5, getUIScale())
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local ew, eh = math.min(480, math.max(300, math.floor(virtW - 24))), math.min(316, math.max(240, math.floor(virtH - 28)))

        local eulaShield = Instance.new("TextButton")
        eulaShield.Name = "EulaCursorUnlock"
        eulaShield.Size = UDim2.new(1, 0, 1, 0)
        eulaShield.BackgroundColor3 = Color3.fromRGB(4, 5, 10)
        eulaShield.BackgroundTransparency = 0.55
        eulaShield.BorderSizePixel = 0
        eulaShield.AutoButtonColor = false
        eulaShield.Text = ""
        eulaShield.Modal = true
        eulaShield.ZIndex = 69
        eulaShield.Parent = screenGui

        local cursorConn = nil
        pcall(function() Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
        cursorConn = Services.RunService.RenderStepped:Connect(function()
            if Services.UserInputService and Services.UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end
        end)

        local eulaFrame = Instance.new("Frame")
        UI.capturePanel(eulaFrame)
        eulaFrame.Name = "EulaFrame"; eulaFrame.Size = UDim2.new(0, ew, 0, eh)
        eulaFrame.Position = UDim2.new(0, math.max(12, math.floor(virtW / 2 - ew / 2)), 0, math.max(16, math.floor(virtH / 2 - eh / 2)))
        eulaFrame.BackgroundColor3 = getGalaxyBgColor(); eulaFrame.BorderSizePixel = 0; eulaFrame.ClipsDescendants = true; eulaFrame.ZIndex = 70; eulaFrame.Parent = screenGui
        local eulaCorner = Instance.new("UICorner"); eulaCorner.CornerRadius = UDim.new(0, 9); eulaCorner.Parent = eulaFrame
        local eulaStroke = Instance.new("UIStroke"); eulaStroke.Color = Color3.fromRGB(46, 50, 64); eulaStroke.Thickness = 1; eulaStroke.Parent = eulaFrame
        attachCarbonBackground(eulaFrame, 71, 0.22, 0.34, 34)

        do
            local starHolder = Instance.new("Frame")
            starHolder.Size = UDim2.fromScale(1, 1); starHolder.BackgroundTransparency = 1; starHolder.ZIndex = 71; starHolder.Parent = eulaFrame
            local starCols = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 220, 255), Color3.fromRGB(190, 155, 255) }
            for i = 1, 14 do
                local st = Instance.new("Frame")
                st.Size = UDim2.new(0, (i % 3 == 0) and 2 or 1, 0, (i % 3 == 0) and 2 or 1)
                st.Position = UDim2.new(math.random(), 0, math.random(), 0)
                st.BackgroundColor3 = starCols[(i % #starCols) + 1]
                st.BackgroundTransparency = 0.35
                st.BorderSizePixel = 0
                Instance.new("UICorner", st).CornerRadius = UDim.new(1, 0)
                st.Parent = starHolder
            end
        end

        local header = Instance.new("Frame"); header.Size = UDim2.new(1, 0, 0, 34); header.BackgroundColor3 = getGalaxyBgColor()
        header.BorderSizePixel = 0; header.ZIndex = 72; header.Parent = eulaFrame
        local headerCorner = Instance.new("UICorner"); headerCorner.CornerRadius = UDim.new(0, 9); headerCorner.Parent = header
        local headerGrad = Instance.new("UIGradient", header)
        headerGrad.Color = ColorSequence.new(Color3.fromRGB(130, 80, 255), Color3.fromRGB(0, 210, 255))
        headerGrad.Transparency = NumberSequence.new(0.28)
        local headerHide = Instance.new("Frame"); headerHide.Size = UDim2.new(1, 0, 0, 9); headerHide.Position = UDim2.new(0, 0, 1, -9)
        headerHide.BackgroundColor3 = Color3.fromRGB(12, 13, 22); headerHide.BorderSizePixel = 0; headerHide.ZIndex = 72; headerHide.Parent = header

        local titleLbl = Instance.new("TextLabel"); titleLbl.Size = UDim2.new(1, -24, 1, 0); titleLbl.Position = UDim2.new(0, 14, 0, 0)
        titleLbl.BackgroundTransparency = 1; titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 12
        titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255); titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(titleLbl, "Text", "NexOs v1.0  •  Terms & Setup")
        titleLbl.ZIndex = 73; titleLbl.Parent = header

        local textBoxBg = Instance.new("Frame")
        textBoxBg.Size = UDim2.new(1, -28, 1, -108); textBoxBg.Position = UDim2.new(0, 14, 0, 44)
        textBoxBg.BackgroundColor3 = Color3.fromRGB(12, 14, 22); textBoxBg.BackgroundTransparency = 0.08
        textBoxBg.BorderSizePixel = 0; textBoxBg.ZIndex = 72; textBoxBg.Parent = eulaFrame
        Instance.new("UICorner", textBoxBg).CornerRadius = UDim.new(0, 7)
        local tbStroke = Instance.new("UIStroke", textBoxBg); tbStroke.Color = Color3.fromRGB(46, 50, 64); tbStroke.Thickness = 1

        local textLbl = Instance.new("TextLabel")
        textLbl.Size = UDim2.new(1, -24, 1, -20); textLbl.Position = UDim2.new(0, 12, 0, 10)
        textLbl.BackgroundTransparency = 1; textLbl.Font = Enum.Font.GothamMedium; textLbl.TextSize = 11.5
        textLbl.TextColor3 = Color3.fromRGB(238, 241, 250); textLbl.TextXAlignment = Enum.TextXAlignment.Left; textLbl.TextYAlignment = Enum.TextYAlignment.Top
        textLbl.TextWrapped = true; textLbl.RichText = true; textLbl.ZIndex = 73
        bindTr(textLbl, "Text", "This script may trigger anti-cheat bans in strict games due to client modifications. Use at your own discretion — your decision is saved after continuing.\n\nBy clicking Agree, you connect to NexOs's Supabase network service for client detection, synced chat, and live remote features. If you prefer an offline build, you can fork this open-source, unobfuscated repository and remove those services.")
        textLbl.Parent = textBoxBg

        local buttonsFrame = Instance.new("Frame"); buttonsFrame.Size = UDim2.new(1, -28, 0, 36); buttonsFrame.Position = UDim2.new(0, 14, 1, -48); buttonsFrame.BackgroundTransparency = 1; buttonsFrame.ZIndex = 72; buttonsFrame.Parent = eulaFrame
        local function closeEulaModal()
            if cursorConn then cursorConn:Disconnect(); cursorConn = nil end
            if eulaShield and eulaShield.Parent then eulaShield:Destroy() end
            if eulaFrame and eulaFrame.Parent then eulaFrame:Destroy() end
        end
        local function createButton(name, xPos, bgColor, cb)
            local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0.48, 0, 1, 0); btn.Position = xPos
            btn.BackgroundColor3 = bgColor; btn.BorderSizePixel = 0; btn.Font = Enum.Font.GothamBold; btn.TextSize = 11.5
            btn.TextColor3 = Color3.fromRGB(255, 255, 255); bindTr(btn, "Text", name); btn.ZIndex = 73; btn.Parent = buttonsFrame
            local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = btn
            btn.MouseButton1Click:Connect(function() UI.playSound("click"); cb() end)
            return btn
        end
        createButton("Agree & Continue", UDim2.new(0, 0, 0, 0), Color3.fromRGB(46, 204, 113), function()
            S.EulaAccepted = true; VH.Config.saveConfig()
            modalBlurCount = math.max(0, modalBlurCount - 1)
            closeEulaModal()
            UI.updateMenuBlur()
            if VH.runNetworkTagsSync then pcall(VH.runNetworkTagsSync) end
            runTransparencyStep()
        end)
        createButton("Decline & Exit", UDim2.new(0.52, 0, 0, 0), Color3.fromRGB(218, 38, 38), function()
            S.EulaAccepted = false; VH.Config.saveConfig()
            modalBlurCount = math.max(0, modalBlurCount - 1)
            closeEulaModal()
            UI.updateMenuBlur()
            VH.Cleanup.cleanupAll()
        end)
        makeDraggable(eulaFrame, header)
    end

    local function showStartupLanguageSelector(onDone)
        if S.LanguageChosen == true then
            if onDone then onDone() end
            return
        end

        modalBlurCount = modalBlurCount + 1
        UI.updateMenuBlur()

        local vp = getViewportSize()
        local sc = math.max(0.5, getUIScale())
        local virtW, virtH = vp.X / sc, vp.Y / sc
        local mw, mh = math.min(504, math.max(300, math.floor(virtW - 24))), math.min(416, math.max(296, math.floor(virtH - 24)))

        local langShield = Instance.new("TextButton")
        langShield.Name = "LanguageChooserShield"
        langShield.Size = UDim2.new(1, 0, 1, 0)
        langShield.BackgroundColor3 = Color3.fromRGB(4, 5, 10)
        langShield.BackgroundTransparency = 0.52
        langShield.BorderSizePixel = 0; langShield.AutoButtonColor = false; langShield.Text = ""; langShield.Modal = true
        langShield.ZIndex = 69; langShield.Parent = screenGui

        local langModal = Instance.new("Frame")
        UI.capturePanel(langModal)
        langModal.Name = "LanguageStartupChooser"
        langModal.Size = UDim2.new(0, mw, 0, mh)
        langModal.Position = UDim2.new(0, math.max(12, math.floor(virtW / 2 - mw / 2)), 0, math.max(16, math.floor(virtH / 2 - mh / 2)))
        langModal.BackgroundColor3 = PALETTE.BgPanel; langModal.BackgroundTransparency = 0.02
        langModal.BorderSizePixel = 0; langModal.ClipsDescendants = true; langModal.ZIndex = 70; langModal.Parent = screenGui
        Instance.new("UICorner", langModal).CornerRadius = UDim.new(0, 10)
        local lmStroke = Instance.new("UIStroke", langModal); lmStroke.Color = Color3.fromRGB(46, 50, 64); lmStroke.Thickness = 1
        attachCarbonBackground(langModal, 71, 0.14, 0.28, 36)

        local lHeader = Instance.new("Frame")
        lHeader.Size = UDim2.new(1, 0, 0, 36); lHeader.BackgroundColor3 = (State.S.ThemeColor == "Galaxy") and getGalaxyBgColor() or State.currentThemeColor
        lHeader.BorderSizePixel = 0; lHeader.ZIndex = 72; lHeader.Parent = langModal
        Instance.new("UICorner", lHeader).CornerRadius = UDim.new(0, 10)
        addHeaderGradient(lHeader)

        local lTitle = Instance.new("TextLabel")
        lTitle.Size = UDim2.new(1, -24, 1, 0); lTitle.Position = UDim2.new(0, 14, 0, 0)
        lTitle.BackgroundTransparency = 1; lTitle.Font = Enum.Font.GothamBold; lTitle.TextSize = 12
        lTitle.TextColor3 = Color3.fromRGB(255, 255, 255); lTitle.TextXAlignment = Enum.TextXAlignment.Left
        bindTr(lTitle, "Text", "NexOs v1.0  •  Select Language"); lTitle.ZIndex = 73; lTitle.Parent = lHeader

        local lSub = Instance.new("TextLabel")
        lSub.Size = UDim2.new(1, -28, 0, 24); lSub.Position = UDim2.new(0, 14, 0, 42)
        lSub.BackgroundTransparency = 1; lSub.Font = Enum.Font.GothamMedium; lSub.TextSize = 10
        lSub.TextColor3 = PALETTE.TextMuted; lSub.TextXAlignment = Enum.TextXAlignment.Left; lSub.TextWrapped = true
        bindTr(lSub, "Text", "Choose your interface language (changeable anytime in Quick Guide or Settings):"); lSub.ZIndex = 72; lSub.Parent = langModal

        local lExpBadge = Instance.new("Frame")
        lExpBadge.Size = UDim2.new(1, -28, 0, 22); lExpBadge.Position = UDim2.new(0, 14, 0, 68)
        lExpBadge.BackgroundColor3 = Color3.fromRGB(58, 38, 12); lExpBadge.BackgroundTransparency = 0.22; lExpBadge.BorderSizePixel = 0
        lExpBadge.ZIndex = 72; lExpBadge.Parent = langModal
        Instance.new("UICorner", lExpBadge).CornerRadius = UDim.new(0, 5)
        local lExpTxt = Instance.new("TextLabel")
        lExpTxt.Size = UDim2.new(1, -12, 1, 0); lExpTxt.Position = UDim2.new(0, 6, 0, 0)
        lExpTxt.BackgroundTransparency = 1; lExpTxt.Font = Enum.Font.GothamBold; lExpTxt.TextSize = 9.2
        lExpTxt.TextColor3 = Color3.fromRGB(255, 200, 95); lExpTxt.TextXAlignment = Enum.TextXAlignment.Left; lExpTxt.TextTruncate = Enum.TextTruncate.AtEnd
        bindTr(lExpTxt, "Text", "⚠ Translations are EXPERIMENTAL — some labels may stay in English or sound imprecise.")
        lExpTxt.ZIndex = 73; lExpTxt.Parent = lExpBadge

        local gridHost = Instance.new("Frame")
        gridHost.Size = UDim2.new(1, -28, 1, -152); gridHost.Position = UDim2.new(0, 14, 0, 96)
        gridHost.BackgroundTransparency = 1; gridHost.ZIndex = 72; gridHost.Parent = langModal
        local grid = Instance.new("UIGridLayout", gridHost)
        grid.CellSize = UDim2.new(0.5, -5, 0, 42)
        grid.CellPadding = UDim2.new(0, 8, 0, 6)

        local selectedCode = (VH.I18n and VH.I18n.getLanguage and VH.I18n.getLanguage()) or S.UILanguage or "EN"
        local cardMap = {}
        local function syncLangCards()
            for code, item in pairs(cardMap) do
                local active = (code == selectedCode)
                item.stroke.Color = active and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(52, 56, 74)
                item.stroke.Thickness = active and 1.8 or 1
                item.btn.BackgroundColor3 = active and Color3.fromRGB(24, 34, 42) or Color3.fromRGB(16, 17, 25)
            end
        end

        local langs = (VH.I18n and VH.I18n.Languages) or {
            { code = "EN", english = "English", native = "English" }, { code = "PT", english = "Portuguese", native = "Português" },
            { code = "ES", english = "Spanish", native = "Español" }, { code = "RU", english = "Russian", native = "Русский" },
            { code = "IT", english = "Italian", native = "Italiano" }, { code = "JA", english = "Japanese", native = "日本語" },
            { code = "KO", english = "Korean", native = "한국어" }, { code = "ZH", english = "Chinese", native = "中文" },
            { code = "FR", english = "French", native = "Français" }, { code = "DE", english = "German", native = "Deutsch" }
        }
        for _, info in ipairs(langs) do
            local card = Instance.new("TextButton")
            card.BackgroundColor3 = Color3.fromRGB(16, 17, 25); card.BorderSizePixel = 0; card.AutoButtonColor = false
            card.Text = ""; card.ZIndex = 73; card.Parent = gridHost
            Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
            local cs = Instance.new("UIStroke", card); cs.Color = Color3.fromRGB(52, 56, 74); cs.Thickness = 1

            local nLbl = Instance.new("TextLabel")
            nLbl.Size = UDim2.new(1, -12, 0, 20); nLbl.Position = UDim2.new(0, 8, 0, 6)
            nLbl.BackgroundTransparency = 1; nLbl.Font = Enum.Font.GothamBold; nLbl.TextSize = 11.5
            nLbl.TextColor3 = Color3.fromRGB(246, 248, 255); nLbl.TextXAlignment = Enum.TextXAlignment.Left
            nLbl.Text = info.native; nLbl.ZIndex = 74; nLbl.Parent = card

            local eLbl = Instance.new("TextLabel")
            eLbl.Size = UDim2.new(1, -12, 0, 14); eLbl.Position = UDim2.new(0, 8, 0, 27)
            eLbl.BackgroundTransparency = 1; eLbl.Font = Enum.Font.Gotham; eLbl.TextSize = 9.5
            eLbl.TextColor3 = PALETTE.TextMuted; eLbl.TextXAlignment = Enum.TextXAlignment.Left
            eLbl.Text = string.format("[%s] %s", info.code, info.english); eLbl.ZIndex = 74; eLbl.Parent = card

            cardMap[info.code] = { btn = card, stroke = cs }
            card.MouseButton1Click:Connect(function()
                UI.playSound("click")
                selectedCode = info.code
                if VH.I18n and VH.I18n.setLanguage then
                    VH.I18n.setLanguage(info.code, false)
                end
                syncLangCards()
            end)
        end
        syncLangCards()

        local contBtn = Instance.new("TextButton")
        contBtn.Size = UDim2.new(1, -28, 0, 36); contBtn.Position = UDim2.new(0, 14, 1, -48)
        contBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113); contBtn.BorderSizePixel = 0; contBtn.AutoButtonColor = false
        contBtn.Font = Enum.Font.GothamBold; contBtn.TextSize = 12; contBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        bindTr(contBtn, "Text", "Continue  >"); contBtn.ZIndex = 73; contBtn.Parent = langModal
        Instance.new("UICorner", contBtn).CornerRadius = UDim.new(0, 6)
        contBtn.MouseButton1Click:Connect(function()
            UI.playSound("click")
            S.LanguageChosen = true
            if VH.I18n and VH.I18n.setLanguage then
                VH.I18n.setLanguage(selectedCode, true)
            else
                S.UILanguage = selectedCode; S.TutorialLanguage = selectedCode; VH.Config.saveConfig()
            end
            modalBlurCount = math.max(0, modalBlurCount - 1)
            if langShield and langShield.Parent then langShield:Destroy() end
            langModal:Destroy()
            UI.updateMenuBlur()
            if onDone then onDone() end
        end)
        makeDraggable(langModal, lHeader)
    end

    mainUIContainer.Visible = false
    hudWatermark.Visible = false
    hudCoords.Visible = false
    hudServerAge.Visible = false
    hudArrayListFrame.Visible = false
    if UI.networkUsersHUD then UI.networkUsersHUD.Visible = false end

    UI._startupSequenceStarted = false
    UI.startPostLoadSequence = function()
        if UI._startupSequenceStarted then return end
        UI._startupSequenceStarted = true
        showStartupLanguageSelector(runEulaStep)
    end

    UI._isInitializing = false
    if not _G.NexOs_Loading then
        task.defer(function()
            if UI.startPostLoadSequence then pcall(UI.startPostLoadSequence) end
        end)
    end
end

UI.updateNetworkUsersHUD = function(activeInServer)
    local panel = UI.networkUsersHUD
    if not panel then return end
    local names = {}
    for name in pairs(activeInServer) do table.insert(names, name) end
    table.sort(names)
    local rows = UI.networkUserRows or {}
    UI.networkUserRows = rows
    local function escape(text)
        return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
    end
    local n = math.max(1, #names)
    for i = #rows, n + 1, -1 do
        rows[i]:Destroy()
        rows[i] = nil
    end
    for i = 1, n do
        local row = rows[i]
        if not row or row.Parent ~= panel then
            row = Instance.new("TextLabel")
            row.Size = UDim2.new(1, 0, 0, 16)
            row.BackgroundTransparency = 1
            row.Font = Enum.Font.GothamMedium
            row.TextSize = 10
            row.TextXAlignment = Enum.TextXAlignment.Left
            row.TextTruncate = Enum.TextTruncate.AtEnd
            row.LayoutOrder = i
            row.ZIndex = 11
            row.RichText = true
            row.Parent = panel
            rows[i] = row
        end
        local name = names[i]
        local text = "No other users found"
        if name then
            local data = activeInServer[name]
            local player = Services.Players:FindFirstChild(name)
            local label = escape(player and player.DisplayName or name)
            local badge = data.is_admin and "★ " or ""
            local color = data.is_admin and "#ffeb3b" or "#9ba3af"
            text = string.format("%s%s <font color='%s'>[%s]</font>", badge, label, color, escape(data.executor or "Unknown"))
        end
        if row.Text ~= text then row.Text = text end
        row.TextColor3 = name and PALETTE.TextMuted or PALETTE.TextDim
    end
    UI.netHeader.Text = string.format("Network Users (%d)", #names)
end

-- ============================================================================
-- FLUID UI OPEN / CLOSE ANIMATION
-- ============================================================================
UI.animateToggleUI = function(targetVisible, onComplete)
    if not mainUIContainer or not mainUIContainer.Parent then return end
    local animsEnabled = (State and State.S and State.S.UIAnimations ~= false) and (Services.TweenService ~= nil)
    toggleAnimToken = toggleAnimToken + 1
    local currentToken = toggleAnimToken

    local topBarHiddenPos = UDim2.new(0, 0, 0, -(cachedTopBarH + 8))
    local topBarShownPos = UDim2.new(0, 0, 0, cachedTopBarY)
    local logoHiddenPos = UDim2.new(0.5, 0, 0, -4)
    local logoShownPos = UDim2.new(0.5, 0, 0, cachedTopBarY - 2)
    local allPanels = {settingsPanel, chatPanel, bindsPanel, tutorialPanel}

    UI.playSound(targetVisible and "open" or "close")

    if mobileToggleBtn then
        local showMobilePill = (not targetVisible) and (State.S.ShowMobileToggle ~= false) and (isIdentifiedAsMobile() or State.S.MobileFloatingBindsEnabled == true or State.S.ForceMobileToggle)
        mobileToggleBtn.Visible = showMobilePill
        if showMobilePill and UI.clampFrameToViewport then
            UI.clampFrameToViewport(mobileToggleBtn, false)
        end
    end

    if not targetVisible then
        mainUIContainer:SetAttribute("SuppressScrollBar", true)
        UI.refreshAllScrollBars()

        for _, wData in pairs(UI.windows) do
            local win = wData.Frame
            if win and win.Parent then
                local vis = (activeTab == "Modules") and win.Visible
                win:SetAttribute("WasVisibleBeforeHide", vis)
                if vis then win:SetAttribute("SavedHeight", win.Size.Y.Offset) end
            end
        end
        for _, panel in ipairs(allPanels) do
            if panel and panel.Parent then
                panel:SetAttribute("WasVisibleBeforeHide", panel.Visible)
            end
        end
        for _, win in ipairs(UI.floatingWindows) do
            if win and win.Parent then
                win:SetAttribute("WasVisibleBeforeHide", (activeTab == "Modules") and (win:GetAttribute("UserOpen") == true))
            end
        end

        if not animsEnabled then
            mainUIContainer.Visible = false
            if onComplete then onComplete() end
            return
        end

        if topBar and topBar.Parent then
            playTween(topBar, 0.18, {Position = topBarHiddenPos}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end
        if clientLogoFrame and clientLogoFrame.Parent then
            playTween(clientLogoFrame, 0.18, {Position = logoHiddenPos}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end

        for _, wData in pairs(UI.windows) do
            local win = wData.Frame
            if win and win.Parent and win.Visible then
                playTween(win, 0.18, {Size = UDim2.new(0, wData.ColumnWidth or win.Size.X.Offset, 0, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            end
        end

        for _, panel in ipairs(allPanels) do
            if panel and panel.Parent and panel.Visible then
                local pScale = panel:FindFirstChild("PanelAnimScale")
                if pScale then playTween(pScale, 0.16, {Scale = 0.90}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
            end
        end

        for _, win in ipairs(UI.floatingWindows) do
            if win and win.Parent and win.Visible then
                local asc = win:FindFirstChild("AnimScale")
                if asc then playTween(asc, 0.16, {Scale = 0.90}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
            end
        end

        task.delay(0.19, function()
            if toggleAnimToken ~= currentToken then return end
            if not State.uiVisible then
                mainUIContainer.Visible = false
                if topBar and topBar.Parent then topBar.Position = topBarShownPos end
                if clientLogoFrame and clientLogoFrame.Parent then clientLogoFrame.Position = logoShownPos end
                for _, wData in pairs(UI.windows) do
                    if wData.SyncHeight then wData.SyncHeight(false) end
                end
                for _, panel in ipairs(allPanels) do
                    local pScale = panel and panel:FindFirstChild("PanelAnimScale")
                    if pScale then pScale.Scale = 1 end
                end
                for _, win in ipairs(UI.floatingWindows) do
                    local asc = win and win:FindFirstChild("AnimScale")
                    if asc then asc.Scale = 1 end
                end
                if onComplete then onComplete() end
            end
        end)
    else
        mainUIContainer.Visible = true
        mainUIContainer:SetAttribute("SuppressScrollBar", true)
        UI.refreshAllScrollBars()
        selectTab(activeTab, true)

        if not animsEnabled then
            if topBar and topBar.Parent then topBar.Position = topBarShownPos end
            if clientLogoFrame and clientLogoFrame.Parent then clientLogoFrame.Position = logoShownPos end
            mainUIContainer:SetAttribute("SuppressScrollBar", false)
            task.defer(UI.refreshAllScrollBars)
            if onComplete then onComplete() end
            return
        end

        if topBar and topBar.Parent then
            topBar.Position = topBarHiddenPos
            playTween(topBar, 0.24, {Position = topBarShownPos}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end
        if clientLogoFrame and clientLogoFrame.Parent then
            clientLogoFrame.Position = logoHiddenPos
            playTween(clientLogoFrame, 0.26, {Position = logoShownPos}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end

        if activeTab == "Modules" then
            for _, wData in pairs(UI.windows) do
                local win = wData.Frame
                if win and win.Parent and win.Visible then
                    local targetW = wData.ColumnWidth or 180
                    win.Size = UDim2.new(0, targetW, 0, 0)
                    if wData.SyncHeight then wData.SyncHeight(true) end
                end
            end
            for _, win in ipairs(UI.floatingWindows) do
                if win and win.Parent and win.Visible then
                    local asc = win:FindFirstChild("AnimScale")
                    if asc then asc.Scale = 0.92; playTween(asc, 0.22, {Scale = 1.0}, Enum.EasingStyle.Quint) end
                end
            end
        end

        task.delay(0.24, function()
            if toggleAnimToken == currentToken and State.uiVisible and mainUIContainer and mainUIContainer.Parent then
                mainUIContainer:SetAttribute("SuppressScrollBar", false)
                UI.refreshAllScrollBars()
                if UI.clampAllWindowsToViewport then UI.clampAllWindowsToViewport(false) end
            end
        end)
        if UI.clampAllWindowsToViewport then UI.clampAllWindowsToViewport(false) end
        if onComplete then onComplete() end
    end
end

UI.GetScreenGui = function() return screenGui end
UI.GetMainContainer = function() return mainUIContainer end
UI.restoreAfterTeleportFailure = function()
    if not screenGui or not screenGui.Parent then return end
    State.uiRunning = true
    pcall(function() screenGui.Enabled = true end)

    local showMain = (State.uiVisible == true)
    if mainUIContainer and mainUIContainer.Parent then
        mainUIContainer:SetAttribute("SuppressScrollBar", false)
        mainUIContainer.Visible = showMain
    end

    if mobileToggleBtn and mobileToggleBtn.Parent then
        local showMobilePill = (not showMain) and (State.S.ShowMobileToggle ~= false) and (isIdentifiedAsMobile() or State.S.MobileFloatingBindsEnabled == true or State.S.ForceMobileToggle)
        mobileToggleBtn.Visible = showMobilePill
        if showMobilePill and UI.clampFrameToViewport then
            UI.clampFrameToViewport(mobileToggleBtn, false)
        end
    end

    if showMain and activeTab then
        pcall(selectTab, activeTab, true)
    end

    local S = State and State.S
    if S then
        if hudWatermark and hudWatermark.Parent then hudWatermark.Visible = (S.HUDWatermark == true) end
        if hudCoords and hudCoords.Parent then hudCoords.Visible = (S.HUDCoords == true) end
        if hudServerAge and hudServerAge.Parent then hudServerAge.Visible = (S.ServerAgeHUD == true) end
    end

    if UI.updateHUDArrayList then pcall(UI.updateHUDArrayList) end
    if UI.updateMenuBlur then pcall(UI.updateMenuBlur) end
    if UI.refreshAllScrollBars then pcall(UI.refreshAllScrollBars) end
end
UI.destroyUI = function()
    UI._isInitializing = false
    toggleAnimToken = toggleAnimToken + 1
    for _, snd in pairs(soundPool) do
        pcall(function() if snd and snd.Parent then snd:Destroy() end end)
    end
    table.clear(soundPool)
    for target in pairs(activeTweens) do cancelTween(target) end
    for _, registry in ipairs({themeHeaders,themeTexts,themeFills,themeToggles,themeGradientsList,
        themeLeftCornerFills,themeRightCornerFills,registeredClampTargets,visibleClampHooked,hudRows,outlineTargets}) do
        table.clear(registry)
    end
    UI.noticeHistory=nil
    UI.arrayListSwitch = nil
    UI.arrayListCarbonSlider = nil
    UI.supportSwitch = nil
    lastHUDArrayListSig=""
    table.clear(themeScrollBars)
    table.clear(scrollBarRefreshers)
    table.clear(transparencyEntries)
    table.clear(carbonBgTargets)
    table.clear(tabPageTargets)
    pcall(function() if screenGui and screenGui.Parent then screenGui:Destroy() end end)
    pcall(function() if _G.NexOs_ScreenGui and _G.NexOs_ScreenGui.Parent then _G.NexOs_ScreenGui:Destroy() end end)
    _G.NexOs_ScreenGui = nil; screenGui = nil; mainUIContainer = nil
    UI.tabButtons = {}; UI.windows = {}; UI.moduleButtons = {}; UI.floatingWindows = {}
    UI.moduleCategories = {}; UI.moduleContainers = {}; UI.moduleLabels = {}; UI.moduleButtonsRaw = {}; UI.moduleGears = {}
    UI.clearToasts()
    toastContainer = nil
end

VH.UI = UI
return UI
