local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Mouse = Services.Mouse
local PathfindingService = Services.PathfindingService

local getHRP = Utils.getHRP
local getHum = Utils.getHum
local registerModule = UI.registerModule

local saveConfig = VH.Config.saveConfig

local UserInputService = Services.UserInputService
local walkConn, touchWalkConn
local currentWalkSession = 0

local function stopWalk()
    currentWalkSession += 1
    local active = walkConn or touchWalkConn
    if walkConn then walkConn:Disconnect(); walkConn = nil end
    if touchWalkConn then touchWalkConn:Disconnect(); touchWalkConn = nil end
    if active then
        local hum, root = getHum(), getHRP()
        if hum and root then hum:MoveTo(root.Position) end
    end
end
Utils.registerCleanup("AutoWalk", stopWalk)

local function walkToWorldPos(targetPos)
    if not targetPos then return end
    currentWalkSession = currentWalkSession + 1
    local session = currentWalkSession
    task.spawn(function()
        local hum = getHum(); local hrp = getHRP(); if not hum or not hrp then return end
        local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
        local ok = pcall(function() path:ComputeAsync(hrp.Position, targetPos) end)
        if currentWalkSession ~= session or not State.uiRunning or not S.PathfindingWalk or hum ~= getHum() then return end
        if ok and path.Status == Enum.PathStatus.Success then
            local waypoints = path:GetWaypoints()
            for _, wp in ipairs(waypoints) do
                if currentWalkSession ~= session or not S.PathfindingWalk then break end
                if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
                hum:MoveTo(wp.Position); local timeout = tick() + 1
                repeat task.wait() if not hrp or not hrp.Parent or (hrp.Position - wp.Position).Magnitude < 4 or tick() > timeout then break end until currentWalkSession ~= session or not S.PathfindingWalk
            end
        else
            hum:MoveTo(targetPos)
        end
    end)
end

registerModule("Movement", "Auto-Walk to Mouse", 300, 50, true, S.PathfindingWalk, function(v)
    stopWalk()
    S.PathfindingWalk = v
    if v then
        walkConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 and Mouse and Mouse.Hit then
                walkToWorldPos(Mouse.Hit.Position)
            end
        end)
        if UserInputService.TouchTapInWorld then
            touchWalkConn = UserInputService.TouchTapInWorld:Connect(function(touchPosList, processedByUI)
                if processedByUI or not S.PathfindingWalk then return end
                local tapPos = typeof(touchPosList) == "Vector2" and touchPosList or (touchPosList and touchPosList[1])
                local cam = Services.Workspace and Services.Workspace.CurrentCamera
                if not tapPos or not cam then return end
                local ray = cam:ViewportPointToRay(tapPos.X, tapPos.Y)
                local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
                local char = Services.LP and Services.LP.Character
                if char then rp.FilterDescendantsInstances = {char} end
                local res = Services.Workspace:Raycast(ray.Origin, ray.Direction * 1200, rp)
                if res then walkToWorldPos(res.Position) end
            end)
        end
    end
    saveConfig()
end)
