local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Workspace = Services.Workspace
local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig

local fakeoutActive = false
local pending
Utils.registerCleanup("Fakeout", function()
    if pending then pending() end
end)

local function runFakeout()
    if fakeoutActive or not State.uiRunning then return end
    local root = getHRP()
    if not root then
        notify("Fakeout: No HumanoidRootPart found!", Color3.fromRGB(218, 38, 38))
        return
    end

    fakeoutActive = true
    task.spawn(function()
        local savedDestroyHeight = Workspace.FallenPartsDestroyHeight
        local cam = Workspace.CurrentCamera
        local savedCamType = cam and cam.CameraType or Enum.CameraType.Custom
        local savedPos = root.CFrame
        local function restore()
            if pending ~= restore then return end
            pending, fakeoutActive = nil, false
            pcall(function()
                if Workspace.FallenPartsDestroyHeight == -math.huge then
                    Workspace.FallenPartsDestroyHeight = savedDestroyHeight
                end
            end)
            pcall(function()
                if cam and cam.CameraType == Enum.CameraType.Fixed then cam.CameraType = savedCamType end
            end)
            pcall(function()
                if root.Parent and root == getHRP() then
                    root.CFrame = savedPos
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end
            end)
        end
        pending = restore

        pcall(function()
            if cam then cam.CameraType = Enum.CameraType.Fixed end
            Workspace.FallenPartsDestroyHeight = -math.huge
            root.CFrame = savedPos + Vector3.new(0, -1000, 0)
        end)

        task.wait(math.clamp(S.FakeoutDuration or 0.5, 0.15, 2.0))

        if pending ~= restore then return end
        restore()
        if not State.uiRunning or root ~= getHRP() then return end
        notify("Fakeout complete!", Color3.fromRGB(50, 195, 75))
    end)
end

registerModule("Player", "Fakeout", 160, 50, false, false, runFakeout, function(drawer)
    addButtonOption(drawer, "Trigger Fakeout Now", runFakeout)
    addSliderOption(drawer, "Void Duration (ms)", 200, 1500, math.round((S.FakeoutDuration or 0.5) * 1000), function(v)
        S.FakeoutDuration = v / 1000
        saveConfig()
    end)
end, false)
