local VH = _G.VoidHub
local Utils = VH.Utils
local UI = VH.UI

local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption

local runExternalScript = Utils.runExternalScript
local teleportToPlace = Utils.teleportToPlace
local notify = Utils.notify

local function buildExistingTests(drawer)
    UI.addSectionHeader(drawer, "Tests  /  Third-party scripts")
    addButtonOption(drawer, "Run debUNC Test", function()
        local s, err = pcall(function()
            loadstring(game:HttpGet("https://github.com/alyssagithub/debUNC/raw/main/debUNC.luau"))()
        end)
        if s then
            if notify then notify("debUNC Test started!", Color3.fromRGB(50, 195, 75)) end
        else
            if notify then notify("Failed to run debUNC: " .. tostring(err), Color3.fromRGB(218, 38, 38)) end
        end
    end)
    addButtonOption(drawer, "Run UNC Test", function() runExternalScript("UNC Test", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/Unc.lua") end)
    addButtonOption(drawer, "Run Executor Vuln Test", function() runExternalScript("Vulnerability Test", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/VulnerabilityTest.lua") end)
    addButtonOption(drawer, "Run Workspace Instance Dumper", function() runExternalScript("Workspace Dumper", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/WorkspaceDumper.lua") end)
    addButtonOption(drawer, "Run SUNC Exploit Tester", function() runExternalScript("SUNC Test", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/Sunc.lua", 90441122676618) end)
    addButtonOption(drawer, "Run Myriad Executor Test", function() runExternalScript("Myriad Test", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/MyriadTest.lua", 79035306837882) end)
    UI.addSectionHeader(drawer, "Leave current server")
    addButtonOption(drawer, "Teleport to SUNC Test Game", function() teleportToPlace(90441122676618) end)
    addButtonOption(drawer, "Teleport to Myriad Test Game", function() teleportToPlace(79035306837882) end)
end

-- Local diagnostics only read client properties and time rendered frames.
local function describeSample(seconds, frames, worst)
    if seconds <= 0 or frames == 0 then return "—", "—" end
    return string.format("%.0f FPS", frames / seconds),
        string.format("%.1f / %.1f ms", 1000 * seconds / frames, 1000 * worst)
end

local function measureFrames(signal, stillOpen, onFinish, onCancel)
    local elapsed, frames, worst = 0, 0, 0
    local connection
    local function stop(cancelled)
        if not connection then return end
        connection:Disconnect()
        connection = nil
        if cancelled then onCancel() else onFinish(describeSample(elapsed, frames, worst)) end
    end
    connection = signal:Connect(function(dt)
        if not stillOpen() then stop(true); return end
        if dt <= 0 then return end
        elapsed += dt
        frames += 1
        worst = math.max(worst, dt)
        if elapsed >= 1 then stop(false) end
    end)
    return function() stop(true) end
end

local function buildDiagnostics(page, drawer)
    local services = VH.Services
    local function field(name)
        local row = UI.addInfoRowOption(page, name, "—")
        row.Label.TextTruncate = Enum.TextTruncate.AtEnd
        return row
    end
    local function read(row, getter)
        local ok, value = pcall(getter)
        row:SetValue(ok and value or "Unavailable")
    end
    UI.addSectionHeader(page, "Current experience")
    field("Place ID"):SetValue(game.PlaceId)
    field("Map version"):SetValue(game.PlaceVersion)
    local resolution = field("Viewport")
    local input = field("Input")
    local rig = field("Avatar")
    UI.addSectionHeader(page, "Local performance")
    local fps = field("Frame rate")
    local timing = field("Avg / slowest frame")
    local latency = field("Network ping")
    local memory = field("Client memory")
    local status = field("Sample")
    local cancel
    local function stillOpen()
        return VH.State.uiRunning and page.Parent and page.Visible and drawer.Visible
            and drawer.Parent and drawer.Parent.Visible and drawer.Parent:GetAttribute("UserOpen") ~= false
    end
    local function refresh()
        if cancel or not stillOpen() then return end
        read(resolution, function()
            local size = services.Workspace.CurrentCamera.ViewportSize
            return string.format("%d × %d", size.X, size.Y)
        end)
        read(input, function()
            local u = services.UserInputService
            local devices = {}
            if u.KeyboardEnabled then table.insert(devices, "Keys") end
            if u.TouchEnabled then table.insert(devices, "Touch") end
            if u.GamepadEnabled then table.insert(devices, "Pad") end
            return #devices > 0 and table.concat(devices, " + ") or "Other"
        end)
        read(rig, function()
            local hum = Utils.getHum()
            return hum and hum.RigType.Name or "Respawning"
        end)
        read(latency, function() return string.format("%.0f ms", services.LP:GetNetworkPing() * 1000) end)
        read(memory, function() return string.format("%.0f MB", game:GetService("Stats"):GetTotalMemoryUsageMb()) end)
        status:SetColor(Color3.fromRGB(224, 184, 107))
        status:SetValue("Measuring…")
        fps:SetValue("—")
        timing:SetValue("—")
        cancel = measureFrames(services.RunService.RenderStepped, stillOpen, function(rate, times)
            cancel = nil
            fps:SetValue(rate)
            timing:SetValue(times)
            status:SetColor(Color3.fromRGB(113, 213, 159))
            status:SetValue("1 s  /  " .. os.date("%H:%M:%S"))
        end, function()
            cancel = nil
            if page.Parent then status:SetValue("Paused") end
        end)
    end
    local function stop()
        if cancel then cancel() end
    end
    addButtonOption(page, "Measure again", refresh)
    page.Destroying:Connect(stop)
    Utils.registerCleanup("LocalDiagnostics", stop)
    return refresh, stop
end

registerModule("Misc", "Map and Executor tests", 720, 50, false, false, nil, function(drawer)
    local window = drawer.Parent
    local touch = VH.Services.UserInputService.TouchEnabled
    local tabHeight = touch and 34 or 28
    local bar = UI.addCustomFrameOption(drawer, tabHeight)
    bar.LayoutOrder = -1
    drawer:FindFirstChildOfClass("UIListLayout").SortOrder = Enum.SortOrder.LayoutOrder
    local function newPage(name)
        local page = UI.addCustomFrameOption(drawer, 0)
        page.Name = name
        page.LayoutOrder = 1
        page:SetAttribute("UseCardSurface", true)
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 4)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = page
        return page
    end
    local diagnostics = newPage("Diagnostics")
    local tests = newPage("Tests")
    tests.Visible = false
    local refresh, stop = buildDiagnostics(diagnostics, drawer)
    buildExistingTests(tests)

    -- Keep headings full-width. Group consecutive controls without changing callbacks.
    local function arrange(page, metrics)
        local left, total, order = nil, 0, 0
        local function append(row, height)
            order += 1
            total += height + (order > 1 and 4 or 0)
            row.LayoutOrder = order
            row.Size = UDim2.new(1, 0, 0, height)
        end
        for _, row in ipairs(page:GetChildren()) do
            if not row:IsA("Frame") then continue end
            local btn = row:FindFirstChildOfClass("TextButton")
            local label = row:FindFirstChildOfClass("TextLabel")
            local metric = metrics and row:FindFirstChild("Divider")
            if not btn and not metric then
                left = nil
                append(row, 21)
                if label then label.TextSize = 11 end
            else
                local height = metric and 38 or (touch and 42 or 36)
                if btn then
                    btn.Size = UDim2.new(1, 0, 1, -2)
                    btn.Position = UDim2.fromOffset(0, 1)
                    btn.TextWrapped, btn.TextScaled = true, true
                    local limits = Instance.new("UITextSizeConstraint")
                    limits.MinTextSize, limits.MaxTextSize = 9, 11
                    limits.Parent = btn
                    local pad = Instance.new("UIPadding")
                    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5)
                    pad.Parent = btn
                else
                    for _, text in ipairs(row:GetChildren()) do
                        if text:IsA("TextLabel") then
                            local value = text.TextXAlignment == Enum.TextXAlignment.Right
                            text.Size = UDim2.new(1, -14, 0, 16)
                            text.Position = UDim2.fromOffset(7, value and 18 or 3)
                            text.TextXAlignment = Enum.TextXAlignment.Left
                            text.TextSize = value and 11 or 10
                            text.TextTruncate = Enum.TextTruncate.AtEnd
                        end
                    end
                end
                if metrics and btn then
                    left = nil
                    append(row, height)
                elseif not left then
                    left = UI.addCustomFrameOption(page, height)
                    append(left, height)
                    row.Parent = left
                    row.Position = UDim2.fromOffset(0, 0)
                    row.Size = UDim2.fromScale(1, 1)
                    left.Name = "Pair"
                else
                    left:FindFirstChildOfClass("Frame").Size = UDim2.new(0.5, -3, 1, 0)
                    row.Parent = left
                    row.Size = UDim2.new(0.5, -3, 1, 0)
                    row.Position = UDim2.new(0.5, 3, 0, 0)
                    left = nil
                end
            end
        end
        local children = page:GetChildren()
        local group = UI.addCustomFrameOption(page, total)
        group.Name = "Controls"
        for _, child in ipairs(children) do child.Parent = group end
        Instance.new("UIScale", group).Name = "Fit"
        return total
    end
    local heights = {arrange(diagnostics, true), arrange(tests, false)}
    local buttons = {}
    local selected = 1
    drawer.AutomaticCanvasSize = Enum.AutomaticSize.None
    local function resizePage()
        if window:GetAttribute("Folded") then return end
        local page = selected == 1 and diagnostics or tests
        local height = heights[selected]
        local body = window.Size.Y.Offset - 34 - tabHeight - 4
        local width = math.max(1, window.Size.X.Offset - 12)
        if selected == 2 then
            -- On short landscape screens, reduce vertical padding before scaling the type.
            local compact = body < height * 0.95
            local buttonHeight = compact and 32 or (touch and 42 or 36)
            local titleHeight = compact and 16 or 21
            height = -4
            for _, row in ipairs(page.Controls:GetChildren()) do
                if row:IsA("Frame") then
                    local rowHeight = row.Name == "Pair" and buttonHeight or titleHeight
                    row.Size = UDim2.new(1, 0, 0, rowHeight)
                    height += rowHeight + 4
                end
            end
        end
        -- Keep a readable minimum. A scroll range remains available on tiny displays.
        local factor = math.clamp(math.min(body / height, width / 310), 0.76, 1)
        local pixels = math.ceil(height * factor - 0.0001)
        page.Controls.Fit.Scale = factor
        page.Controls.Size = UDim2.fromOffset(math.floor(width / factor), height)
        page.Size = UDim2.new(1, 0, 0, pixels)
        drawer.CanvasSize = UDim2.fromOffset(0, tabHeight + 4 + pixels + 10)
        drawer.ScrollingEnabled = pixels > body
        if not drawer.ScrollingEnabled then drawer.CanvasPosition = Vector2.zero end
    end
    window:GetPropertyChangedSignal("Size"):Connect(resizePage)
    local function selectPage(index)
        selected = index
        local localPage = index == 1
        if not localPage then stop() end
        diagnostics.Visible, tests.Visible = localPage, not localPage
        window:SetAttribute("PreferredWidth", 378)
        window:SetAttribute("FitPageHeight", tabHeight + 4 + heights[index])
        UI.fitOptionsWindow(window)
        resizePage()
        drawer.CanvasPosition = Vector2.zero
        for i, btn in ipairs(buttons) do
            btn.BackgroundColor3 = i == index and UI.PALETTE.BgElevated or UI.PALETTE.BgSurface
            btn.TextColor3 = i == index and UI.PALETTE.TextPrimary or UI.PALETTE.TextMuted
            btn.ActiveLine.Visible = i == index
        end
        if localPage then refresh() end
    end
    for i, title in ipairs({"Diagnostics", "Tests"}) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.5, -2, 1, 0)
        btn.Position = UDim2.new((i-1)/2, (i-1)*2, 0, 0)
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.Text = title
        btn.Parent = bar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 3)
        local line = Instance.new("Frame")
        line.Name = "ActiveLine"
        line.Position = UDim2.new(0.5, -18, 1, -2)
        line.Size = UDim2.fromOffset(36, 2)
        line.BorderSizePixel = 0
        line.BackgroundColor3 = VH.State.currentThemeColor or UI.PALETTE.TextPrimary
        line.Parent = btn
        buttons[i] = btn
        btn.Activated:Connect(function() UI.playSound("click"); selectPage(i) end)
    end
    window:SetAttribute("MinResizeW", 250)
    window:GetAttributeChangedSignal("UserOpen"):Connect(function()
        if window:GetAttribute("UserOpen") then task.defer(function()
            if window.Parent and window:GetAttribute("UserOpen") then selectPage(selected) end
        end) else stop() end
    end)
    drawer:GetPropertyChangedSignal("Visible"):Connect(function()
        if drawer.Visible and diagnostics.Visible then refresh() else stop() end
    end)
    selectPage(1)
end, true, 378, 384)
