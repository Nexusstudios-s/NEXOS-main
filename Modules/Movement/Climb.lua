local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local input = VH.Services.UserInputService
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local excluded, owner, status

local function release()
    if owner and owner.Parent then owner.PlatformStand = false end
    owner = nil
    State.wasClimbing = false
    if status then status:SetValue(S.Climb and "Ready" or "Off") end
end

function State.updateClimb(char, root, hum)
    if owner and owner ~= hum then release() end
    if not S.Climb or not char or not root or not hum or hum.Health <= 0
        or hum.Sit or (hum.PlatformStand and not owner) or State.isBindingKey
        or input:GetFocusedTextBox() then
        if owner then release() end
        return
    end
    local move = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
    local forward = root.CFrame.LookVector
    if not input:IsKeyDown(Enum.KeyCode.W) and (move.Magnitude <= 0.15 or forward:Dot(move.Unit) <= 0.25) then
        if owner then release() end
        return
    end
    if excluded ~= char then
        excluded = char
        params.FilterDescendantsInstances = {char}
    end
    local hit = VH.Services.Workspace:Raycast(root.Position, forward * 3, params)
    if hit and math.abs(hit.Normal.Y) < 0.55 then
        if not owner then
            owner = hum
            State.wasClimbing = true
            hum.PlatformStand = true
            if status then status:SetValue("Climbing") end
        end
        root.AssemblyLinearVelocity = forward * 3 + Vector3.new(0, S.ClimbSpeed, 0)
    elseif owner then
        release()
        if not hit and S.ClimbMantle ~= false then
            root.AssemblyLinearVelocity = forward * 15 + Vector3.new(0, 45, 0)
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end

Utils.registerCleanup("Climb", function()
    release()
    State.updateClimb = nil
    excluded = nil
    params.FilterDescendantsInstances = {}
end)

UI.registerModule("Movement", "Climb", 300, 50, true, S.Climb, function(v)
    S.Climb = v
    release()
    VH.Config.saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Wall contact")
    status = UI.addInfoRowOption(drawer, "Climb", owner and "Climbing" or (S.Climb and "Ready" or "Off"))
    UI.addSliderOption(drawer, "Climb speed", 5, 50, S.ClimbSpeed, function(v)
        S.ClimbSpeed = v
        VH.Config.saveConfig()
    end)
    UI.addToggleOption(drawer, "Jump at ledge", S.ClimbMantle ~= false, function(v)
        S.ClimbMantle = v
        VH.Config.saveConfig()
    end)
end, false)
