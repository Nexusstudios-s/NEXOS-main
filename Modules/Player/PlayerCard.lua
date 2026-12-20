-- NexOs Player Card
-- Mantén ALT y haz clic en un jugador para ver su tarjeta: avatar, edad de cuenta,
-- salud, distancia, herramienta, equipo, amistad y acciones rápidas (espectear / teleport / copiar).
-- También se abre con el comando de la Command Bar:  card <jugador>
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local RunService = Services.RunService or game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local LP = Services.LP or Players.LocalPlayer

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

if S.PlayerCardActive == nil then S.PlayerCardActive = true end
if S.PlayerCardNeedAlt == nil then S.PlayerCardNeedAlt = true end

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)

local gui, card, scale
local current = nil          -- Player mostrado
local widgets = {}
local updateAccum = 0
local conns = {}
local friendCache = {}

local function accent() return State.currentThemeColor or Color3.fromRGB(141, 47, 196) end

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function copyText(text)
    local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if fn then
        pcall(fn, text)
        notify("Copied: " .. text, GREEN)
    else
        notify("Clipboard is not supported by your executor", RED)
    end
end

local function mainRoot(p)
    local c = p and p.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
end

local function ageText(days)
    days = tonumber(days) or 0
    if days >= 365 then return string.format("%d days (%.1f yrs)", days, days / 365) end
    return string.format("%d days", days)
end

-- ============================================================================
-- GUI
-- ============================================================================
local function closeCard()
    current = nil
    if not card then return end
    if scale and S.UIAnimations ~= false then
        local tw = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.92 })
        tw:Play()
        task.delay(0.12, function() if not current and card then card.Visible = false end end)
    else
        card.Visible = false
    end
end

local function makeButton(text, parent, order)
    local b = make("TextButton", {
        Name = "Btn" .. order, LayoutOrder = order, Text = text, AutoButtonColor = false,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(240, 240, 248),
        BackgroundColor3 = Color3.fromRGB(34, 36, 50), BorderSizePixel = 0,
    }, parent)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
    local st = make("UIStroke", { Color = Color3.fromRGB(80, 84, 110), Thickness = 1, Transparency = 0.45,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = Color3.fromRGB(48, 52, 72) }):Play()
        st.Color = accent(); st.Transparency = 0.1
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = Color3.fromRGB(34, 36, 50) }):Play()
        st.Color = Color3.fromRGB(80, 84, 110); st.Transparency = 0.45
    end)
    return b
end

local function build()
    if gui and gui.Parent then return end
    gui = Instance.new("ScreenGui")
    gui.Name = "NexOsPlayerCard"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 997
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local parent = (type(gethui) == "function" and gethui()) or Services.CoreGui
    local ok = parent and pcall(function() gui.Parent = parent end)
    if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

    card = make("Frame", {
        Name = "Card", Size = UDim2.new(0, 288, 0, 314), Position = UDim2.new(0, 24, 0.5, -157),
        BackgroundColor3 = Color3.fromRGB(16, 16, 22), BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false,
    }, gui)
    make("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
    widgets.stroke = make("UIStroke", { Thickness = 1.5, Color = accent(), Transparency = 0.2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
    scale = make("UIScale", { Scale = 1 }, card)

    -- Header (arrastrable)
    local header = make("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(24, 24, 34),
        BackgroundTransparency = 0.2, BorderSizePixel = 0 }, card)
    make("UICorner", { CornerRadius = UDim.new(0, 12) }, header)
    make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.new(0, 12, 0, 0),
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(190, 192, 210),
        TextXAlignment = Enum.TextXAlignment.Left, Text = "PLAYER CARD" }, header)
    local close = make("TextButton", { Text = "✕", Font = Enum.Font.GothamBold, TextSize = 12, BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(200, 200, 215), Size = UDim2.new(0, 28, 1, 0), Position = UDim2.new(1, -28, 0, 0) }, header)
    close.Activated:Connect(closeCard)

    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = card.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    table.insert(conns, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))

    -- Avatar + nombres
    widgets.avatar = make("ImageLabel", { Size = UDim2.new(0, 64, 0, 64), Position = UDim2.new(0, 12, 0, 38),
        BackgroundColor3 = Color3.fromRGB(12, 12, 16), BorderSizePixel = 0, Image = "" }, card)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, widgets.avatar)
    make("UIStroke", { Color = accent(), Thickness = 1, Transparency = 0.5 }, widgets.avatar)

    widgets.display = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -96, 0, 22), Position = UDim2.new(0, 86, 0, 40),
        Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.fromRGB(245, 245, 252),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }, card)
    widgets.user = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -96, 0, 16), Position = UDim2.new(0, 86, 0, 62),
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.fromRGB(140, 142, 160),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }, card)
    widgets.badges = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -96, 0, 16), Position = UDim2.new(0, 86, 0, 82),
        Font = Enum.Font.GothamBold, TextSize = 10, RichText = true, TextColor3 = Color3.fromRGB(190, 192, 210),
        TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, card)

    -- Barra de salud
    local hpBack = make("Frame", { Size = UDim2.new(1, -24, 0, 8), Position = UDim2.new(0, 12, 0, 112),
        BackgroundColor3 = Color3.fromRGB(34, 36, 48), BorderSizePixel = 0 }, card)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, hpBack)
    widgets.hpFill = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, hpBack)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, widgets.hpFill)

    -- Filas de datos
    local rows = make("Frame", { Name = "Rows", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 126),
        Position = UDim2.new(0, 12, 0, 126) }, card)
    make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, rows)
    local function addRow(key, label, order)
        local r = make("Frame", { Size = UDim2.new(1, 0, 0, 17), BackgroundTransparency = 1, LayoutOrder = order }, rows)
        make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0.38, 0, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 11,
            TextColor3 = Color3.fromRGB(130, 132, 150), TextXAlignment = Enum.TextXAlignment.Left, Text = label }, r)
        widgets[key] = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0.62, 0, 1, 0), Position = UDim2.new(0.38, 0, 0, 0),
            Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(235, 236, 245),
            TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Text = "-" }, r)
    end
    addRow("rowId", "User ID", 1)
    addRow("rowAge", "Account age", 2)
    addRow("rowMember", "Membership", 3)
    addRow("rowTeam", "Team", 4)
    addRow("rowHealth", "Health", 5)
    addRow("rowDist", "Distance", 6)
    addRow("rowTool", "Holding", 7)

    -- Botones
    local btns = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 56), Position = UDim2.new(0, 12, 1, -66) }, card)
    make("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 26), CellPadding = UDim2.new(0, 6, 0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, btns)
    widgets.btnSpec = makeButton("Spectate", btns, 1)
    widgets.btnTp = makeButton("Teleport", btns, 2)
    widgets.btnId = makeButton("Copy ID", btns, 3)
    widgets.btnName = makeButton("Copy Name", btns, 4)

    widgets.btnSpec.Activated:Connect(function()
        if not current or not Utils.spectatePlayer then return end
        if State.currentSpectateTarget == current then Utils.spectatePlayer(nil) else Utils.spectatePlayer(current) end
    end)
    widgets.btnTp.Activated:Connect(function()
        local me, they = mainRoot(LP), mainRoot(current)
        if me and they then
            me.CFrame = they.CFrame * CFrame.new(0, 0, 3)
            notify("Teleported to " .. current.DisplayName, GREEN)
        else
            notify("Character not ready", RED)
        end
    end)
    widgets.btnId.Activated:Connect(function() if current then copyText(tostring(current.UserId)) end end)
    widgets.btnName.Activated:Connect(function() if current then copyText(current.Name) end end)
end

local function updateDynamic()
    local p = current
    if not p or not card or not card.Visible then return end
    if not p.Parent then
        widgets.badges.Text = "<font color='#e0605a'>LEFT THE GAME</font>"
        return
    end
    local char = p.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        TweenService:Create(widgets.hpFill, TweenInfo.new(0.15), {
            Size = UDim2.new(pct, 0, 1, 0),
            BackgroundColor3 = Color3.fromRGB(235, 75, 75):Lerp(Color3.fromRGB(50, 195, 75), pct),
        }):Play()
        widgets.rowHealth.Text = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
    else
        widgets.rowHealth.Text = "-"
    end
    local r, mine = mainRoot(p), mainRoot(LP)
    widgets.rowDist.Text = (r and mine) and string.format("%d studs", math.floor((r.Position - mine.Position).Magnitude + 0.5)) or "-"
    local tool = char and char:FindFirstChildOfClass("Tool")
    widgets.rowTool.Text = tool and tool.Name or "Nothing"
    widgets.rowTeam.Text = (p.Team and p.Team.Name) or "None"
    widgets.btnSpec.Text = (State.currentSpectateTarget == p) and "Stop spectating" or "Spectate"
end

local function setBadges(p)
    local parts = {}
    local network = State.activeNetworkUsersInServer
    if network and network[p.Name] then
        table.insert(parts, "<font color='#b48cff'>NEXOS USER</font>")
    end
    local fr = friendCache[p.UserId]
    if fr == true then table.insert(parts, "<font color='#6bdbb0'>FRIEND</font>") end
    widgets.badges.Text = table.concat(parts, "  ")
end

local function openCard(p)
    if typeof(p) ~= "Instance" or not p:IsA("Player") then return end
    build()
    current = p
    card.Visible = true
    widgets.stroke.Color = accent()

    if S.UIAnimations ~= false then
        scale.Scale = 0.92
        TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    else
        scale.Scale = 1
    end

    widgets.display.Text = p.DisplayName
    widgets.user.Text = "@" .. p.Name .. (p == LP and "  (you)" or "")
    widgets.avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId) .. "&w=150&h=150"
    widgets.rowId.Text = tostring(p.UserId)
    widgets.rowAge.Text = ageText(p.AccountAge)
    local okM, mem = pcall(function() return p.MembershipType.Name end)
    widgets.rowMember.Text = okM and mem or "-"
    widgets.btnSpec.Visible = p ~= LP
    widgets.btnTp.Visible = p ~= LP
    setBadges(p)
    updateDynamic()

    if p ~= LP and friendCache[p.UserId] == nil then
        task.spawn(function()
            local ok, res = pcall(function() return LP:IsFriendsWith(p.UserId) end)
            friendCache[p.UserId] = (ok and res) == true
            if current == p then setBadges(p) end
        end)
    end
end

-- ============================================================================
-- Entrada: ALT + clic sobre un jugador
-- ============================================================================
local function playerFromTarget(part)
    if not part then return nil end
    local model = part:FindFirstAncestorOfClass("Model")
    while model do
        local plr = Players:GetPlayerFromCharacter(model)
        if plr then return plr end
        model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model")
    end
    return nil
end

table.insert(conns, UserInputService.InputBegan:Connect(function(input, gp)
    if gp or not S.PlayerCardActive then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    if S.PlayerCardNeedAlt ~= false
        and not (UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)) then
        return
    end
    local ok, target = pcall(function() return LP:GetMouse().Target end)
    if not ok then return end
    local p = playerFromTarget(target)
    if p then openCard(p) end
end))

table.insert(conns, RunService.Heartbeat:Connect(function(dt)
    updateAccum += dt
    if updateAccum < 0.2 then return end
    updateAccum = 0
    if current then pcall(updateDynamic) end
end))

table.insert(conns, Players.PlayerRemoving:Connect(function(p)
    if p == current then
        task.delay(2.5, function() if current == p then closeCard() end end)
    end
end))

local function cleanup()
    closeCard()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if gui then pcall(function() gui:Destroy() end); gui = nil; card = nil end
    VH.PlayerCard = nil
end
Utils.registerCleanup("PlayerCard", cleanup)

VH.PlayerCard = { open = openCard, close = closeCard }

registerModule("Player", "Player Card", 440, 50, true, S.PlayerCardActive, function(v)
    S.PlayerCardActive = v
    if not v then closeCard() end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Require ALT + Click", S.PlayerCardNeedAlt ~= false, function(v)
        S.PlayerCardNeedAlt = v
        saveConfig()
    end)
    addInfoRowOption(drawer, "How to use", "ALT + click")
end, false)
