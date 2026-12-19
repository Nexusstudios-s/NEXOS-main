local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local LP = Services.LP
local notify = Utils.notify
local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig

local sessionSource
local isLoading = false
local pendingLaunch
local function cancelLaunch()
    if pendingLaunch then
        local thread = pendingLaunch
        pendingLaunch = nil
        if thread ~= coroutine.running() then pcall(task.cancel, thread) end
    end
    isLoading = false
end
local disposed, revision = false, 0
local hooks, hookedGui = {}, nil
local function detach()
    for _, conn in ipairs(hooks) do conn:Disconnect() end
    table.clear(hooks)
    hookedGui = nil
end

local function syncModuleState(active)
    S.MusicPlayerActive = active
    if UI.moduleButtons and UI.moduleButtons["Music Player"] then
        pcall(function()
            UI.moduleButtons["Music Player"].SyncActive(active)
        end)
    end
    saveConfig()
end

local function getGuiContainers()
    local containers = {}
    pcall(function()
        if type(gethui) == "function" then table.insert(containers, gethui()) end
        if type(get_hidden_gui) == "function" then table.insert(containers, get_hidden_gui()) end
        if Services.CoreGui then table.insert(containers, Services.CoreGui) end
        if LP then
            local pg = LP:FindFirstChild("PlayerGui")
            if pg then table.insert(containers, pg) end
        end
    end)
    return containers
end

local function findMusicGui()
    local xp = type(getgenv) == "function" and getgenv().xzypPlayer or nil
    if xp and xp.Gui and xp.Gui.Parent then
        return xp.Gui
    end
    for _, c in ipairs(getGuiContainers()) do
        local g = c:FindFirstChild("xzypMusicPlayer")
        if g then return g end
    end
    return nil
end

local function getMusicSound()
    local xp = type(getgenv) == "function" and getgenv().xzypPlayer or nil
    if xp and xp.Sound and xp.Sound.Parent then
        return xp.Sound
    end
    local soundSvc = Services.SoundService or game:GetService("SoundService")
    return soundSvc:FindFirstChild("xzypAudio")
end

local function purgePlayerGuis(includeCurrent)
    local xp = type(getgenv) == "function" and getgenv().xzypPlayer
    if includeCurrent and xp and type(xp.Destroy) == "function" then pcall(xp.Destroy) end
    local legacyNames = { "Orbitune", "OrbituneWidget", "OrbituneClientPlayer" }
    for _, c in ipairs(getGuiContainers()) do
        for _, name in ipairs(legacyNames) do
            local old = c:FindFirstChild(name)
            if old then old:Destroy() end
        end
        if includeCurrent then
            local cur = c:FindFirstChild("xzypMusicPlayer")
            if cur then cur:Destroy() end
        end
    end

    local soundSvc = Services.SoundService or game:GetService("SoundService")
    local oldSound = soundSvc:FindFirstChild("OrbituneAudio")
    if oldSound then oldSound:Destroy() end
    if includeCurrent then
        local curSound = soundSvc:FindFirstChild("xzypAudio")
        if curSound then
            curSound:Stop()
            curSound:Destroy()
        end
    end
end

-- Keep the external player's artwork and round playback controls intact.
local function stylePlayer(gui)
    local root = gui:FindFirstChild("xzypRoot", true)
    local card = root and root:FindFirstChild("ClientPlayerCard")
    if card and card:FindFirstChild("NexOsCorner") then return end
    for _, frame in ipairs(card and {card} or gui:GetChildren()) do
        if frame:IsA("Frame") and frame.Size.X.Offset >= 200 and frame.Size.Y.Offset >= 60 then
            local radius = frame:FindFirstChildOfClass("UICorner")
            if radius then radius.CornerRadius = UDim.new(0, 4) end
            local stroke = frame:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Color = UI.PALETTE.Border end
            if frame.BackgroundTransparency < 1 then frame.BackgroundColor3 = UI.PALETTE.BgWindow end
            if not frame:FindFirstChild("NexOsCorner") then
                for _, horizontal in ipairs({true, false}) do
                    local mark = Instance.new("Frame")
                    mark.Name = "NexOsCorner"
                    mark.AnchorPoint = Vector2.new(1, 1)
                    mark.Position = UDim2.fromScale(1, 1)
                    mark.Size = horizontal and UDim2.fromOffset(11, 2) or UDim2.fromOffset(2, 11)
                    mark.BackgroundColor3 = UI.PALETTE.TextPrimary
                    mark.BorderSizePixel = 0
                    mark.ZIndex = frame.ZIndex + 5
                    mark.Parent = frame
                end
            end
        end
    end
end

local function hookPlayerGui(gui)
    if disposed or not gui or hookedGui == gui then return end
    detach()
    hookedGui = gui
    stylePlayer(gui)
    hooks[1] = gui.ChildAdded:Connect(function()
        task.defer(function() if hookedGui == gui then stylePlayer(gui) end end)
    end)
    hooks[2] = gui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if gui.Parent then
            syncModuleState(gui.Enabled)
        end
    end)
    hooks[3] = gui.AncestryChanged:Connect(function(_, parent)
        if not parent and hookedGui == gui then
            detach()
            if type(getgenv) == "function" then
                getgenv().xzypPlayer = nil
            end
            syncModuleState(false)
        end
    end)
end

local function unloadPlayer()
    revision += 1
    cancelLaunch()
    detach()
    purgePlayerGuis(true)
    if type(getgenv) == "function" then
        getgenv().xzypPlayer = nil
    end
    syncModuleState(false)
end

local function fetchLatestSource(forceReload)
    if sessionSource and not forceReload then return sessionSource end
    local ok, code = pcall(VH.readMusicPlayer)
    if ok and type(code) == "string" and code:find("xzypPlayer", 1, true) then return code end
end

local NOVOLINE_LYRICS_HELPER = [[
function Lyrics.novolineClean(s)
    s = tostring(s or "")
    s = s:gsub("%b()", ""):gsub("%b[]", "")
    s = s:gsub("%s+[Ff]t%.?%s.*$", ""):gsub("%s+[Ff]eat%.?%s.*$", "")
    s = s:gsub("%s+%-%s+[Rr]emaster.*$", ""):gsub("%s+%-%s+[Ss]ped [Uu]p.*$", ""):gsub("%s+%-%s+[Ss]lowed.*$", "")
    return (s:gsub("%s+", " "):match("^%s*(.-)%s*$") or "")
end

function Lyrics.fetchFromNovolineLrclib(ident, audioDur, songObj)
    if not httpRequest then return nil end
    local AGENT = "Novoline (https://gitlab.com/PrismSoftworks/novoline)"
    local LRCLIB = "https://lrclib.net/api"

    local rawTitle = (ident and ident.title and ident.title ~= "" and ident.title) or (songObj and songObj.name) or ""
    local rawArtist = (ident and ident.artistReliable and ident.artist) or (songObj and songObj.creator) or ""
    local title = Lyrics.novolineClean(rawTitle)
    local artist = Lyrics.novolineClean(rawArtist)
    if title == "" then return nil end
    if Lyrics.isGenericChannel and Lyrics.isGenericChannel(artist) then
        artist = ""
    end

    local function nvGet(url)
        local res = safeGet(url, { ["User-Agent"] = AGENT, ["Accept"] = "application/json" })
        if res and res.Body then
            local ok, data = pcall(function() return SRV.Http:JSONDecode(res.Body) end)
            if ok and type(data) == "table" then return data end
        end
        return nil
    end

    local function nvShape(rec)
        if type(rec) ~= "table" or rec.instrumental then return nil end
        if type(rec.syncedLyrics) == "string" and #rec.syncedLyrics > 15 then
            local parsed, st = Lyrics.parseLrc(rec.syncedLyrics, audioDur)
            if st == "OK" and #parsed >= 3 then
                return { cues = parsed, synced = true }
            end
        end
        if type(rec.plainLyrics) == "string" and #rec.plainLyrics >= 15 then
            local aligned, st = Lyrics.alignPlainLyrics(rec.plainLyrics, audioDur, nil)
            if st == "OK" and #aligned >= 3 then
                return { cues = aligned, synced = false }
            end
        end
        return nil
    end

    local q = "track_name=" .. SRV.Http:UrlEncode(title)
    if artist ~= "" then
        q = q .. "&artist_name=" .. SRV.Http:UrlEncode(artist)
    end

    if artist ~= "" and audioDur and audioDur > 0 then
        local direct = nvGet(LRCLIB .. "/get?" .. q .. "&duration=" .. tostring(math.floor(audioDur + 0.5)))
        local hit = nvShape(direct)
        if hit and hit.cues and #hit.cues >= 4 then
            return hit
        end
    end

    local list = nvGet(LRCLIB .. "/search?" .. (artist ~= "" and q or ("q=" .. SRV.Http:UrlEncode(title))))
    if type(list) ~= "table" then return nil end

    local bestHit, bestScore = nil, nil
    for _, rec in ipairs(list) do
        if type(rec) == "table" then
            local hit = nvShape(rec)
            if hit and hit.cues and #hit.cues >= 4 then
                local score = (hit.synced and 100 or 0) + math.min(40, #hit.cues)
                if audioDur and audioDur > 0 and tonumber(rec.duration) then
                    score = score - math.min(60, math.abs(tonumber(rec.duration) - audioDur))
                end
                if not bestScore or score > bestScore then
                    bestHit = hit
                    bestScore = score
                end
            end
        end
    end
    return bestHit
end
]]

local NOVOLINE_LYRICS_FALLBACK = [[
        -- SOURCE E2: Novoline LRCLIB Fallback Provider
        if not finalCues and httpRequest and _G.NexOs_NovolineLyricsEnabled ~= false and Lyrics.fetchFromNovolineLrclib then
            local nvHit = Lyrics.fetchFromNovolineLrclib(ident, Sound.TimeLength, songObj)
            if nvHit and nvHit.cues and #nvHit.cues >= 3 then
                finalCues = nvHit.cues
                finalBadge = nvHit.synced and "LRCLIB (Novoline)" or "LRCLIB Plain (Novoline)"
                finalTag = nvHit.synced and "nv-lrclib" or "nv-lrclib-plain"
            end
        end

]]

local function patchMusicPlayerCode(code)
    if type(code) ~= "string" or code == "" then return code end
    if code:find("fetchFromNovolineLrclib", 1, true) then return code end
    _G.NexOs_NovolineLyricsEnabled = (S.MusicNovolineLyrics ~= false)

    local patched = code
    local loadAnchor = "function Lyrics.loadForSong(songObj, forceRefresh)"
    local idxLoad = patched:find(loadAnchor, 1, true)
    if idxLoad then
        patched = patched:sub(1, idxLoad - 1) .. NOVOLINE_LYRICS_HELPER .. "\n" .. patched:sub(idxLoad)
    end

    local negAnchor = 'if State.noLyrics[cacheKey] then'
    local idxNeg = patched:find(negAnchor, 1, true)
    if idxNeg then
        patched = patched:sub(1, idxNeg - 1)
            .. 'if State.noLyrics[cacheKey] and not (_G.NexOs_NovolineLyricsEnabled ~= false and tostring(State.noLyrics[cacheKey]) == "UNKNOWN") then'
            .. patched:sub(idxNeg + #negAnchor)
    end

    local sourceFAnchor = "-- SOURCE F: Speech-to-Text"
    local idxF = patched:find(sourceFAnchor, 1, true)
    if idxF then
        patched = patched:sub(1, idxF - 1) .. NOVOLINE_LYRICS_FALLBACK .. patched:sub(idxF)
    end

    return patched
end

local function runMusicPlayer(forceReload)
    if isLoading or disposed then return end
    local current = revision
    if not forceReload then
        local existing = findMusicGui()
        if existing then
            existing.Enabled = true
            hookPlayerGui(existing)
            return
        end
    end

    isLoading = true
    task.spawn(function()
        pendingLaunch = coroutine.running()
        local code = fetchLatestSource(forceReload)
        if disposed or current ~= revision then return end
        if code and code ~= "" and type(loadstring) == "function" then
            local source = code
            code = patchMusicPlayerCode(source)
            local parsed, fn, err = pcall(loadstring, code)
            if not parsed then err, fn = fn, nil end
            if fn then
                if forceReload then detach() end
                purgePlayerGuis(forceReload == true)
                local ok, runErr = pcall(fn)
                if disposed or current ~= revision then return end
                if ok then
                    sessionSource = source
                    task.defer(function()
                        if disposed or current ~= revision then return end
                        local gui = findMusicGui()
                        if gui then
                            gui.Enabled = S.MusicPlayerActive ~= false
                            hookPlayerGui(gui)
                        end
                    end)
                else
                    syncModuleState(false)
                    notify("Music Player run error: " .. tostring(runErr), Color3.fromRGB(245, 95, 105))
                end
            else
                local gui = findMusicGui()
                syncModuleState(gui ~= nil and gui.Enabled)
                notify("Music Player parse error: " .. tostring(err), Color3.fromRGB(245, 95, 105))
            end
        else
            local gui = findMusicGui()
            syncModuleState(gui ~= nil and gui.Enabled)
            notify("Could not read NexOs/musicplayer.lua", Color3.fromRGB(245, 95, 105))
        end

        pendingLaunch = nil
        isLoading = false
    end)
end

local function clockText(seconds)
    local n = math.max(0, math.floor(seconds))
    return string.format("%d:%02d", math.floor(n / 60), n % 60)
end

local function ratioAt(x, left, width)
    return math.clamp((x - left) / math.max(width, 1), 0, 1)
end

-- Local controls follow the existing sound. The external player owns its queue.
local function sharedControls(sound)
    local player = type(getgenv) == "function" and getgenv().xzypPlayer
    if player and player.Sound == sound then return player.Transport end
end

local function transport(drawer)
    local palette = UI.PALETTE
    local card = UI.addCustomFrameOption(drawer, 106)
    card.BackgroundColor3 = palette.BgSurface
    card.BackgroundTransparency = 0.12
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 4)
    local function label(x, y, width, align)
        local text = Instance.new("TextLabel")
        text.Size = UDim2.new(width.Scale, width.Offset, 0, 20)
        text.Position = UDim2.fromOffset(x, y)
        text.BackgroundTransparency = 1
        text.TextXAlignment = align or Enum.TextXAlignment.Left
        text.TextTruncate = Enum.TextTruncate.AtEnd
        text.TextColor3 = palette.TextMuted
        text.Font = Enum.Font.GothamMedium
        text.TextSize = 11
        text.Text = ""
        text.Parent = card
        return text
    end
    local state = label(12, 8, UDim.new(1, -142))
    state.TextTruncate = Enum.TextTruncate.AtEnd
    state.TextColor3 = palette.TextPrimary
    local time = label(0, 8, UDim.new(0, 120), Enum.TextXAlignment.Right)
    time.Position = UDim2.new(1, -132, 0, 8)
    time.Font = Enum.Font.Code
    local function action(x, width, title, fn)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(width, 32)
        b.Position = UDim2.fromOffset(x, 61)
        b.Text = title
        b.TextSize = 11
        b.Font = Enum.Font.GothamMedium
        b.TextColor3 = palette.TextPrimary
        b.AutoButtonColor = false
        b.BackgroundColor3 = palette.BgElevated
        b.BorderSizePixel = 0
        b.Parent = card
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 3)
        UI.Design.button(b, palette.BgElevated, palette.BgHover)
        b.Activated:Connect(function()
            local sound = getMusicSound()
            if sound and sound.IsLoaded then fn(sound) end
        end)
        return b
    end
    local play = action(12, 64, "Play", function(sound)
        local controls = sharedControls(sound)
        if controls then controls.Toggle(); return end
        if sound.IsPlaying then sound:Pause()
        elseif sound.IsPaused then sound:Resume()
        else sound:Play() end
    end)
    action(81, 48, "Stop", function(sound)
        local controls = sharedControls(sound)
        if controls then controls.Stop() else sound:Stop() end
    end)
    local function slider(x, y, inset, apply, finish)
        local hit = Instance.new("TextButton")
        hit.Text = ""
        hit.BackgroundTransparency = 1
        hit.Size = UDim2.new(1, -inset, 0, 30)
        hit.Position = UDim2.fromOffset(x, y)
        hit.Parent = card
        local rail = Instance.new("Frame")
        rail.BorderSizePixel = 0
        rail.BackgroundColor3 = palette.Border
        rail.Size = UDim2.new(1, 0, 0, 3)
        rail.Position = UDim2.new(0, 0, 0.5, -1)
        rail.Parent = hit
        local fill = Instance.new("Frame")
        fill.BorderSizePixel = 0
        fill.Size = UDim2.fromScale(0, 1)
        fill.Parent = rail
        local function change(input)
            local sound = getMusicSound()
            if sound and sound.IsLoaded then
                local ratio = ratioAt(input.Position.X, hit.AbsolutePosition.X, hit.AbsoluteSize.X)
                fill.Size = UDim2.fromScale(ratio, 1)
                apply(sound, ratio)
            end
        end
        UI.bindPointer(hit, Services.UserInputService, change, change, finish)
        return fill
    end
    local seek = slider(12, 27, 24, function(sound, value)
        local controls = sharedControls(sound)
        if controls then controls.Seek(value)
        elseif sound.TimeLength > 0 then sound.TimePosition = value * sound.TimeLength end
    end)
    local volume = slider(144, 62, 198, function(sound, value)
        local controls = sharedControls(sound)
        if controls then controls.Volume(value) else sound.Volume = value * 2 end
    end, function()
        local controls = sharedControls(getMusicSound())
        if controls then controls.CommitVolume() end
    end)
    local percent = label(0, 67, UDim.new(0, 40), Enum.TextXAlignment.Right)
    percent.Position = UDim2.new(1, -10, 0, 67)
    percent.AnchorPoint = Vector2.new(1, 0)
    volume.BackgroundColor3 = palette.TextMuted
    local function refresh()
        local sound = getMusicSound()
        local ready = sound and sound.IsLoaded
        local duration = ready and sound.TimeLength or 0
        local position = ready and sound.TimePosition or 0
        local playing = ready and sound.IsPlaying
        state.Text = isLoading and "Opening player…" or (not ready and "No track loaded" or
            (playing and "Playing" or (sound.IsPaused and "Paused" or "Stopped")))
        local controls = ready and sharedControls(sound)
        if controls then
            local status, current, title = controls.Status()
            ready, playing, position = status ~= "Idle", status == "Playing", current
            state.Text = ready and (title and status .. "  /  " .. title or status) or "No track loaded"
        end
        play.Text = playing and "Pause" or "Play"
        play.TextTransparency = ready and 0 or 0.55
        time.Text = clockText(position) .. " / " .. clockText(duration)
        seek.BackgroundColor3 = State.currentThemeColor or palette.TextPrimary
        seek.Size = UDim2.fromScale(duration > 0 and math.clamp(position / duration, 0, 1) or 0, 1)
        volume.Size = UDim2.fromScale(ready and math.min(sound.Volume / 2, 1) or 0, 1)
        percent.Text = ready and (math.round(sound.Volume * 50) .. "%") or "Vol"
    end
    local watched, connections = {}, {}
    local ticker
    local function stop()
        if ticker then ticker:Disconnect(); ticker = nil end
    end
    local function sync()
        if disposed or not card.Parent then stop(); return end
        for _, item in ipairs(watched) do
            if not item.node[item.key] then stop(); return end
        end
        if ticker then return end
        refresh()
        local elapsed = 0
        ticker = Services.RunService.Heartbeat:Connect(function(dt)
            if disposed then stop(); return end
            elapsed += dt
            if elapsed >= 0.12 then elapsed = 0; refresh() end
        end)
    end
    local node = card
    while node do
        local key = node:IsA("GuiObject") and "Visible" or (node:IsA("ScreenGui") and "Enabled")
        if key then
            table.insert(watched, {node=node, key=key})
            table.insert(connections, node:GetPropertyChangedSignal(key):Connect(sync))
        end
        node = node.Parent
    end
    card.Destroying:Connect(function()
        stop()
        for _, conn in ipairs(connections) do conn:Disconnect() end
    end)
    sync()
end

Utils.registerCleanup("PlayerTransport", function()
    disposed = true
    local hadPlayer = hookedGui or pendingLaunch
    revision += 1
    sessionSource = nil
    cancelLaunch()
    detach()
    if hadPlayer then purgePlayerGuis(true) end
end)

registerModule("Misc", "Music Player", 720, 50, true, S.MusicPlayerActive, function(v)
    S.MusicPlayerActive = v
    if not v and isLoading then
        revision += 1
        cancelLaunch()
        if not hookedGui then purgePlayerGuis(true) end
    end
    local gui = findMusicGui()
    if v then
        if gui then
            gui.Enabled = true
            hookPlayerGui(gui)
        else
            runMusicPlayer(false)
        end
    else
        if gui then
            gui.Enabled = false
        end
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Playback")
    transport(drawer)
    addButtonOption(drawer, "Show / hide library", function()
        local gui = findMusicGui()
        if gui then
            gui.Enabled = not gui.Enabled
            hookPlayerGui(gui)
            syncModuleState(gui.Enabled)
        else
            syncModuleState(true)
            runMusicPlayer(false)
        end
    end)

    UI.addSectionHeader(drawer, "Lyrics")
    addToggleOption(drawer, "Novoline LRCLIB Provider", S.MusicNovolineLyrics ~= false, function(v)
        S.MusicNovolineLyrics = v
        _G.NexOs_NovolineLyricsEnabled = v
        saveConfig()
        notify("Novoline LRCLIB Provider: " .. (v and "ON" or "OFF"), State.currentThemeColor)
    end)

    addButtonOption(drawer, "Re-verify Track Lyrics", function()
        local xp = type(getgenv) == "function" and getgenv().xzypPlayer or nil
        if xp and xp.ReverifyLyrics then
            pcall(xp.ReverifyLyrics)
            notify("Refreshing lyrics...", Color3.fromRGB(130, 80, 255))
        else
            notify("Open Music Player and play a track first!", Color3.fromRGB(241, 196, 15))
        end
    end)

    UI.addSectionHeader(drawer, "Player")
    addButtonOption(drawer, "Reload bundled player", function()
        if disposed or isLoading then return end
        syncModuleState(true)
        runMusicPlayer(true)

    end)

    addButtonOption(drawer, "Unload Player", function()
        unloadPlayer()
    end)
end, false)

if S.MusicPlayerActive then
    runMusicPlayer(false)
end