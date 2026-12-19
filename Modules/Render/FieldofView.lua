local VH = _G.VoidHub
local State, UI = VH.State, VH.UI
local S, world = State.S, VH.Services.Workspace
local owned, original, last

local function release()
    if owned and owned.Parent and owned.FieldOfView == last then owned.FieldOfView = original end
    owned, original, last = nil, nil, nil
end

function State.updateCameraFOV()
    if State.optifineZoomActive then return end
    local cam = world.CurrentCamera
    if owned and (cam ~= owned or (S.CameraFOV == 70 and S.ViewModelFOV == 70)) then release() end
    if not cam or (S.CameraFOV == 70 and S.ViewModelFOV == 70) then return end
    if not owned then owned, original = cam, cam.FieldOfView end
    local first = (cam.CFrame.Position - cam.Focus.Position).Magnitude < 0.6
    local value = math.clamp((first and S.ViewModelFOV or S.CameraFOV) or 70, 10, 120)
    if math.abs(cam.FieldOfView - value) > 0.01 then cam.FieldOfView = value end
    last = cam.FieldOfView
end
VH.Utils.registerCleanup("CameraFieldOfView", release)

UI.registerModule("Render", "Field of View", 440, 50, false, false, nil, function(drawer)
    UI.addSectionHeader(drawer, "Camera angles")
    local function slider(label, key)
        return UI.addSliderOption(drawer, label, 10, 120, S[key] or 70, function(v)
            S[key] = v
            State.updateCameraFOV()
            VH.Config.saveConfig()
        end, 70)
    end
    local third = slider("Camera FOV", "CameraFOV")
    local first = slider("ViewModel FOV (1st Person)", "ViewModelFOV")
    UI.addButtonOption(drawer, "Use game camera", function()
        S.CameraFOV, S.ViewModelFOV = 70, 70
        third.Set(70)
        first.Set(70)
        release()
        VH.Config.saveConfig()
    end)
end, false)
