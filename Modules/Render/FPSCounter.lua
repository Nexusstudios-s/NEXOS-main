-- NexOs FPS Counter: FPS REALES (medidos frame a frame con RenderStepped, no una estimacion).
-- Muestra FPS actual, promedio, minimo, "1% low", tiempo por frame, ping y una grafica.
-- Opcion extra: limitar los FPS (setfpscap) si tu executor lo soporta.
local VH = _G.VoidHub
if not VH then return end
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService
local UserInputService = game:GetService("UserInputService")
local Players = Services.Players
local Stats = game:GetService("Stats")

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addSectionHeader = UI.addSectionHeader
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("FPSCounterOn", false)
default("FPSShowGraph", true)
default("FPSShowPing", true)
default("FPSShowStats", true)
default("FPSScale", 100)
default("FPSPosX", 12)
default("FPSPosY", 90)
default("FPSLimit", 0)           -- 0 = sin limite

local GREEN, YELLOW, RED = Color3.fromRGB(52, 220, 110), Color3.fromRGB(255, 205, 60), Color3.fromRGB(255, 80, 80)
local HISTORY = 90               -- barras de la grafica (~1.5 s de frames agrupados)
local SAMPLE_WINDOW = 5          -- s para promedio / minimo / 1% low

local gui, frame, bigLabel, subLabel, graphBars
local conn
local frameTimes = {}            -- {t=os.clock(), dt=dt} ultimos SAMPLE_WINDOW s
local fpsHistory = {}            -- fps por segundo para la grafica
local accFrames, accTime = 0, 0
local shownFps = 0

local function colorFor(fps)
    if fps >= 55 then return GREEN elseif fps >= 30 then return YELLOW end
    return RED
end

local function guiParent()
    local ok, p = pcall(function() return gethui and gethui() end)
    if ok and p then return p end
    return game:GetService("CoreGui")
end

local function destroyGui()
    if gui then pcall(function() gui:Destroy() end) end
    gui, frame, bigLabel, subLabel, graphBars = nil, nil, nil, nil, nil
end

local function buildGui()
    destroyGui()
    gui = Instance.new("ScreenGui")
    gui.Name = "NexOs_FPSCounter"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999990
    pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

    local scale = (S.FPSScale or 100) / 100
    frame = Instance.new("Frame")
    frame.Name = "Box"
    frame.Position = UDim2.fromOffset(S.FPSPosX or 12, S.FPSPosY or 90)
    frame.Size = UDim2.fromOffset(150, S.FPSShowGraph and 98 or 64)
    frame.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
    frame.BackgroundTransparency = 0.25
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", frame)
    st.Color = Color3.fromRGB(255, 255, 255); st.Transparency = 0.82; st.Thickness = 1
    local us = Instance.new("UIScale", frame); us.Scale = scale

    bigLabel = Instance.new("TextLabel")
    bigLabel.BackgroundTransparency = 1
    bigLabel.Position = UDim2.fromOffset(10, 4)
    bigLabel.Size = UDim2.new(1, -20, 0, 30)
    bigLabel.Font = Enum.Font.GothamBold
    bigLabel.TextSize = 24
    bigLabel.TextXAlignment = Enum.TextXAlignment.Left
    bigLabel.TextColor3 = GREEN
    bigLabel.Text = "-- FPS"
    bigLabel.Parent = frame

    subLabel = Instance.new("TextLabel")
    subLabel.BackgroundTransparency = 1
    subLabel.Position = UDim2.fromOffset(10, 33)
    subLabel.Size = UDim2.new(1, -20, 0, 26)
    subLabel.Font = Enum.Font.Gotham
    subLabel.TextSize = 10
    subLabel.TextYAlignment = Enum.TextYAlignment.Top
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.TextColor3 = Color3.fromRGB(190, 196, 215)
    subLabel.Text = ""
    subLabel.Parent = frame

    if S.FPSShowGraph then
        local g = Instance.new("Frame")
        g.Name = "Graph"
        g.Position = UDim2.fromOffset(10, 62)
        g.Size = UDim2.new(1, -20, 0, 28)
        g.BackgroundTransparency = 1
        g.ClipsDescendants = true
        g.Parent = frame
        graphBars = {}
        local n = 30
        for i = 1, n do
            local b = Instance.new("Frame")
            b.AnchorPoint = Vector2.new(0, 1)
            b.Position = UDim2.new((i - 1) / n, 1, 1, 0)
            b.Size = UDim2.new(1 / n, -2, 0.05, 0)
            b.BackgroundColor3 = GREEN
            b.BorderSizePixel = 0
            b.Parent = g
            graphBars[i] = b
        end
    end

    -- arrastrable
    local dragging, dragStart, startPos
    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, frame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            frame.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            S.FPSPosX, S.FPSPosY = frame.Position.X.Offset, frame.Position.Y.Offset
            saveConfig()
        end
    end)
    gui.Parent = guiParent()
end

local function pingText()
    local ok, v = pcall(function() return Players.LocalPlayer:GetNetworkPing() end)
    if ok and type(v) == "number" and v > 0 and v < math.huge then return math.floor(v * 1000 + 0.5) .. " ms" end
    return "-- ms"
end

local function percentileLow(dts)
    -- "1% low": FPS promedio del 1% de frames mas lentos
    local n = #dts
    if n < 20 then return nil end
    local sorted = table.clone(dts)
    table.sort(sorted, function(a, b) return a > b end)
    local take = math.max(1, math.floor(n * 0.01))
    local sum = 0
    for i = 1, take do sum += sorted[i] end
    return take / sum
end

local function update()
    local now = os.clock()
    -- recorta la ventana
    while frameTimes[1] and now - frameTimes[1].t > SAMPLE_WINDOW do table.remove(frameTimes, 1) end
    local dts, sum, worst = {}, 0, 0
    for _, f in ipairs(frameTimes) do
        dts[#dts + 1] = f.dt; sum += f.dt
        if f.dt > worst then worst = f.dt end
    end
    local avg = (sum > 0) and (#dts / sum) or 0
    local minFps = worst > 0 and (1 / worst) or 0
    local low1 = percentileLow(dts)
    local last = frameTimes[#frameTimes]

    if bigLabel then
        bigLabel.Text = string.format("%d FPS", shownFps)
        bigLabel.TextColor3 = colorFor(shownFps)
    end
    if subLabel then
        local lines = {}
        if S.FPSShowStats then
            lines[#lines + 1] = string.format("prom %d  min %d%s", math.floor(avg + 0.5), math.floor(minFps + 0.5),
                low1 and ("  1%%low " .. math.floor(low1 + 0.5)) or "")
            lines[#lines + 1] = string.format("frame %.1f ms", (last and last.dt or 0) * 1000)
        end
        if S.FPSShowPing then
            lines[#lines + 1] = (S.FPSShowStats and "" or "") .. "ping " .. pingText()
        end
        -- las dos primeras en una linea, el resto en la segunda
        subLabel.Text = table.concat(lines, S.FPSShowStats and "\n" or "  ")
        if S.FPSShowStats and S.FPSShowPing then
            subLabel.Text = lines[1] .. "\n" .. string.format("frame %.1f ms  |  ping %s", (last and last.dt or 0) * 1000, pingText())
        end
    end
    if graphBars then
        local n = #graphBars
        for i = 1, n do
            local v = fpsHistory[#fpsHistory - (n - i)]
            local b = graphBars[i]
            if v then
                b.Visible = true
                b.Size = UDim2.new(1 / n, -2, math.clamp(v / 144, 0.05, 1), 0)
                b.BackgroundColor3 = colorFor(v)
            else
                b.Visible = false
            end
        end
    end
end

local function start()
    if conn then return end
    table.clear(frameTimes); table.clear(fpsHistory)
    accFrames, accTime = 0, 0
    buildGui()
    local sinceUpdate = 0
    conn = RunService.RenderStepped:Connect(function(dt)
        if dt <= 0 then return end
        frameTimes[#frameTimes + 1] = {t = os.clock(), dt = dt}
        accFrames += 1; accTime += dt
        if accTime >= 0.5 then
            shownFps = math.floor(accFrames / accTime + 0.5)    -- medido en este medio segundo
            fpsHistory[#fpsHistory + 1] = shownFps
            if #fpsHistory > HISTORY then table.remove(fpsHistory, 1) end
            accFrames, accTime = 0, 0
        end
        sinceUpdate += dt
        if sinceUpdate >= 0.25 then sinceUpdate = 0; update() end
    end)
end

local function stop()
    if conn then conn:Disconnect(); conn = nil end
    destroyGui()
end

local function applyLimit()
    if not setfpscap then return false end
    local v = tonumber(S.FPSLimit) or 0
    pcall(setfpscap, v <= 0 and 0 or v)
    return true
end

Utils.registerCleanup("FPSCounter", stop)

registerModule("Render", "FPS Counter", 440, 380, true, S.FPSCounterOn, function(v)
    S.FPSCounterOn = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    local function rebuild() if conn then buildGui() end saveConfig() end
    addSectionHeader(drawer, "Contador (arrastrable)")
    addToggleOption(drawer, "Grafica", S.FPSShowGraph, function(v) S.FPSShowGraph = v; rebuild() end)
    addToggleOption(drawer, "Promedio / minimo / 1% low", S.FPSShowStats, function(v) S.FPSShowStats = v; rebuild() end)
    addToggleOption(drawer, "Ping", S.FPSShowPing, function(v) S.FPSShowPing = v; rebuild() end)
    addSliderOption(drawer, "Tamano (%)", 60, 200, S.FPSScale, function(v) S.FPSScale = v; rebuild() end)
    addSectionHeader(drawer, "Limite de FPS")
    local opts = {"Sin limite", "30", "60", "90", "120", "144", "240"}
    local cur = (S.FPSLimit or 0) <= 0 and "Sin limite" or tostring(S.FPSLimit)
    addDropdownOption(drawer, "Limitar FPS a", opts, table.find(opts, cur) or 1, function(_, opt)
        S.FPSLimit = tonumber(opt) or 0
        if not applyLimit() then Utils.notify("Tu executor no tiene setfpscap", Color3.fromRGB(218, 38, 38)) end
        saveConfig()
    end)
end, false)

if S.FPSCounterOn then task.defer(start) end
if (S.FPSLimit or 0) > 0 then task.defer(applyLimit) end
