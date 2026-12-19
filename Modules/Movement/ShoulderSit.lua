local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local addDropdownOption = UI.addDropdownOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local SIDE_OPTIONS = { "Center", "Right", "Left" }
local targetRow = nil
local restarting = false

local function getSideLabel()
    local side = S.ShoulderSit2Side
    if side == "Right" or side == "Left" or side == "Center" then
        return side
    end
    return "Center"
end

local function stopShoulderSit()
    S.ShoulderSit2Active = false
    Utils.stopWeldRide("shouldersit2")
    local mod = UI.moduleButtons and UI.moduleButtons["Shoulder Sit"]
    if mod and mod.IsActive() then
        mod.SetActive(false)
    end
    if targetRow then targetRow:SetValue("None") end
end

local function startShoulderSit()
    if S.DriftActive then
        local dMod = UI.moduleButtons and UI.moduleButtons["Drift"]
        if dMod and dMod.SetActive and dMod.IsActive and dMod.IsActive() then
            dMod.SetActive(false)
        else
            S.DriftActive = false
        end
    end

    local target = Utils.findPlayer(S.ShoulderSit2TargetName or "", true)
    if not target or not target.Character then
        notify("Shoulder Sit: No valid target player!", Color3.fromRGB(218, 38, 38))
        S.ShoulderSit2Active = false
        local mod = UI.moduleButtons and UI.moduleButtons["Shoulder Sit"]
        if mod then mod.SetActive(false) end
        return
    end

    restarting = true
    local ok = Utils.startWeldRide({
        key = "shouldersit2",
        target = target,
        getRepTarget = function(tChar)
            return tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("HumanoidRootPart") or tChar.PrimaryPart
        end,
        getGoalCFrame = function(tChar)
            local tp = tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("HumanoidRootPart") or tChar.PrimaryPart
            if not (tp and tp:IsA("BasePart")) then return nil end

            local side = getSideLabel()
            local shoulderY = (tp.Size.Y * 0.5) + 0.85

            if side == "Center" then
                local backZ = math.max(0.75, (tp.Size.Z * 0.5) + 0.35)
                return tp.CFrame * CFrame.new(0, shoulderY, backZ)
            end

            local armNameR15 = (side == "Left") and "LeftUpperArm" or "RightUpperArm"
            local armNameR6 = (side == "Left") and "Left Arm" or "Right Arm"
            local armPart = tChar:FindFirstChild(armNameR15) or tChar:FindFirstChild(armNameR6)
            local armW = (armPart and armPart:IsA("BasePart")) and armPart.Size.X or 1.0
            local offsetX = (tp.Size.X * 0.5) + (armW * 0.5)
            if side == "Left" then
                offsetX = -offsetX
            end
            return tp.CFrame * CFrame.new(offsetX, shoulderY, 0.15)
        end,
        onStop = function()
            if restarting then return end
            S.ShoulderSit2Active = false
            local mod = UI.moduleButtons and UI.moduleButtons["Shoulder Sit"]
            if mod and mod.IsActive() then mod.SyncActive(false) end
            if targetRow then targetRow:SetValue("None") end
            saveConfig()
        end
    })
    restarting = false

    if ok then
        S.ShoulderSit2Active = true
        if targetRow then targetRow:SetValue(target.DisplayName) end
        local side = getSideLabel()
        if side == "Center" then
            notify("Sitting centered on " .. target.DisplayName .. "'s shoulders! (Jump to detach)", Color3.fromRGB(50, 195, 75))
        else
            notify("Sitting on " .. target.DisplayName .. "'s " .. side:lower() .. " shoulder! (Jump to detach)", Color3.fromRGB(50, 195, 75))
        end
    end
end

Utils.registerCleanup("ShoulderSit2", function() Utils.stopWeldRide("shouldersit2") end)

registerModule("Movement", "Shoulder Sit", 300, 50, true, S.ShoulderSit2Active, function(v)
    S.ShoulderSit2Active = v
    if v then
        startShoulderSit()
    else
        stopShoulderSit()
    end
    saveConfig()
end, function(drawer)
    targetRow = addInfoRowOption(drawer, "Target", "None")
    addTextboxOption(drawer, "Target Player (Blank = Closest)", S.ShoulderSit2TargetName or "", function(txt)
        S.ShoulderSit2TargetName = txt or ""
        saveConfig()
        if S.ShoulderSit2Active then startShoulderSit() end
    end)
    if addDropdownOption then
        local defaultIdx = table.find(SIDE_OPTIONS, getSideLabel()) or 1
        addDropdownOption(drawer, "Shoulder Position", SIDE_OPTIONS, defaultIdx, function(_, opt)
            S.ShoulderSit2Side = opt
            saveConfig()
        end)
    end
end, false)
