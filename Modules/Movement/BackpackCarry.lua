local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local targetRow = nil

local function stopBackpack()
    S.BackpackCarryActive = false
    Utils.stopWeldRide("backpack2")
    local mod = UI.moduleButtons and UI.moduleButtons["Backpack Ride"]
    if mod and mod.IsActive() then
        mod.SetActive(false)
    end
    if targetRow then targetRow:SetValue("None") end
end

local function startBackpack()
    local target = Utils.findPlayer(S.BackpackCarryTargetName or "", true)
    if not target or not target.Character then
        notify("Backpack Ride: No valid target player!", Color3.fromRGB(218, 38, 38))
        S.BackpackCarryActive = false
        local mod = UI.moduleButtons and UI.moduleButtons["Backpack Ride"]
        if mod then mod.SetActive(false) end
        return
    end

    local ok = Utils.startWeldRide({
        key = "backpack2",
        target = target,
        getRepTarget = function(tChar)
            return tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar.PrimaryPart
        end,
        getGoalCFrame = function(tChar)
            local tp = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar.PrimaryPart
            return tp and (tp.CFrame * CFrame.new(0, -0.3, 1.0) * CFrame.Angles(0, math.pi, 0)) or nil
        end,
        onStop = function()
            S.BackpackCarryActive = false
            local mod = UI.moduleButtons and UI.moduleButtons["Backpack Ride"]
            if mod and mod.IsActive() then mod.SyncActive(false) end
            if targetRow then targetRow:SetValue("None") end
            saveConfig()
        end
    })

    if ok then
        S.BackpackCarryActive = true
        if targetRow then targetRow:SetValue(target.DisplayName) end
        notify("Backpack Ride attached to " .. target.DisplayName .. "! (Jump to detach)", Color3.fromRGB(50, 195, 75))
    end
end

Utils.registerCleanup("BackpackCarry", function() Utils.stopWeldRide("backpack2") end)

registerModule("Movement", "Backpack Ride", 300, 50, true, S.BackpackCarryActive, function(v)
    S.BackpackCarryActive = v
    if v then
        startBackpack()
    else
        stopBackpack()
    end
    saveConfig()
end, function(drawer)
    targetRow = addInfoRowOption(drawer, "Riding", "None")
    addTextboxOption(drawer, "Target Player (Blank = Closest)", S.BackpackCarryTargetName or "", function(txt)
        S.BackpackCarryTargetName = txt or ""
        saveConfig()
        if S.BackpackCarryActive then startBackpack() end
    end)
end, false)
