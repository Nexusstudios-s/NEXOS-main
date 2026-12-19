local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService or game:GetService("RunService")
local LP = Services.LP
local processUISpoofText = Utils.processUISpoofText

local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local saveConfig = VH.Config.saveConfig

local spoofConns = {}
local watchedObjects = setmetatable({}, { __mode = "k" })
local spoofToken = 0

local NexOs_GUI_NAMES = {
    MeteorRobloxGUI = true,
    DiscordNetworkHub = true,
    NexOsAccountInspector = true,
    NexOsSpectateHud = true,
    NexOsFreecamHud = true,
    NexOs_RewindGui = true,
    NexOs_PaperDollHUD = true,
    NexOs_ESPPreviewGui = true,
    NexOs_ModelViewerGui = true,
    TranscendingViewportGui = true,
    MinimalVisualizerGui = true,
    VoidNo3DCoverGui = true,
    WallWalkToggleUI = true,
    xzypMusicPlayer = true,
    NexOs_RobloxVersionOverlay = true,
    NexOs_Minimal_LoadingScreen = true,
    NexOs_DeltaKeyboardPrompt = true,
    NexOs_ReloadWarning = true,
    NexOs_UpdateWarning = true,
    NexOs_MobileFloatingBinds = true,
    NexOs_PlayerLogsGui = true,
    NexOs_PlaceCheckpointsGui = true,
    MinimapGui = true,
    VoidCustomNametag = true,
    VoidOverheadTag = true,
    NetworkUserTag = true,
    EulaFrame = true
}

local function readClassName(o) return o.ClassName end
local function readName(o) return o.Name end
local function readParent(o) return o.Parent end
local function readText(o) return o.Text end
local function writeText(o, v) o.Text = v end
local function isTerrainNode(o) return o:IsA("Terrain") end
local function getChildrenSafe(o) return o:GetChildren() end

local cachedLowerUser = ""
local cachedLowerDisp = ""
local cachedUserRaw = nil
local cachedDispRaw = nil

local function refreshLocalNameCache()
    local lp = LP or Services.LP or Services.Players.LocalPlayer
    local u = (lp and lp.Name) or ""
    local d = (lp and lp.DisplayName) or ""
    if u ~= cachedUserRaw or d ~= cachedDispRaw then
        cachedUserRaw = u
        cachedDispRaw = d
        cachedLowerUser = string.lower(u)
        cachedLowerDisp = string.lower(d)
    end
end

local function containsLocalName(txt)
    if type(txt) ~= "string" or txt == "" then return false end
    refreshLocalNameCache()
    local lowerText = string.lower(txt)
    if cachedLowerUser ~= "" and string.find(lowerText, cachedLowerUser, 1, true) then
        return true
    end
    if cachedLowerDisp ~= "" and string.find(lowerText, cachedLowerDisp, 1, true) then
        return true
    end
    return false
end

local function getSpoofContainers()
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
        local pg = LP and (LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui", 5))
        if pg and not table.find(containers, pg) then table.insert(containers, pg) end
        local cg = Services.CoreGui or game:GetService("CoreGui")
        if cg and not table.find(containers, cg) then table.insert(containers, cg) end
        local ws = Services.Workspace or game:GetService("Workspace")
        if ws and not table.find(containers, ws) then table.insert(containers, ws) end
    end)
    return containers
end

local function isNexOsRoot(obj)
    if obj == _G.NexOs_ScreenGui then return true end
    local okN, n = pcall(readName, obj)
    return okN and NexOs_GUI_NAMES[n] == true
end

local function isInsideNexOsGui(obj)
    local cur = obj
    while cur do
        if cur == _G.NexOs_ScreenGui then
            return true
        end
        local okN, n = pcall(readName, cur)
        if not okN then
            return true
        end
        if NexOs_GUI_NAMES[n] then
            return true
        end
        local okP, nextCur = pcall(readParent, cur)
        if not okP then
            return true
        end
        cur = nextCur
    end
    return false
end

local function unhookObject(obj)
    local watch = watchedObjects[obj]
    if watch then
        if watch.TextConn then pcall(function() watch.TextConn:Disconnect() end) end
        if watch.DestConn then pcall(function() watch.DestConn:Disconnect() end) end
        watchedObjects[obj] = nil
    end
    if S.UISpoofObjects and S.UISpoofObjects[obj] then
        local data = S.UISpoofObjects[obj]
        if data.Conn and (not watch or data.Conn ~= watch.TextConn) then
            pcall(function() data.Conn:Disconnect() end)
        end
        if data.DestConn and (not watch or data.DestConn ~= watch.DestConn) then
            pcall(function() data.DestConn:Disconnect() end)
        end
        S.UISpoofObjects[obj] = nil
    end
end

-- Never rewrite editable fields such as search queries or unsent messages.
local function hookObject(obj, myToken)
    if not S.RandomizeUIText or spoofToken ~= myToken then return end
    if watchedObjects[obj] then return end

    local okCls, cls = pcall(readClassName, obj)
    if not okCls or (cls ~= "TextLabel" and cls ~= "TextButton") then
        return
    end
    if isInsideNexOsGui(obj) then return end

    local okTxt, txt = pcall(readText, obj)
    if not okTxt then return end

    S.UISpoofObjects = S.UISpoofObjects or {}

    local watch = { TextConn = nil, DestConn = nil }
    local okConn = pcall(function()
        watch.TextConn = obj:GetPropertyChangedSignal("Text"):Connect(function()
            if not S.RandomizeUIText or spoofToken ~= myToken or not obj or not obj.Parent then
                unhookObject(obj)
                return
            end

            local data = S.UISpoofObjects[obj]
            if data and data.Updating then return end

            local okCur, curTxt = pcall(readText, obj)
            if not okCur or type(curTxt) ~= "string" then return end

            if data then
                if curTxt ~= data.LastSpoofedText then
                    data.OriginalText = curTxt
                    data.LastSpoofedText = nil
                end
                if containsLocalName(data.OriginalText) then
                    processUISpoofText(obj)
                end
            elseif containsLocalName(curTxt) then
                S.UISpoofObjects[obj] = {
                    OriginalText = curTxt,
                    Updating = false,
                    Conn = watch.TextConn,
                    DestConn = watch.DestConn
                }
                processUISpoofText(obj)
            end
        end)

        watch.DestConn = obj.AncestryChanged:Connect(function(_, parent)
            if not parent then
                unhookObject(obj)
            end
        end)
    end)

    if not okConn or not watch.TextConn then
        if watch.TextConn then pcall(function() watch.TextConn:Disconnect() end) end
        if watch.DestConn then pcall(function() watch.DestConn:Disconnect() end) end
        return
    end

    watchedObjects[obj] = watch

    if type(txt) == "string" and txt ~= "" and containsLocalName(txt) then
        S.UISpoofObjects[obj] = {
            OriginalText = txt,
            Updating = false,
            Conn = watch.TextConn,
            DestConn = watch.DestConn
        }
        processUISpoofText(obj)
    end
end

local function startIncrementalScan(containers, myToken)
    task.spawn(function()
        local sliceStart = os.clock()
        local steps = 0

        for _, container in ipairs(containers) do
            if not S.RandomizeUIText or spoofToken ~= myToken or not State.uiRunning then
                return
            end
            local okChildren, stack = pcall(getChildrenSafe, container)
            if okChildren and type(stack) == "table" then
                local sp = #stack
                while sp > 0 do
                    if not S.RandomizeUIText or spoofToken ~= myToken or not State.uiRunning then
                        return
                    end
                    local node = stack[sp]
                    stack[sp] = nil
                    sp = sp - 1

                    if node and node.Parent and not isNexOsRoot(node) then
                        local okT, isTerr = pcall(isTerrainNode, node)
                        if not (okT and isTerr) then
                            local okC, cls = pcall(readClassName, node)
                            if okC and (cls == "TextLabel" or cls == "TextButton") then
                                hookObject(node, myToken)
                            end
                            local okCh, children = pcall(getChildrenSafe, node)
                            if okCh and type(children) == "table" then
                                for i = 1, #children do
                                    sp = sp + 1
                                    stack[sp] = children[i]
                                end
                            end
                        end
                    end

                    steps = steps + 1
                    if steps % 128 == 0 and (os.clock() - sliceStart) >= 0.0015 then
                        RunService.Heartbeat:Wait()
                        sliceStart = os.clock()
                    end
                end
            end
        end
    end)
end

local function clearHooks()
    spoofToken = spoofToken + 1

    for _, conn in ipairs(spoofConns) do
        pcall(function() conn:Disconnect() end)
    end
    spoofConns = {}

    for obj, watch in pairs(watchedObjects) do
        if watch.TextConn then pcall(function() watch.TextConn:Disconnect() end) end
        if watch.DestConn then pcall(function() watch.DestConn:Disconnect() end) end
        watchedObjects[obj] = nil
    end

    for obj, data in pairs(S.UISpoofObjects or {}) do
        if data.Conn then pcall(function() data.Conn:Disconnect() end) end
        if data.DestConn then pcall(function() data.DestConn:Disconnect() end) end
        if obj and obj.Parent and data.OriginalText ~= nil then
            data.Updating = true
            pcall(writeText, obj, data.OriginalText)
            data.Updating = false
        end
    end
    S.UISpoofObjects = {}
end

local function startSpoofer()
    clearHooks()
    local myToken = spoofToken
    refreshLocalNameCache()
    S.SessionSpoofName = "Guest_" .. math.random(1000, 9999)
    State.SessionSpoofName = S.SessionSpoofName
    S.UISpoofObjects = S.UISpoofObjects or {}

    local containers = getSpoofContainers()
    for _, container in ipairs(containers) do
        pcall(function()
            local addedConn = container.DescendantAdded:Connect(function(desc)
                if not S.RandomizeUIText or spoofToken ~= myToken then return end
                local okC, cls = pcall(readClassName, desc)
                if okC and (cls == "TextLabel" or cls == "TextButton") then
                    hookObject(desc, myToken)
                end
            end)
            table.insert(spoofConns, addedConn)
        end)
    end

    startIncrementalScan(containers, myToken)
end

Utils.registerCleanup("UINameSpoof", function()
    S.RandomizeUIText = false
    clearHooks()
end)

registerModule("Player", "UI Name Spoof", 160, 50, true, S.RandomizeUIText, function(v)
    S.RandomizeUIText = v
    if v then
        startSpoofer()
    else
        clearHooks()
    end
    saveConfig()
end, function(drawer)
    local spoofBox = addTextboxOption(drawer, "Custom Spoof Text (Blank for Guest)", S.CustomUIText, function(txt)
        S.CustomUIText = txt
        if S.RandomizeUIText then
            for obj, _ in pairs(S.UISpoofObjects or {}) do
                if obj and obj.Parent then processUISpoofText(obj) end
            end
        end
        saveConfig()
    end)
    S.CustomUIText = S.CustomUIText or ""
    if spoofBox and spoofBox.Set then spoofBox.Set(S.CustomUIText) end
end, false)

if S.RandomizeUIText then
    startSpoofer()
end
