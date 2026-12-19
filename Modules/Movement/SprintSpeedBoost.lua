local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local registerModule = UI.registerModule

local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

local owner, before, applied
function Utils.releaseSprint()
    if owner and owner.Parent and owner.WalkSpeed == applied and not S.DriftActive then
        owner.WalkSpeed = (S.ForceWalkSpeed and S.WalkSpeed) or (S.TallAnim and 34) or before
    end
    owner, before, applied = nil, nil, nil
end

function Utils.updateSprint(hum)
    if owner ~= hum then
        Utils.releaseSprint()
        owner, before = hum, hum.WalkSpeed
    end
    applied = S.SprintSpeed
    if hum.WalkSpeed ~= applied then hum.WalkSpeed = applied end
end
Utils.registerCleanup("Sprint", Utils.releaseSprint)

function Utils.beginSprintHold(key)
    if State.shiftSprintHeld or State.isBindingKey or not State.uiRunning then return end
    if key == Enum.KeyCode.Unknown or key ~= S.SprintKey then return end
    if VH.Services.UserInputService:GetFocusedTextBox() or UI.isModuleDisabled("Sprint Speed Boost") then return end
    local button = UI.moduleButtons["Sprint Speed Boost"]
    if not button or not button.SetActive then return end
    State.sprintTemporary = not S.SprintEnabled
    State.shiftSprintHeld, State.sprintHeldKey = true, key
    if State.sprintTemporary then button.SetActive(true) end
end

function Utils.endSprintHold()
    local temporary = State.sprintTemporary
    State.shiftSprintHeld, State.sprintHeldKey, State.sprintTemporary = false, nil, false
    local button = UI.moduleButtons["Sprint Speed Boost"]
    if temporary and button then button.SetActive(false) end
    if not State.mobileSprintHold then Utils.releaseSprint() end
end

registerModule("Movement", "Sprint Speed Boost", 300, 50, true, S.SprintEnabled, function(v)
    S.SprintEnabled = v
    if not v then
        State.shiftSprintHeld, State.sprintHeldKey = false, nil
        if not State.mobileSprintHold then Utils.releaseSprint() end
    end
    if not State.sprintTemporary then saveConfig() end
    if not v then State.sprintTemporary = false end
end, function(drawer)
    UI.addKeybindOption(drawer, "Sprint Speed Boost", S.SprintKey or Enum.KeyCode.LeftShift, function(key)
        Utils.endSprintHold()
        S.SprintKey, S.SprintKeyConfigured = key, true
        saveConfig()
    end)
    addSliderOption(drawer, "Sprint speed (studs/s)", 20, 150, S.SprintSpeed, function(v)
        S.SprintSpeed = v
        saveConfig()
    end)
end, false)
