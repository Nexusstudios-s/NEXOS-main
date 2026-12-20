-- Spectate & TP: al activarlo aparece un cuadro con todos los jugadores del servidor.
-- Por jugador: Spectate / Stop, TP to (tu a ellos), Bring (ellos a ti) e info del jugador.
-- Nota: "Bring" es del lado cliente; solo se replica si el juego te da ownership de su personaje.
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local LP = Services.LP or Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local notify = Utils.notify
local registerModule = UI.registerModule

local MODULE_NAME = "Spectate & TP"
local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)

local gui, win, listFrame, infoLabel, countLabel, specBtn
local selected
local nameFilter = ""
local conns = {}
local rowButtons = {}   -- player -> {btn=, tag=}
local isOpen = false

local function accent() return State.currentThemeColor or Color3.fromRGB(141, 47, 196) end

local function getGuiParent()
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then return core end
    return LP:WaitForChild("PlayerGui")
end

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function esc(s)
    return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function rootOf(p)
    local c = p and p.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart)
end

local function sortedPlayers()
    local list = {}
    local q = nameFilter:lower()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            if q == "" or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then
                table.insert(list, p)
            end
        end
    end
    table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
    return list
end

local function infoText(p)
    if not p or not p.Parent then return "<font color=\"#8a8a96\">Select a player from the list.</font>" end
    local char = p.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = rootOf(p)
    local mine = Utils.getHRP()
    local tool = char and char:FindFirstChildOfClass("Tool")
    local dist = (hrp and mine) and string.format("%d studs", math.floor((hrp.Position - mine.Position).Magnitude + 0.5)) or "-"
    local pos = hrp and string.format("%d, %d, %d", math.floor(hrp.Position.X + 0.5), math.floor(hrp.Position.Y + 0.5), math.floor(hrp.Position.Z + 0.5)) or "-"
    local hp = hum and string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5)) or "-"
    local rows = {
        {"Name", p.DisplayName .. " (@" .. p.Name .. ")"},
        {"UserId", tostring(p.UserId)},
        {"Account age", tostring(p.AccountAge) .. " days"},
        {"Premium", p.MembershipType == Enum.MembershipType.Premium and "Yes" or "No"},
        {"Team", p.Team and p.Team.Name or "None"},
        {"Health", hp},
        {"Distance", dist},
        {"Tool", tool and tool.Name or "-"},
        {"Position", pos},
    }
    local out = {}
    for _, r in ipairs(rows) do
        table.insert(out, string.format("<font color=\"#8a8a96\">%s</font>  %s", r[1], esc(r[2])))
    end
    return table.concat(out, "\n")
end

local refreshList

local function refreshDynamic()
    if not gui or not gui.Parent then return end
    for p, r in pairs(rowButtons) do
        if r.btn.Parent then
            local spec = State.currentSpectateTarget == p
            r.tag.Visible = spec
            r.btn.BackgroundColor3 = (p == selected) and Color3.fromRGB(44, 44, 58) or Color3.fromRGB(26, 26, 32)
        end
    end
    infoLabel.Text = infoText(selected)
    if specBtn then
        specBtn.Text = (selected and State.currentSpectateTarget == selected) and "Stop" or "Spectate"
    end
    if countLabel then countLabel.Text = tostring(#Players:GetPlayers() - 1) .. " players" end
end

refreshList = function()
    if not listFrame then return end
    for _, r in pairs(rowButtons) do pcall(function() r.btn:Destroy() end) end
    table.clear(rowButtons)
    if selected and not selected.Parent then selected = nil end
    local list = sortedPlayers()
    for i, p in ipairs(list) do
        local btn = new("TextButton", {
            Name = "Row", Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = Color3.fromRGB(26, 26, 32),
            BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i,
        }, listFrame)
        new("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)
        new("ImageLabel", {
            Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(14, 14, 18),
            BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId) .. "&w=150&h=150",
        }, btn)
        new("TextLabel", {
            Size = UDim2.new(1, -110, 0, 16), Position = UDim2.fromOffset(36, 3), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = Color3.fromRGB(240, 240, 245), Text = p.DisplayName,
        }, btn)
        new("TextLabel", {
            Size = UDim2.new(1, -110, 0, 12), Position = UDim2.fromOffset(36, 19), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = Color3.fromRGB(150, 150, 165), Text = "@" .. p.Name,
        }, btn)
        local tag = new("TextLabel", {
            Size = UDim2.fromOffset(62, 14), Position = UDim2.new(1, -66, 0.5, -7), BackgroundColor3 = GREEN,
            BackgroundTransparency = 0.7, Font = Enum.Font.GothamBold, TextSize = 8, TextColor3 = GREEN,
            Text = "SPECTATING", Visible = false, BorderSizePixel = 0,
        }, btn)
        new("UICorner", {CornerRadius = UDim.new(0, 4)}, tag)
        btn.MouseButton1Click:Connect(function()
            selected = p
            refreshDynamic()
        end)
        rowButtons[p] = {btn = btn, tag = tag}
    end
    listFrame.CanvasSize = UDim2.new(0, 0, 0, #list * 37)
    refreshDynamic()
end

local function actionSpectate()
    if not selected or not selected.Parent then notify("Select a player first", RED) return end
    if State.currentSpectateTarget == selected then
        Utils.spectatePlayer(nil)
        notify("Stopped spectating", GREEN)
    else
        if not selected.Character or not selected.Character:FindFirstChildOfClass("Humanoid") then
            notify(selected.DisplayName .. " has no character yet", RED)
            return
        end
        Utils.spectatePlayer(selected)
        notify("Spectating " .. selected.DisplayName, GREEN)
    end
    refreshDynamic()
end

local function actionTP()
    if not selected or not selected.Parent then notify("Select a player first", RED) return end
    local r = rootOf(selected)
    if not r then notify(selected.DisplayName .. " has no character", RED) return end
    local method = S.SpectateTPMethod == "Tween TP" and "Tween TP" or "Normal TP"
    if Utils.teleportToCFrame(r.CFrame * CFrame.new(0, 0, 3.5), method, S.SpectateTweenSpeed) then
        notify("Teleported to " .. selected.DisplayName, GREEN)
    else
        notify("Could not teleport", RED)
    end
end

local function actionBring()
    if not selected or not selected.Parent then notify("Select a player first", RED) return end
    local r = rootOf(selected)
    local mine = Utils.getHRP()
    if not r or not mine then notify("Character unavailable", RED) return end
    local owned = true
    if type(isnetworkowner) == "function" then
        local ok, res = pcall(isnetworkowner, r)
        owned = ok and res == true
    end
    pcall(function()
        r.CFrame = mine.CFrame * CFrame.new(0, 0, -4)
        r.AssemblyLinearVelocity = Vector3.zero
    end)
    if owned then
        notify("Bring sent to " .. selected.DisplayName, GREEN)
    else
        notify("Bring is client-side: no network ownership of " .. selected.DisplayName .. ", only you may see it", Color3.fromRGB(255, 190, 60))
    end
end

local function closeWindow()
    isOpen = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    table.clear(rowButtons)
    if gui then pcall(function() gui:Destroy() end) end
    gui, win, listFrame, infoLabel, countLabel, specBtn = nil, nil, nil, nil, nil, nil
end

local function setModuleButton(active)
    local b = UI.moduleButtons and UI.moduleButtons[MODULE_NAME]
    if b and b.SetActive and b.IsActive and b.IsActive() ~= active then pcall(b.SetActive, active) end
end

local function openWindow()
    if isOpen and gui and gui.Parent then return end
    closeWindow()
    isOpen = true

    local cam = workspace.CurrentCamera
    local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
    local W = math.min(310, math.floor(vp.X - 20))
    local H = math.min(430, math.floor(vp.Y - 24))
    local infoH = 118
    local listTop = 70
    local btnH = 32
    local listH = math.max(64, H - listTop - 8 - infoH - 8 - btnH - 16)

    gui = new("ScreenGui", {Name = "NexOsPlayerHub", ResetOnSpawn = false, DisplayOrder = 997}, getGuiParent())
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)

    win = new("Frame", {
        Size = UDim2.fromOffset(W, H), Position = UDim2.new(1, -W - 12, 0.5, -math.floor(H / 2)),
        BackgroundColor3 = Color3.fromRGB(18, 18, 24), BorderSizePixel = 0,
    }, gui)
    new("UICorner", {CornerRadius = UDim.new(0, 10)}, win)
    new("UIStroke", {Color = accent(), Thickness = 1.5}, win)

    local header = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(26, 26, 34), BorderSizePixel = 0}, win)
    new("UICorner", {CornerRadius = UDim.new(0, 10)}, header)
    new("TextLabel", {
        Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(240, 240, 245), Text = "SPECTATE & TP",
    }, header)
    countLabel = new("TextLabel", {
        Size = UDim2.fromOffset(70, 34), Position = UDim2.new(1, -108, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = Color3.fromRGB(150, 150, 165), Text = "",
    }, header)
    local close = new("TextButton", {
        Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -32, 0, 4), BackgroundColor3 = Color3.fromRGB(60, 30, 36),
        AutoButtonColor = true, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(255, 120, 120), Text = "X",
        BorderSizePixel = 0,
    }, header)
    new("UICorner", {CornerRadius = UDim.new(0, 6)}, close)
    close.MouseButton1Click:Connect(function()
        closeWindow()
        setModuleButton(false)
    end)

    local search = new("TextBox", {
        Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 40), BackgroundColor3 = Color3.fromRGB(26, 26, 32),
        BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.fromRGB(240, 240, 245),
        PlaceholderText = "Search player...", PlaceholderColor3 = Color3.fromRGB(120, 120, 135), Text = "",
        ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
    }, win)
    new("UICorner", {CornerRadius = UDim.new(0, 6)}, search)
    new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, search)
    search:GetPropertyChangedSignal("Text"):Connect(function()
        nameFilter = search.Text
        refreshList()
    end)

    listFrame = new("ScrollingFrame", {
        Size = UDim2.new(1, -16, 0, listH), Position = UDim2.fromOffset(8, listTop), BackgroundColor3 = Color3.fromRGB(14, 14, 18),
        BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
    }, win)
    new("UICorner", {CornerRadius = UDim.new(0, 8)}, listFrame)
    new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, listFrame)
    new("UIPadding", {PaddingTop = UDim.new(0, 3)}, listFrame)

    local infoY = listTop + listH + 8
    local infoBox = new("Frame", {
        Size = UDim2.new(1, -16, 0, infoH), Position = UDim2.fromOffset(8, infoY), BackgroundColor3 = Color3.fromRGB(22, 22, 28), BorderSizePixel = 0,
    }, win)
    new("UICorner", {CornerRadius = UDim.new(0, 8)}, infoBox)
    infoLabel = new("TextLabel", {
        Size = UDim2.new(1, -14, 1, -10), Position = UDim2.fromOffset(8, 5), BackgroundTransparency = 1, RichText = true,
        Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = Color3.fromRGB(235, 235, 242), Text = "",
    }, infoBox)

    local btnY = infoY + infoH + 8
    local bw = math.floor((W - 16 - 12) / 3)
    local function mkBtn(i, text, cb)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(bw, btnH), Position = UDim2.fromOffset(8 + (i - 1) * (bw + 6), btnY),
            BackgroundColor3 = Color3.fromRGB(34, 34, 46), BorderSizePixel = 0, AutoButtonColor = true,
            Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(240, 240, 245), Text = text,
        }, win)
        new("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
        new("UIStroke", {Color = accent(), Thickness = 1, Transparency = 0.5}, b)
        b.MouseButton1Click:Connect(cb)
        return b
    end
    specBtn = mkBtn(1, "Spectate", actionSpectate)
    mkBtn(2, "TP to", actionTP)
    mkBtn(3, "Bring", actionBring)

    if UI.bindPointer then
        local startPos
        UI.bindPointer(header, UserInputService, function()
            startPos = win.Position
        end, function(_, delta)
            if not startPos or not win then return end
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end, function() end)
    end

    table.insert(conns, Players.PlayerAdded:Connect(function() task.defer(refreshList) end))
    table.insert(conns, Players.PlayerRemoving:Connect(function(p)
        if selected == p then selected = nil end
        task.defer(refreshList)
    end))
    local acc = 0
    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc >= 0.4 then
            acc = 0
            refreshDynamic()
        end
    end))

    refreshList()
end

Utils.registerCleanup("PlayerHub", closeWindow)

registerModule("Player", MODULE_NAME, 160, 50, true, false, function(v)
    if v then openWindow() else closeWindow() end
end)
