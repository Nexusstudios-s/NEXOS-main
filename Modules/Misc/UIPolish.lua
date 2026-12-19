-- NexOs UIPolish: capa visual ADITIVA (no toca la logica de ningun modulo).
-- Solo agrega instancias decorativas sobre las ventanas existentes. Si algo falla, se ignora en silencio.
-- Desactivar: S.UIPolish = false  (o _G.NexOs_NoPolish = true antes de ejecutar)
local VH = _G.VoidHub
if not VH or _G.NexOs_NoPolish then return end
local State, UI = VH.State, VH.UI
local S = State and State.S
if not (State and UI and S) or S.UIPolish == false then return end

local TweenService = game:GetService("TweenService")
local TAG = "NxPolish"

local function accent()
    return State.currentThemeColor or Color3.fromRGB(80, 200, 220)
end
local function tween(o, t, p)
    pcall(function() TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play() end)
end

local polishedWins, polishedRows = {}, setmetatable({}, {__mode = "k"})
local accentObjs = {}   -- objetos que siguen el color del tema

-- ---------- Filas: hover suave + tinte de acento cuando esta activo ----------
local function polishRow(container)
    if polishedRows[container] then return end
    local btn = container:FindFirstChildWhichIsA("TextButton")
    if not btn then return end
    polishedRows[container] = true

    local glow = Instance.new("Frame")
    glow.Name = TAG .. "Glow"
    glow.Size = UDim2.new(1, 0, 1, 0)
    glow.BackgroundColor3 = Color3.new(1, 1, 1)
    glow.BackgroundTransparency = 1
    glow.BorderSizePixel = 0
    glow.ZIndex = 3                      -- debajo del texto (5) y de la barra activa (6)
    glow.Active = false
    glow.Parent = btn

    local grad = Instance.new("UIGradient")
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)
    })
    grad.Parent = glow

    local bar = btn:FindFirstChild("ActiveBar")
    local hovering = false
    local function isOn() return bar and bar.BackgroundTransparency < 0.5 end
    local function refresh()
        if isOn() then
            glow.BackgroundColor3 = accent()
            tween(glow, 0.18, {BackgroundTransparency = hovering and 0.78 or 0.86})
        else
            glow.BackgroundColor3 = Color3.new(1, 1, 1)
            tween(glow, 0.14, {BackgroundTransparency = hovering and 0.93 or 1})
        end
    end
    btn.MouseEnter:Connect(function() hovering = true; refresh() end)
    btn.MouseLeave:Connect(function() hovering = false; refresh() end)
    if bar then bar:GetPropertyChangedSignal("BackgroundTransparency"):Connect(refresh) end
    table.insert(accentObjs, {glow = glow, isOn = isOn})
    refresh()
end

-- ---------- Ventanas: linea de acento, brillo superior y contador de activos ----------
local function polishWindow(catName, winData)
    if polishedWins[winData] then return end
    local frame, list = winData.Frame, winData.List
    if not (frame and list) then return end
    local header = frame:FindFirstChild("Header")
    if not header then return end
    polishedWins[winData] = true

    -- linea fina de acento bajo el header
    local line = Instance.new("Frame")
    line.Name = TAG .. "Line"
    line.Size = UDim2.new(1, -12, 0, 1)
    line.Position = UDim2.new(0, 6, 1, -1)
    line.BackgroundColor3 = accent()
    line.BackgroundTransparency = 0.35
    line.BorderSizePixel = 0
    line.ZIndex = 6
    line.Parent = header
    local lg = Instance.new("UIGradient")
    lg.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)
    })
    lg.Parent = line

    -- brillo "cristal" muy sutil en la parte alta del header
    local sheen = Instance.new("Frame")
    sheen.Name = TAG .. "Sheen"
    sheen.Size = UDim2.new(1, 0, 0.5, 0)
    sheen.BackgroundColor3 = Color3.new(1, 1, 1)
    sheen.BackgroundTransparency = 0.88
    sheen.BorderSizePixel = 0
    sheen.ZIndex = 3
    sheen.Parent = header
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 6); sc.Parent = sheen
    local sg = Instance.new("UIGradient"); sg.Rotation = 90
    sg.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
    sg.Parent = sheen

    -- contador de modulos activos (solo aparece si hay alguno)
    local chip = Instance.new("TextLabel")
    chip.Name = TAG .. "Count"
    chip.AnchorPoint = Vector2.new(1, 0.5)
    chip.Size = UDim2.new(0, 16, 0, 12)
    chip.Position = UDim2.new(1, -22, 0.5, 0)
    chip.BackgroundColor3 = Color3.new(0, 0, 0)
    chip.BackgroundTransparency = 0.55
    chip.TextColor3 = Color3.new(1, 1, 1)
    chip.Font = Enum.Font.GothamBold
    chip.TextSize = 8
    chip.Text = "0"
    chip.Visible = false
    chip.ZIndex = 6
    chip.Parent = header
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = chip

    local function countActive()
        local n = 0
        for _, c in ipairs(list:GetChildren()) do
            local b = c:IsA("Frame") and c:FindFirstChildWhichIsA("TextButton")
            local bar = b and b:FindFirstChild("ActiveBar")
            if bar and bar.BackgroundTransparency < 0.5 then n += 1 end
        end
        chip.Visible = n > 0
        chip.Text = tostring(n)
        chip.Size = UDim2.new(0, n > 9 and 20 or 16, 0, 12)
    end
    local function hookRows()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("Frame") and c.Name:sub(1, 4) == "Mod_" then
                polishRow(c)
                local b = c:FindFirstChildWhichIsA("TextButton")
                local bar = b and b:FindFirstChild("ActiveBar")
                if bar and not bar:GetAttribute(TAG) then
                    bar:SetAttribute(TAG, true)
                    bar:GetPropertyChangedSignal("BackgroundTransparency"):Connect(countActive)
                end
            end
        end
        countActive()
    end
    list.ChildAdded:Connect(function() task.defer(hookRows) end)
    hookRows()
    table.insert(accentObjs, {line = line})
end

local function polishAll()
    for catName, w in pairs(UI.windows or {}) do pcall(polishWindow, catName, w) end
end

-- ventanas creadas despues (envolvemos sin cambiar el comportamiento original)
local origGet = UI.getOrCreateWindow
if type(origGet) == "function" and not UI._nxPolishWrapped then
    UI._nxPolishWrapped = true
    UI.getOrCreateWindow = function(catName, ...)
        local w = origGet(catName, ...)
        if w then task.defer(function() pcall(polishWindow, catName, w) end) end
        return w
    end
end

-- sigue el color del tema
local lastCol
task.spawn(function()
    while State.uiRunning ~= false do
        local col = accent()
        if col ~= lastCol then
            lastCol = col
            for _, o in ipairs(accentObjs) do
                pcall(function()
                    if o.line then o.line.BackgroundColor3 = col end
                    if o.glow and o.isOn() then o.glow.BackgroundColor3 = col end
                end)
            end
        end
        task.wait(0.5)
    end
end)

polishAll()
task.delay(1, polishAll)
