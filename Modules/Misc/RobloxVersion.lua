local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local Utils = VH.Utils
local UI = VH.UI

local S = State.S
local LP = Services.LP or game:GetService("Players").LocalPlayer
local notify = Utils.notify
local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config and VH.Config.saveConfig

local HttpService = Services.HttpService or game:GetService("HttpService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")

local httpRequest = request
    or http_request
    or (syn and syn.request)
    or (http and http.request)
    or (fluxus and fluxus.request)

local function makeGet(url)
    if httpRequest then
        local ok, res = pcall(function()
            return httpRequest({
                Url = url,
                Method = "GET",
                Headers = {
                    ["User-Agent"] = "WEAO-3PService",
                    ["Accept"] = "application/json"
                }
            })
        end)
        if ok and type(res) == "table" and tonumber(res.StatusCode or res.status_code or 200) == 200 and (res.Body or res.body) then
            return res.Body or res.body
        end
    end
    if game then
        local ok, body = pcall(function()
            return game:HttpGet(url, true)
        end)
        if ok and type(body) == "string" then
            return body
        end
    end
    return nil
end

local cachedData = {
    current = nil,
    future = nil,
    past = nil,
    clientVersion = "Unknown",
    placeVersion = tostring(game.PlaceVersion or 0),
    isFetching = false
}

local function fetchEndpoint(endpoint)
    local body = makeGet("https://weao.xyz/api/versions/" .. endpoint)
    if body and type(body) == "string" then
        local decodeOk, decoded = pcall(function()
            return HttpService:JSONDecode(body)
        end)
        if decodeOk and type(decoded) == "table" then
            local entry = decoded.data or decoded
            if type(entry) == "table" then
                local windows = entry.Windows or entry.windows
                if type(windows) == "string" and windows:match("%S") then
                    return {Windows=windows, WindowsDate=entry.WindowsDate or entry.windowsDate}
                end
            end
        end
    end
    return nil
end

local function formatWindowsLine(label, data)
    if not data or not data.Windows then
        return string.format("%-7s : Unavailable", label)
    end
    return string.format(
        "%-7s : %s (%s)",
        label,
        tostring(data.Windows),
        tostring(data.WindowsDate or "Unknown date")
    )
end

local function formatVersionShort(data)
    if not data or not data.Windows then
        return "Unavailable"
    end
    local hash = tostring(data.Windows)
    local date = tostring(data.WindowsDate or "")
    if date ~= "" then
        return hash .. " (" .. date .. ")"
    end
    return hash
end

local function getSafeContainer()
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if get_hidden_gui then
        local ok, hg = pcall(get_hidden_gui)
        if ok and hg then return hg end
    end
    local ok, coreGui = pcall(function() return Services.CoreGui end)
    if ok and coreGui then return coreGui end
    return LP:WaitForChild("PlayerGui")
end

local overlayGui = nil
local textLabel = nil
local drawerRows = {}

local function generateDisplayText()
    return table.concat({
        "Client  : " .. cachedData.clientVersion .. (cachedData.isFetching and "   /   Refreshing" or ""),
        formatWindowsLine("Current", cachedData.current),
        formatWindowsLine("Future", cachedData.future),
        formatWindowsLine("Past", cachedData.past)
    }, "\n")
end

local function updateAllDisplays()
    local text = generateDisplayText()
    if textLabel and textLabel.Parent then
        textLabel.Text = text
    end

    for label, field in pairs({["WEAO Current"]="current", ["WEAO Future"]="future", ["WEAO Past"]="past"}) do
        if drawerRows[label] then drawerRows[label]:SetValue(formatVersionShort(cachedData[field])) end
    end
    if drawerRows.client then drawerRows.client:SetValue(cachedData.clientVersion) end
    if drawerRows.place then drawerRows.place:SetValue(cachedData.placeVersion) end
end

local generation = 0
local function readClient()
    local ok, value = pcall(function() return version() end)
    if ok and type(value) == "string" and value:match("%d") then cachedData.clientVersion = value end
    cachedData.placeVersion = tostring(game.PlaceVersion or cachedData.placeVersion)
end
readClient()
local function cancelRefresh()
    generation += 1
    cachedData.isFetching = false
end
Utils.registerCleanup("VersionMonitor", function()
    cancelRefresh()
    if overlayGui then overlayGui:Destroy() end
end)

local function refreshVersions(force)
    if cachedData.isFetching and not force then return end
    cancelRefresh()
    local ticket, finished = generation, 0
    local function active() return ticket == generation and State.uiRunning end
    readClient()
    cachedData.isFetching = true
    updateAllDisplays()
    local function finish()
        if not active() then return end
        cancelRefresh()
        readClient()
        updateAllDisplays()
        if force then
            notify(finished == 3 and "Versions refreshed" or "Partial refresh. Previous values kept.",
                finished == 3 and Color3.fromRGB(50,195,75) or Color3.fromRGB(230,176,72))
        end
    end
    task.delay(10, finish)
    local complete = 0
    for _, endpoint in ipairs({"current", "future", "past"}) do
        task.spawn(function()
            for attempt = 1, 2 do
                if not active() then return end
                local ok, data = pcall(fetchEndpoint, endpoint)
                if not active() then return end
                if ok and data then
                    cachedData[endpoint] = data
                    finished += 1
                    break
                end
                if attempt == 1 then task.wait(0.9) end
            end
            if not active() then return end
            complete += 1
            if complete == 3 then finish() else updateAllDisplays() end
        end)
    end
end

local function createOverlay()
    if overlayGui and overlayGui.Parent then
        return overlayGui
    end

    local parent = getSafeContainer()
    overlayGui = Instance.new("ScreenGui")
    overlayGui.Name = "NexOs_RobloxVersionOverlay"
    overlayGui.ResetOnSpawn = false
    overlayGui.IgnoreGuiInset = true
    overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    overlayGui.Parent = parent

    textLabel = Instance.new("TextLabel")
    textLabel.Name = "VersionTextOverlay"
    textLabel.AnchorPoint = Vector2.new(0, 1)

    local scX = (S and S.RobloxVersionScaleX) or 0
    local ofX = (S and S.RobloxVersionOffsetX) or 18
    local scY = (S and S.RobloxVersionScaleY) or 1
    local ofY = (S and S.RobloxVersionOffsetY) or -18

    textLabel.Position = UDim2.new(scX, ofX, scY, ofY)
    textLabel.Size = UDim2.new(1, -36, 0, 100)
    local limit=Instance.new("UISizeConstraint",textLabel)
    limit.MaxSize=Vector2.new(540,100)
    textLabel.TextWrapped=true
    textLabel.BackgroundTransparency = 1
    textLabel.BorderSizePixel = 0
    textLabel.Font = Enum.Font.Code
    textLabel.TextSize = 15
    textLabel.TextColor3 = Color3.fromRGB(230, 236, 255)
    textLabel.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
    textLabel.TextStrokeTransparency = 0.2
    textLabel.TextXAlignment = Enum.TextXAlignment.Left
    textLabel.TextYAlignment = Enum.TextYAlignment.Bottom
    textLabel.Active = true
    textLabel.Text = generateDisplayText()
    textLabel.Parent = overlayGui
    if UI and UI.registerClampTarget then UI.registerClampTarget(textLabel) end
    if UI and UI.clampFrameToViewport then UI.clampFrameToViewport(textLabel, false, 1, 0) end

    local origin
    UI.bindPointer(textLabel, UserInputService, function()
        origin = textLabel.Position
    end, function(_, delta)
        textLabel.Position = origin + UDim2.fromOffset(delta.X, delta.Y)
        UI.clampFrameToViewport(textLabel, false, 1, 12)
    end, function(cancelled)
        if cancelled then textLabel.Position = origin; return end
        UI.clampFrameToViewport(textLabel, false, 1, 0)
        S.RobloxVersionScaleX = textLabel.Position.X.Scale
        S.RobloxVersionOffsetX = textLabel.Position.X.Offset
        S.RobloxVersionScaleY = textLabel.Position.Y.Scale
        S.RobloxVersionOffsetY = textLabel.Position.Y.Offset
        if saveConfig then saveConfig() end
    end)
    local shortcut = UserInputService.InputBegan:Connect(function(input, processed)
        if processed or State.isBindingKey or not State.uiRunning or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            local mod = UI.moduleButtons["Roblox Version"]
            if mod then mod.SetActive(not overlayGui.Enabled) end
        end
    end)
    overlayGui.Destroying:Connect(function() shortcut:Disconnect() end)

    return overlayGui
end

registerModule("Misc", "Roblox Version", 720, 50, true, S.RobloxVersion or false, function(enabled)
    S.RobloxVersion = enabled
    if saveConfig then pcall(saveConfig) end
    if enabled then
        local gui = createOverlay()
        if gui then gui.Enabled = true end
        if textLabel and UI and UI.clampFrameToViewport then UI.clampFrameToViewport(textLabel, false, 1, 0) end
        refreshVersions(false)
        notify("Roblox Version Monitor displayed", Color3.fromRGB(50, 195, 75))
    else
        cancelRefresh()
        if overlayGui then
            overlayGui.Enabled = false
        end
        notify("Roblox Version Monitor hidden", Color3.fromRGB(218, 170, 42))
    end
end, function(drawer)
    addButtonOption(drawer, "Refresh Version Data", function()
        refreshVersions(true)
    end)

    addButtonOption(drawer, "Toggle Overlay", function()
        local mod = UI.moduleButtons["Roblox Version"]
        if mod then mod.SetActive(not S.RobloxVersion) end
    end)

    addButtonOption(drawer, "Reset Text Position (Bottom-Left)", function()
        if textLabel then
            textLabel.Position = UDim2.new(0, 18, 1, -18)
        end
        if S then
            S.RobloxVersionScaleX = 0
            S.RobloxVersionOffsetX = 18
            S.RobloxVersionScaleY = 1
            S.RobloxVersionOffsetY = -18
            if saveConfig then pcall(saveConfig) end
        end
        notify("Overlay position reset to bottom-left", Color3.fromRGB(80, 160, 255))
    end)

    addButtonOption(drawer, "Copy All Version Info", function()
        local setclip = setclipboard or writeclipboard or toclipboard or print
        local curStr = formatVersionShort(cachedData.current)
        local futStr = formatVersionShort(cachedData.future)
        local pstStr = formatVersionShort(cachedData.past)
        local report = string.format("Roblox Client: %s\nPlace Version: %s\nWEAO Current: %s\nWEAO Future: %s\nWEAO Past: %s",
            cachedData.clientVersion,
            cachedData.placeVersion,
            curStr,
            futStr,
            pstStr
        )
        pcall(function() setclip(report) end)
        notify("Version info copied to clipboard!", Color3.fromRGB(50, 195, 75))
    end)

    refreshVersions(false)
    drawerRows.client = addInfoRowOption(drawer, "Client Version", cachedData.clientVersion)
    drawerRows.place = addInfoRowOption(drawer, "Place Version", cachedData.placeVersion)
    drawerRows["WEAO Current"] = addInfoRowOption(drawer, "WEAO Current", formatVersionShort(cachedData.current))
    drawerRows["WEAO Future"] = addInfoRowOption(drawer, "WEAO Future", formatVersionShort(cachedData.future))
    drawerRows["WEAO Past"] = addInfoRowOption(drawer, "WEAO Past", formatVersionShort(cachedData.past))
end)